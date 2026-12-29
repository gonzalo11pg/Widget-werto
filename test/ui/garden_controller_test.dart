import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/actions.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/storage/save_store.dart';
import 'package:huerto/storage/saved_game.dart';
import 'package:huerto/ui/garden_controller.dart';
import 'package:huerto/weather/weather_source.dart';

import '../fakes.dart';

void main() {
  late FakeClock clock;
  late FakeWeather weather;
  late MemoryStore store;

  setUp(() {
    clock = FakeClock(DateTime.utc(2026, 3, 10, 18, 20));
    weather = FakeWeather();
    store = MemoryStore();
  });

  GardenController open([SaveStore? other]) => GardenController(
    weather: weather,
    store: other ?? store,
    settingsStore: MemorySettings(),
    clock: clock.call,
  );

  Future<GardenController> newGameIn(City city) async {
    final controller = open();
    await controller.start();
    await controller.chooseCity(city);
    return controller;
  }

  test(
    'phase 2 goal: plant in Madrid, close, and it has grown the next day',
    () async {
      final directory = Directory.systemTemp.createTempSync('huerto');
      addTearDown(() => directory.deleteSync(recursive: true));

      final todayStore = FileSaveStore(directory);
      final today = open(todayStore);
      await today.start();
      expect(today.status, GardenStatus.needsCity);
      expect(
        await today.chooseCity((await today.searchCities('madrid')).single),
        isTrue,
      );
      expect(today.plant(0, Crop.lettuce), isNull);
      expect(today.waterPlot(0), isNull);
      // Closing the app: only the file is left.
      await todayStore.idle;

      clock.advance(const Duration(hours: 24));
      final tomorrow = open(FileSaveStore(directory));
      await tomorrow.start();
      expect(tomorrow.status, GardenStatus.playing);
      expect(tomorrow.city, madrid);
      expect(tomorrow.state.plots.first.isMature, isTrue);
      expect(tomorrow.harvestPlot(0), isNull);
      expect(tomorrow.sell(Crop.lettuce), isNull);
      expect(tomorrow.state.coins, 20 - 5 + 20);
    },
  );

  test('asks for the weather once per clock hour', () async {
    final controller = await newGameIn(madrid);
    clock.advance(const Duration(minutes: 39));
    await controller.refresh();
    expect(weather.fetched, hasLength(1));

    clock.advance(const Duration(minutes: 1)); // 19:00
    final before = controller.state.lastSimulatedHour;
    await controller.refresh();
    expect(weather.fetched, hasLength(2));
    expect(
      controller.state.lastSimulatedHour,
      before.add(const Duration(hours: 1)),
    );
  });

  test('two refreshes at once ask only once', () async {
    final controller = await newGameIn(madrid);
    clock.advance(const Duration(hours: 3));
    await Future.wait([controller.refresh(), controller.refresh()]);
    expect(weather.fetched, hasLength(2));
  });

  test(
    'offline: shows the last weather and never simulates the forecast',
    () async {
      await newGameIn(madrid);
      final fetchedAt = clock.now;
      weather.isOnline = false;
      clock.advance(const Duration(hours: 10));

      final controller = open();
      await controller.start();
      expect(controller.weatherProblem, WeatherProblem.offline);
      expect(controller.report!.fetchedAt, fetchedAt);
      expect(controller.weatherNow, isNotNull);
      expect(controller.state.lastSimulatedHour, DateTime.utc(2026, 3, 10, 17));

      // Planted late: when the connection is back it has only lived 2 hours.
      expect(controller.plant(0, Crop.lettuce), isNull);
      controller.waterPlot(0);
      clock.advance(const Duration(hours: 2));
      weather.isOnline = true;
      expect(await controller.refresh(), isTrue);
      expect(controller.weatherProblem, isNull);
      expect(controller.state.plots.first.growth, 2);
    },
  );

  test('starts with the weather that the background task left', () async {
    await newGameIn(madrid);
    store.weather = CachedWeather(
      city: madrid,
      report: await weather.fetch(
        madrid,
        since: clock.now,
        now: clock.now.add(const Duration(hours: 5)),
      ),
    );
    weather.isOnline = false;
    clock.advance(const Duration(hours: 6));
    final controller = open();
    await controller.start();
    expect(controller.state.lastSimulatedHour, DateTime.utc(2026, 3, 10, 22));
  });

  test('a game can start with no weather and catch up later', () async {
    final controller = open();
    await controller.start();
    weather.isOnline = false;
    expect(await controller.chooseCity(madrid), isTrue);
    expect(controller.status, GardenStatus.playing);
    expect(controller.weatherNow, isNull);
    expect(controller.hasFrostWarning, isFalse);

    clock.advance(const Duration(hours: 2));
    weather.isOnline = true;
    await controller.refresh();
    expect(controller.weatherNow, isNotNull);
    expect(controller.state.lastSimulatedHour, DateTime.utc(2026, 3, 10, 19));
  });

  test('what the player does while the weather arrives is kept', () async {
    final controller = await newGameIn(madrid);
    clock.advance(const Duration(hours: 1));
    final gate = Completer<void>();
    weather.gate = gate.future;
    final refreshing = controller.refresh();
    controller.plant(2, Crop.lettuce);
    gate.complete();
    await refreshing;
    expect(controller.state.plots[2].crop, Crop.lettuce);
    expect(controller.state.coins, 15);
    expect(store.saved!.state, controller.state);
  });

  group('changing city', () {
    setUp(() => weather.temperatureOf.addAll({madrid: 15, oslo: -4}));

    test('applies first the hours lived in the old one', () async {
      final controller = await newGameIn(madrid);
      controller.plant(0, Crop.lettuce);
      controller.waterPlot(0);
      clock.advance(const Duration(hours: 5));
      expect(await controller.chooseCity(oslo), isTrue);
      expect(controller.city, oslo);
      expect(controller.state.plots.first.growth, 5);
      expect(controller.weatherNow!.temperature, -4);

      clock.advance(const Duration(hours: 5));
      await controller.refresh();
      expect(controller.state.plots.first.growth, 5);
      expect(controller.isAsleep(0), isTrue);
      expect(controller.hasFrostWarning, isTrue);
      expect(store.saved!.city, oslo);
    });

    test('is not done if that weather cannot be obtained', () async {
      final controller = await newGameIn(madrid);
      clock.advance(const Duration(hours: 5));
      weather.isOnline = false;
      final before = controller.state;
      expect(await controller.chooseCity(oslo), isFalse);
      expect(controller.city, madrid);
      expect(controller.state, before);
    });
  });

  test('a failed action changes nothing and says why', () async {
    final controller = await newGameIn(madrid);
    final before = controller.state;
    expect(controller.plant(0, Crop.pumpkin), ActionError.notEnoughCoins);
    expect(controller.harvestPlot(0), ActionError.nothingPlanted);
    expect(controller.state, before);
  });

  test('if the file cannot be read, no new game replaces it', () async {
    store.failsToLoad = true;
    final controller = open();
    await controller.start();
    expect(controller.status, GardenStatus.loadFailed);
    expect(store.saved, isNull);

    store.failsToLoad = false;
    await controller.start();
    expect(controller.status, GardenStatus.needsCity);
  });

  test('says when a game was damaged or could not be saved', () async {
    store.wasDamaged = true;
    final controller = open();
    await controller.start();
    expect(controller.saveWasDamaged, isTrue);
    await controller.chooseCity(madrid);

    store.failsToSave = true;
    controller.waterPlot(0);
    await pumpEventQueue();
    expect(controller.saveFailed, isTrue);
    store.failsToSave = false;
    controller.waterPlot(1);
    await pumpEventQueue();
    expect(controller.saveFailed, isFalse);
  });
}

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/notice/frost_notice.dart';
import 'package:huerto/storage/saved_game.dart';
import 'package:huerto/storage/settings.dart';
import 'package:huerto/weather/weather_source.dart';
import 'package:huerto/widget/background.dart';

import '../fakes.dart';

void main() {
  final now = DateTime.utc(2026, 3, 11, 18, 20);
  late FakeWeather weather;
  late MemoryStore store;
  late FakePublisher publisher;
  late MemorySettings settings;
  late FakeNotifier notifier;
  late Directory directory;

  final game = SavedGame(
    city: madrid,
    state: GameState(
      plots: const [Plot(crop: Crop.lettuce, moisture: 100)],
      coins: 5,
      lastSimulatedHour: now
          .subtract(const Duration(hours: 24, minutes: 20))
          .subtract(const Duration(hours: 1)),
    ),
  );

  setUp(() {
    weather = FakeWeather();
    store = MemoryStore(game);
    publisher = FakePublisher();
    settings = MemorySettings();
    notifier = FakeNotifier();
    directory = Directory.systemTemp.createTempSync('huerto');
  });
  tearDown(() => directory.deleteSync(recursive: true));

  Future<bool> refresh() => refreshInBackground(
    store: store,
    settingsStore: settings,
    weather: weather,
    publisher: publisher,
    notifier: notifier,
    noticeLog: FrostNoticeLog(directory),
    now: now,
  );

  test('shows how much has grown with the app closed', () async {
    expect(await refresh(), isTrue);
    final shown = publisher.published.single;
    expect(shown.state.plots.single.isMature, isTrue);
    expect(shown.report!.fetchedAt, now);
  });

  test('never touches the saved game', () async {
    await refresh();
    expect(store.saved, same(game));
  });

  test('does not ask for weather that the app already has', () async {
    store.saved = SavedGame(
      city: madrid,
      state: game.state,
      report: WeatherReport(
        fetchedAt: now.subtract(const Duration(minutes: 5)),
        hours: const [],
      ),
    );
    expect(await refresh(), isTrue);
    expect(weather.fetched, isEmpty);
    expect(publisher.published, hasLength(1));
  });

  test(
    'with no connection, leaves the widget as it was to try again',
    () async {
      weather.isOnline = false;
      expect(await refresh(), isFalse);
      expect(publisher.published, isEmpty);
    },
  );

  test('with no connection, goes on with the forecast', () async {
    Future<bool> refreshAt(DateTime time) => refreshInBackground(
      store: store,
      settingsStore: settings,
      weather: weather,
      publisher: publisher,
      notifier: notifier,
      noticeLog: FrostNoticeLog(directory),
      now: time,
    );
    await refresh();
    expect(store.weather!.report.fetchedAt, now);
    weather.isOnline = false;
    final later = now.add(const Duration(hours: 5));
    expect(await refreshAt(later), isTrue);
    final shown = publisher.published.last;
    expect(shown.report!.at(later)!.time, startOfHour(later));
    expect(shown.report!.fetchedAt, now);
    // The forecast never makes the plants grow.
    expect(shown.state, publisher.published.first.state);

    expect(await refreshAt(now.add(const Duration(hours: 40))), isFalse);
    expect(publisher.published, hasLength(2));
  });

  test('does nothing with no widget or no game', () async {
    publisher.inUse = false;
    expect(await refresh(), isTrue);
    publisher.inUse = true;
    store.saved = null;
    expect(await refresh(), isTrue);
    expect(weather.fetched, isEmpty);
    expect(publisher.published, isEmpty);
  });

  test(
    'warns of frost only if the player wants it, even with no widget',
    () async {
      publisher.inUse = false;
      weather.temperature = -4;
      store.saved = SavedGame(
        city: madrid,
        state: game.state.copyWith(plots: const [Plot(crop: Crop.pumpkin)]),
      );
      final evening = DateTime(2026, 3, 11, 20);
      Future<bool> refreshInTheEvening() => refreshInBackground(
        store: store,
        settingsStore: settings,
        weather: weather,
        publisher: publisher,
        notifier: notifier,
        noticeLog: FrostNoticeLog(directory),
        now: evening,
      );
      await refreshInTheEvening();
      expect(notifier.shown, isEmpty);
      settings.saved = const Settings(warnsOfFrost: true);
      await refreshInTheEvening();
      expect(notifier.shown, [Crop.pumpkin]);
      expect(publisher.published, isEmpty);
    },
  );
}

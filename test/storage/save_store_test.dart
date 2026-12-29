import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/storage/save_store.dart';
import 'package:huerto/storage/saved_game.dart';
import 'package:huerto/weather/weather_source.dart';

import '../fakes.dart';
import '../game/helpers.dart';

void main() {
  late Directory directory;
  late FileSaveStore store;
  setUp(() {
    directory = Directory.systemTemp.createTempSync('huerto');
    store = FileSaveStore(directory);
  });
  tearDown(() => directory.deleteSync(recursive: true));

  File file(String name) => File('${directory.path}/$name');

  final game = SavedGame(
    city: madrid,
    state: garden(
      coins: 37,
      seeds: {Crop.pumpkin: 2},
      harvest: {Crop.tomato: 1},
      hasGreenhouse: true,
      plots: [
        const Plot(),
        Plot(
          crop: Crop.tomato,
          sownAt: start,
          growth: 12.375,
          moisture: 47.1,
          hasPlastic: true,
        ),
      ],
    ),
    report: WeatherReport(
      fetchedAt: start.add(const Duration(minutes: 5)),
      hours: steadyHours(3, temperature: -1.5, precipitation: 0.2),
    ),
  );

  test('keeps the weather of the background apart from the game', () async {
    expect(await store.loadWeather(), isNull);
    final weather = CachedWeather(city: oslo, report: game.report!);
    await store.saveWeather(weather);
    expect(await store.loadWeather(), weather);
    expect(await store.peek(), isNull);
    file('weather.json').writeAsStringSync('{"city": 3}');
    expect(await store.loadWeather(), isNull);
  });

  test('takes only newer weather of the same city', () {
    CachedWeather cached(City city, int minutes) => CachedWeather(
      city: city,
      report: WeatherReport(
        fetchedAt: start.add(Duration(hours: 2, minutes: minutes)),
        hours: steadyHours(30),
      ),
    );
    expect(game.withNewerWeather(null), same(game));
    expect(game.withNewerWeather(cached(oslo, 5)), same(game));
    expect(game.withNewerWeather(cached(madrid, -119)), same(game));
    final newer = game.withNewerWeather(cached(madrid, 5));
    expect(newer.state.lastSimulatedHour, start.add(const Duration(hours: 1)));
  });

  test('there is nothing at first', () async {
    expect(await store.load(), (game: null, wasDamaged: false));
  });

  test('loads exactly what was saved', () async {
    await store.save(game);
    final loaded = await FileSaveStore(directory).load();
    expect(loaded, (game: game, wasDamaged: false));
    expect(file('save.json.tmp').existsSync(), isFalse);
  });

  test('works with no weather yet', () async {
    final noReport = SavedGame(state: game.state, city: oslo);
    await store.save(noReport);
    expect((await store.load()).game, noReport);
  });

  test('with several saves at once, the last one stays', () async {
    await Future.wait([
      for (var coins = 0; coins < 20; coins++)
        store.save(
          SavedGame(
            state: game.state.copyWith(coins: coins),
            city: madrid,
          ),
        ),
    ]);
    expect((await store.load()).game!.state.coins, 19);
  });

  test('a half-written temporary file does not matter', () async {
    await store.save(game);
    file('save.json.tmp').writeAsStringSync('{"vers');
    expect((await store.load()).game, game);
  });

  test('peek reads the game and never moves a damaged one', () async {
    expect(await store.peek(), isNull);
    await store.save(game);
    expect(await store.peek(), game);
    file('save.json').writeAsStringSync('{"vers');
    expect(await store.peek(), isNull);
    expect((await store.load()).wasDamaged, isTrue);
  });

  test('an unreadable game is set aside, never deleted', () async {
    final newer = {...game.toJson(), 'version': SavedGame.version + 1};
    final unknownCrop = jsonEncode(game.toJson()).replaceAll('tomato', 'kiwi');
    final contents = [
      '{"version": 1, "ci',
      '[]',
      '{}',
      jsonEncode(newer),
      unknownCrop,
    ];
    for (final (i, content) in contents.indexed) {
      file('save.json').writeAsStringSync(content);
      expect(await store.load(), (game: null, wasDamaged: true));
      expect(file('save.damaged-${i + 1}.json').readAsStringSync(), content);
      expect(file('save.json').existsSync(), isFalse);
    }
  });
}

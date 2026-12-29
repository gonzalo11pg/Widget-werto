import 'package:huerto/game/models.dart';
import 'package:huerto/storage/save_store.dart';
import 'package:huerto/notice/frost_notice.dart';
import 'package:huerto/sound/sounds.dart';
import 'package:huerto/storage/saved_game.dart';
import 'package:huerto/storage/settings.dart';
import 'package:huerto/weather/weather_source.dart';
import 'package:huerto/widget/widget_publisher.dart';

const madrid = City(
  name: 'Madrid',
  region: 'Comunidad Autónoma de Madrid',
  country: 'España',
  latitude: 40.4165,
  longitude: -3.70256,
);
const oslo = City(
  name: 'Oslo',
  country: 'Noruega',
  latitude: 59.91273,
  longitude: 10.74609,
);

class FakeClock {
  FakeClock(this.now);

  DateTime now;

  DateTime call() => now;

  void advance(Duration duration) => now = now.add(duration);
}

/// Steady weather for each city, that can be switched off.
class FakeWeather implements WeatherSource {
  bool isOnline = true;
  WeatherProblem problem = WeatherProblem.offline;
  double temperature = 15;
  double precipitation = 0;
  int weatherCode = 0;
  bool isDay = true;
  final Map<City, double> temperatureOf = {};
  final List<City> fetched = [];

  /// If set, every fetch waits for it.
  Future<void>? gate;

  @override
  Future<List<City>> searchCities(String name) async {
    if (!isOnline) throw WeatherException('no weather', problem: problem);
    return [
      for (final city in [madrid, oslo])
        if (city.name.toLowerCase().startsWith(name.toLowerCase())) city,
    ];
  }

  @override
  Future<WeatherReport> fetch(
    City city, {
    required DateTime since,
    required DateTime now,
  }) async {
    fetched.add(city);
    await gate;
    if (!isOnline) throw WeatherException('no weather', problem: problem);
    final until = startOfHour(now).add(const Duration(hours: 30));
    return WeatherReport(
      fetchedAt: now,
      hours: [
        for (
          var time = startOfHour(since);
          time.isBefore(until);
          time = time.add(const Duration(hours: 1))
        )
          HourlyWeather(
            time: time,
            temperature: temperatureOf[city] ?? temperature,
            precipitation: precipitation,
            weatherCode: weatherCode,
            isDay: isDay,
          ),
      ],
    );
  }
}

class MemoryStore implements SaveStore {
  MemoryStore([this.saved]);

  SavedGame? saved;
  bool wasDamaged = false;
  bool failsToLoad = false;
  bool failsToSave = false;

  @override
  Future<LoadedGame> load() async {
    if (failsToLoad) throw Exception('cannot read');
    return (game: saved, wasDamaged: wasDamaged);
  }

  CachedWeather? weather;

  @override
  Future<SavedGame?> peek() async => saved;

  @override
  Future<CachedWeather?> loadWeather() async => weather;

  @override
  Future<void> saveWeather(CachedWeather weather) async =>
      this.weather = weather;

  @override
  Future<void> save(SavedGame game) async {
    if (failsToSave) throw Exception('disk full');
    saved = game;
  }
}

class FakePublisher implements WidgetPublisher {
  bool inUse = true;
  bool fails = false;
  final List<SavedGame> published = [];

  @override
  Future<bool> get isInUse async => inUse;

  @override
  Future<void> publish(SavedGame game, {required DateTime now}) async {
    if (fails) throw Exception('no widget here');
    published.add(game);
  }
}

class MemorySettings implements SettingsStore {
  Settings saved = const Settings();

  @override
  Future<Settings> load() async => saved;

  @override
  Future<void> save(Settings settings) async => saved = settings;
}

class FakeSounds implements SoundPlayer {
  final List<Sound> played = [];

  @override
  void play(Sound sound) => played.add(sound);
}

class FakeNotifier implements FrostNotifier {
  bool isAllowed = true;
  final List<Crop> shown = [];

  @override
  Future<bool> requestPermission() async => isAllowed;

  @override
  Future<void> show(Crop crop) async => shown.add(crop);
}

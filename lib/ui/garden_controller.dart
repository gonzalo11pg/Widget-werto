import 'package:flutter/foundation.dart';

import '../game/actions.dart';
import '../game/models.dart';
import '../game/shop.dart' as shop;
import '../game/simulation.dart';
import '../notice/frost_notice.dart';
import '../sound/sounds.dart';
import '../storage/save_store.dart';
import '../storage/saved_game.dart';
import '../storage/settings.dart';
import '../weather/weather_source.dart';

enum GardenStatus { loading, loadFailed, needsCity, playing }

/// Joins the rules of the game with the weather, the clock and the saved file.
class GardenController extends ChangeNotifier {
  GardenController({
    required this._weather,
    required this._store,
    required this._settingsStore,
    this._sounds,
    this._notifier,
    this._clock = DateTime.now,
  });

  final WeatherSource _weather;
  final SaveStore _store;
  final SettingsStore _settingsStore;

  /// Null where there is no sound.
  final SoundPlayer? _sounds;

  /// Null where there are no notifications.
  final FrostNotifier? _notifier;
  final DateTime Function() _clock;

  GardenStatus _status = GardenStatus.loading;
  SavedGame? _game;
  Settings _settings = const Settings();
  bool _saveWasDamaged = false;
  WeatherProblem? _weatherProblem;
  bool _saveFailed = false;
  bool _isDisposed = false;
  Future<bool>? _refreshing;

  GardenStatus get status => _status;

  Settings get settings => _settings;

  bool get canWarnOfFrost => _notifier != null;

  DateTime get now => _clock();

  /// Only while [status] is [GardenStatus.playing].
  GameState get state => _game!.state;
  City get city => _game!.city;

  /// The game being played, or null if there is none yet.
  SavedGame? get game => _game;

  WeatherReport? get report => _game?.report;

  /// Weather to show now, which may be old: see [WeatherReport.fetchedAt].
  HourlyWeather? get weatherNow => report?.at(_clock());

  /// Why the last attempt to get the weather failed, or null if it did not.
  WeatherProblem? get weatherProblem => _weatherProblem;

  /// Whether a saved game was found but could not be read.
  bool get saveWasDamaged => _saveWasDamaged;

  /// Whether the last change is only in memory.
  bool get saveFailed => _saveFailed;

  bool get hasFrostWarning => switch (report) {
    null => false,
    final report => frostWarning(state, report.hours, now: _clock()),
  };

  /// Whether the plant at [plotIndex] is asleep because of the cold.
  bool isAsleep(int plotIndex) {
    final weather = weatherNow;
    final plot = state.plots[plotIndex];
    return weather != null &&
        isPlantAsleep(
          plot,
          weather.temperature,
          hasGreenhouse: state.hasGreenhouse,
        );
  }

  /// How long the plant at [plotIndex] needs, or null if it is not known or
  /// the cold does not let it grow.
  Duration? timeLeft(int plotIndex) =>
      timeToMature(state, plotIndex, report?.hours ?? const [], now: _clock());

  Future<void> start() async {
    _status = GardenStatus.loading;
    _notify();
    _settings = await _settingsStore.load();
    try {
      final loaded = await _store.load();
      _game = loaded.game?.withNewerWeather(await _store.loadWeather());
      _saveWasDamaged = loaded.wasDamaged;
      _status = _game == null ? GardenStatus.needsCity : GardenStatus.playing;
    } on Exception {
      // Not the same as having no game: starting a new one would erase it.
      _status = GardenStatus.loadFailed;
    }
    _notify();
    if (_status == GardenStatus.playing) await refresh();
  }

  /// Brings the garden up to date. Returns false if the weather could not be
  /// obtained. Cheap to call often: it asks at most once per clock hour.
  Future<bool> refresh() {
    if (_status != GardenStatus.playing) return Future.value(false);
    return _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
  }

  Future<bool> _refresh() async {
    final now = _clock();
    if (report?.isFresh(now) ?? false) {
      _weatherProblem = null;
      _notify();
      return true;
    }
    try {
      final report = await _weather.fetch(
        city,
        since: _game!.nextHour,
        now: now,
      );
      _weatherProblem = null;
      // The state is read here, not before, because the player may have done
      // something while waiting.
      await _update(_game!.caughtUp(report));
      return true;
    } on WeatherException catch (error) {
      _weatherProblem = error.problem;
      _notify();
      return false;
    }
  }

  Future<List<City>> searchCities(String name) => _weather.searchCities(name);

  /// Starts the game in [city], or moves the garden there. To move it, the
  /// hours lived in the old city are applied first; returns false, with no
  /// change, if that cannot be done.
  Future<bool> chooseCity(City city) async {
    if (_status == GardenStatus.playing) {
      if (city == this.city) return true;
      if (!await refresh()) return false;
      await _update(SavedGame(state: state, city: city));
    } else {
      _status = GardenStatus.playing;
      await _update(
        SavedGame(
          state: GameState.newGame(now: _clock()),
          city: city,
        ),
      );
    }
    await refresh();
    return true;
  }

  ActionError? plant(int plotIndex, Crop crop) => _act(
    (state) => shop.buyAndPlant(state, plotIndex, crop, now: _clock()),
    Sound.plant,
  );

  ActionError? waterPlot(int plotIndex) =>
      _act((state) => water(state, plotIndex), Sound.water);

  ActionError? harvestPlot(int plotIndex) =>
      _act((state) => harvest(state, plotIndex), Sound.harvest);

  ActionError? sell(Crop crop, {int quantity = 1}) =>
      _act((state) => shop.sell(state, crop, quantity: quantity), Sound.coin);

  ActionError? sellAll() => _act(shop.sellAll, Sound.coin);

  ActionError? buySeed(Crop crop) =>
      _act((state) => shop.buySeeds(state, crop), Sound.coin);

  ActionError? buyPlastic(int plotIndex) =>
      _act((state) => shop.buyPlastic(state, plotIndex), Sound.coin);

  ActionError? buyPlot() => _act(shop.buyPlot, Sound.coin);

  ActionError? buyGreenhouse() => _act(shop.buyGreenhouse, Sound.coin);

  Future<void> setSound({required bool isOn}) =>
      _updateSettings(_settings.copyWith(hasSound: isOn));

  /// Returns false, with no change, if the phone does not allow notices.
  Future<bool> setFrostNotice({required bool isOn}) async {
    if (isOn && !(await _notifier?.requestPermission() ?? false)) return false;
    await _updateSettings(_settings.copyWith(warnsOfFrost: isOn));
    return true;
  }

  Future<void> _updateSettings(Settings settings) async {
    _settings = settings;
    _notify();
    try {
      await _settingsStore.save(settings);
    } on Exception catch (error) {
      debugPrint('Settings not saved: $error');
    }
  }

  ActionError? _act(
    ActionResult Function(GameState state) action,
    Sound sound,
  ) {
    final result = action(state);
    if (result.isSuccess) {
      if (_settings.hasSound) _sounds?.play(sound);
      _update(SavedGame(state: result.state, city: city, report: report));
    }
    return result.error;
  }

  Future<void> _update(SavedGame game) async {
    _game = game;
    _notify();
    var failed = false;
    try {
      await _store.save(game);
    } on Exception {
      failed = true;
    }
    if (failed != _saveFailed) {
      _saveFailed = failed;
      _notify();
    }
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }
}

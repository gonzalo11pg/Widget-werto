import 'package:flutter/foundation.dart';

import '../game/actions.dart';
import '../game/models.dart';
import '../game/shop.dart' as shop;
import '../game/simulation.dart';
import '../storage/save_store.dart';
import '../storage/saved_game.dart';
import '../weather/weather_source.dart';

enum GardenStatus { loading, loadFailed, needsCity, playing }

/// Joins the rules of the game with the weather, the clock and the saved file.
class GardenController extends ChangeNotifier {
  GardenController({
    required this._weather,
    required this._store,
    this._clock = DateTime.now,
  });

  final WeatherSource _weather;
  final SaveStore _store;
  final DateTime Function() _clock;

  GardenStatus _status = GardenStatus.loading;
  SavedGame? _game;
  bool _saveWasDamaged = false;
  bool _isOffline = false;
  bool _saveFailed = false;
  bool _isDisposed = false;
  Future<bool>? _refreshing;

  GardenStatus get status => _status;

  DateTime get now => _clock();

  /// Only while [status] is [GardenStatus.playing].
  GameState get state => _game!.state;
  City get city => _game!.city;
  WeatherReport? get report => _game?.report;

  /// Weather to show now, which may be old: see [WeatherReport.fetchedAt].
  HourlyWeather? get weatherNow => report?.at(_clock());

  /// Whether the last attempt to get the weather failed.
  bool get isOffline => _isOffline;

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

  Future<void> start() async {
    _status = GardenStatus.loading;
    _notify();
    try {
      final loaded = await _store.load();
      _game = loaded.game;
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
    final fetchedAt = report?.fetchedAt;
    if (fetchedAt != null && startOfHour(fetchedAt) == startOfHour(now)) {
      _isOffline = false;
      _notify();
      return true;
    }
    try {
      final report = await _weather.fetch(
        city,
        since: state.lastSimulatedHour.add(const Duration(hours: 1)),
        now: now,
      );
      _isOffline = false;
      // The state is read here, not before, because the player may have done
      // something while waiting.
      await _update(
        SavedGame(
          city: city,
          state: advance(state, completedHours(report.hours, report.fetchedAt)),
          report: report.withoutPast(),
        ),
      );
      return true;
    } on WeatherException {
      _isOffline = true;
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

  ActionError? plant(int plotIndex, Crop crop) =>
      _act((state) => shop.buyAndPlant(state, plotIndex, crop, now: _clock()));

  ActionError? waterPlot(int plotIndex) =>
      _act((state) => water(state, plotIndex));

  ActionError? harvestPlot(int plotIndex) =>
      _act((state) => harvest(state, plotIndex));

  ActionError? sell(Crop crop, {int quantity = 1}) =>
      _act((state) => shop.sell(state, crop, quantity: quantity));

  ActionError? buySeed(Crop crop) =>
      _act((state) => shop.buySeeds(state, crop));

  ActionError? buyPlastic(int plotIndex) =>
      _act((state) => shop.buyPlastic(state, plotIndex));

  ActionError? buyPlot() => _act(shop.buyPlot);

  ActionError? buyGreenhouse() => _act(shop.buyGreenhouse);

  ActionError? _act(ActionResult Function(GameState state) action) {
    final result = action(state);
    if (result.isSuccess) {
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

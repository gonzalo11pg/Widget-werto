import 'package:huerto/game/models.dart';

/// Start of the first hour that the test gardens have not simulated yet.
final start = DateTime.utc(2026, 3, 1, 10);

HourlyWeather hourAt(
  int offset, {
  double temperature = 10,
  double precipitation = 0,
}) => HourlyWeather(
  time: start.add(Duration(hours: offset)),
  temperature: temperature,
  precipitation: precipitation,
  weatherCode: 3,
  isDay: true,
);

/// [count] equal hours in a row, starting [from] hours after [start].
List<HourlyWeather> steadyHours(
  int count, {
  int from = 0,
  double temperature = 10,
  double precipitation = 0,
}) => [
  for (var i = from; i < from + count; i++)
    hourAt(i, temperature: temperature, precipitation: precipitation),
];

GameState garden({
  List<Plot> plots = const [],
  int coins = 0,
  Map<Crop, int> seeds = const {},
  Map<Crop, int> harvest = const {},
  bool hasGreenhouse = false,
}) => GameState(
  plots: plots,
  coins: coins,
  seeds: seeds,
  harvest: harvest,
  hasGreenhouse: hasGreenhouse,
  lastSimulatedHour: start.subtract(const Duration(hours: 1)),
);

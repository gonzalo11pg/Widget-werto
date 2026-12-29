import 'package:equatable/equatable.dart';

import 'balance.dart';

enum Crop {
  lettuce,
  tomato,
  pumpkin;

  CropSpec get spec => Balance.crops[this]!;
}

enum GrowthStage { seed, sprout, halfGrown, mature }

/// Weather of one whole hour.
class HourlyWeather extends Equatable {
  HourlyWeather({
    required DateTime time,
    required this.temperature,
    required this.precipitation,
    required this.weatherCode,
    required this.isDay,
  }) : time = time.toUtc();

  /// Start of the hour, in UTC.
  final DateTime time;

  /// °C, outdoors.
  final double temperature;

  /// Millimetres during the hour.
  final double precipitation;

  /// WMO weather code.
  final int weatherCode;
  final bool isDay;

  @override
  List<Object?> get props => [
    time,
    temperature,
    precipitation,
    weatherCode,
    isDay,
  ];
}

class Plot extends Equatable {
  const Plot({
    this.crop,
    this.sownAt,
    this.growth = 0,
    this.moisture = Balance.startingMoisture,
    this.hasPlastic = false,
  });

  /// Null when nothing is planted.
  final Crop? crop;

  /// Start of the UTC hour in which it was planted. Earlier hours, simulated
  /// late because there was no connection, do not make it grow.
  final DateTime? sownAt;

  /// Hours of growth at 100 % accumulated so far.
  final double growth;

  /// 0 to 100.
  final double moisture;
  final bool hasPlastic;

  bool get isEmpty => crop == null;

  bool get isMature => stage == GrowthStage.mature;

  /// Whether lack of water is slowing the plant down.
  bool get isThirsty =>
      !isEmpty && !isMature && moisture < Balance.thirstyBelow;

  /// Null when nothing is planted.
  GrowthStage? get stage {
    final crop = this.crop;
    if (crop == null) return null;
    final progress = growth / crop.spec.hoursToMature;
    if (progress >= 1) return GrowthStage.mature;
    if (progress >= Balance.halfGrownFrom) return GrowthStage.halfGrown;
    if (progress >= Balance.sproutFrom) return GrowthStage.sprout;
    return GrowthStage.seed;
  }

  Plot copyWith({double? growth, double? moisture, bool? hasPlastic}) => Plot(
    crop: crop,
    sownAt: sownAt,
    growth: growth ?? this.growth,
    moisture: moisture ?? this.moisture,
    hasPlastic: hasPlastic ?? this.hasPlastic,
  );

  /// The same soil with [crop] freshly sown at [now].
  Plot sown(Crop crop, {required DateTime now}) => Plot(
    crop: crop,
    sownAt: startOfHour(now),
    moisture: moisture,
    hasPlastic: hasPlastic,
  );

  /// The same soil with nothing planted.
  Plot cleared() => Plot(moisture: moisture, hasPlastic: hasPlastic);

  @override
  List<Object?> get props => [crop, sownAt, growth, moisture, hasPlastic];
}

class GameState extends Equatable {
  GameState({
    required List<Plot> plots,
    required this.coins,
    required DateTime lastSimulatedHour,
    Map<Crop, int> seeds = const {},
    Map<Crop, int> harvest = const {},
    this.hasGreenhouse = false,
  }) : plots = List.unmodifiable(plots),
       seeds = _withoutZeros(seeds),
       harvest = _withoutZeros(harvest),
       lastSimulatedHour = lastSimulatedHour.toUtc();

  /// A new garden. The hour in progress at [now] is the first one that will
  /// be simulated, once it is over.
  factory GameState.newGame({required DateTime now}) => GameState(
    plots: List.filled(Balance.startingPlots, const Plot()),
    coins: Balance.startingCoins,
    lastSimulatedHour: startOfHour(now).subtract(const Duration(hours: 1)),
  );

  final List<Plot> plots;
  final int coins;

  /// Seeds bought and not planted yet. Crops with none are left out.
  final Map<Crop, int> seeds;

  /// Produce picked and not sold yet. Crops with none are left out.
  final Map<Crop, int> harvest;
  final bool hasGreenhouse;

  /// Start of the last hour already applied, in UTC.
  final DateTime lastSimulatedHour;

  int seedsOf(Crop crop) => seeds[crop] ?? 0;

  int harvestOf(Crop crop) => harvest[crop] ?? 0;

  GameState copyWith({
    List<Plot>? plots,
    int? coins,
    Map<Crop, int>? seeds,
    Map<Crop, int>? harvest,
    bool? hasGreenhouse,
    DateTime? lastSimulatedHour,
  }) => GameState(
    plots: plots ?? this.plots,
    coins: coins ?? this.coins,
    seeds: seeds ?? this.seeds,
    harvest: harvest ?? this.harvest,
    hasGreenhouse: hasGreenhouse ?? this.hasGreenhouse,
    lastSimulatedHour: lastSimulatedHour ?? this.lastSimulatedHour,
  );

  GameState withPlot(int index, Plot plot) =>
      copyWith(plots: [...plots]..[index] = plot);

  static Map<Crop, int> _withoutZeros(Map<Crop, int> counts) =>
      Map.unmodifiable({
        for (final MapEntry(:key, :value) in counts.entries)
          if (value != 0) key: value,
      });

  @override
  List<Object?> get props => [
    plots,
    coins,
    seeds,
    harvest,
    hasGreenhouse,
    lastSimulatedHour,
  ];
}

/// Start of the UTC hour that contains [time].
DateTime startOfHour(DateTime time) {
  final utc = time.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day, utc.hour);
}

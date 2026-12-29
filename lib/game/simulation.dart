import 'dart:math';

import 'balance.dart';
import 'models.dart';

const _oneHour = Duration(hours: 1);

/// Applies to the garden the [hours] that come after the last simulated one.
///
/// [hours] must hold whole hours only: see [completedHours]. Hours already
/// simulated are ignored, and it stops at the first missing one so that the
/// rest can be retried later. After a long absence only the last
/// [Balance.maxCatchUp] counts.
GameState advance(GameState state, List<HourlyWeather> hours) {
  final pending = {
    for (final hour in hours)
      if (hour.time.isAfter(state.lastSimulatedHour)) hour.time: hour,
  };
  if (pending.isEmpty) return state;

  final latest = pending.keys.reduce((a, b) => a.isAfter(b) ? a : b);
  final next = state.lastSimulatedHour.add(_oneHour);
  final earliestAllowed = latest.subtract(Balance.maxCatchUp).add(_oneHour);

  var time = next.isBefore(earliestAllowed) ? earliestAllowed : next;
  var plots = state.plots;
  var last = state.lastSimulatedHour;
  for (var weather = pending[time]; weather != null; weather = pending[time]) {
    plots = [
      for (final plot in plots)
        _advancePlot(plot, weather, hasGreenhouse: state.hasGreenhouse),
    ];
    last = time;
    time = time.add(_oneHour);
  }
  return state.copyWith(plots: plots, lastSimulatedHour: last);
}

/// The [hours] that are already over at [now].
List<HourlyWeather> completedHours(List<HourlyWeather> hours, DateTime now) => [
  for (final hour in hours)
    if (!hour.time.add(_oneHour).isAfter(now)) hour,
];

/// Temperature felt by [plot]. Plastic and greenhouse do not add up.
double plotTemperature(
  Plot plot,
  double outdoors, {
  required bool hasGreenhouse,
}) {
  if (hasGreenhouse) return outdoors + Balance.greenhouseWarmth;
  if (plot.hasPlastic) return outdoors + Balance.plasticWarmth;
  return outdoors;
}

/// Whether the cold keeps [plot] from growing. A mature plant has nothing left
/// to grow, so it never sleeps.
bool isPlantAsleep(Plot plot, double outdoors, {required bool hasGreenhouse}) =>
    !plot.isEmpty &&
    !plot.isMature &&
    plotTemperature(plot, outdoors, hasGreenhouse: hasGreenhouse) <=
        Balance.asleepAtOrBelow;

/// Whether to warn that frost is coming to growing plants with no protection.
bool frostWarning(
  GameState state,
  List<HourlyWeather> forecast, {
  required DateTime now,
}) {
  if (_unprotectedCrop(state) == null) return false;
  return _freezes(forecast, now: now, within: Balance.frostLookahead);
}

/// The crop to name in the notice of the evening before a frost, or null if
/// there is nothing to tell. [localHour] is the hour in the clock of the
/// player.
Crop? cropToCoverTonight(
  GameState state,
  List<HourlyWeather> forecast, {
  required DateTime now,
  required int localHour,
}) {
  if (localHour < Balance.frostNoticeFromHour) return null;
  final isFreezing = _freezes(
    forecast,
    now: now,
    within: Balance.frostNoticeLookahead,
  );
  return isFreezing ? _unprotectedCrop(state) : null;
}

/// The first plant that the cold can stop. Mature ones have nothing to lose.
Crop? _unprotectedCrop(GameState state) => state.hasGreenhouse
    ? null
    : state.plots
          .where((plot) => !plot.isEmpty && !plot.isMature && !plot.hasPlastic)
          .firstOrNull
          ?.crop;

bool _freezes(
  List<HourlyWeather> forecast, {
  required DateTime now,
  required Duration within,
}) {
  final from = startOfHour(now);
  final until = from.add(within);
  return forecast.any(
    (hour) =>
        !hour.time.isBefore(from) &&
        hour.time.isBefore(until) &&
        hour.temperature <= Balance.frostAtOrBelow,
  );
}

Plot _advancePlot(
  Plot plot,
  HourlyWeather weather, {
  required bool hasGreenhouse,
}) {
  final moisture = _nextMoisture(plot.moisture, weather);

  final crop = plot.crop;
  final sownLater = plot.sownAt?.isAfter(weather.time) ?? false;
  if (crop == null || sownLater) return plot.copyWith(moisture: moisture);

  // A cover only counts when it helps: on hot days the plant grows as if it
  // were in the open.
  final covered = plotTemperature(
    plot,
    weather.temperature,
    hasGreenhouse: hasGreenhouse,
  );
  final temperatureFactor = max(
    _temperatureFactor(crop.spec, weather.temperature),
    _temperatureFactor(crop.spec, covered),
  );
  final growth = plot.growth + temperatureFactor * _moistureFactor(moisture);
  return plot.copyWith(
    moisture: moisture,
    growth: min(growth, crop.spec.hoursToMature),
  );
}

/// Uses the outdoor temperature on purpose: covering a plot must not dry it.
double _nextMoisture(double moisture, HourlyWeather weather) {
  final hotDegrees = max(0, weather.temperature - Balance.extraLossAbove);
  final loss =
      Balance.moistureLossPerHour + Balance.extraLossPerDegree * hotDegrees;
  final gain = Balance.moisturePerRainMm * weather.precipitation;
  return (moisture - loss + gain).clamp(0.0, Balance.maxMoisture);
}

double _temperatureFactor(CropSpec spec, double temperature) {
  if (temperature <= Balance.asleepAtOrBelow) return Balance.asleepFactor;
  final isIdeal = temperature >= spec.idealMin && temperature <= spec.idealMax;
  return isIdeal
      ? Balance.idealTemperatureFactor
      : Balance.offRangeTemperatureFactor;
}

double _moistureFactor(double moisture) => moisture < Balance.thirstyBelow
    ? Balance.thirstyFactor
    : Balance.wateredFactor;

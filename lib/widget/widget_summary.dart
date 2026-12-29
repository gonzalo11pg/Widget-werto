import 'package:equatable/equatable.dart';

import '../game/models.dart';
import '../game/simulation.dart';
import '../storage/saved_game.dart';
import '../weather/condition.dart';
import '../weather/weather_source.dart';

/// What the widget tells: first the weather, then what the garden needs.
class WidgetSummary extends Equatable {
  const WidgetSummary({
    required this.city,
    required this.condition,
    required this.isDay,
    required this.readyCount,
    required this.thirstyCount,
    required this.hasFrostWarning,
    this.temperature,
    this.dayRange,
    this.nextHours = const [],
    this.updatedAt,
  });

  factory WidgetSummary.of(SavedGame game, {required DateTime now}) {
    final report = game.report;
    final weather = report?.at(now);
    final plots = game.state.plots;
    return WidgetSummary(
      city: game.city.name,
      temperature: weather?.temperature.round(),
      dayRange: report?.dayRange(now),
      condition: weather == null
          ? Condition.cloudy
          : Condition.fromWeatherCode(weather.weatherCode),
      nextHours: report == null ? const [] : _nextHours(report, now),
      isDay: weather?.isDay ?? true,
      readyCount: plots.where((plot) => plot.isMature).length,
      thirstyCount: plots.where((plot) => plot.isThirsty).length,
      hasFrostWarning:
          report != null && frostWarning(game.state, report.hours, now: now),
      updatedAt: report?.fetchedAt,
    );
  }

  /// Enough for the widest widget, even if some are over when it is resized.
  static const _hoursAhead = Duration(hours: 24);

  static List<HourlyWeather> _nextHours(WeatherReport report, DateTime now) => [
    for (final hour in report.hours)
      if (hour.time.isAfter(now) && hour.time.isBefore(now.add(_hoursAhead)))
        hour,
  ];

  final String city;

  /// Whole °C. Null, like [updatedAt], if there is no weather yet.
  final int? temperature;
  final ({double min, double max})? dayRange;
  final Condition condition;
  final bool isDay;
  final int readyCount;
  final int thirstyCount;
  final bool hasFrostWarning;
  final DateTime? updatedAt;
  final List<HourlyWeather> nextHours;

  /// Read by the native widget of each system.
  Map<String, Object?> toJson() => {
    'city': city,
    'temperature': temperature,
    'min': dayRange?.min.round(),
    'max': dayRange?.max.round(),
    'condition': condition.name,
    'is_day': isDay,
    'ready_count': readyCount,
    'thirsty_count': thirstyCount,
    'frost_warning': hasFrostWarning,
    'updated_at': updatedAt?.millisecondsSinceEpoch,
    'next_hours': [
      for (final hour in nextHours)
        {
          'time': hour.time.millisecondsSinceEpoch,
          'temperature': hour.temperature.round(),
          'condition': Condition.fromWeatherCode(hour.weatherCode).name,
          'is_day': hour.isDay,
        },
    ],
  };

  @override
  List<Object?> get props => [
    city,
    temperature,
    dayRange,
    condition,
    isDay,
    readyCount,
    thirstyCount,
    hasFrostWarning,
    updatedAt,
    nextHours,
  ];
}

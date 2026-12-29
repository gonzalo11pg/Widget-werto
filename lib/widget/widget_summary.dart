import 'package:equatable/equatable.dart';

import '../game/simulation.dart';
import '../storage/saved_game.dart';
import '../weather/condition.dart';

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
    this.updatedAt,
  });

  factory WidgetSummary.of(SavedGame game, {required DateTime now}) {
    final report = game.report;
    final weather = report?.at(now);
    final plots = game.state.plots;
    return WidgetSummary(
      city: game.city.name,
      temperature: weather?.temperature.round(),
      condition: weather == null
          ? Condition.cloudy
          : Condition.fromWeatherCode(weather.weatherCode),
      isDay: weather?.isDay ?? true,
      readyCount: plots.where((plot) => plot.isMature).length,
      thirstyCount: plots.where((plot) => plot.isThirsty).length,
      hasFrostWarning:
          report != null && frostWarning(game.state, report.hours, now: now),
      updatedAt: report?.fetchedAt,
    );
  }

  final String city;

  /// Whole °C. Null, like [updatedAt], if there is no weather yet.
  final int? temperature;
  final Condition condition;
  final bool isDay;
  final int readyCount;
  final int thirstyCount;
  final bool hasFrostWarning;
  final DateTime? updatedAt;

  /// Read by the native widget of each system.
  Map<String, Object?> toJson() => {
    'city': city,
    'temperature': temperature,
    'condition': condition.name,
    'is_day': isDay,
    'ready_count': readyCount,
    'thirsty_count': thirstyCount,
    'frost_warning': hasFrostWarning,
    'updated_at': updatedAt?.millisecondsSinceEpoch,
  };

  @override
  List<Object?> get props => [
    city,
    temperature,
    condition,
    isDay,
    readyCount,
    thirstyCount,
    hasFrostWarning,
    updatedAt,
  ];
}

import 'package:equatable/equatable.dart';

import '../game/models.dart';
import '../game/simulation.dart';
import '../weather/weather_source.dart';

/// Everything that is kept between sessions.
class SavedGame extends Equatable {
  const SavedGame({required this.state, required this.city, this.report});

  static const version = 1;

  final GameState state;
  final City city;
  final WeatherReport? report;

  /// The game brought up to date with the hours that [report] knows for sure,
  /// those already over when it was obtained.
  SavedGame caughtUp(WeatherReport report) => SavedGame(
    city: city,
    state: advance(state, completedHours(report.hours, report.fetchedAt)),
    report: report.withoutPast(),
  );

  /// The first hour not simulated yet.
  DateTime get nextHour =>
      state.lastSimulatedHour.add(const Duration(hours: 1));

  Map<String, dynamic> toJson() => {
    'version': version,
    'city': {
      'name': city.name,
      'region': city.region,
      'country': city.country,
      'latitude': city.latitude,
      'longitude': city.longitude,
    },
    'state': {
      'coins': state.coins,
      'hasGreenhouse': state.hasGreenhouse,
      'lastSimulatedHour': state.lastSimulatedHour.toIso8601String(),
      'seeds': _countsToJson(state.seeds),
      'harvest': _countsToJson(state.harvest),
      'plots': [
        for (final plot in state.plots)
          {
            'crop': plot.crop?.name,
            'sownAt': plot.sownAt?.toIso8601String(),
            'growth': plot.growth,
            'moisture': plot.moisture,
            'hasPlastic': plot.hasPlastic,
          },
      ],
    },
    'report': switch (report) {
      null => null,
      final report => {
        'fetchedAt': report.fetchedAt.toIso8601String(),
        'hours': [
          for (final hour in report.hours)
            {
              'time': hour.time.toIso8601String(),
              'temperature': hour.temperature,
              'precipitation': hour.precipitation,
              'weatherCode': hour.weatherCode,
              'isDay': hour.isDay,
            },
        ],
      },
    },
  };

  /// Throws [FormatException] if [json] is not a game saved by this version.
  factory SavedGame.fromJson(Object? json) {
    try {
      final root = json as Map<String, dynamic>;
      if (root['version'] != version) {
        throw FormatException('Unknown version: ${root['version']}');
      }
      return SavedGame(
        city: _city(root['city'] as Map<String, dynamic>),
        state: _state(root['state'] as Map<String, dynamic>),
        report: switch (root['report'] as Map<String, dynamic>?) {
          null => null,
          final report => _report(report),
        },
      );
    } on TypeError catch (error) {
      throw FormatException('$error');
    } on ArgumentError catch (error) {
      // An unknown crop.
      throw FormatException('$error');
    }
  }

  static City _city(Map<String, dynamic> json) => City(
    name: json['name'] as String,
    region: json['region'] as String?,
    country: json['country'] as String?,
    latitude: _double(json['latitude']),
    longitude: _double(json['longitude']),
  );

  static GameState _state(Map<String, dynamic> json) => GameState(
    coins: json['coins'] as int,
    hasGreenhouse: json['hasGreenhouse'] as bool,
    lastSimulatedHour: DateTime.parse(json['lastSimulatedHour'] as String),
    seeds: _countsFromJson(json['seeds']),
    harvest: _countsFromJson(json['harvest']),
    plots: [
      for (final plot in json['plots'] as List)
        Plot(
          crop: switch (plot['crop'] as String?) {
            null => null,
            final name => Crop.values.byName(name),
          },
          sownAt: switch (plot['sownAt'] as String?) {
            null => null,
            final time => DateTime.parse(time),
          },
          growth: _double(plot['growth']),
          moisture: _double(plot['moisture']),
          hasPlastic: plot['hasPlastic'] as bool,
        ),
    ],
  );

  static WeatherReport _report(Map<String, dynamic> json) => WeatherReport(
    fetchedAt: DateTime.parse(json['fetchedAt'] as String),
    hours: [
      for (final hour in json['hours'] as List)
        HourlyWeather(
          time: DateTime.parse(hour['time'] as String),
          temperature: _double(hour['temperature']),
          precipitation: _double(hour['precipitation']),
          weatherCode: hour['weatherCode'] as int,
          isDay: hour['isDay'] as bool,
        ),
    ],
  );

  static double _double(Object? value) => (value as num).toDouble();

  static Map<String, int> _countsToJson(Map<Crop, int> counts) => {
    for (final MapEntry(:key, :value) in counts.entries) key.name: value,
  };

  static Map<Crop, int> _countsFromJson(Object? json) => {
    for (final MapEntry(:key, :value) in (json as Map<String, dynamic>).entries)
      Crop.values.byName(key): value as int,
  };

  @override
  List<Object?> get props => [state, city, report];
}

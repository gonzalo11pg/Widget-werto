import 'dart:math' as math;

import 'package:equatable/equatable.dart';

import '../game/balance.dart';
import '../game/models.dart';

class City extends Equatable {
  const City({
    required this.name,
    required this.latitude,
    required this.longitude,
    this.region,
    this.country,
  });

  final String name;
  final String? region;
  final String? country;
  final double latitude;
  final double longitude;

  /// Region and country, to tell apart cities with the same name.
  String get details => [?region, ?country].join(', ');

  @override
  List<Object?> get props => [name, region, country, latitude, longitude];
}

/// Weather of one city, past and expected, as known at [fetchedAt].
class WeatherReport extends Equatable {
  WeatherReport({
    required DateTime fetchedAt,
    required List<HourlyWeather> hours,
  }) : fetchedAt = fetchedAt.toUtc(),
       hours = List.unmodifiable(
         [...hours]..sort((a, b) => a.time.compareTo(b.time)),
       );

  final DateTime fetchedAt;

  /// In order of time.
  final List<HourlyWeather> hours;

  /// The best known weather for [now]: that of its hour, or the latest one
  /// before it if the report is too old. Null if there is none.
  HourlyWeather? at(DateTime now) =>
      hours.where((hour) => !hour.time.isAfter(now)).lastOrNull;

  /// Whether it is from the same clock hour as [now], so that asking again
  /// would bring nothing new.
  bool isFresh(DateTime now) => startOfHour(fetchedAt) == startOfHour(now);

  /// Whether it knows the hour of [now], even if it was still a forecast.
  bool covers(DateTime now) =>
      hours.any((hour) => hour.time == startOfHour(now));

  /// What is expected after the hour of [now], for one day at most.
  List<HourlyWeather> nextHours(DateTime now) {
    final until = now.add(const Duration(days: 1));
    return [
      for (final hour in hours)
        if (hour.time.isAfter(now) && !hour.time.isAfter(until)) hour,
    ];
  }

  /// The lowest and highest temperature of the day of [now], as far as it is
  /// known, by the clock of the phone. Null if there is none.
  ({double min, double max})? dayRange(DateTime now) {
    final today = now.toLocal();
    final temperatures = [
      for (final hour in hours)
        if (hour.time.toLocal() case final time
            when time.day == today.day &&
                time.month == today.month &&
                time.year == today.year)
          hour.temperature,
    ];
    if (temperatures.isEmpty) return null;
    return (
      min: temperatures.reduce(math.min),
      max: temperatures.reduce(math.max),
    );
  }

  /// Without the hours from more than one day before it was fetched, which are
  /// already simulated. The last day stays for [dayRange].
  WeatherReport withoutPast() {
    final from = startOfHour(fetchedAt).subtract(const Duration(days: 1));
    return WeatherReport(
      fetchedAt: fetchedAt,
      hours: [
        for (final hour in hours)
          if (!hour.time.isBefore(from)) hour,
      ],
    );
  }

  @override
  List<Object?> get props => [fetchedAt, hours];
}

enum WeatherProblem { offline, service }

/// The weather could not be obtained, for whatever reason.
class WeatherException implements Exception {
  const WeatherException(this.message, {this.problem = WeatherProblem.offline});

  final String message;

  /// Whether the service could not be reached, or answered something useless.
  final WeatherProblem problem;

  @override
  String toString() => 'WeatherException: $message';
}

/// Where the weather comes from. Every method throws only [WeatherException].
abstract interface class WeatherSource {
  Future<List<City>> searchCities(String name);

  /// Weather from the hour [since], or from [Balance.maxCatchUp] ago if that is
  /// later, to at least 24 hours after [now].
  Future<WeatherReport> fetch(
    City city, {
    required DateTime since,
    required DateTime now,
  });
}

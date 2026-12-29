import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/weather/weather_source.dart';

import '../game/helpers.dart';

void main() {
  final hours = steadyHours(5);
  final report = WeatherReport(
    fetchedAt: start.add(const Duration(hours: 2, minutes: 10)),
    hours: hours.reversed.toList(),
  );

  test('gives the hour in progress, or the latest one known', () {
    expect(report.at(start.add(const Duration(minutes: 59))), hours[0]);
    expect(report.at(start.add(const Duration(hours: 1))), hours[1]);
    expect(report.at(start.add(const Duration(days: 3))), hours[4]);
    expect(report.at(start.subtract(const Duration(hours: 1))), isNull);
  });

  test('withoutPast keeps from one day before it was fetched', () {
    final long = WeatherReport(
      fetchedAt: start.add(const Duration(hours: 30, minutes: 10)),
      hours: steadyHours(40),
    );
    final kept = long.withoutPast();
    expect(kept.hours, steadyHours(34, from: 6));
    expect(kept.fetchedAt, long.fetchedAt);
  });

  test('dayRange looks only at the day of the phone', () {
    final noon = DateTime(2026, 3, 10, 12);
    HourlyWeather at(DateTime time, double temperature) => HourlyWeather(
      time: time.toUtc(),
      temperature: temperature,
      precipitation: 0,
      weatherCode: 0,
      isDay: true,
    );
    final report = WeatherReport(
      fetchedAt: noon,
      hours: [
        at(DateTime(2026, 3, 9, 23), -20),
        at(DateTime(2026, 3, 10), 3),
        at(DateTime(2026, 3, 10, 23), 12),
        at(DateTime(2026, 3, 11), 40),
      ],
    );
    expect(report.dayRange(noon), (min: 3, max: 12));
    expect(report.dayRange(noon.add(const Duration(days: 5))), isNull);
  });

  test('the next hours start after the current one and cover a day', () {
    final report = WeatherReport(
      fetchedAt: start,
      hours: [for (var i = -5; i < 40; i++) hourAt(i)],
    );
    final next = report.nextHours(start.add(const Duration(minutes: 30)));
    expect(next.first.time, start.add(const Duration(hours: 1)));
    expect(next, hasLength(24));
    expect(report.nextHours(start.add(const Duration(days: 9))), isEmpty);
  });
}

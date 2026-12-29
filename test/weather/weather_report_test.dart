import 'package:flutter_test/flutter_test.dart';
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

  test('withoutPast keeps from the hour in which it was fetched', () {
    expect(report.withoutPast().hours, hours.sublist(2));
    expect(report.withoutPast().fetchedAt, report.fetchedAt);
  });
}

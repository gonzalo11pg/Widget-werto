import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/storage/saved_game.dart';
import 'package:huerto/weather/condition.dart';
import 'package:huerto/weather/weather_source.dart';
import 'package:huerto/widget/widget_summary.dart';

import '../fakes.dart';
import '../game/helpers.dart';

void main() {
  final now = start.add(const Duration(minutes: 30));
  final state = garden(
    plots: const [
      Plot(moisture: 0),
      Plot(crop: Crop.lettuce, growth: 24, moisture: 0),
      Plot(crop: Crop.tomato, growth: 72),
      Plot(crop: Crop.pumpkin, moisture: 5),
    ],
  );

  test('tells the weather of the hour and what the garden needs', () {
    final summary = WidgetSummary.of(
      SavedGame(
        city: madrid,
        state: state,
        report: WeatherReport(
          fetchedAt: now,
          hours: [
            HourlyWeather(
              time: start,
              temperature: 7.6,
              precipitation: 0,
              weatherCode: 61,
              isDay: false,
            ),
            hourAt(9, temperature: -1),
          ],
        ),
      ),
      now: now,
    );
    expect(summary.toJson(), {
      'city': 'Madrid',
      'temperature': 8,
      'min': -1,
      'max': 8,
      'condition': 'rain',
      'is_day': false,
      'ready_count': 2,
      'thirsty_count': 1,
      'frost_warning': true,
      'updated_at': now.millisecondsSinceEpoch,
      'next_hours': [
        {
          'time': start.add(const Duration(hours: 9)).millisecondsSinceEpoch,
          'temperature': -1,
          'condition': 'cloudy',
          'is_day': true,
        },
      ],
    });
  });

  test('works with no weather yet', () {
    final summary = WidgetSummary.of(
      SavedGame(city: madrid, state: state),
      now: now,
    );
    expect(summary.temperature, isNull);
    expect(summary.updatedAt, isNull);
    expect(summary.condition, Condition.cloudy);
    expect(summary.dayRange, isNull);
    expect(summary.nextHours, isEmpty);
    expect(summary.hasFrostWarning, isFalse);
    expect(summary.readyCount, 2);
  });
}

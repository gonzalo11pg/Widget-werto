import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/sprites.dart';
import 'package:huerto/weather/condition.dart';
import 'package:image/image.dart' show decodePng;

void main() {
  test('tells apart what the scenes of the game put together', () {
    expect(Condition.fromWeatherCode(1), Condition.clear);
    expect(Condition.fromWeatherCode(2), Condition.partlyCloudy);
    expect(Condition.fromWeatherCode(3), Condition.cloudy);
    expect(Condition.fromWeatherCode(45), Condition.fog);
    expect(Condition.fromWeatherCode(80), Condition.rain);
    expect(Condition.fromWeatherCode(86), Condition.snow);
    expect(Condition.fromWeatherCode(95), Condition.storm);
  });

  test('every condition has its icon, day and night', () {
    for (final condition in Condition.values) {
      for (final isDay in [true, false]) {
        final name = Sprites.condition(condition, isDay: isDay);
        final image = decodePng(
          File('assets/sprites/$name.png').readAsBytesSync(),
        )!;
        expect((image.width, image.height), (16, 16), reason: name);
      }
    }
  });
}

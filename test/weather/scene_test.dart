import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/weather/scene.dart';

void main() {
  const expected = {
    Scene.sunny: [0, 1],
    Scene.cloudy: [2, 3, 45, 48],
    Scene.rain: [
      51,
      53,
      55,
      56,
      57,
      61,
      63,
      65,
      66,
      67,
      80,
      81,
      82,
      95,
      96,
      99,
    ],
    Scene.snow: [71, 73, 75, 77, 85, 86],
  };
  for (final MapEntry(key: scene, value: codes) in expected.entries) {
    test('codes $codes are ${scene.name}', () {
      for (final code in codes) {
        expect(sceneFromWeatherCode(code), scene, reason: 'code $code');
      }
    });
  }

  test('an unknown code is cloudy', () {
    expect(sceneFromWeatherCode(-1), Scene.cloudy);
    expect(sceneFromWeatherCode(1000), Scene.cloudy);
  });
}

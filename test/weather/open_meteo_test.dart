import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:huerto/weather/open_meteo.dart';
import 'package:huerto/weather/weather_source.dart';

import '../fakes.dart';

void main() {
  final now = DateTime.utc(2026, 3, 10, 9, 30);

  http.Response json(Object body, [int status = 200]) =>
      http.Response.bytes(utf8.encode(jsonEncode(body)), status);

  Map<String, Object> forecast({List<num?>? temperatures}) => {
    'hourly': {
      'time': ['2026-03-10T08:00', '2026-03-10T09:00', '2026-03-10T10:00'],
      'temperature_2m': temperatures ?? [7.5, 9, 11.2],
      'precipitation': [0.1, 0.2, 3.0],
      'weather_code': [0, 61, 3],
      'is_day': [0, 1, 1],
    },
  };

  test('asks for the documented data', () async {
    late Uri asked;
    final source = OpenMeteo(
      MockClient((request) async {
        asked = request.url;
        return json(forecast());
      }),
    );
    await source.fetch(madrid, since: now, now: now);
    expect(asked.origin, 'https://api.open-meteo.com');
    expect(asked.path, '/v1/forecast');
    expect(asked.queryParameters, {
      'latitude': '40.4165',
      'longitude': '-3.70256',
      'hourly': 'temperature_2m,precipitation,weather_code,is_day',
      'past_days': '1',
      'forecast_days': '2',
      'timezone': 'UTC',
    });
  });

  test('asks for the past days needed, from 1 to 14', () async {
    final asked = <String?>[];
    final source = OpenMeteo(
      MockClient((request) async {
        asked.add(request.url.queryParameters['past_days']);
        return json(forecast());
      }),
    );
    for (final since in [
      DateTime.utc(2026, 3, 9, 23),
      DateTime.utc(2026, 3, 3, 10),
      DateTime.utc(2026, 1, 1),
      DateTime.utc(2026, 5, 1), // the clock went back
    ]) {
      await source.fetch(madrid, since: since, now: now);
    }
    expect(asked, ['1', '7', '14', '1']);
  });

  test('gives each hour the rain that fell during it', () async {
    final source = OpenMeteo(MockClient((_) async => json(forecast())));
    final report = await source.fetch(madrid, since: now, now: now);
    expect(report.fetchedAt, now);
    expect(
      [
        for (final h in report.hours)
          (h.time, h.temperature, h.precipitation, h.weatherCode, h.isDay),
      ],
      [
        (DateTime.utc(2026, 3, 10, 8), 7.5, 0.2, 0, false),
        (DateTime.utc(2026, 3, 10, 9), 9.0, 3.0, 61, true),
      ],
    );
  });

  test('leaves out hours with missing values', () async {
    final source = OpenMeteo(
      MockClient((_) async => json(forecast(temperatures: [null, 9, 11]))),
    );
    final report = await source.fetch(madrid, since: now, now: now);
    expect(report.hours.single.time, DateTime.utc(2026, 3, 10, 9));
  });

  test('finds cities, in Spanish', () async {
    late Uri asked;
    final source = OpenMeteo(
      MockClient((request) async {
        asked = request.url;
        return json({
          'results': [
            {
              'name': 'Madrid',
              'latitude': 40.4165,
              'longitude': -3.70256,
              'country': 'España',
              'admin1': 'Comunidad Autónoma de Madrid',
            },
            {'name': 'Isla', 'latitude': 1, 'longitude': 2},
          ],
        });
      }),
    );
    final cities = await source.searchCities('Madrid & co');
    expect(cities, const [
      madrid,
      City(name: 'Isla', latitude: 1, longitude: 2),
    ]);
    expect(cities.first.details, 'Comunidad Autónoma de Madrid, España');
    expect(cities.last.details, '');
    expect(asked.host, 'geocoding-api.open-meteo.com');
    expect(asked.queryParameters['name'], 'Madrid & co');
    expect(asked.queryParameters['language'], 'es');
  });

  test('no city found is an empty list', () async {
    final source = OpenMeteo(
      MockClient((_) async => json({'generationtime_ms': 0.1})),
    );
    expect(await source.searchCities('zzzz'), isEmpty);
  });

  test('every failure is a WeatherException', () async {
    final failures = <String, Future<http.Response> Function()>{
      'limit reached': () async => json({'error': true}, 429),
      'no connection': () async => throw const SocketException('offline'),
      'not JSON': () async => http.Response('<html>', 200),
      'other shape': () async => json({'hourly': []}),
      'no data': () async => json({}),
      'timeout': () =>
          Future.delayed(const Duration(seconds: 1), () => json(forecast())),
    };
    for (final MapEntry(key: name, value: respond) in failures.entries) {
      final source = OpenMeteo(
        MockClient((_) => respond()),
        timeout: const Duration(milliseconds: 20),
      );
      await expectLater(
        source.fetch(madrid, since: now, now: now),
        throwsA(
          isA<WeatherException>().having(
            (error) => error.problem,
            'problem',
            // To blame the service and not the connection of the player.
            const {'no connection', 'timeout'}.contains(name)
                ? WeatherProblem.offline
                : WeatherProblem.service,
          ),
        ),
        reason: name,
      );
    }
  });
}

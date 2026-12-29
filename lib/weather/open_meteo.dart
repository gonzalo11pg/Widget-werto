import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../game/balance.dart';
import '../game/models.dart';
import 'weather_source.dart';

class OpenMeteo implements WeatherSource {
  OpenMeteo(this._client, {this.timeout = const Duration(seconds: 15)});

  final http.Client _client;
  final Duration timeout;

  @override
  Future<List<City>> searchCities(String name) => _get(
    Uri.https('geocoding-api.open-meteo.com', '/v1/search', {
      'name': name,
      'language': 'es',
      'count': '10',
    }),
    (json) => [
      // The list is missing when nothing matches.
      for (final city in json['results'] as List? ?? const [])
        City(
          name: city['name'] as String,
          region: city['admin1'] as String?,
          country: city['country'] as String?,
          latitude: (city['latitude'] as num).toDouble(),
          longitude: (city['longitude'] as num).toDouble(),
        ),
    ],
  );

  @override
  Future<WeatherReport> fetch(
    City city, {
    required DateTime since,
    required DateTime now,
  }) {
    // At least one, to know the whole day of the city of the player.
    final pastDays = max(1, _utcDay(now).difference(_utcDay(since)).inDays);
    return _get(
      Uri.https('api.open-meteo.com', '/v1/forecast', {
        'latitude': '${city.latitude}',
        'longitude': '${city.longitude}',
        'hourly': 'temperature_2m,precipitation,weather_code,is_day',
        'past_days': '${min(pastDays, Balance.maxCatchUp.inDays)}',
        'forecast_days': '2',
        'timezone': 'UTC',
      }),
      (json) => WeatherReport(
        fetchedAt: now,
        hours: _parseHours(json['hourly'] as Map<String, dynamic>),
      ),
    );
  }

  /// The service gives each hour the rain of the hour before it, so the rain
  /// is taken from the next entry. Hours with any value missing are left out.
  static List<HourlyWeather> _parseHours(Map<String, dynamic> hourly) {
    final times = [
      for (final time in hourly['time'] as List)
        DateTime.parse('${time as String}Z'),
    ];
    List<num?> column(String name) {
      final values = (hourly[name] as List).cast<num?>();
      if (values.length != times.length) throw FormatException('Short $name');
      return values;
    }

    final temperatures = column('temperature_2m');
    final rain = column('precipitation');
    final codes = column('weather_code');
    final daylight = column('is_day');
    return [
      for (var i = 0; i + 1 < times.length; i++)
        if ((temperatures[i], rain[i + 1], codes[i], daylight[i]) case (
          final temperature?,
          final precipitation?,
          final code?,
          final isDay?,
        ))
          HourlyWeather(
            time: times[i],
            temperature: temperature.toDouble(),
            precipitation: precipitation.toDouble(),
            weatherCode: code.toInt(),
            isDay: isDay == 1,
          ),
    ];
  }

  Future<T> _get<T>(
    Uri uri,
    T Function(Map<String, dynamic> json) parse,
  ) async {
    try {
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) {
        throw WeatherException(
          'HTTP ${response.statusCode}',
          problem: WeatherProblem.service,
        );
      }
      return parse(
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>,
      );
    } on WeatherException {
      rethrow;
    } on FormatException catch (error) {
      throw WeatherException('$error', problem: WeatherProblem.service);
    } on Exception catch (error) {
      throw WeatherException('$error');
    } on TypeError catch (error) {
      // Valid JSON, but not with the expected shape.
      throw WeatherException('$error', problem: WeatherProblem.service);
    }
  }

  static DateTime _utcDay(DateTime time) {
    final utc = time.toUtc();
    return DateTime.utc(utc.year, utc.month, utc.day);
  }
}

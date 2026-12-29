import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/actions.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/game/shop.dart';
import 'package:huerto/game/simulation.dart';

import 'helpers.dart';

const _hoursInWeek = 7 * 24;

/// A week whose temperature goes from [low] before dawn to [high] in the
/// afternoon.
List<HourlyWeather> week({
  required double low,
  required double high,
  double rain = 0,
}) => [
  for (var i = 0; i < _hoursInWeek; i++)
    hourAt(
      i,
      temperature:
          (low + high) / 2 -
          (high - low) / 2 * cos((start.hour + i - 4) * pi / 12),
      precipitation: rain,
    ),
];

void main() {
  final planted = garden(
    plots: [
      for (final crop in Crop.values) ...[
        Plot(crop: crop),
        Plot(crop: crop, hasPlastic: true),
      ],
    ],
  );

  /// Simulates hour by hour with nobody playing. No plant may be lost or go
  /// backwards, and all of them must mature once good weather is back.
  GameState expectNothingDies(List<HourlyWeather> weather) {
    var state = planted;
    for (final hour in weather) {
      final next = advance(state, [hour]);
      for (var i = 0; i < state.plots.length; i++) {
        expect(next.plots[i].crop, planted.plots[i].crop);
        expect(
          next.plots[i].growth,
          greaterThanOrEqualTo(state.plots[i].growth),
        );
      }
      state = next;
    }
    expect(state, advance(planted, weather));

    final recovered = advance(
      state,
      steadyHours(
        _hoursInWeek,
        from: _hoursInWeek,
        temperature: 18,
        precipitation: 0.5,
      ),
    );
    expect(recovered.plots.every((plot) => plot.isMature), isTrue);
    return state;
  }

  List<double> growthOf(GameState state, {required bool plastic}) => [
    for (final plot in state.plots)
      if (plot.hasPlastic == plastic) plot.growth,
  ];

  test('a week of rain waters everything for free', () {
    final state = expectNothingDies(week(low: 9, high: 14, rain: 1));
    expect(state.plots.every((plot) => plot.moisture == 100), isTrue);
    // Lettuce is ready, the others keep growing at half speed or more.
    expect(state.plots.first.isMature, isTrue);
    expect(growthOf(state, plastic: false)[1], greaterThanOrEqualTo(72));
    expect(growthOf(state, plastic: false)[2], greaterThanOrEqualTo(84));
  });

  test('a week of heat with no watering slows plants down', () {
    final state = expectNothingDies(week(low: 24, high: 41));
    expect(state.plots.every((plot) => plot.moisture == 0), isTrue);
    expect(growthOf(state, plastic: false), everyElement(greaterThan(0)));
    expect(state.plots.any((plot) => plot.isMature), isFalse);
  });

  test('a week of frost puts plants to sleep', () {
    final state = expectNothingDies(week(low: -12, high: -1));
    expect(growthOf(state, plastic: false), everyElement(0));
    // Under plastic, the warmest hours are enough to grow a little.
    expect(growthOf(state, plastic: true), everyElement(greaterThan(0)));
  });

  test('a whole round: buy, plant, water, harvest and sell', () {
    var state = GameState.newGame(now: start);
    GameState done(ActionResult result) {
      expect(result.error, isNull);
      return result.state;
    }

    state = done(buySeeds(state, Crop.lettuce, quantity: 4));
    expect(state.coins, 0);
    for (var i = 0; i < 4; i++) {
      state = done(plant(state, i, Crop.lettuce, now: start));
      state = done(water(state, i));
    }
    state = advance(state, steadyHours(24, temperature: 15));
    for (var i = 0; i < 4; i++) {
      state = done(harvest(state, i));
    }
    state = done(sell(state, Crop.lettuce, quantity: 4));
    expect(state.coins, 80);
    expect(state.plots.every((plot) => plot.isEmpty), isTrue);
  });
}

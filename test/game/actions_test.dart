import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/actions.dart';
import 'package:huerto/game/models.dart';

import 'helpers.dart';

void main() {
  final now = start.add(const Duration(minutes: 20));
  const ripe = Plot(
    crop: Crop.lettuce,
    growth: 24,
    moisture: 33,
    hasPlastic: true,
  );

  group('plant', () {
    test('uses a seed and keeps moisture and plastic', () {
      final before = garden(
        plots: const [Plot(), Plot(moisture: 33, hasPlastic: true)],
        seeds: {Crop.tomato: 2},
      );
      final result = plant(before, 1, Crop.tomato, now: now);
      expect(result.isSuccess, isTrue);
      expect(result.state.seeds, {Crop.tomato: 1});
      expect(result.state.plots, [
        const Plot(),
        Plot(crop: Crop.tomato, sownAt: start, moisture: 33, hasPlastic: true),
      ]);
    });

    test('fails on an occupied plot or without that seed', () {
      final state = garden(
        plots: const [ripe, Plot()],
        seeds: {Crop.tomato: 1},
      );
      expect(
        plant(state, 0, Crop.tomato, now: now),
        ActionResult.failure(state, ActionError.plotOccupied),
      );
      expect(
        plant(state, 1, Crop.pumpkin, now: now),
        ActionResult.failure(state, ActionError.noSeeds),
      );
    });
  });

  test('water fills the moisture of that plot for free', () {
    final before = garden(plots: const [ripe, Plot(moisture: 0)], coins: 7);
    final after = water(before, 1).state;
    expect(after, before.withPlot(1, const Plot(moisture: 100)));
    expect(after.coins, 7);
  });

  group('harvest', () {
    test('moves the crop to the basket and frees the plot', () {
      final result = harvest(
        garden(plots: const [ripe], harvest: {Crop.lettuce: 1}),
        0,
      );
      expect(result.isSuccess, isTrue);
      expect(result.state.harvest, {Crop.lettuce: 2});
      expect(
        result.state.plots.single,
        const Plot(moisture: 33, hasPlastic: true),
      );
    });

    test('fails if there is no plant or it is not mature', () {
      final state = garden(
        plots: const [
          Plot(),
          Plot(crop: Crop.lettuce, growth: 23.9),
        ],
      );
      expect(harvest(state, 0).error, ActionError.nothingPlanted);
      expect(harvest(state, 1).error, ActionError.notMature);
      expect(harvest(state, 1).state, state);
    });
  });

  group('free lettuce seed', () {
    test('arrives when there is no other way to go on', () {
      for (final coins in [0, 4]) {
        final stuck = garden(plots: const [Plot()], coins: coins);
        final rescued = rescueIfStuck(stuck);
        expect(rescued.seeds, {Crop.lettuce: 1});
        expect(rescued.coins, coins);
        expect(rescueIfStuck(rescued), rescued, reason: 'only one seed');
      }
    });

    test('does not arrive if the player can go on', () {
      for (final state in [
        garden(plots: const [Plot()], coins: 5),
        garden(plots: const [Plot()], seeds: {Crop.pumpkin: 1}),
        garden(plots: const [Plot()], harvest: {Crop.lettuce: 1}),
        garden(plots: const [Plot(crop: Crop.lettuce)]),
      ]) {
        expect(rescueIfStuck(state), state);
      }
    });
  });
}

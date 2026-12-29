import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/balance.dart';
import 'package:huerto/game/models.dart';

import 'helpers.dart';

void main() {
  test('the crops match the table in docs/diseno.md', () {
    (double, int, int, double, double) row(Crop crop) => (
      crop.spec.hoursToMature,
      crop.spec.seedPrice,
      crop.spec.salePrice,
      crop.spec.idealMin,
      crop.spec.idealMax,
    );
    expect(Balance.crops.keys, unorderedEquals(Crop.values));
    expect(row(Crop.lettuce), (24, 5, 20, 5, 22));
    expect(row(Crop.tomato), (72, 15, 55, 15, 32));
    expect(row(Crop.pumpkin), (120, 30, 90, 15, 30));
  });

  test('the shorter the crop, the more it earns per hour', () {
    double profit(Crop crop) =>
        (crop.spec.salePrice - crop.spec.seedPrice) / crop.spec.hoursToMature;
    expect(profit(Crop.lettuce), greaterThan(profit(Crop.tomato)));
    expect(profit(Crop.tomato), greaterThan(profit(Crop.pumpkin)));
  });

  test('a new game has 4 empty plots and 20 coins', () {
    final state = GameState.newGame(
      now: start.add(const Duration(minutes: 40)),
    );
    expect(state.plots, hasLength(4));
    expect(state.plots.every((plot) => plot.isEmpty), isTrue);
    expect(state.plots.every((plot) => plot.moisture == 50), isTrue);
    expect(state.plots.any((plot) => plot.hasPlastic), isFalse);
    expect(state.coins, 20);
    expect(state.seeds, isEmpty);
    expect(state.harvest, isEmpty);
    expect(state.hasGreenhouse, isFalse);
    expect(state.lastSimulatedHour, start.subtract(const Duration(hours: 1)));
  });

  test('a plant goes through seed, sprout, half grown and mature', () {
    GrowthStage? stageAt(double growth) =>
        Plot(crop: Crop.lettuce, growth: growth).stage;
    expect(stageAt(0), GrowthStage.seed);
    expect(stageAt(7.9), GrowthStage.seed);
    expect(stageAt(8), GrowthStage.sprout);
    expect(stageAt(16), GrowthStage.halfGrown);
    expect(stageAt(23.9), GrowthStage.halfGrown);
    expect(stageAt(24), GrowthStage.mature);
    expect(const Plot().stage, isNull);
  });
}

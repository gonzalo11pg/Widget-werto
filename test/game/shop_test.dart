import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/actions.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/game/shop.dart';

import 'helpers.dart';

void main() {
  /// Checks that [buy] costs exactly [price] and fails with one coin less.
  GameState expectPrice(
    int price,
    ActionResult Function(GameState) buy,
    GameState Function(int coins) stateWith,
  ) {
    final poor = stateWith(price - 1);
    expect(buy(poor), ActionResult.failure(poor, ActionError.notEnoughCoins));
    final result = buy(stateWith(price));
    expect(result.isSuccess, isTrue);
    expect(result.state.coins, 0);
    return result.state;
  }

  test('each seed costs its price', () {
    for (final crop in Crop.values) {
      final after = expectPrice(
        crop.spec.seedPrice * 2,
        (state) => buySeeds(state, crop, quantity: 2),
        (coins) => garden(plots: const [Plot()], coins: coins),
      );
      expect(after.seeds, {crop: 2});
    }
  });

  test('buyAndPlant only buys the seed if there is none', () {
    final state = garden(
      plots: const [
        Plot(),
        Plot(crop: Crop.tomato),
      ],
      coins: 20,
      seeds: {Crop.lettuce: 1},
    );
    final own = buyAndPlant(state, 0, Crop.lettuce, now: start).state;
    expect(own.coins, 20);
    expect(own.seeds, isEmpty);
    expect(own.plots.first.crop, Crop.lettuce);

    final bought = buyAndPlant(state, 0, Crop.tomato, now: start).state;
    expect(bought.coins, 5);
    expect(bought.seeds, {Crop.lettuce: 1});
    expect(bought.plots.first.crop, Crop.tomato);

    expect(
      buyAndPlant(state, 0, Crop.pumpkin, now: start),
      ActionResult.failure(state, ActionError.notEnoughCoins),
    );
    expect(
      buyAndPlant(state, 1, Crop.tomato, now: start),
      ActionResult.failure(state, ActionError.plotOccupied),
    );
  });

  test('each crop is sold at its price', () {
    for (final crop in Crop.values) {
      final before = garden(coins: 1, harvest: {crop: 3});
      final result = sell(before, crop, quantity: 2);
      expect(result.isSuccess, isTrue);
      expect(result.state.coins, 1 + crop.spec.salePrice * 2);
      expect(result.state.harvest, {crop: 1});
    }
  });

  test('the whole basket can be sold at once', () {
    final state = garden(coins: 3, harvest: {Crop.lettuce: 2, Crop.pumpkin: 1});
    expect(basketValue(state), 2 * 20 + 90);
    expect(sellAll(state).state, garden(coins: 133));
    expect(sellAll(garden()).error, ActionError.notEnoughProduce);
  });

  test('you cannot sell more than you have', () {
    final state = garden(harvest: {Crop.tomato: 1});
    expect(
      sell(state, Crop.tomato, quantity: 2),
      ActionResult.failure(state, ActionError.notEnoughProduce),
    );
    expect(sell(state, Crop.lettuce).error, ActionError.notEnoughProduce);
  });

  test('quantities below 1 are rejected', () {
    final state = garden(coins: 100, harvest: {Crop.tomato: 1});
    expect(
      () => buySeeds(state, Crop.tomato, quantity: -1),
      throwsArgumentError,
    );
    expect(() => sell(state, Crop.tomato, quantity: 0), throwsArgumentError);
  });

  test('plastic costs 40, covers one plot and is bought once', () {
    final after = expectPrice(
      40,
      (state) => buyPlastic(state, 1),
      (coins) => garden(
        plots: const [
          Plot(),
          Plot(crop: Crop.tomato, growth: 9),
        ],
        coins: coins,
      ),
    );
    expect(after.plots, const [
      Plot(),
      Plot(crop: Crop.tomato, growth: 9, hasPlastic: true),
    ]);
    expect(
      buyPlastic(after.copyWith(coins: 99), 1).error,
      ActionError.alreadyOwned,
    );
  });

  test('plastic is not sold to the owner of a greenhouse', () {
    final state = garden(plots: const [Plot()], coins: 99, hasGreenhouse: true);
    expect(
      buyPlastic(state, 0),
      ActionResult.failure(state, ActionError.uselessWithGreenhouse),
    );
  });

  test('the greenhouse costs 600 and is bought once', () {
    final after = expectPrice(
      600,
      buyGreenhouse,
      (coins) => garden(plots: const [Plot()], coins: coins),
    );
    expect(after.hasGreenhouse, isTrue);
    expect(
      buyGreenhouse(after.copyWith(coins: 999)).error,
      ActionError.alreadyOwned,
    );
  });

  test('plots cost 100, doubling each time, up to 9', () {
    var state = GameState.newGame(now: start);
    for (final price in [100, 200, 400, 800, 1600]) {
      expect(nextPlotPrice(state), price);
      final plots = state.plots;
      state = expectPrice(
        price,
        buyPlot,
        (coins) => state.copyWith(coins: coins),
      );
      expect(state.plots, [...plots, const Plot()]);
    }
    expect(state.plots, hasLength(9));
    expect(nextPlotPrice(state), isNull);
    expect(
      buyPlot(state.copyWith(coins: 99999)).error,
      ActionError.maxPlotsReached,
    );
  });

  test('spending the last coins on an upgrade brings the free seed', () {
    final result = buyPlastic(garden(plots: const [Plot()], coins: 43), 0);
    expect(result.state.coins, 3);
    expect(result.state.seeds, {Crop.lettuce: 1});
  });
}

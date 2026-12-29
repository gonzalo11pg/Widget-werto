import 'dart:math';

import 'actions.dart';
import 'balance.dart';
import 'models.dart';

ActionResult buySeeds(GameState state, Crop crop, {int quantity = 1}) {
  _checkQuantity(quantity);
  return _buy(
    state,
    crop.spec.seedPrice * quantity,
    (paid) => paid.copyWith(
      seeds: {...paid.seeds, crop: paid.seedsOf(crop) + quantity},
    ),
  );
}

/// Plants [crop], buying the seed first if there is none.
ActionResult buyAndPlant(
  GameState state,
  int plotIndex,
  Crop crop, {
  required DateTime now,
}) {
  if (state.seedsOf(crop) > 0) return plant(state, plotIndex, crop, now: now);
  final bought = buySeeds(state, crop);
  if (!bought.isSuccess) return bought;
  final planted = plant(bought.state, plotIndex, crop, now: now);
  return planted.isSuccess
      ? planted
      : ActionResult.failure(state, planted.error!);
}

ActionResult sell(GameState state, Crop crop, {int quantity = 1}) {
  _checkQuantity(quantity);
  final owned = state.harvestOf(crop);
  if (owned < quantity) {
    return ActionResult.failure(state, ActionError.notEnoughProduce);
  }
  return ActionResult.success(
    state.copyWith(
      coins: state.coins + crop.spec.salePrice * quantity,
      harvest: {...state.harvest, crop: owned - quantity},
    ),
  );
}

/// What everything in the basket is worth.
int basketValue(GameState state) => [
  for (final MapEntry(key: crop, value: count) in state.harvest.entries)
    crop.spec.salePrice * count,
].fold(0, (total, value) => total + value);

ActionResult sellAll(GameState state) => state.harvest.isEmpty
    ? ActionResult.failure(state, ActionError.notEnoughProduce)
    : ActionResult.success(
        state.copyWith(
          coins: state.coins + basketValue(state),
          harvest: const {},
        ),
      );

/// Permanent plastic for one plot. Not sold to the owner of a greenhouse,
/// where it would do nothing.
ActionResult buyPlastic(GameState state, int plotIndex) {
  if (state.hasGreenhouse) {
    return ActionResult.failure(state, ActionError.uselessWithGreenhouse);
  }
  final plot = state.plots[plotIndex];
  if (plot.hasPlastic) {
    return ActionResult.failure(state, ActionError.alreadyOwned);
  }
  return _buy(
    state,
    Balance.plasticPrice,
    (paid) => paid.withPlot(plotIndex, plot.copyWith(hasPlastic: true)),
  );
}

ActionResult buyGreenhouse(GameState state) {
  if (state.hasGreenhouse) {
    return ActionResult.failure(state, ActionError.alreadyOwned);
  }
  return _buy(
    state,
    Balance.greenhousePrice,
    (paid) => paid.copyWith(hasGreenhouse: true),
  );
}

ActionResult buyPlot(GameState state) {
  final price = nextPlotPrice(state);
  if (price == null) {
    return ActionResult.failure(state, ActionError.maxPlotsReached);
  }
  return _buy(
    state,
    price,
    (paid) => paid.copyWith(plots: [...paid.plots, const Plot()]),
  );
}

/// Price of the next plot, or null if the garden cannot grow any more.
int? nextPlotPrice(GameState state) {
  if (state.plots.length >= Balance.maxPlots) return null;
  final bought = max(0, state.plots.length - Balance.startingPlots);
  return Balance.firstExtraPlotPrice *
      pow(Balance.extraPlotPriceMultiplier, bought).toInt();
}

ActionResult _buy(
  GameState state,
  int price,
  GameState Function(GameState paid) deliver,
) {
  if (state.coins < price) {
    return ActionResult.failure(state, ActionError.notEnoughCoins);
  }
  return ActionResult.success(
    deliver(state.copyWith(coins: state.coins - price)),
  );
}

void _checkQuantity(int quantity) {
  if (quantity < 1) {
    throw ArgumentError.value(quantity, 'quantity', 'must be at least 1');
  }
}

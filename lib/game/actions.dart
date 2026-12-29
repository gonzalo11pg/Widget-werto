import 'package:equatable/equatable.dart';

import 'balance.dart';
import 'models.dart';

/// Why an action could not be done.
enum ActionError {
  plotOccupied,
  noSeeds,
  nothingPlanted,
  notMature,
  notEnoughProduce,
  notEnoughCoins,
  alreadyOwned,
  uselessWithGreenhouse,
  maxPlotsReached,
}

/// Outcome of something the player tried. If [error] is not null, [state] is
/// the garden as it was.
class ActionResult extends Equatable {
  const ActionResult.failure(this.state, ActionError this.error);

  ActionResult.success(GameState state)
    : state = rescueIfStuck(state),
      error = null;

  final GameState state;
  final ActionError? error;

  bool get isSuccess => error == null;

  @override
  List<Object?> get props => [state, error];
}

ActionResult plant(
  GameState state,
  int plotIndex,
  Crop crop, {
  required DateTime now,
}) {
  final plot = state.plots[plotIndex];
  if (!plot.isEmpty) {
    return ActionResult.failure(state, ActionError.plotOccupied);
  }
  if (state.seedsOf(crop) == 0) {
    return ActionResult.failure(state, ActionError.noSeeds);
  }
  return ActionResult.success(
    state
        .withPlot(plotIndex, plot.sown(crop, now: now))
        .copyWith(seeds: {...state.seeds, crop: state.seedsOf(crop) - 1}),
  );
}

/// Always possible and free, also on bare soil.
ActionResult water(GameState state, int plotIndex) => ActionResult.success(
  state.withPlot(
    plotIndex,
    state.plots[plotIndex].copyWith(moisture: Balance.maxMoisture),
  ),
);

/// Picks a mature plant. The plot keeps its moisture and plastic.
ActionResult harvest(GameState state, int plotIndex) {
  final plot = state.plots[plotIndex];
  final crop = plot.crop;
  if (crop == null) {
    return ActionResult.failure(state, ActionError.nothingPlanted);
  }
  if (!plot.isMature) {
    return ActionResult.failure(state, ActionError.notMature);
  }
  return ActionResult.success(
    state
        .withPlot(plotIndex, plot.cleared())
        .copyWith(harvest: {...state.harvest, crop: state.harvestOf(crop) + 1}),
  );
}

/// Gives a free seed to a player who could not go on otherwise: nothing
/// planted, nothing to plant or sell, and not enough coins for that seed.
GameState rescueIfStuck(GameState state) {
  const seed = Balance.rescueSeed;
  final canGoOn =
      state.coins >= seed.spec.seedPrice ||
      state.seeds.isNotEmpty ||
      state.harvest.isNotEmpty ||
      state.plots.any((plot) => !plot.isEmpty);
  return canGoOn ? state : state.copyWith(seeds: {seed: 1});
}

import 'game/balance.dart';
import 'game/models.dart';
import 'weather/scene.dart';

/// Names of the files in assets/sprites/.
abstract final class Sprites {
  static const soilDry = 'soil_dry';
  static const soilWet = 'soil_wet';
  static const drop = 'drop';
  static const flake = 'flake';
  static const sleeping = 'sleeping';
  static const plastic = 'plastic';
  static const greenhouse = 'greenhouse';
  static const wateringCan = 'watering_can';
  static const coin = 'coin';
  static const thirsty = 'thirsty';
  static const ready = 'ready';
  static const frost = 'frost';

  static String crop(Crop crop, GrowthStage stage) =>
      '${crop.name}_${stage.index}';

  /// Only tomatoes grow taller than their plot.
  static int cropHeight(Crop crop, GrowthStage stage) =>
      crop == Crop.tomato && stage.index >= GrowthStage.halfGrown.index
      ? 24
      : 16;

  static String soil(Plot plot) =>
      plot.moisture < Balance.thirstyBelow ? soilDry : soilWet;

  static String background(Scene scene) => 'background_${scene.name}';
}

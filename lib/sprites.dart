import 'game/balance.dart';
import 'game/models.dart';
import 'weather/condition.dart';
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
  static const basket = 'basket';

  static String crop(Crop crop, GrowthStage stage) =>
      '${crop.name}_${stage.index}';

  /// Only tomatoes grow taller than their plot.
  static int cropHeight(Crop crop, GrowthStage stage) =>
      crop == Crop.tomato && stage.index >= GrowthStage.halfGrown.index
      ? 24
      : 16;

  static String soil(Plot plot) =>
      plot.moisture < Balance.thirstyBelow ? soilDry : soilWet;

  static const sun = 'sun';
  static const moon = 'moon';

  static String background(Scene scene, {required bool isDay}) =>
      'background_${scene.name}${isDay ? '' : '_night'}';

  /// Size of the backgrounds, and the height in them where the field starts.
  static const backgroundWidth = 216;
  static const backgroundHeight = 160;
  static const fieldTop = 136;

  static String cloud(int shape, Scene scene, {required bool isDay}) =>
      'cloud_${shape}_${scene.name}${isDay ? '' : '_night'}';

  /// Width and height of each shape of cloud.
  static const cloudSizes = [(56, 24), (36, 16)];

  /// The clouds of each scene: shape and place in the background.
  static List<(int, int, int)> clouds(Scene scene) => switch (scene) {
    Scene.sunny => const [(1, 24, 92), (1, 118, 70)],
    Scene.cloudy => const [
      (0, 6, 62),
      (1, 70, 88),
      (0, 98, 56),
      (0, 156, 82),
      (1, 40, 30),
      (0, 130, 16),
    ],
    Scene.rain => const [
      (0, -8, 58),
      (0, 38, 72),
      (0, 84, 54),
      (0, 128, 74),
      (0, 170, 56),
      (0, 20, 22),
      (0, 110, 18),
    ],
    Scene.snow => const [
      (0, 10, 60),
      (0, 84, 74),
      (1, 146, 58),
      (0, 162, 84),
      (0, 60, 20),
    ],
  };

  static String condition(Condition condition, {required bool isDay}) {
    final changesAtNight =
        condition == Condition.clear || condition == Condition.partlyCloudy;
    return 'weather_${condition.name}'
        '${changesAtNight && !isDay ? '_night' : ''}';
  }
}

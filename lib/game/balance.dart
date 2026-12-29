/// Every balance number of the game. The rules live elsewhere; docs/diseno.md
/// explains them.
library;

import 'models.dart';

class CropSpec {
  const CropSpec({
    required this.hoursToMature,
    required this.seedPrice,
    required this.salePrice,
    required this.idealMin,
    required this.idealMax,
  });

  /// Hours needed at 100 % growth.
  final double hoursToMature;
  final int seedPrice;
  final int salePrice;

  /// Ideal temperature range in °C, both ends included.
  final double idealMin;
  final double idealMax;
}

abstract final class Balance {
  static const crops = <Crop, CropSpec>{
    Crop.lettuce: CropSpec(
      hoursToMature: 24,
      seedPrice: 5,
      salePrice: 20,
      idealMin: 5,
      idealMax: 22,
    ),
    Crop.tomato: CropSpec(
      hoursToMature: 72,
      seedPrice: 15,
      salePrice: 55,
      idealMin: 15,
      idealMax: 32,
    ),
    Crop.pumpkin: CropSpec(
      hoursToMature: 120,
      seedPrice: 30,
      salePrice: 90,
      idealMin: 15,
      idealMax: 30,
    ),
  };

  // New game.
  static const startingPlots = 4;
  static const startingCoins = 20;
  static const startingMoisture = 50.0;

  // Growth stages, as a fraction of the way to maturity.
  static const sproutFrom = 1 / 3;
  static const halfGrownFrom = 2 / 3;

  // Moisture.
  static const maxMoisture = 100.0;
  static const moistureLossPerHour = 1.0;
  static const extraLossPerDegree = 0.1;
  static const extraLossAbove = 10.0;
  static const moisturePerRainMm = 10.0;
  static const thirstyBelow = 20.0;

  // Growth factors.
  static const idealTemperatureFactor = 1.0;
  static const offRangeTemperatureFactor = 0.5;
  static const asleepFactor = 0.0;
  static const asleepAtOrBelow = 0.0;
  static const wateredFactor = 1.0;
  static const thirstyFactor = 0.25;

  // Shop.
  static const plasticPrice = 40;
  static const plasticWarmth = 5.0;
  static const greenhousePrice = 600;
  static const greenhouseWarmth = 8.0;
  static const firstExtraPlotPrice = 100;
  static const extraPlotPriceMultiplier = 2;
  static const maxPlots = 9;

  /// Given for free to a player who has no way to go on.
  static const rescueSeed = Crop.lettuce;

  // Time.
  static const maxCatchUp = Duration(days: 14);

  /// How long to wait for an hour that the weather service has not given.
  static const maxGapWait = Duration(hours: 6);

  /// Beyond this, the time left for a plant is not worth telling.
  static const maxEstimate = Duration(days: 30);
  static const frostLookahead = Duration(hours: 24);
  static const frostAtOrBelow = 0.0;

  // Notice of the evening before a frost.
  static const frostNoticeFromHour = 18;
  static const frostNoticeLookahead = Duration(hours: 15);
}

import 'package:intl/intl.dart';

import '../game/actions.dart';
import '../game/models.dart';
import '../l10n/app_localizations.dart';
import '../weather/condition.dart';

/// Texts that depend on values of the game.
extension GameTexts on AppLocalizations {
  String cropName(Crop crop) => switch (crop) {
    Crop.lettuce => cropLettuce,
    Crop.tomato => cropTomato,
    Crop.pumpkin => cropPumpkin,
  };

  String stageName(GrowthStage stage) => switch (stage) {
    GrowthStage.seed => stageSeed,
    GrowthStage.sprout => stageSprout,
    GrowthStage.halfGrown => stageHalfGrown,
    GrowthStage.mature => stageMature,
  };

  String conditionName(Condition condition, {required bool isDay}) =>
      switch (condition) {
        Condition.clear => isDay ? conditionClear : conditionClearNight,
        Condition.partlyCloudy => conditionPartlyCloudy,
        Condition.cloudy => conditionCloudy,
        Condition.fog => conditionFog,
        Condition.rain => conditionRain,
        Condition.snow => conditionSnow,
        Condition.storm => conditionStorm,
      };

  String errorText(ActionError error) =>
      error == ActionError.notEnoughCoins ? notEnoughCoins : actionFailed;

  /// Everything the drawing of a plot tells, for screen readers.
  String describePlot(int index, Plot plot, {required bool isAsleep}) {
    final crop = plot.crop;
    return [
      plotName(index + 1),
      if (crop == null) plotEmpty else cropName(crop),
      if (plot.stage case final stage?) stageName(stage),
      moisture(plot.moisture.round()),
      if (plot.isThirsty) plotThirsty,
      if (isAsleep) plotAsleep,
      if (plot.hasPlastic) plotPlastic,
    ].join(', ');
  }

  /// Only the hour of the clock, in local time.
  String clockTime(DateTime time) =>
      DateFormat.Hm(localeName).format(time.toLocal());

  /// Local time, with the date if it is not from today.
  String shortTime(DateTime time, {required DateTime now}) {
    final local = time.toLocal(), today = now.toLocal();
    final isToday =
        local.year == today.year &&
        local.month == today.month &&
        local.day == today.day;
    return (isToday
            ? DateFormat.Hm(localeName)
            : DateFormat.MMMd(localeName).add_Hm())
        .format(local);
  }
}

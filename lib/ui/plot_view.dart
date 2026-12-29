import 'package:material_ui/material_ui.dart';

import '../game/balance.dart';
import '../game/models.dart';
import '../l10n/app_localizations.dart';
import 'sprite.dart';
import 'texts.dart';

/// One plot of the garden, with its plant, cover and icon.
class PlotView extends StatelessWidget {
  const PlotView({
    super.key,
    required this.index,
    required this.plot,
    required this.isAsleep,
    required this.pixel,
    required this.onTap,
  });

  /// Space it takes, in pixels of art: the soil, a margin and room above for
  /// tall plants.
  static const artWidth = 20;
  static const artHeight = 28;

  final int index;
  final Plot plot;
  final bool isAsleep;

  /// See [pixelSize].
  final double pixel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final crop = plot.crop;
    final stage = plot.stage;
    final isDry = plot.moisture < Balance.thirstyBelow;
    // Only tomatoes grow taller than their plot.
    final isTall = crop == Crop.tomato && stage!.index >= 2;
    final icon = plot.isMature
        ? Sprites.ready
        : isAsleep
        ? Sprites.sleeping
        : plot.isThirsty
        ? Sprites.thirsty
        : null;

    Widget at(double x, double y, Widget child) =>
        Positioned(left: x * pixel, top: y * pixel, child: child);

    return Semantics(
      button: true,
      label: l10n.describePlot(index, plot, isAsleep: isAsleep),
      onTapHint: crop == null
          ? l10n.actionPlant
          : plot.isMature
          ? l10n.actionHarvest
          : l10n.actionWater,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: artWidth * pixel,
          height: artHeight * pixel,
          child: Stack(
            children: [
              at(
                2,
                10,
                Sprite(isDry ? Sprites.soilDry : Sprites.soilWet, pixel: pixel),
              ),
              if (crop != null)
                at(
                  2,
                  isTall ? 0 : 8,
                  Sprite(
                    Sprites.crop(crop, stage!),
                    pixel: pixel,
                    height: isTall ? 24 : 16,
                  ),
                ),
              if (plot.hasPlastic)
                at(2, 9, Sprite(Sprites.plastic, pixel: pixel)),
              if (icon != null)
                at(10, 0, Sprite(icon, pixel: pixel * _iconScale(context))),
            ],
          ),
        ),
      ),
    );
  }

  /// Icons at about 5/8 of the size of the plot, still in whole pixels.
  double _iconScale(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final physical = (pixel * ratio).round();
    return (physical * 5 / 8).ceil() / physical;
  }
}

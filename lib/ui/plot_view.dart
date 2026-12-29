import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game/models.dart';
import '../l10n/app_localizations.dart';
import 'ambience.dart';
import 'sprite.dart';
import 'texts.dart';

/// Something that has just happened to a plot, shown for a moment.
enum _Effect { sown, watered, harvested }

/// One plot of the garden, with its plant, cover and icon. It must be inside
/// an [Ambience].
class PlotView extends StatefulWidget {
  const PlotView({
    super.key,
    required this.index,
    required this.plot,
    required this.isAsleep,
    required this.pixel,
    required this.onTap,
    this.isChoosingCover = false,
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

  /// Whether a tap will cover it with plastic. Plots that already have it look
  /// faded.
  final bool isChoosingCover;

  @override
  State<PlotView> createState() => _PlotViewState();
}

class _PlotViewState extends State<PlotView>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  _Effect? _effect;
  Crop? _harvestedCrop;

  @override
  void didUpdateWidget(PlotView oldWidget) {
    super.didUpdateWidget(oldWidget);
    final before = oldWidget.plot, after = widget.plot;
    final effect = switch ((before.crop, after.crop)) {
      (null, _?) => _Effect.sown,
      (_?, null) => _Effect.harvested,
      (_?, _?) when after.moisture > before.moisture => _Effect.watered,
      _ => null,
    };
    if (effect == null || MediaQuery.disableAnimationsOf(context)) return;
    _effect = effect;
    _harvestedCrop = before.crop;
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _at(double x, double y, Widget child) =>
      Positioned(left: x * widget.pixel, top: y * widget.pixel, child: child);

  Widget _plantSprite(Crop crop, GrowthStage stage) => Sprite(
    Sprites.crop(crop, stage),
    pixel: widget.pixel,
    height: Sprites.cropHeight(crop, stage),
  );

  /// The plant, that sways with the air and grows out of the soil when sown.
  Widget _plant(Crop crop, GrowthStage stage) {
    final time = Ambience.of(context);
    final sways = stage != GrowthStage.seed && !widget.isAsleep;
    return AnimatedBuilder(
      animation: Listenable.merge([time, _controller]),
      builder: (context, child) {
        final isSown = _effect == _Effect.sown && _controller.isAnimating;
        final size = isSown
            ? Curves.elasticOut.transform(_controller.value).clamp(0.0, 1.3)
            : 1.0;
        final lean = sways && time.value > 0
            ? 0.045 * sin(time.value * 1.7 + widget.index * 1.3)
            : 0.0;
        return Transform(
          alignment: Alignment.bottomCenter,
          transform: Matrix4.skewX(lean)..scaleByDouble(size, size, 1, 1),
          child: child,
        );
      },
      child: _plantSprite(crop, stage),
    );
  }

  /// Water that falls, or the harvest that goes up.
  Widget _effectView() => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) {
      final part = _controller.value;
      if (!_controller.isAnimating) return const SizedBox.shrink();
      return Stack(
        clipBehavior: Clip.none,
        children: switch (_effect) {
          _Effect.watered => [
            for (var i = 0; i < 7; i++)
              if ((part * 1.6 - i % 3 * 0.25) case final fall
                  when fall > 0 && fall < 1)
                _at(
                  3 + i * 2.2,
                  (2 + fall * 16).floorToDouble(),
                  Sprite(
                    Sprites.drop,
                    pixel: widget.pixel,
                    width: 4,
                    height: 6,
                  ),
                ),
          ],
          _Effect.harvested => [
            _at(
              2,
              24.0 -
                  Sprites.cropHeight(_harvestedCrop!, GrowthStage.mature) -
                  Curves.easeOut.transform(part) * 14,
              Opacity(
                opacity: part < 0.5 ? 1 : 2 - part * 2,
                child: _plantSprite(_harvestedCrop!, GrowthStage.mature),
              ),
            ),
          ],
          _ => const [],
        },
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final plot = widget.plot;
    final pixel = widget.pixel;
    final crop = plot.crop;
    final stage = plot.stage;
    final icon = plot.isMature
        ? Sprites.ready
        : widget.isAsleep
        ? Sprites.sleeping
        : plot.isThirsty
        ? Sprites.thirsty
        : null;

    return Semantics(
      button: true,
      label: l10n.describePlot(widget.index, plot, isAsleep: widget.isAsleep),
      onTapHint: widget.isChoosingCover
          ? l10n.actionCover
          : crop == null
          ? l10n.actionPlant
          : plot.isMature
          ? l10n.actionHarvest
          : l10n.actionWater,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Opacity(
          opacity: widget.isChoosingCover && plot.hasPlastic ? 0.4 : 1,
          child: SizedBox(
            width: PlotView.artWidth * pixel,
            height: PlotView.artHeight * pixel,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _at(2, 10, Sprite(Sprites.soil(plot), pixel: pixel)),
                if (crop != null)
                  _at(
                    2,
                    24.0 - Sprites.cropHeight(crop, stage!),
                    _plant(crop, stage),
                  ),
                if (plot.hasPlastic)
                  _at(2, 9, Sprite(Sprites.plastic, pixel: pixel)),
                if (icon != null)
                  _at(10, 0, Sprite(icon, pixel: pixel * _iconScale(context))),
                Positioned.fill(child: IgnorePointer(child: _effectView())),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Icons at about 5/8 of the size of the plot, still in whole pixels.
  double _iconScale(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final physical = (widget.pixel * ratio).round();
    return (physical * 5 / 8).ceil() / physical;
  }
}

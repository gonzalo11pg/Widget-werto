import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game/models.dart';
import '../l10n/app_localizations.dart';
import '../weather/condition.dart';
import '../weather/scene.dart';
import '../weather/weather_source.dart';
import 'ambience.dart';
import 'basket_sheet.dart';
import 'garden_controller.dart';
import 'plot_view.dart';
import 'scenery.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'sow_sheet.dart';
import 'sprite.dart';
import 'texts.dart';
import 'theme.dart';

class GardenScreen extends StatefulWidget {
  const GardenScreen({super.key, required this.controller});

  final GardenController controller;

  @override
  State<GardenScreen> createState() => _GardenScreenState();
}

class _GardenScreenState extends State<GardenScreen> {
  /// Whether the next tap on a plot buys plastic for it.
  bool _isChoosingCover = false;

  GardenController get _controller => widget.controller;

  Future<void> _tapPlot(int index) async {
    final l10n = AppLocalizations.of(context);
    final plot = _controller.state.plots[index];
    final crop = plot.crop;
    if (_isChoosingCover) {
      _cover(index);
    } else if (crop == null) {
      await showSowSheet(context, _controller, index);
    } else if (plot.isMature) {
      final error = _controller.harvestPlot(index);
      if (error == null) {
        showMessage(
          context,
          l10n.harvested(l10n.cropName(crop)),
          sprite: Sprites.ready,
        );
      }
    } else {
      final before = plot.moisture.round();
      _controller.waterPlot(index);
      showMessage(
        context,
        [
          before < 100 ? l10n.wateredFrom(before) : l10n.watered,
          if (_controller.report != null)
            l10n.timeLeft(_controller.timeLeft(index)),
        ].join('\n'),
        sprite: Sprites.wateringCan,
        duration: const Duration(seconds: 4),
      );
    }
  }

  void _cover(int index) {
    final l10n = AppLocalizations.of(context);
    if (_controller.state.plots[index].hasPlastic) {
      showMessage(context, l10n.coverAlready);
      return;
    }
    final error = _controller.buyPlastic(index);
    setState(() => _isChoosingCover = false);
    showMessage(
      context,
      error == null ? l10n.coverDone : l10n.errorText(error),
    );
  }

  Future<void> _openShop() async {
    final wantsPlastic = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ShopScreen(controller: _controller)),
    );
    if (!mounted || wantsPlastic != true) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    setState(() => _isChoosingCover = true);
  }

  void _openSettings() => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => SettingsScreen(controller: _controller)),
  );

  /// What to do next when there is nothing growing, or null.
  String? _hint(AppLocalizations l10n) {
    final state = _controller.state;
    if (state.plots.any((plot) => !plot.isEmpty)) return null;
    final canPlant =
        state.seeds.isNotEmpty ||
        Crop.values.any((crop) => state.coins >= crop.spec.seedPrice);
    return canPlant ? l10n.hintPlant : l10n.hintSell;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weather = _controller.weatherNow;
    final notices = _isChoosingCover
        ? [(null, l10n.coverHint)]
        : [
            if (_controller.saveFailed) (null, l10n.saveFailed),
            if (_controller.hasFrostWarning) (Sprites.frost, l10n.frostWarning),
            if (_hint(l10n) case final hint?) (null, hint),
          ];
    return PopScope(
      canPop: !_isChoosingCover,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _isChoosingCover = false);
      },
      child: Scaffold(
        body: Ambience(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Scenery(
                scene: weather == null
                    ? Scene.cloudy
                    : sceneFromWeatherCode(weather.weatherCode),
                isDay: weather?.isDay ?? true,
              ),
              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) => Column(
                    children: [
                      Expanded(child: _scrollable()),
                      // Out of the scroll, so that they are always in sight.
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: constraints.maxHeight * 0.35,
                        ),
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              for (final (sprite, text) in notices)
                                _Notice(sprite: sprite, text: text),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: _isChoosingCover
                            ? SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: () =>
                                      setState(() => _isChoosingCover = false),
                                  child: Text(l10n.cancel),
                                ),
                              )
                            : _buttons(l10n),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The weather, and the plots in the room that is left. It only scrolls on
  /// small screens or with large text.
  Widget _scrollable() => CustomScrollView(
    slivers: [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: _WeatherPanel(controller: _controller),
        ),
      ),
      SliverLayoutBuilder(
        builder: (context, constraints) {
          final height =
              constraints.viewportMainAxisExtent -
              constraints.precedingScrollExtent;
          return SliverToBoxAdapter(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: max(0, height)),
              child: Center(
                child: _Plots(
                  controller: _controller,
                  available: Size(constraints.crossAxisExtent - 24, height - 8),
                  isChoosingCover: _isChoosingCover,
                  onTap: _tapPlot,
                ),
              ),
            ),
          );
        },
      ),
    ],
  );

  Widget _buttons(AppLocalizations l10n) {
    final harvested = _controller.state.harvest.values.fold(0, (a, b) => a + b);
    return Row(
      spacing: 12,
      children: [
        if (harvested > 0)
          _BasketButton(
            count: harvested,
            onPressed: () => showBasketSheet(context, _controller),
          ),
        Expanded(
          child: FilledButton(onPressed: _openShop, child: Text(l10n.shop)),
        ),
        IconButton.filled(
          tooltip: l10n.settings,
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          onPressed: _openSettings,
          icon: const Icon(Icons.settings),
        ),
      ],
    );
  }
}

/// The harvest waiting to be sold.
class _BasketButton extends StatelessWidget {
  const _BasketButton({required this.count, required this.onPressed});

  final int count;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    key: const ValueKey('basket'),
    style: FilledButton.styleFrom(
      backgroundColor: GardenColors.cream,
      foregroundColor: GardenColors.outline,
      side: const BorderSide(color: GardenColors.outline, width: 2),
      padding: const EdgeInsets.symmetric(horizontal: 12),
    ),
    onPressed: onPressed,
    child: Semantics(
      label: AppLocalizations.of(context).basketCount(count),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [const SpriteIcon(Sprites.basket, size: 32), Text('$count')],
      ),
    ),
  );
}

void showMessage(
  BuildContext context,
  String message, {
  String? sprite,
  Duration duration = const Duration(seconds: 2),
}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        // Above the buttons of the garden.
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 80),
        duration: duration,
        content: Row(
          children: [
            if (sprite != null) ...[
              SpriteIcon(sprite, size: 24),
              const SizedBox(width: 8),
            ],
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

/// The coins of the player.
class CoinCount extends StatelessWidget {
  const CoinCount(this.coins, {super.key});

  final int coins;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).coins(coins),
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SpriteIcon(Sprites.coin, size: 24),
        const SizedBox(width: 4),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            // The coins are counted one by one when they change.
            child: TweenAnimationBuilder<int>(
              tween: IntTween(end: coins),
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 500),
              curve: Curves.easeOut,
              builder: (context, shown, _) =>
                  Text('$shown', style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
        ),
      ],
    ),
  );
}

class _WeatherPanel extends StatelessWidget {
  const _WeatherPanel({required this.controller});

  final GardenController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    final weather = controller.weatherNow;
    final report = controller.report;
    final condition = weather == null
        ? null
        : Condition.fromWeatherCode(weather.weatherCode);
    final summary = weather == null
        ? null
        : [
            l10n.temperature(weather.temperature.round()),
            l10n.conditionName(condition!, isDay: weather.isDay),
          ].join(' · ');
    final range = report?.dayRange(controller.now);
    final nextHours = report?.nextHours(controller.now) ?? const [];
    final String status;
    if (report == null) {
      status = switch (controller.weatherProblem) {
        null => l10n.noWeather,
        WeatherProblem.offline => l10n.offlineNoWeather,
        WeatherProblem.service => l10n.serviceFailed,
      };
    } else {
      final time = l10n.shortTime(report.fetchedAt, now: controller.now);
      status = switch (controller.weatherProblem) {
        null => l10n.updatedAt(time),
        WeatherProblem.offline => l10n.offlineSince(time),
        WeatherProblem.service => l10n.serviceSince(time),
      };
    }
    return Panel(
      child: SizedBox(
        width: double.infinity,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // With large text, the coins go below.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 4,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(controller.city.name, style: texts.titleLarge),
                    if (summary != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SpriteIcon(
                            Sprites.condition(
                              condition!,
                              isDay: weather!.isDay,
                            ),
                            size: 28,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(summary, style: texts.titleMedium),
                          ),
                        ],
                      ),
                  ],
                ),
                CoinCount(controller.state.coins),
              ],
            ),
            // On one line if they fit, to leave more room for the garden.
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                if (range != null)
                  Text(
                    l10n.dayRange(range.max.round(), range.min.round()),
                    style: texts.bodyMedium,
                  ),
                Text(status, style: texts.bodySmall),
              ],
            ),
            if (nextHours.isNotEmpty) ...[
              const Divider(height: 17),
              _NextHours(hours: nextHours),
            ],
          ],
        ),
      ),
    );
  }
}

/// The forecast for one day, hour by hour. It scrolls to the side.
class _NextHours extends StatelessWidget {
  const _NextHours({required this.hours});

  final List<HourlyWeather> hours;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const ValueKey('next-hours'),
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 16,
        children: [
          for (final hour in hours)
            if (Condition.fromWeatherCode(hour.weatherCode)
                case final condition)
              Semantics(
                label: [
                  l10n.clockTime(hour.time),
                  l10n.conditionName(condition, isDay: hour.isDay),
                  l10n.temperature(hour.temperature.round()),
                ].join(', '),
                excludeSemantics: true,
                child: Column(
                  children: [
                    Text(l10n.clockTime(hour.time), style: texts.bodySmall),
                    SpriteIcon(
                      Sprites.condition(condition, isDay: hour.isDay),
                      size: 28,
                    ),
                    Text(
                      l10n.shortTemperature(hour.temperature.round()),
                      style: texts.titleSmall,
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.sprite, required this.text});

  final String? sprite;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
    child: Panel(
      padding: 8,
      child: Row(
        children: [
          if (sprite case final sprite?) ...[
            SpriteIcon(sprite, size: 24),
            const SizedBox(width: 8),
          ],
          Expanded(child: Text(text)),
        ],
      ),
    ),
  );
}

class _Plots extends StatelessWidget {
  const _Plots({
    required this.controller,
    required this.available,
    required this.isChoosingCover,
    required this.onTap,
  });

  final GardenController controller;
  final Size available;
  final bool isChoosingCover;
  final void Function(int index) onTap;

  /// Glass around the plots, in pixels of art. Half of it is empty space.
  static const _greenhouseWall = 2;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    final wall = state.hasGreenhouse ? _greenhouseWall : 0;
    final columns = state.plots.length <= 4 ? 2 : 3;
    final rows = (state.plots.length / columns).ceil();
    final widest = available.width / (columns * PlotView.artWidth + 2 * wall);
    final tallest = available.height / (rows * PlotView.artHeight + 2 * wall);
    // On very low screens it does not shrink more, to be easy to tap.
    final fitting = min(widest, max(tallest, 3.0));
    final pixel = pixelSize(context, fitting, 1);
    return Container(
      padding: EdgeInsets.all(wall * pixel / 2),
      decoration: state.hasGreenhouse
          ? BoxDecoration(
              color: const Color(0x55E8F6FA),
              border: Border.all(color: Colors.white, width: wall * pixel / 2),
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var row = 0; row < rows; row++)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (
                  var i = row * columns;
                  i < min((row + 1) * columns, state.plots.length);
                  i++
                )
                  PlotView(
                    key: ValueKey('plot-$i'),
                    index: i,
                    plot: state.plots[i],
                    isAsleep: controller.isAsleep(i),
                    pixel: pixel,
                    isChoosingCover: isChoosingCover,
                    onTap: () => onTap(i),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

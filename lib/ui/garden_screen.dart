import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../game/actions.dart';
import '../game/models.dart';
import '../l10n/app_localizations.dart';
import '../weather/condition.dart';
import '../weather/scene.dart';
import 'ambience.dart';
import 'garden_controller.dart';
import 'plot_view.dart';
import 'scenery.dart';
import 'settings_screen.dart';
import 'shop_screen.dart';
import 'sow_sheet.dart';
import 'sprite.dart';
import 'texts.dart';
import 'theme.dart';

class GardenScreen extends StatelessWidget {
  const GardenScreen({super.key, required this.controller});

  final GardenController controller;

  Future<void> _tapPlot(BuildContext context, int index) async {
    final l10n = AppLocalizations.of(context);
    final plot = controller.state.plots[index];
    final crop = plot.crop;
    if (crop == null) {
      await showSowSheet(context, controller, index);
    } else if (plot.isMature) {
      final error = controller.harvestPlot(index);
      if (error == null) {
        showMessage(
          context,
          l10n.harvested(l10n.cropName(crop)),
          sprite: Sprites.ready,
        );
      }
    } else {
      controller.waterPlot(index);
      showMessage(context, l10n.watered, sprite: Sprites.wateringCan);
    }
  }

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push<void>(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final weather = controller.weatherNow;
    final notices = [
      if (controller.saveFailed) (null, l10n.saveFailed),
      if (controller.hasFrostWarning) (Sprites.frost, l10n.frostWarning),
    ];
    return Scaffold(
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
              child: Column(
                children: [
                  Expanded(
                    // It only scrolls on small screens or with large text.
                    child: LayoutBuilder(
                      builder: (context, constraints) => SingleChildScrollView(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: _WeatherPanel(controller: controller),
                              ),
                              _Plots(
                                controller: controller,
                                available: Size(
                                  constraints.maxWidth - 24,
                                  constraints.maxHeight * 0.6,
                                ),
                                onTap: (index) => _tapPlot(context, index),
                              ),
                              Column(
                                children: [
                                  const SizedBox(height: 8),
                                  for (final (sprite, text) in notices)
                                    _Notice(sprite: sprite, text: text),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: FilledButton(
                            onPressed: () => _open(
                              context,
                              ShopScreen(controller: controller),
                            ),
                            child: Text(l10n.shop),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton.filled(
                          tooltip: l10n.settings,
                          constraints: const BoxConstraints(
                            minWidth: 48,
                            minHeight: 48,
                          ),
                          onPressed: () => _open(
                            context,
                            SettingsScreen(controller: controller),
                          ),
                          icon: const Icon(Icons.settings),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String message, {String? sprite}) {
  ScaffoldMessenger.of(context)
    ..clearSnackBars()
    ..showSnackBar(
      SnackBar(
        // Above the buttons of the garden.
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 80),
        duration: const Duration(seconds: 2),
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

/// Explains [error], if there is one.
void showError(BuildContext context, ActionError? error) {
  if (error == null) return;
  showMessage(context, AppLocalizations.of(context).errorText(error));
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
      status = controller.isOffline ? l10n.offlineNoWeather : l10n.noWeather;
    } else {
      final time = l10n.shortTime(report.fetchedAt, now: controller.now);
      status = controller.isOffline
          ? l10n.offlineSince(time)
          : l10n.updatedAt(time);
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
                    if (range != null)
                      Text(
                        l10n.dayRange(range.max.round(), range.min.round()),
                        style: texts.bodyMedium,
                      ),
                    Text(status, style: texts.bodySmall),
                  ],
                ),
                CoinCount(controller.state.coins),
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
    required this.onTap,
  });

  final GardenController controller;
  final Size available;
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
                    onTap: () => onTap(i),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

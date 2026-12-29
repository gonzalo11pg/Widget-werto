import 'package:material_ui/material_ui.dart';

import '../game/balance.dart';
import '../game/models.dart';
import '../game/shop.dart' show nextPlotPrice;
import '../l10n/app_localizations.dart';
import 'garden_controller.dart';
import 'garden_screen.dart' show CoinCount, showError;
import 'sow_sheet.dart';
import 'sprite.dart';
import 'texts.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key, required this.controller});

  final GardenController controller;

  Future<void> _buyPlastic(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final plots = controller.state.plots;
    final index = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l10n.plasticChoose),
        children: [
          for (final (i, plot) in plots.indexed)
            if (!plot.hasPlastic)
              SimpleDialogOption(
                key: ValueKey('cover-$i'),
                onPressed: () => Navigator.of(context).pop(i),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 32),
                  child: Text(
                    '${l10n.plotName(i + 1)}: '
                    '${switch (plot.crop) {
                      null => l10n.plotEmpty,
                      final crop => l10n.cropName(crop),
                    }}',
                  ),
                ),
              ),
        ],
      ),
    );
    if (index == null || !context.mounted) return;
    showError(context, controller.buyPlastic(index));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final state = controller.state;
      final plotPrice = nextPlotPrice(state);

      Widget title(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 4),
        child: Semantics(
          header: true,
          child: Text(text, style: Theme.of(context).textTheme.titleLarge),
        ),
      );
      Widget buy(String key, int price, VoidCallback action) => FilledButton(
        key: ValueKey(key),
        onPressed: state.coins >= price ? action : null,
        child: PriceLabel(price),
      );

      return Scaffold(
        appBar: AppBar(
          title: Text(l10n.shop),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              // The bar cannot grow, as Flutter does with its title.
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: CoinCount(state.coins),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            children: [
              title(l10n.shopSell),
              if (state.harvest.isEmpty) Text(l10n.shopBasketEmpty),
              for (final crop in Crop.values)
                if (state.harvestOf(crop) case final count when count > 0)
                  _BasketRow(controller: controller, crop: crop, count: count),
              title(l10n.shopSeeds),
              for (final crop in Crop.values)
                CropRow(
                  crop: crop,
                  note: state.seedsOf(crop) > 0
                      ? l10n.seedsOwned(state.seedsOf(crop))
                      : l10n.cropSale(crop.spec.salePrice),
                  button: buy(
                    'buy-${crop.name}',
                    crop.spec.seedPrice,
                    () => controller.buySeed(crop),
                  ),
                ),
              title(l10n.shopUpgrades),
              // A greenhouse makes plastic useless, so it is no longer sold.
              if (!state.hasGreenhouse)
                ItemRow(
                  sprite: Sprites.plastic,
                  spriteBelow: Sprites.soilWet,
                  title: l10n.plastic,
                  details: [
                    if (state.plots.every((plot) => plot.hasPlastic))
                      l10n.plasticAll
                    else
                      l10n.plasticInfo,
                  ],
                  button: state.plots.every((plot) => plot.hasPlastic)
                      ? const SizedBox.shrink()
                      : buy(
                          'buy-plastic',
                          Balance.plasticPrice,
                          () => _buyPlastic(context),
                        ),
                ),
              ItemRow(
                sprite: Sprites.soilWet,
                title: l10n.newPlot,
                details: [
                  l10n.newPlotInfo(state.plots.length, Balance.maxPlots),
                ],
                button: plotPrice == null
                    ? Text(l10n.maxReached)
                    : buy('buy-plot', plotPrice, controller.buyPlot),
              ),
              ItemRow(
                sprite: Sprites.greenhouse,
                title: l10n.greenhouse,
                details: [l10n.greenhouseInfo],
                button: state.hasGreenhouse
                    ? Text(l10n.owned)
                    : buy(
                        'buy-greenhouse',
                        Balance.greenhousePrice,
                        controller.buyGreenhouse,
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _BasketRow extends StatelessWidget {
  const _BasketRow({
    required this.controller,
    required this.crop,
    required this.count,
  });

  final GardenController controller;
  final Crop crop;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ItemRow(
          sprite: Sprites.crop(crop, GrowthStage.mature),
          spriteHeight: crop == Crop.tomato ? 24 : 16,
          title: l10n.quantity(l10n.cropName(crop), count),
          details: [l10n.cropSale(crop.spec.salePrice)],
          button: const SizedBox.shrink(),
        ),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          children: [
            OutlinedButton(
              key: ValueKey('sell-one-${crop.name}'),
              onPressed: () => controller.sell(crop),
              child: Text(l10n.sellOne),
            ),
            if (count > 1)
              FilledButton(
                key: ValueKey('sell-all-${crop.name}'),
                onPressed: () => controller.sell(crop, quantity: count),
                child: Text(l10n.sellAll),
              ),
          ],
        ),
      ],
    );
  }
}

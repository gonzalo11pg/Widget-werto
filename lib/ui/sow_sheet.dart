import 'package:material_ui/material_ui.dart';

import '../game/models.dart';
import '../l10n/app_localizations.dart';
import 'garden_controller.dart';
import 'sprite.dart';
import 'texts.dart';

/// Asks what to plant in a plot. Buys the seed too if it is needed.
Future<void> showSowSheet(
  BuildContext context,
  GardenController controller,
  int plotIndex,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _SowSheet(controller: controller, plotIndex: plotIndex),
);

class _SowSheet extends StatelessWidget {
  const _SowSheet({required this.controller, required this.plotIndex});

  final GardenController controller;
  final int plotIndex;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = controller.state;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.sowTitle, style: Theme.of(context).textTheme.titleLarge),
            for (final crop in Crop.values)
              CropRow(
                crop: crop,
                note: state.seedsOf(crop) > 0
                    ? l10n.seedsOwned(state.seedsOf(crop))
                    : l10n.cropSale(crop.spec.salePrice),
                button: FilledButton(
                  key: ValueKey('sow-${crop.name}'),
                  onPressed:
                      state.seedsOf(crop) > 0 ||
                          state.coins >= crop.spec.seedPrice
                      ? () {
                          controller.plant(plotIndex, crop);
                          Navigator.of(context).pop();
                        }
                      : null,
                  child: state.seedsOf(crop) > 0
                      ? Text(l10n.plantOwned)
                      : PriceLabel(crop.spec.seedPrice),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A crop with what the player needs to know to choose it.
class CropRow extends StatelessWidget {
  const CropRow({
    super.key,
    required this.crop,
    required this.note,
    required this.button,
  });

  final Crop crop;
  final String note;
  final Widget button;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final spec = crop.spec;
    return ItemRow(
      sprite: Sprites.crop(crop, GrowthStage.mature),
      spriteHeight: crop == Crop.tomato ? 24 : 16,
      title: l10n.cropName(crop),
      details: [
        l10n.cropFacts(
          spec.hoursToMature.round(),
          spec.idealMin.round(),
          spec.idealMax.round(),
        ),
        note,
      ],
      button: button,
    );
  }
}

class ItemRow extends StatelessWidget {
  const ItemRow({
    super.key,
    required this.sprite,
    required this.title,
    required this.button,
    this.details = const [],
    this.spriteHeight = 16,
    this.spriteBelow,
  });

  final String sprite;

  /// Drawn under [sprite], for those that are hard to see on their own.
  final String? spriteBelow;
  final int spriteHeight;
  final String title;
  final List<String> details;
  final Widget button;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 10),
    child: Row(
      children: [
        Stack(
          children: [
            if (spriteBelow case final name?)
              Sprite(name, pixel: pixelSize(context, 48, 16)),
            Sprite(
              sprite,
              pixel: pixelSize(context, 48, 16),
              height: spriteHeight,
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleMedium),
              for (final line in details) Text(line),
            ],
          ),
        ),
        const SizedBox(width: 12),
        button,
      ],
    ),
  );
}

/// The label of a button that spends [price] coins.
class PriceLabel extends StatelessWidget {
  const PriceLabel(this.price, {super.key});

  final int price;

  @override
  Widget build(BuildContext context) => Semantics(
    label: AppLocalizations.of(context).buyFor(price),
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SpriteIcon(Sprites.coin, size: 20),
        const SizedBox(width: 6),
        Text('$price'),
      ],
    ),
  );
}

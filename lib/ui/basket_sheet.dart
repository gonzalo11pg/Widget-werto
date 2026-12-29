import 'package:material_ui/material_ui.dart';

import '../game/models.dart';
import '../game/shop.dart' show basketValue;
import '../l10n/app_localizations.dart';
import 'garden_controller.dart';
import 'sow_sheet.dart' show ItemRow;
import 'sprite.dart';
import 'texts.dart';

/// Sells the harvest without leaving the garden. Closes when nothing is left.
Future<void> showBasketSheet(
  BuildContext context,
  GardenController controller,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (_) => _BasketSheet(controller: controller),
);

class _BasketSheet extends StatelessWidget {
  const _BasketSheet({required this.controller});

  final GardenController controller;

  void _closeIfEmpty(BuildContext context) {
    // A second quick tap must not close the garden too.
    final isOpen = ModalRoute.of(context)?.isCurrent ?? false;
    if (controller.state.harvest.isEmpty && isOpen) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final state = controller.state;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.shopSell,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              for (final crop in Crop.values)
                if (state.harvestOf(crop) case final count when count > 0)
                  ItemRow(
                    sprite: Sprites.crop(crop, GrowthStage.mature),
                    spriteHeight: Sprites.cropHeight(crop, GrowthStage.mature),
                    title: l10n.quantity(l10n.cropName(crop), count),
                    details: [l10n.cropSale(crop.spec.salePrice)],
                    button: OutlinedButton(
                      key: ValueKey('basket-sell-${crop.name}'),
                      onPressed: () {
                        controller.sell(crop);
                        _closeIfEmpty(context);
                      },
                      child: Text(l10n.sellOne),
                    ),
                  ),
              const SizedBox(height: 8),
              FilledButton(
                key: const ValueKey('basket-sell-all'),
                onPressed: () {
                  controller.sellAll();
                  _closeIfEmpty(context);
                },
                child: Text(l10n.sellAllFor(basketValue(state))),
              ),
            ],
          ),
        ),
      );
    },
  );
}

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'city_screen.dart';
import 'garden_controller.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final GardenController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: controller,
    builder: (context, _) {
      final l10n = AppLocalizations.of(context);
      final texts = Theme.of(context).textTheme;
      final city = controller.city;
      return Scaffold(
        appBar: AppBar(title: Text(l10n.settings)),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(l10n.settingsCity, style: texts.titleMedium),
              Text(city.name, style: texts.bodyLarge),
              if (city.details.isNotEmpty) Text(city.details),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => CityScreen(controller: controller),
                  ),
                ),
                child: Text(l10n.cityChange),
              ),
              const SizedBox(height: 32),
              Text(l10n.weatherCredit, style: texts.bodySmall),
            ],
          ),
        ),
      );
    },
  );
}

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'city_screen.dart';
import 'garden_controller.dart';
import 'garden_screen.dart' show showMessage;

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final GardenController controller;

  Future<void> _setFrostNotice(BuildContext context, bool isOn) async {
    final isDone = await controller.setFrostNotice(isOn: isOn);
    if (isDone || !context.mounted) return;
    showMessage(context, AppLocalizations.of(context).settingsFrostDenied);
  }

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
              const SizedBox(height: 24),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.settingsSound, style: texts.titleMedium),
                value: controller.settings.hasSound,
                onChanged: (isOn) => controller.setSound(isOn: isOn),
              ),
              if (controller.canWarnOfFrost)
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.settingsFrost, style: texts.titleMedium),
                  subtitle: Text(l10n.settingsFrostInfo),
                  value: controller.settings.warnsOfFrost,
                  onChanged: (isOn) => _setFrostNotice(context, isOn),
                ),
              const SizedBox(height: 24),
              Text(l10n.privacy, style: texts.titleMedium),
              Text(l10n.privacyInfo),
              const SizedBox(height: 24),
              Text(l10n.weatherCredit, style: texts.bodySmall),
            ],
          ),
        ),
      );
    },
  );
}

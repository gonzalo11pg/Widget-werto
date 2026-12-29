import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'notice/frost_notice.dart';
import 'sound/sounds.dart';
import 'storage/save_store.dart';
import 'storage/settings.dart';
import 'ui/app.dart';
import 'ui/garden_controller.dart';
import 'weather/open_meteo.dart';
import 'widget/background.dart';
import 'widget/widget_publisher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Jersey 15',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final directory = await getApplicationSupportDirectory();
  runApp(
    HuertoApp(
      controller: GardenController(
        weather: OpenMeteo(http.Client()),
        store: FileSaveStore(directory),
        settingsStore: FileSettingsStore(directory),
        sounds: AssetSoundPlayer(),
        notifier: Platform.isAndroid ? LocalFrostNotifier() : null,
      ),
      widgetPublisher: Platform.isAndroid
          ? HomeWidgetPublisher(directory)
          : null,
    ),
  );
  await scheduleWidgetRefresh();
}

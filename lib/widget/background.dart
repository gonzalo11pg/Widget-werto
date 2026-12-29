import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:workmanager/workmanager.dart';

import '../notice/frost_notice.dart';
import '../storage/save_store.dart';
import '../storage/settings.dart';
import '../weather/open_meteo.dart';
import '../weather/weather_source.dart';
import 'widget_publisher.dart';

const _taskName = 'refresh-widget';

/// Asks Android to run the background task about once per hour, even if the app
/// is closed. The system may delay it to save battery.
Future<void> scheduleWidgetRefresh() async {
  if (!Platform.isAndroid) return;
  await Workmanager().initialize(widgetTaskDispatcher);
  await Workmanager().registerPeriodicTask(
    _taskName,
    _taskName,
    frequency: const Duration(hours: 1),
    constraints: Constraints(networkType: NetworkType.connected),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
  );
}

/// Where Android enters when the app is closed.
@pragma('vm:entry-point')
void widgetTaskDispatcher() {
  Workmanager().executeTask((_, _) async {
    final client = http.Client();
    try {
      final directory = await getApplicationSupportDirectory();
      return await refreshInBackground(
        store: FileSaveStore(directory),
        settingsStore: FileSettingsStore(directory),
        weather: OpenMeteo(client),
        publisher: HomeWidgetPublisher(directory),
        notifier: LocalFrostNotifier(),
        noticeLog: FrostNoticeLog(directory),
        now: DateTime.now(),
      );
    } on Exception catch (error) {
      debugPrint('Background task failed: $error');
      return false;
    } finally {
      client.close();
    }
  });
}

/// Shows in the widget how the garden is at [now], and sends the notice of
/// frost if the player wants it. Returns false if it should be tried again.
///
/// It never saves the game: the app may be open and would lose changes. The
/// app will simulate the same hours, with the same result, when it opens.
Future<bool> refreshInBackground({
  required SaveStore store,
  required SettingsStore settingsStore,
  required WeatherSource weather,
  required WidgetPublisher publisher,
  required FrostNotifier notifier,
  required FrostNoticeLog noticeLog,
  required DateTime now,
}) async {
  final hasWidget = await publisher.isInUse;
  final warnsOfFrost = (await settingsStore.load()).warnsOfFrost;
  if (!hasWidget && !warnsOfFrost) return true;
  var game = await store.peek();
  if (game == null) return true;
  if (!(game.report?.isFresh(now) ?? false)) {
    try {
      final report = await weather.fetch(
        game.city,
        since: game.nextHour,
        now: now,
      );
      game = game.caughtUp(report);
    } on WeatherException {
      // What the widget already shows, with its time, is still the best.
      return false;
    }
  }
  if (hasWidget) await publisher.publish(game, now: now);
  if (warnsOfFrost) {
    await sendFrostNotice(game, notifier: notifier, log: noticeLog, now: now);
  }
  return true;
}

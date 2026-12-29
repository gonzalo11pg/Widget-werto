import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:workmanager/workmanager.dart';

import '../storage/save_store.dart';
import '../weather/open_meteo.dart';
import '../weather/weather_source.dart';
import 'widget_publisher.dart';

const _taskName = 'refresh-widget';

/// Asks Android to refresh the widget about once per hour, even if the app is
/// closed. The system may delay it to save battery.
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
      return await refreshWidget(
        store: FileSaveStore(directory),
        weather: OpenMeteo(client),
        publisher: HomeWidgetPublisher(directory),
        now: DateTime.now(),
      );
    } on Exception catch (error) {
      debugPrint('Widget not refreshed: $error');
      return false;
    } finally {
      client.close();
    }
  });
}

/// Shows in the widget how the garden is at [now]. Returns false if it should
/// be tried again.
///
/// It never saves the game: the app may be open and would lose changes. The
/// app will simulate the same hours, with the same result, when it opens.
Future<bool> refreshWidget({
  required SaveStore store,
  required WeatherSource weather,
  required WidgetPublisher publisher,
  required DateTime now,
}) async {
  if (!await publisher.isInUse) return true;
  final game = await store.peek();
  if (game == null) return true;
  if (game.report?.isFresh(now) ?? false) {
    await publisher.publish(game, now: now);
    return true;
  }
  try {
    final report = await weather.fetch(
      game.city,
      since: game.nextHour,
      now: now,
    );
    await publisher.publish(game.caughtUp(report), now: now);
    return true;
  } on WeatherException {
    // What the widget already shows, with its time, is still the best.
    return false;
  }
}

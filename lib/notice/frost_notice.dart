import 'dart:io';
import 'dart:ui';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../game/models.dart';
import '../game/simulation.dart';
import '../l10n/app_localizations.dart';
import '../storage/saved_game.dart';

abstract interface class FrostNotifier {
  /// Asks the phone for permission, if it is needed. Returns whether notices
  /// can be sent.
  Future<bool> requestPermission();

  /// Tells that the plants of [crop] would be glad of a cover tonight.
  Future<void> show(Crop crop);
}

class LocalFrostNotifier implements FrostNotifier {
  final _plugin = FlutterLocalNotificationsPlugin();

  @override
  Future<bool> requestPermission() async =>
      await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission() ??
      false;

  @override
  Future<void> show(Crop crop) async {
    // There is no screen in the background, so no context to get texts from.
    const spanish = Locale('es');
    final phone = PlatformDispatcher.instance.locale;
    final l10n = lookupAppLocalizations(
      AppLocalizations.delegate.isSupported(phone) ? phone : spanish,
    );
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notice'),
      ),
    );
    await _plugin.show(
      id: 1,
      title: l10n.frostNoticeTitle,
      body: l10n.frostNoticeBody(crop.name),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'frost',
          l10n.frostNoticeChannel,
          color: const Color(0xFF4F7F3F),
        ),
      ),
    );
  }
}

/// Remembers when the last notice was sent, to send only one per evening.
class FrostNoticeLog {
  FrostNoticeLog(Directory directory)
    : _file = File('${directory.path}/frost_notice.txt');

  final File _file;

  Future<DateTime?> read() async {
    try {
      return DateTime.tryParse(await _file.readAsString());
    } on FileSystemException {
      return null;
    }
  }

  Future<void> write(DateTime time) =>
      _file.writeAsString(time.toIso8601String(), flush: true);
}

/// Sends the notice of [game] if it is the moment and it has not been sent.
Future<void> sendFrostNotice(
  SavedGame game, {
  required FrostNotifier notifier,
  required FrostNoticeLog log,
  required DateTime now,
}) async {
  final report = game.report;
  if (report == null) return;
  final crop = cropToCoverTonight(
    game.state,
    report.hours,
    now: now,
    localHour: now.toLocal().hour,
  );
  if (crop == null) return;
  final last = await log.read();
  if (last != null && now.difference(last) < const Duration(hours: 12)) return;
  await notifier.show(crop);
  await log.write(now);
}

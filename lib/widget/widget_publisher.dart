import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import '../storage/saved_game.dart';
import 'garden_image.dart';
import 'widget_summary.dart';

abstract interface class WidgetPublisher {
  /// Whether the player has put the widget on the home screen.
  Future<bool> get isInUse;

  /// Makes the widget show [game] as it is at [now].
  Future<void> publish(SavedGame game, {required DateTime now});
}

/// Leaves a summary and a picture where the native widget can read them.
class HomeWidgetPublisher implements WidgetPublisher {
  HomeWidgetPublisher(this.directory);

  /// Name of the Android class, in GardenWidget.kt.
  static const _androidName = 'GardenWidget';

  final Directory directory;

  @override
  Future<bool> get isInUse async =>
      (await HomeWidget.getInstalledWidgets()).isNotEmpty;

  @override
  Future<void> publish(SavedGame game, {required DateTime now}) async {
    final summary = WidgetSummary.of(game, now: now);
    final png = await drawGardenImage(
      plots: game.state.plots,
      scene: summary.scene,
      isDay: summary.isDay,
      hasGreenhouse: game.state.hasGreenhouse,
      loadSprite: (name) async => Uint8List.sublistView(
        await rootBundle.load('assets/sprites/$name.png'),
      ),
    );
    final file = File('${directory.path}/widget.png');
    // Replaced in one step, as the widget may be reading it. The app and the
    // background task may draw at once, so each one uses its own temporary.
    final temporary = File('${file.path}.${now.microsecondsSinceEpoch}.tmp');
    await temporary.writeAsBytes(png, flush: true);
    await temporary.rename(file.path);
    await HomeWidget.saveWidgetData<String>(
      'summary',
      jsonEncode({...summary.toJson(), 'image': file.path}),
    );
    await HomeWidget.updateWidget(androidName: _androidName);
  }
}

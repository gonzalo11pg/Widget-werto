import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import '../storage/saved_game.dart';
import 'widget_images.dart';
import 'widget_summary.dart';

abstract interface class WidgetPublisher {
  /// Whether the player has put the widget on the home screen.
  Future<bool> get isInUse;

  /// Makes the widget show [game] as it is at [now].
  Future<void> publish(SavedGame game, {required DateTime now});
}

/// Leaves a summary and the pictures where the native widget can read them.
class HomeWidgetPublisher implements WidgetPublisher {
  HomeWidgetPublisher(this.directory);

  /// Name of the Android class, in GardenWidget.kt.
  static const _androidName = 'GardenWidget';

  /// Changes with the shape of the data, so that a new widget never reads the
  /// data of an old version.
  static const _dataKey = 'summary_v2';

  final Directory directory;

  @override
  Future<bool> get isInUse async =>
      (await HomeWidget.getInstalledWidgets()).isNotEmpty;

  @override
  Future<void> publish(SavedGame game, {required DateTime now}) async {
    final summary = WidgetSummary.of(game, now: now);
    Future<Uint8List> loadSprite(String name) async => Uint8List.sublistView(
      await rootBundle.load('assets/sprites/$name.png'),
    );
    final scene = await drawWidgetScene(
      summary.condition.scene,
      isDay: summary.isDay,
      loadSprite: loadSprite,
    );
    final garden = await drawWidgetGarden(
      game.state.plots,
      isDay: summary.isDay,
      loadSprite: loadSprite,
    );
    await HomeWidget.saveWidgetData<String>(
      _dataKey,
      jsonEncode({
        ...summary.toJson(),
        'has_greenhouse': game.state.hasGreenhouse,
        'scene_image': await _replace('widget_scene.png', scene, now),
        'garden_image': await _replace('widget_garden.png', garden, now),
      }),
    );
    await HomeWidget.updateWidget(androidName: _androidName);
  }

  /// Writes a picture and returns its path. It is replaced in one step, as the
  /// widget may be reading it. The app and the background task may draw at
  /// once, so each one uses its own temporary.
  Future<String> _replace(String name, Uint8List png, DateTime now) async {
    final file = File('${directory.path}/$name');
    final temporary = File('${file.path}.${now.microsecondsSinceEpoch}.tmp');
    await temporary.writeAsBytes(png, flush: true);
    await temporary.rename(file.path);
    return file.path;
  }
}

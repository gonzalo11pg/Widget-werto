import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/storage/saved_game.dart';
import 'package:huerto/widget/widget_publisher.dart';
import 'package:image/image.dart' show decodePng;

import '../fakes.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'leaves the summary and the picture, and refreshes the widget',
    () async {
      final calls = <MethodCall>[];
      const channel = MethodChannel('home_widget');
      binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        return true;
      });
      addTearDown(
        () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          null,
        ),
      );
      final directory = Directory.systemTemp.createTempSync('huerto');
      addTearDown(() => directory.deleteSync(recursive: true));

      final now = DateTime.utc(2026, 3, 10, 18, 20);
      await HomeWidgetPublisher(directory).publish(
        SavedGame(
          city: madrid,
          state: GameState.newGame(now: now),
        ),
        now: now,
      );

      expect(
        [for (final call in calls) call.method],
        ['saveWidgetData', 'updateWidget'],
      );
      final saved = calls.first.arguments as Map;
      expect(saved['id'], 'summary');
      final summary = jsonDecode(saved['data'] as String) as Map;
      expect(summary['city'], 'Madrid');
      expect(
        decodePng(File(summary['image'] as String).readAsBytesSync()),
        isNotNull,
      );
      expect(directory.listSync(), hasLength(1), reason: 'no temporary files');
      expect((calls.last.arguments as Map)['android'], 'GardenWidget');
    },
  );
}

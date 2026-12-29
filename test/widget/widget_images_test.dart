import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/weather/scene.dart';
import 'package:huerto/widget/widget_images.dart';
import 'package:image/image.dart';

void main() {
  Future<Uint8List> load(String name) =>
      File('assets/sprites/$name.png').readAsBytes();

  Future<Image> drawScene(Scene scene, bool isDay) async =>
      decodePng(await drawWidgetScene(scene, isDay: isDay, loadSprite: load))!;

  Future<Image> drawGarden(List<Plot> plots, {bool isDay = true}) async =>
      decodePng(await drawWidgetGarden(plots, isDay: isDay, loadSprite: load))!;

  bool isEqual(Image a, Image b) {
    for (final pixel in a) {
      if (pixel != b.getPixel(pixel.x, pixel.y)) return false;
    }
    return true;
  }

  void expectAllDifferent(List<Image> images) {
    for (var i = 0; i < images.length; i++) {
      for (var j = 0; j < i; j++) {
        expect(isEqual(images[i], images[j]), isFalse, reason: '$i and $j');
      }
    }
  }

  test('every scene, day and night, looks different', () async {
    expectAllDifferent([
      for (final scene in Scene.values)
        for (final isDay in [true, false]) await drawScene(scene, isDay),
    ]);
  });

  test('the garden has one cell per plot and see-through corners', () async {
    for (var count = 4; count <= 9; count++) {
      final image = await drawGarden(List.filled(count, const Plot()));
      expect(image.width, count * widgetPlotWidth);
      expect(image.height, widgetPlotHeight);
      expect(image.getPixel(0, 0).a, 0);
    }
  });

  test('shows every change of a plot, and the night', () async {
    expectAllDifferent([
      await drawGarden(const [Plot()]),
      await drawGarden(const [Plot()], isDay: false),
      await drawGarden(const [Plot(moisture: 0)]),
      await drawGarden(const [Plot(hasPlastic: true)]),
      for (final crop in Crop.values)
        for (final part in [0.0, 0.4, 0.7, 1.0])
          await drawGarden([
            Plot(crop: crop, growth: crop.spec.hoursToMature * part),
          ]),
    ]);
  });
}

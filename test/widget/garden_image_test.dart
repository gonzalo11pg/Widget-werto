import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/weather/scene.dart';
import 'package:huerto/widget/garden_image.dart';
import 'package:image/image.dart';

void main() {
  Future<Uint8List> load(String name) =>
      File('assets/sprites/$name.png').readAsBytes();

  Future<Image> draw({
    List<Plot> plots = const [Plot(), Plot(), Plot(), Plot()],
    Scene scene = Scene.sunny,
    bool isDay = true,
    bool hasGreenhouse = false,
  }) async => decodePng(
    await drawGardenImage(
      plots: plots,
      scene: scene,
      isDay: isDay,
      hasGreenhouse: hasGreenhouse,
      loadSprite: load,
    ),
  )!;

  bool isEqual(Image a, Image b) {
    for (final pixel in a) {
      if (pixel != b.getPixel(pixel.x, pixel.y)) return false;
    }
    return true;
  }

  test('always has the same size, with 4 to 9 plots', () async {
    for (var count = 4; count <= 9; count++) {
      final image = await draw(plots: List.filled(count, const Plot()));
      expect((image.width, image.height), (960, 480));
    }
  });

  test('every scene, day and night, looks different', () async {
    final images = [
      for (final scene in Scene.values)
        for (final isDay in [true, false])
          await draw(scene: scene, isDay: isDay),
    ];
    for (var i = 0; i < images.length; i++) {
      for (var j = 0; j < i; j++) {
        expect(isEqual(images[i], images[j]), isFalse, reason: '$i and $j');
      }
    }
  });

  test('shows every change of a plot', () async {
    Future<Image> withPlot(Plot plot) =>
        draw(plots: [plot, const Plot(), const Plot(), const Plot()]);
    final images = [
      await withPlot(const Plot()),
      await withPlot(const Plot(moisture: 0)),
      await withPlot(const Plot(hasPlastic: true)),
      for (final crop in Crop.values)
        for (final part in [0.0, 0.4, 0.7, 1.0])
          await withPlot(
            Plot(crop: crop, growth: crop.spec.hoursToMature * part),
          ),
      await draw(hasGreenhouse: true),
    ];
    for (var i = 0; i < images.length; i++) {
      for (var j = 0; j < i; j++) {
        expect(isEqual(images[i], images[j]), isFalse, reason: '$i and $j');
      }
    }
  });
}

import 'dart:math';
import 'dart:typed_data';

import 'package:image/image.dart';

import '../game/models.dart';
import '../sprites.dart';
import '../weather/scene.dart';

/// Returns the PNG of a sprite, given its name.
typedef SpriteLoader = Future<Uint8List> Function(String name);

/// Size of the picture, in screen pixels.
const gardenImageWidth = 960;
const gardenImageHeight = 480;

/// Draws the garden for the widget, as a PNG.
///
/// It is plain Dart, with no Flutter: in the background there is no screen to
/// draw with. The launcher crops the picture to the shape of the widget, so
/// the plots stay near the centre.
Future<Uint8List> drawGardenImage({
  required List<Plot> plots,
  required Scene scene,
  required bool isDay,
  required bool hasGreenhouse,
  required SpriteLoader loadSprite,
}) async {
  final cache = <String, Image>{};
  Future<Image> sprite(String name) async =>
      cache[name] ??= decodePng(await loadSprite(name))!;

  // A small garden is seen closer.
  final isSmall = plots.length <= 4;
  final scale = isSmall ? 8 : 6;
  final width = gardenImageWidth ~/ scale;
  final height = gardenImageHeight ~/ scale;
  final canvas = Image(width: width, height: height, numChannels: 4);

  _drawLand(canvas, await sprite(Sprites.background(scene)));
  if (scene == Scene.rain || scene == Scene.snow) {
    final particle = await sprite(
      scene == Scene.rain ? Sprites.drop : Sprites.flake,
    );
    const count = 36;
    for (var i = 0; i < count; i++) {
      compositeImage(
        canvas,
        particle,
        dstX: (i * 0.618034 % 1 * width).floor(),
        dstY: i * height ~/ count,
      );
    }
  }

  final columns = isSmall ? 4 : 5;
  final spacing = isSmall ? 18 : 19;
  final firstSoil = isSmall ? 36 : 30;
  const rowHeight = 24;
  final rows = (plots.length / columns).ceil();
  int left(int count) => (width - (count * spacing - (spacing - 16))) ~/ 2;

  if (hasGreenhouse) {
    final x1 = left(min(columns, plots.length)) - 4;
    final y1 = firstSoil - 11;
    final x2 = width - x1 - 1;
    final y2 = firstSoil + (rows - 1) * rowHeight + 18;
    fillRect(
      canvas,
      x1: x1,
      y1: y1,
      x2: x2,
      y2: y2,
      color: ColorRgba8(0xE8, 0xF6, 0xFA, 0x66),
    );
    drawRect(
      canvas,
      x1: x1,
      y1: y1,
      x2: x2,
      y2: y2,
      color: ColorRgba8(0xFF, 0xFF, 0xFF, 0xFF),
    );
  }

  for (final (i, plot) in plots.indexed) {
    final row = i ~/ columns;
    final x =
        left(min(columns, plots.length - row * columns)) +
        i % columns * spacing;
    final y = firstSoil + row * rowHeight;
    compositeImage(canvas, await sprite(Sprites.soil(plot)), dstX: x, dstY: y);
    if (plot.crop case final crop?) {
      final stage = plot.stage!;
      compositeImage(
        canvas,
        await sprite(Sprites.crop(crop, stage)),
        dstX: x,
        dstY: y + 14 - Sprites.cropHeight(crop, stage),
      );
    }
    if (plot.hasPlastic) {
      compositeImage(
        canvas,
        await sprite(Sprites.plastic),
        dstX: x,
        dstY: y - 1,
      );
    }
  }

  if (!isDay) {
    fillRect(
      canvas,
      x1: 0,
      y1: 0,
      x2: width - 1,
      y2: height - 1,
      color: ColorRgba8(0x20, 0x2C, 0x5E, 0x80),
    );
  }
  return encodePng(
    copyResize(
      canvas,
      width: gardenImageWidth,
      height: gardenImageHeight,
      interpolation: Interpolation.nearest,
    ),
  );
}

/// The background is much taller than the widget, so it takes the part of the
/// sky with the sun, then the hills, and goes on with the colour of the field.
void _drawLand(Image canvas, Image background) {
  const sunX = 150, sunTop = 14, hillsTop = 84;
  final left = min(sunX - canvas.width ~/ 2, background.width - canvas.width);
  final skyRows = canvas.height * 2 ~/ 5;
  for (var y = 0; y < canvas.height; y++) {
    final from = y < skyRows ? sunTop + y : hillsTop + y - skyRows;
    for (var x = 0; x < canvas.width; x++) {
      canvas.setPixel(
        x,
        y,
        background.getPixel(left + x, min(from, background.height - 1)),
      );
    }
  }
}

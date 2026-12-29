import 'dart:typed_data';

import 'package:image/image.dart';

import '../game/models.dart';
import '../sprites.dart';
import '../weather/scene.dart';

/// Returns the PNG of a sprite, given its name.
typedef SpriteLoader = Future<Uint8List> Function(String name);

/// Space of each plot in the picture of the garden.
const widgetPlotWidth = 18;
const widgetPlotHeight = 26;

// Both pictures are plain Dart, with no Flutter: in the background there is no
// screen to draw with. They have the size of the art; the native widget
// enlarges them and puts them together to fit any size.

/// The landscape behind the weather, as a PNG.
Future<Uint8List> drawWidgetScene(
  Scene scene, {
  required bool isDay,
  required SpriteLoader loadSprite,
}) async {
  final canvas = decodePng(
    await loadSprite(Sprites.background(scene, isDay: isDay)),
  )!.convert(numChannels: 4);
  for (final (shape, x, y) in Sprites.clouds(scene)) {
    compositeImage(
      canvas,
      decodePng(await loadSprite(Sprites.cloud(shape, scene, isDay: isDay)))!,
      dstX: x,
      dstY: y,
    );
  }
  if (scene == Scene.rain || scene == Scene.snow) {
    final particle = decodePng(
      await loadSprite(scene == Scene.rain ? Sprites.drop : Sprites.flake),
    )!;
    const count = 60;
    for (var i = 0; i < count; i++) {
      compositeImage(
        canvas,
        particle,
        dstX: (i * 0.618034 % 1 * canvas.width).floor(),
        dstY: i * canvas.height ~/ count,
      );
    }
  }
  return encodePng(canvas);
}

/// All the plots in a row, on a transparent PNG. The native widget may cut it
/// between plots to make several rows.
Future<Uint8List> drawWidgetGarden(
  List<Plot> plots, {
  required bool isDay,
  required SpriteLoader loadSprite,
}) async {
  final canvas = Image(
    width: plots.length * widgetPlotWidth,
    height: widgetPlotHeight,
    numChannels: 4,
  );
  const soilTop = 10, plantBottom = 24;
  for (final (i, plot) in plots.indexed) {
    Future<void> draw(String name, int y) async => compositeImage(
      canvas,
      decodePng(await loadSprite(name))!,
      dstX: i * widgetPlotWidth + 1,
      dstY: y,
    );
    await draw(Sprites.soil(plot), soilTop);
    if (plot.crop case final crop?) {
      final stage = plot.stage!;
      await draw(
        Sprites.crop(crop, stage),
        plantBottom - Sprites.cropHeight(crop, stage),
      );
    }
    if (plot.hasPlastic) await draw(Sprites.plastic, soilTop - 1);
  }
  if (!isDay) {
    for (final pixel in canvas) {
      pixel
        ..r = pixel.r * .62 + 0x20 * .38
        ..g = pixel.g * .62 + 0x2C * .38
        ..b = pixel.b * .62 + 0x5E * .38;
    }
  }
  return encodePng(canvas);
}

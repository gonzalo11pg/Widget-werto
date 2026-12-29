import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../weather/scene.dart';
import 'sprite.dart';
import 'theme.dart';

/// The sky and the field behind the garden.
class Scenery extends StatelessWidget {
  const Scenery({super.key, required this.scene, required this.isDay});

  final Scene scene;
  final bool isDay;

  static const _artWidth = 216;
  static const _artHeight = 120;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final ratio = MediaQuery.devicePixelRatioOf(context);
      final size = constraints.biggest;
      final pixel = (size.width * ratio / _artWidth).ceil() / ratio;
      final particle = switch (scene) {
        Scene.rain => (Sprites.drop, 4, 6),
        Scene.snow => (Sprites.flake, 3, 3),
        _ => null,
      };
      return ColoredBox(
        color: scene == Scene.snow ? GardenColors.snow : GardenColors.grass,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              left: (size.width - _artWidth * pixel) / 2,
              // On wide screens the sky is cropped, to keep the plots on land.
              top: min(0, size.height * 0.4 - _artHeight * pixel),
              child: Sprite(
                Sprites.background(scene, isDay: isDay),
                pixel: pixel,
                width: _artWidth,
                height: _artHeight,
              ),
            ),
            if (particle case (final name, final width, final height))
              // Scattered with no randomness, so that they stay still.
              for (var i = 0; i < 90; i++)
                Positioned(
                  left: (i * 0.618034 % 1) * size.width,
                  top: i / 90 * size.height,
                  child: Sprite(
                    name,
                    pixel: pixel,
                    width: width,
                    height: height,
                  ),
                ),
            if (!isDay) const ColoredBox(color: GardenColors.nightTint),
          ],
        ),
      );
    },
  );
}

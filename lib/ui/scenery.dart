import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../weather/scene.dart';
import 'ambience.dart';
import 'sprite.dart';

/// The sky and the field behind the garden. It must be inside an [Ambience].
class Scenery extends StatelessWidget {
  const Scenery({super.key, required this.scene, required this.isDay});

  final Scene scene;
  final bool isDay;

  static const _artWidth = Sprites.backgroundWidth;
  static const _artHeight = Sprites.backgroundHeight;

  /// Pixels of art per second. Snow also sways.
  static const _rainSpeed = 90.0;
  static const _snowSpeed = 12.0;
  static const _cloudSpeed = 1.2;

  /// The colour of the field, that goes on below the picture.
  static Color _field(Scene scene, bool isDay) => Color(switch (scene) {
    Scene.sunny || Scene.cloudy => isDay ? 0xFF8DB255 : 0xFF435857,
    Scene.rain => isDay ? 0xFF83A852 : 0xFF405556,
    Scene.snow => isDay ? 0xFFDFE9EE : 0xFF7E8AA3,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final time = Ambience.of(context);
      final ratio = MediaQuery.devicePixelRatioOf(context);
      final size = constraints.biggest;
      final pixel = (size.width * ratio / _artWidth).ceil() / ratio;
      final left = (size.width - _artWidth * pixel) / 2;
      // On wide screens the sky is cropped, to keep the plots on land.
      final top = min(0.0, size.height * 0.4 - _artHeight * pixel);

      Widget at(double x, double y, Widget child) => Positioned(
        left: left + x * pixel,
        top: top + y * pixel,
        child: child,
      );
      return ColoredBox(
        color: _field(scene, isDay),
        child: Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.hardEdge,
          children: [
            at(
              0,
              0,
              Sprite(
                Sprites.background(scene, isDay: isDay),
                pixel: pixel,
                width: _artWidth,
                height: _artHeight,
              ),
            ),
            if (scene == Scene.sunny)
              at(
                152,
                72,
                Sprite(
                  isDay ? Sprites.sun : Sprites.moon,
                  pixel: pixel,
                  width: 40,
                  height: 40,
                ),
              ),
            for (final (i, (shape, x, y)) in Sprites.clouds(scene).indexed)
              ValueListenableBuilder(
                valueListenable: time,
                builder: (context, seconds, child) {
                  // They go out at the right and come back at the left.
                  final width = Sprites.cloudSizes[shape].$1;
                  final speed = _cloudSpeed * (1 + i % 3 * 0.4);
                  final moved = (x + width + seconds * speed).floorToDouble();
                  return at(
                    moved % (_artWidth + width) - width,
                    y + .0,
                    child!,
                  );
                },
                child: Sprite(
                  Sprites.cloud(shape, scene, isDay: isDay),
                  pixel: pixel,
                  width: Sprites.cloudSizes[shape].$1,
                  height: Sprites.cloudSizes[shape].$2,
                ),
              ),
            if (scene == Scene.rain || scene == Scene.snow)
              RepaintBoundary(
                child: CustomPaint(
                  painter: _FallPainter(
                    time: time,
                    pixel: pixel,
                    isSnow: scene == Scene.snow,
                    isDay: isDay,
                  ),
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// Rain or snow. It starts scattered with no randomness.
class _FallPainter extends CustomPainter {
  _FallPainter({
    required this.time,
    required this.pixel,
    required this.isSnow,
    required this.isDay,
  }) : super(repaint: time);

  final ValueNotifier<double> time;
  final double pixel;
  final bool isSnow;
  final bool isDay;

  static const _count = 90;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = isSnow
          ? (isDay ? Colors.white : const Color(0xFFD5DEEE))
          : (isDay ? const Color(0xFF6FAFCE) : const Color(0xFF7FA6CC));
    final columns = size.width / pixel, rows = size.height / pixel;
    void dot(double x, double y, [double width = 1, double height = 1]) =>
        canvas.drawRect(
          Rect.fromLTWH(x * pixel, y * pixel, width * pixel, height * pixel),
          paint,
        );
    for (var i = 0; i < _count; i++) {
      // Some fall faster than others.
      final pace = 0.8 + i % 5 * 0.1;
      final speed = isSnow ? Scenery._snowSpeed : Scenery._rainSpeed;
      final fallen = i / _count * rows + time.value * speed * pace;
      final y = (fallen % (rows + 6)).floor() - 6.0;
      var x = i * 0.618034 % 1 * columns;
      if (isSnow) {
        x = (x + sin(time.value * 0.9 + i) * 3).floorToDouble();
        dot(x, y + 1, 3);
        dot(x + 1, y, 1, 3);
      } else {
        x = x.floorToDouble();
        dot(x + 1, y, 1, 3);
        dot(x, y + 3, 1, 3);
      }
    }
  }

  @override
  bool shouldRepaint(_FallPainter oldDelegate) =>
      time != oldDelegate.time ||
      pixel != oldDelegate.pixel ||
      isSnow != oldDelegate.isSnow ||
      isDay != oldDelegate.isDay;
}

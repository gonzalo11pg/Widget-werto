import 'package:material_ui/material_ui.dart';

export '../sprites.dart';

/// Size in logical pixels of one pixel of art, so that [artPixels] of them fit
/// in [available] and each one covers a whole number of screen pixels.
double pixelSize(BuildContext context, double available, double artPixels) {
  final ratio = MediaQuery.devicePixelRatioOf(context);
  final scale = (available * ratio / artPixels).floor();
  return (scale < 1 ? 1 : scale) / ratio;
}

/// A sprite with sharp pixels. It is decoration for screen readers: whoever
/// uses it must say in text what it means.
class Sprite extends StatelessWidget {
  const Sprite(
    this.name, {
    super.key,
    required this.pixel,
    this.width = 16,
    this.height = 16,
  });

  final String name;

  /// See [pixelSize].
  final double pixel;

  /// Size of the art, in its own pixels.
  final int width;
  final int height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/sprites/$name.png',
    width: width * pixel,
    height: height * pixel,
    fit: BoxFit.fill,
    filterQuality: FilterQuality.none,
    excludeFromSemantics: true,
    gaplessPlayback: true,
  );
}

/// A 16×16 sprite used next to text, about [size] wide.
class SpriteIcon extends StatelessWidget {
  const SpriteIcon(this.name, {super.key, this.size = 32});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) =>
      Sprite(name, pixel: pixelSize(context, size, 16));
}

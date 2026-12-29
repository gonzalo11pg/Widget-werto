// The sky and the hills, drawn with simple shapes.
import 'dart:math';

import 'package:huerto/sprites.dart';
import 'package:huerto/weather/scene.dart';
import 'package:image/image.dart';

const _sunLight = 0xFFE9A8, _sun = 0xFFD35C;
const _moon = 0xFFF3D9, _moonDark = 0xDCCFC0;

class _Look {
  const _Look({
    required this.sky,
    required this.farHill,
    required this.nearHill,
    required this.grass,
    required this.tree,
    required this.cloud,
    required this.cloudShade,
    this.flowers = const [],
  });

  /// From the top to the horizon.
  final List<int> sky;
  // The trees are pale because the widget writes over them.
  final int farHill, nearHill, grass, tree, cloud, cloudShade;
  final List<int> flowers;
}

const _looks = {
  Scene.sunny: _Look(
    sky: [0x9FD6E6, 0xB4E1EA, 0xD0EDEA, 0xEDF3DC],
    farHill: 0xB4D494,
    nearHill: 0x9DC46F,
    grass: 0x8DB255,
    tree: 0x97BF7B,
    cloud: 0xFFFFFF,
    cloudShade: 0xDDF0F2,
    flowers: [0xFFF3D9, 0xF2A7A0, 0xF7D06B],
  ),
  Scene.cloudy: _Look(
    sky: [0xB3C1C8, 0xBFCBCF, 0xCDD6D8, 0xDCE2DF],
    farHill: 0xA9C09A,
    nearHill: 0x97B57A,
    grass: 0x8DB255,
    tree: 0x90AC84,
    cloud: 0xF0F4F4,
    cloudShade: 0xD3DCDF,
    flowers: [0xFFF3D9, 0xF7D06B],
  ),
  Scene.rain: _Look(
    sky: [0x91A6B4, 0x9DB0BB, 0xACBCC3, 0xBECACB],
    farHill: 0x8FAA8C,
    nearHill: 0x84A56F,
    grass: 0x83A852,
    tree: 0x7C9979,
    cloud: 0xCBD6DB,
    cloudShade: 0xACBCC5,
    flowers: [0xFFF3D9],
  ),
  Scene.snow: _Look(
    sky: [0xB7CAD6, 0xC5D5DD, 0xD4E0E5, 0xE4EBEC],
    farHill: 0xDDE8ED,
    nearHill: 0xE9F1F4,
    grass: 0xDFE9EE,
    tree: 0xC5D5D6,
    cloud: 0xF6F9FA,
    cloudShade: 0xD9E3E8,
  ),
};

/// Backgrounds, clouds, sun and moon, by name.
Map<String, Image> landscapeSprites() => {
  for (final MapEntry(key: scene, value: look) in _looks.entries)
    for (final isDay in [true, false]) ...{
      Sprites.background(scene, isDay: isDay): _background(
        look,
        isDay: isDay,
        hasStars: scene == Scene.sunny,
      ),
      for (final shape in [0, 1])
        Sprites.cloud(shape, scene, isDay: isDay): _cloudSprite(
          shape,
          isDay ? look.cloud : _atNight(look.cloud),
          isDay ? look.cloudShade : _atNight(look.cloudShade),
        ),
    },
  Sprites.sun: _sunSprite(),
  Sprites.moon: _moonSprite(),
};

/// The colour with the blue tint of the night.
int _atNight(int color, [double strength = .66]) {
  const night = 0x1D2A58;
  int mix(int shift) =>
      ((color >> shift & 0xFF) * (1 - strength) +
              (night >> shift & 0xFF) * strength)
          .round();
  return mix(16) << 16 | mix(8) << 8 | mix(0);
}

Image _blank(int width, int height) =>
    Image(width: width, height: height, numChannels: 4);

void _dot(Image image, int x, int y, int rgb, [int alpha = 255]) {
  if (x < 0 || y < 0 || x >= image.width || y >= image.height) return;
  image.setPixelRgba(x, y, rgb >> 16, rgb >> 8 & 0xFF, rgb & 0xFF, alpha);
}

void _disc(Image image, double cx, double cy, double rx, double ry, int rgb) {
  for (var y = (cy - ry).floor(); y <= cy + ry; y++) {
    for (var x = (cx - rx).floor(); x <= cx + rx; x++) {
      final dx = (x - cx) / rx, dy = (y - cy) / ry;
      if (dx * dx + dy * dy <= 1) _dot(image, x, y, rgb);
    }
  }
}

Image _background(_Look look, {required bool isDay, required bool hasStars}) {
  final image = _blank(Sprites.backgroundWidth, Sprites.backgroundHeight);
  // Snow shines at night.
  int light(int color) => isDay
      ? color
      : _atNight(color, color == 0xDFE9EE || color == 0xE9F1F4 ? .5 : .66);
  final width = image.width, height = image.height;

  // Flat bands of sky, joined by dithered rows.
  const bandEnds = [58, 86, 108];
  for (var y = 0; y < height; y++) {
    for (var x = 0; x < width; x++) {
      var band = bandEnds.where((end) => y >= end).length;
      final toNext = band < 3 ? bandEnds[band] - y : 99;
      if (toNext <= 2 && (x + y).isEven) band++;
      if (toNext > 2 &&
          toNext <= 5 &&
          x.isEven &&
          y % 2 == 0 &&
          (x ~/ 2 + y ~/ 2).isEven) {
        band++;
      }
      _dot(image, x, y, light(look.sky[band]));
    }
  }
  if (!isDay && hasStars) {
    for (var i = 0; i < 46; i++) {
      final x = (i * 0.618034 % 1 * width).floor(), y = (i * 37 + 5) % 112;
      _dot(image, x, y, i % 3 == 0 ? 0xFFF3D9 : 0x9FB0D8);
      if (i % 9 == 0) {
        for (final (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
          _dot(image, x + dx, y + dy, 0x8A9CCB);
        }
      }
    }
  }

  int far(int x) => (118 + 6 * sin(x / 23) + 3 * sin(x / 9 + 1)).round();
  int near(int x) => (130 + 4 * sin(x / 31 + 2)).round();
  void tree(int x, int ground, int size) {
    _disc(
      image,
      x + .0,
      ground - size * .9,
      size * .62,
      size * .9,
      light(look.tree),
    );
  }

  void column(int x, int from, int color) {
    for (var y = from; y < height; y++) {
      _dot(image, x, y, light(color));
    }
  }

  for (var x = 0; x < width; x++) {
    column(x, far(x), look.farHill);
  }
  for (final (x, size) in [
    (18, 6),
    (26, 8),
    (35, 5),
    (92, 5),
    (99, 7),
    (172, 7),
    (181, 9),
    (191, 6),
  ]) {
    tree(x, far(x) + 3, size);
  }
  for (var x = 0; x < width; x++) {
    column(x, near(x), look.nearHill);
    column(x, 141 - (x % 7 < 2 ? 1 : 0) - (x % 11 == 3 ? 1 : 0), look.grass);
  }
  for (var i = 0; i < 26 && look.flowers.isNotEmpty; i++) {
    final x = (i * 0.618034 % 1 * width).floor(), y = 134 + i * 7 % 20;
    _dot(image, x, y, light(look.flowers[i % look.flowers.length]));
  }
  return image;
}

Image _cloudSprite(int shape, int color, int shade) {
  final (width, height) = Sprites.cloudSizes[shape];
  final image = _blank(width, height);
  final w = width / 56, h = height / 24;
  void puffs(int rgb, double down) {
    for (final (x, y, r) in [
      (10.0, 17.0, 7.0),
      (20.0, 12.0, 9.5),
      (33.0, 10.0, 9.8),
      (44.0, 15.0, 8.5),
    ]) {
      _disc(image, x * w, (y + down) * h, r * w, r * h * .95, rgb);
    }
  }

  puffs(shade, 0);
  puffs(color, -3);
  for (var y = (21 * h).round(); y < height; y++) {
    for (var x = 0; x < width; x++) {
      image.setPixelRgba(x, y, 0, 0, 0, 0);
    }
  }
  return image;
}

Image _sunSprite() {
  final image = _blank(40, 40);
  for (var i = 0; i < 8; i++) {
    final angle = i * pi / 4;
    for (var r = 15.0; r < (i.isEven ? 19 : 17.5); r += .5) {
      final x = 19.5 + cos(angle) * r, y = 19.5 + sin(angle) * r;
      for (final (dx, dy) in [(0, 0), (1, 0), (0, 1), (1, 1)]) {
        _dot(image, (x - .5).round() + dx, (y - .5).round() + dy, _sunLight);
      }
    }
  }
  _disc(image, 19.5, 19.5, 13, 13, _sunLight);
  _disc(image, 19.5, 19.5, 11, 11, _sun);
  _disc(image, 17.5, 17.5, 7.5, 7.5, 0xFFDD7C);
  return image;
}

Image _moonSprite() {
  final image = _blank(40, 40);
  _disc(image, 19.5, 19.5, 11, 11, _moon);
  for (final (x, y, r) in [
    (16.0, 16.0, 2.2),
    (23.0, 21.0, 2.8),
    (17.0, 25.0, 1.6),
  ]) {
    _disc(image, x, y, r, r, _moonDark);
  }
  return image;
}

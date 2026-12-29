// The icon of the app, and the picture that heads its page in Google Play.
//
//   dart run tool/app_icon.dart
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:huerto/game/models.dart';
import 'package:huerto/weather/scene.dart';
import 'package:huerto/widget/widget_images.dart';
import 'package:image/image.dart';

/// Pixels of art of the whole picture. Android may cut all but the
/// [_visible] in the middle.
const _size = 36, _visible = 24;

const _colors = {
  'O': 0x4A2F27,
  'l': 0xC3DB84,
  'g': 0x8DB255,
  'G': 0x4F7F3F,
  'm': 0x7A4E38,
  'M': 0x66402D,
  'n': 0x8C5D44,
};
const _sky = 0xA9DCE8, _glow = 0xD0E9D8, _sun = 0xFFD35C, _sunLight = 0xFFE9A8;

const _sprout = '''
..OOOO......OOOO..
.OllllO....OllllO.
OlllggGO..OGgglllO
OllggggGOOGggggglO
OggggggGOOGggggggO
OGgggGGGOOGGGggGGO
.OGGGGGgOOgGGGGGO.
..OOOGGggggGGOOO..
.....OOGggGOO.....
.......OggO.......
.......OggO.......
.......OggO.......
.......OggO.......
......OOggOO......''';
const _sproutLeft = 9, _sproutTop = 11;

void _paint(Image image, int x, int y, int rgb) => image.setPixelRgba(
  x,
  y,
  rgb >> 16 & 0xFF,
  rgb >> 8 & 0xFF,
  rgb & 0xFF,
  255,
);

Image _empty() => Image(width: _size, height: _size, numChannels: 4);

/// The sun and the soil.
Image _background() {
  final image = _empty();
  for (var y = 0; y < _size; y++) {
    for (var x = 0; x < _size; x++) {
      final fromSun = sqrt(pow(x - 17.5, 2) + pow(y - 14.5, 2));
      final soilTop = 24 + (pow((x - 17.5) / 9, 2) * .8).round();
      _paint(image, x, y, switch (y - soilTop) {
        0 => _colors['O']!,
        1 => _colors['n']!,
        > 1 => _colors[(x * 7 + y * 5) % 13 == 0 ? 'M' : 'm']!,
        _ when fromSun < 7.6 => _sunLight,
        _ when fromSun <= 9.3 => _sun,
        _ when fromSun <= 11.6 => _glow,
        _ => _sky,
      });
    }
  }
  return image;
}

/// The plant. With [isFlat], only the leaves, for the icons of one colour.
Image _plant({bool isFlat = false}) {
  final image = _empty();
  for (final (y, row) in _sprout.split('\n').indexed) {
    for (var x = 0; x < row.length; x++) {
      if (row[x] == '.' || isFlat && row[x] == 'O') continue;
      _paint(
        image,
        _sproutLeft + x,
        _sproutTop + y,
        isFlat ? 0xFFFFFF : _colors[row[x]]!,
      );
    }
  }
  return image;
}

Image _enlarge(Image image, int times) => copyResize(
  image,
  width: image.width * times,
  height: image.height * times,
  interpolation: Interpolation.nearest,
);

/// The part that is always seen, in a square of [side] pixels.
Image _square(Image art, int side) {
  const margin = (_size - _visible) ~/ 2;
  final seen = copyCrop(
    art,
    x: margin,
    y: margin,
    width: _visible,
    height: _visible,
  );
  final big = _enlarge(seen, (side / _visible).ceil());
  final extra = big.width - side;
  // Better to lose a bit of the edges than to have uneven pixels, unless they
  // are too few.
  return (side >= 192
          ? copyCrop(
              big,
              x: extra ~/ 2,
              y: extra ~/ 2,
              width: side,
              height: side,
            )
          : copyResize(
              big,
              width: side,
              height: side,
              interpolation: Interpolation.average,
            ))
      // The stores do not want transparency.
      .convert(numChannels: 3);
}

void _write(String path, Image image) => File(path)
  ..parent.createSync(recursive: true)
  ..writeAsBytesSync(encodePng(image));

Future<Image> _featureGraphic() async {
  Future<Uint8List> load(String name) =>
      File('assets/sprites/$name.png').readAsBytes();
  final scene = decodePng(
    await drawWidgetScene(Scene.sunny, isDay: true, loadSprite: load),
  )!;
  final garden = decodePng(
    await drawWidgetGarden(
      const [
        Plot(crop: Crop.lettuce, growth: 24),
        Plot(crop: Crop.tomato, growth: 72),
        Plot(crop: Crop.pumpkin, growth: 120),
        Plot(crop: Crop.tomato, growth: 50),
        Plot(crop: Crop.lettuce, growth: 9),
      ],
      isDay: true,
      loadSprite: load,
    ),
  )!;
  const width = 1024, height = 500;
  final land = _enlarge(scene, 5);
  final picture = copyCrop(
    land,
    x: (land.width - width) ~/ 2,
    y: land.height - height,
    width: width,
    height: height,
  );
  final plants = _enlarge(garden, 9);
  compositeImage(
    picture,
    plants,
    dstX: (width - plants.width) ~/ 2,
    dstY: height - plants.height - 10,
  );
  return picture.convert(numChannels: 3);
}

Future<void> main() async {
  final background = _background(), plant = _plant();
  final whole = compositeImage(background.clone(), plant);

  const res = 'android/app/src/main/res';
  _write(
    '$res/drawable-nodpi/ic_launcher_background.png',
    _enlarge(background, 12),
  );
  _write('$res/drawable-nodpi/ic_launcher_foreground.png', _enlarge(plant, 12));
  _write(
    '$res/drawable-nodpi/ic_launcher_monochrome.png',
    _enlarge(_plant(isFlat: true), 12),
  );
  const densities = {
    'mdpi': 48,
    'hdpi': 72,
    'xhdpi': 96,
    'xxhdpi': 144,
    'xxxhdpi': 192,
  };
  for (final MapEntry(key: density, value: side) in densities.entries) {
    _write('$res/mipmap-$density/ic_launcher.png', _square(whole, side));
  }

  const ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
  final contents = jsonDecode(File('$ios/Contents.json').readAsStringSync());
  for (final icon in contents['images'] as List) {
    final points = double.parse((icon['size'] as String).split('x').first);
    final scale = int.parse((icon['scale'] as String).replaceAll('x', ''));
    _write(
      '$ios/${icon['filename']}',
      _square(whole, (points * scale).round()),
    );
  }

  _write('store/icon.png', _square(whole, 512));
  _write('store/feature_graphic.png', await _featureGraphic());
}

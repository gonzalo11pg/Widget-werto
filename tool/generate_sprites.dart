// Draws the sprites from pixel matrices and simple shapes into assets/sprites/.
//
//   dart run tool/generate_sprites.dart
//
// It overwrites them, so take out of here the ones drawn by hand.
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:huerto/game/models.dart';
import 'package:huerto/weather/scene.dart';
import 'package:huerto/widget/widget_images.dart';
import 'package:image/image.dart';

import 'landscape.dart';

const _palette = <String, int>{
  'O': 0x4A2F27FF, // outline
  'd': 0xB07A4FFF, // dry soil
  'D': 0x9A6641FF,
  'e': 0xC48F62FF,
  'm': 0x7A4E38FF, // wet soil
  'M': 0x66402DFF,
  'n': 0x8C5D44FF,
  'l': 0xC3DB84FF, // leaf: light, normal and dark
  'g': 0x8DB255FF,
  'G': 0x4F7F3FFF,
  'q': 0xF2806BFF, // tomato
  'r': 0xD9513CFF,
  'R': 0xAE3A2EFF,
  'o': 0xF6B565FF, // pumpkin
  'p': 0xE8923AFF,
  'P': 0xC26F27FF,
  'w': 0xFFF3D9FF, // cream
  'W': 0xFFFFFFFF,
  'b': 0x9AD4EAFF, // water
  'B': 0x5AA5CBFF,
  'c': 0xF7D06BFF, // coin
  'C': 0xD9A036FF,
  's': 0xC5CDD0FF, // metal
  'S': 0x93A1A8FF,
  'v': 0xE8F6FA66, // clear plastic
  'V': 0xFFFFFFB0,
  'z': 0x7D83B8FF, // sleep
  'Y': 0xFFE9A8FF, // sun and moon
  'y': 0xFFD35CFF,
  'j': 0xEFA93AFF,
  'k': 0xE3EBEEFF, // clouds: light and dark
  'K': 0xBCCAD2FF,
  'u': 0xB4C2CAFF,
  'U': 0x8C9CA6FF,
};

/// Left halves, mirrored to the right. [touches] breaks the symmetry with
/// light from the top left.
Image _mirrored(String half, [Map<(int, int), String> touches = const {}]) {
  final rows = half.trim().split('\n').map((row) => row.trim());
  final image = _matrix([
    for (final row in rows) row + row.split('').reversed.join(),
  ]);
  for (final MapEntry(key: (x, y), value: color) in touches.entries) {
    _dot(image, x, y, color);
  }
  return image;
}

Image _full(String rows) =>
    _matrix([for (final row in rows.trim().split('\n')) row.trim()]);

Image _matrix(List<String> rows) {
  final image = _blank(rows.first.length, rows.length);
  for (final (y, row) in rows.indexed) {
    if (row.length != image.width) throw FormatException('Row $y: "$row"');
    for (var x = 0; x < row.length; x++) {
      if (row[x] != '.') _dot(image, x, y, row[x]);
    }
  }
  return image;
}

Image _blank(int width, int height) =>
    Image(width: width, height: height, numChannels: 4);

void _dot(Image image, int x, int y, String color) =>
    _paint(image, x, y, _palette[color]!);

void _paint(Image image, int x, int y, int rgba) {
  if (x < 0 || y < 0 || x >= image.width || y >= image.height) return;
  image.setPixelRgba(
    x,
    y,
    rgba >> 24 & 0xFF,
    rgba >> 16 & 0xFF,
    rgba >> 8 & 0xFF,
    rgba & 0xFF,
  );
}

Image _soil(String light, String base, String dark) {
  final image = _blank(16, 16);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      final edge = min(min(x, 15 - x), min(y, 15 - y));
      final corner = min(x, 15 - x) + min(y, 15 - y);
      if (corner < 2) continue;
      final isOutline = edge == 0 || corner == 2;
      final furrow = y % 4;
      _dot(
        image,
        x,
        y,
        isOutline
            ? 'O'
            : furrow == 1
            ? light
            : furrow == 0
            ? dark
            : (x * 7 + y * 3) % 11 == 0
            ? dark
            : base,
      );
    }
  }
  return image;
}

/// Paints several matrices, each one at its height, over an empty icon.
Image _layers(List<(int, String)> layers) {
  final image = _blank(16, 16);
  for (final (y, rows) in layers) {
    compositeImage(image, _full(rows), dstY: y);
  }
  return image;
}

const _cloudIcon = '''
  .....OOOO.......
  ....OWWkkO......
  ...OWWkkkkOOO...
  ..OOWkkkkkkkkO..
  .OWWkkkkkkkkkkO.
  .OWkkkkkkkkkkkO.
  .OkkkkkkkkkkkKO.
  .OKKKKKKKKKKKKO.
  ..OOOOOOOOOOOO..''';
final _darkCloudIcon = _cloudIcon
    .replaceAll('k', 'u')
    .replaceAll('K', 'U')
    .replaceAll('W', 'k');

Map<String, Image> _weatherIcons() => {
  'weather_clear': _full('''
    .......jj.......
    .......jj.......
    ..jj........jj..
    ..jj.OOOOOO.jj..
    ....OYYyyyyO....
    ...OYWYyyyyyO...
    ...OYYyyyyyyO...
    jj.OyyyyyyyyO.jj
    jj.OyyyyyyyyO.jj
    ...OyyyyyyyjO...
    ...OyyyyyyjjO...
    ....OyyyjjjO....
    ..jj.OOOOOO.jj..
    ..jj........jj..
    .......jj.......
    .......jj.......'''),
  'weather_clear_night': _full('''
    ................
    .....OOOO.......
    ....OYYO....W...
    ...OYYO....WWW..
    ..OYYYO.....W...
    ..OYYYO.........
    .OYYYYO.........
    .OYYYYYO........
    .OYYYYYYO...OO..
    .OYYYYYYYOOOYO..
    ..OYYYYYYYYYYO..
    ..OYYYYYYYYYO...
    ...OYYYYYYYO....
    ....OOYYYOO.....
    ......OOO.......
    ................'''),
  'weather_partlyCloudy': _layers([
    (
      0,
      '''
      .........jj.....
      .....jj.....jj..
      ........OOO.....
      .......OYYyO....
      ......OYWYyyO.jj
      ......OYYyyyO.jj
      ......OyyyyyO...
      .......OyyyO....''',
    ),
    (6, _cloudIcon),
  ]),
  'weather_partlyCloudy_night': _layers([
    (
      0,
      '''
      .......OOOO.....
      ......OYYO......
      .....OYYO....W..
      .....OYYO.......
      .....OYYYO..OO..
      .....OYYYYOOYO..
      .....OYYYYYYYO..
      ......OYYYYYO...''',
    ),
    (6, _cloudIcon),
  ]),
  'weather_cloudy': _layers([(3, _cloudIcon)]),
  'weather_fog': _layers([
    (0, _cloudIcon),
    (
      10,
      '''
      .UUUUUUUUUU.....
      ................
      ....UUUUUUUUUUU.
      ................
      ..UUUUUUUU......''',
    ),
  ]),
  'weather_rain': _layers([
    (0, _darkCloudIcon),
    (
      10,
      '''
      ....B...B...B...
      ...BB..BB..BB...
      ...B...B...B....
      ..B...B...B.....
      .BB..BB..BB.....
      .B...B...B......''',
    ),
  ]),
  'weather_snow': _layers([
    (0, _cloudIcon),
    (
      10,
      '''
      ...W.......W....
      ..WWW.....WWW...
      ...W...W...W....
      ......WWW.......
      .......W....W...
      ...W............''',
    ),
  ]),
  'weather_storm': _layers([
    (0, _darkCloudIcon),
    (
      7,
      '''
      .......OOOO.....
      ......OyyO......
      .....OyyOOO.....
      ....OyyyyyO.....
      ....OOOyyO..B...
      ..B..OyyO..BB...
      .BB..OyO...B....
      .B...OO.........''',
    ),
  ]),
};

Map<String, Image> _sprites() => {
  'soil_dry': _soil('e', 'd', 'D'),
  'soil_wet': _soil('n', 'm', 'M'),

  // Crops: seed, sprout, half grown and mature.
  for (final (crop, color) in [
    ('lettuce', 'l'),
    ('tomato', 'q'),
    ('pumpkin', 'o'),
  ])
    '${crop}_0': _mirrored(
      '''
      ........
      ........
      ........
      ........
      ........
      ........
      ........
      ........
      ........
      ........
      ......OO
      .....Oww
      .....Oww
      ......OO
      ........
      ........''',
      {(7, 11): color, (8, 11): color, (8, 12): color},
    ),
  'lettuce_1': _mirrored(
    '''
      ........
      ........
      ........
      ........
      ........
      ........
      ........
      ...OO...
      ..OggO.O
      ..OgggOg
      ...OgGgg
      ....OOGg
      ......OG
      .......O
      ........
      ........''',
    {(3, 8): 'l', (4, 9): 'l'},
  ),
  'lettuce_2': _mirrored(
    '''
      ........
      ........
      ........
      ........
      ........
      ......OO
      ....OOgg
      ...OgggG
      ..OgGggg
      .OggGgGl
      .OgggGgl
      ..OGggGl
      ...OGGgg
      ....OOOO
      ........
      ........''',
    {(5, 7): 'l', (3, 9): 'l', (4, 8): 'l'},
  ),
  'lettuce_3': _mirrored(
    '''
      ........
      ........
      .....OOO
      ...OOggg
      ..OgglgG
      ..OglgGg
      .OOgggGl
      OgOgGgll
      OggOGgll
      OglgOGgl
      OgglgOGg
      .OggggOG
      .OGGgggO
      ..OOGGGg
      ....OOOO
      ........''',
    {(5, 4): 'W', (4, 5): 'l', (2, 8): 'l', (6, 3): 'l'},
  ),
  'tomato_1': _mirrored(
    '''
      ........
      ........
      ........
      ........
      ....OO..
      ...OggOO
      ...OggGg
      ....OOGg
      ..OO..OG
      .OggOOOG
      .OgggGGG
      ..OOOOOG
      ......OG
      ......OO
      ........
      ........''',
    {(4, 5): 'l', (2, 9): 'l'},
  ),
  'tomato_2': _mirrored(
    '''
      ........
      ........
      ........
      .......O
      .....OOg
      ....Oggg
      ....OggG
      ...OOOGg
      ..OggGGg
      .OggggGG
      .OgggGOG
      ..OOOOgG
      .OOggGGG
      OgggggGG
      OggggGOG
      .OOOOO.G
      ..OgggGG
      ..OggGOG
      ...OOO.G
      ......OG
      ......OG
      ......OO
      ........
      ........''',
    {
      (5, 5): 'l',
      (2, 9): 'l',
      (1, 13): 'l',
      (6, 10): 'c',
      (10, 15): 'c',
      (4, 16): 'l',
    },
  ),
  'tomato_3': _mirrored(
    '''
      ........
      .......O
      .....OOg
      ....Oggg
      ...OgggG
      ...OGGGg
      ..OOOGGg
      .OggggGG
      OgggOOOG
      OggOrrrO
      .OOrrrrO
      .OOrrrRO
      OggOrRRO
      OgggOOOG
      OOOOgGGG
      OrrrOgGG
      rrrrROgG
      rrrrROOG
      OrrROg.G
      .OOOOO.G
      ......OG
      ......OO
      ........
      ........''',
    {
      (5, 3): 'l',
      (2, 7): 'l',
      (4, 10): 'q',
      (5, 9): 'W',
      (11, 10): 'q',
      (1, 16): 'W',
      (2, 15): 'q',
      (13, 16): 'q',
      (0, 16): 'O',
      (0, 17): 'O',
      (15, 16): 'O',
      (15, 17): 'O',
    },
  ),
  'pumpkin_1': _mirrored(
    '''
      ........
      ........
      ........
      ........
      ........
      ........
      ...OOO..
      ..OgggO.
      .OgggggO
      .OggGGgO
      ..OGggGG
      ...OOOGG
      ......OG
      .......O
      ........
      ........''',
    {(3, 7): 'l', (3, 8): 'l'},
  ),
  'pumpkin_2': _full('''
      ................
      ................
      ................
      ....OOO.........
      ...OgggO..OOO...
      ..OlggggOOgggO..
      ..OggGggOgggggO.
      ..OgGggGOggGggO.
      ...OGGGOgggGGO..
      .OOOOOOGGGOOO...
      OlggggOGOpppO...
      OgggGgGOpoppPO..
      OggGGOOOppppPO..
      .OOOO..OOpPPO...
      .........OOO....
      ................'''),
  'pumpkin_3': _full('''
      ................
      ......OO........
      .....OGGO..OOO..
      ..OO..OGGOOgggO.
      .OggOOOGGOlgggGO
      .OlggGOGOOOOgGO.
      ..OOOOPPPPPPOO..
      .OppOppoppPppPO.
      OpoppPopppPpppPO
      OpopppPopppPppPO
      OpoppPopppPpppPO
      OppppPppppPpPPPO
      OpppppPpppPpPPPO
      .OPpppPppPpPPPO.
      ..OOOOOOOOOOOO..
      ................'''),

  // Effects.
  'drop': _full('''
      ..W.
      ..b.
      .bb.
      .bb.
      .b..
      .b..'''),
  'flake': _full('''
      .W.
      WWW
      .W.'''),
  'sleeping': _full('''
      ................
      .........OOOOOO.
      .........OWWWWO.
      .........OOOWWO.
      ..........OWWO..
      .........OWWOOO.
      .........OWWWWO.
      ...OOOOO.OOOOOO.
      ...OWWWO........
      ...OOWWO........
      ...OWWOO........
      ...OWWWO........
      ...OOOOO........
      ................
      ................
      ................'''),

  // Objects.
  'plastic': _mirrored(
    '''
      ........
      ....WWWW
      ..WWvvvv
      .Wvvvvvv
      .Wvvvvvv
      Wvvvvvvv
      Wvvvvvvv
      Wvvvvvvv
      Wvvvvvvv
      Wvvvvvvv
      Wvvvvvvv
      Wvvvvvvv
      Wvvvvvvv
      Wvvvvvvv
      WWWWWWWW
      ........''',
    {(4, 4): 'V', (3, 5): 'V', (3, 6): 'V', (3, 7): 'V', (5, 3): 'V'},
  ),
  'greenhouse': _mirrored(
    '''
      ........
      .......O
      .....OOW
      ...OOWbb
      .OOWbbbb
      OWWWWWWW
      OWbbWbbb
      OWbbWbbb
      OWbbWbbb
      OWWWWWWW
      OWggWGGG
      OWgGWgGG
      OWGGWGgG
      OWWWWWWW
      OOOOOOOO
      ........''',
    {(2, 7): 'W', (3, 6): 'W', (6, 7): 'W'},
  ),
  'watering_can': _full('''
      ................
      ....OOOOO.......
      ...O.....O......
      ..O.......O.....
      ..O.OOOOOOOO....
      ..O.ObbbbbBO..OO
      ..O.OWbbbbBO.ObO
      ...OObbbbbBOObO.
      ....ObbbbbBBbBO.
      ....ObWbbbBBBO..
      ....ObbbbbBOO...
      ....ObbbbBBO....
      ....OBBBBBBO....
      .....OOOOOO.....
      ................
      ................'''),
  'coin': _mirrored(
    '''
      ........
      ........
      .....OOO
      ...OOccc
      ..Occccc
      ..OccCCC
      .OccCccc
      .OccCccc
      .OccCccc
      .OccCccc
      ..OccCCC
      ..Occccc
      ...OOccC
      .....OOO
      ........
      ........''',
    {
      (5, 4): 'W',
      (4, 5): 'W',
      (12, 9): 'C',
      (12, 10): 'C',
      (11, 11): 'C',
      (10, 12): 'C',
    },
  ),

  // Icons.
  'thirsty': _mirrored(
    '''
      ........
      .......O
      .......O
      ......OB
      ......OB
      .....OBb
      .....Obb
      ....ObbB
      ...OBbbB
      ...ObbbB
      ...ObbbB
      ...OBbbB
      ....OBBB
      .....OOO
      ........
      ........''',
    {
      (5, 9): 'W',
      (5, 10): 'W',
      (6, 8): 'W',
      (7, 7): 'b',
      (8, 7): 'b',
      (7, 8): 'b',
      (8, 8): 'b',
      (7, 9): 'b',
      (8, 9): 'b',
      (7, 10): 'b',
      (8, 10): 'b',
      (7, 11): 'b',
    },
  ),
  'basket': _full('''
      ................
      .....OOOOOO.....
      ....OddddddO....
      ...OdOOOOOOdO...
      ..OdO......OdO..
      ..OdO.rr.lgOdO..
      ..OdOrqrrlgOdO..
      .OOOOOOOOOOOOOO.
      .OeeeeeeeeeeeeO.
      .OOOOOOOOOOOOOO.
      ..OdeDdeDdeDdO..
      ..ODdeDdeDdeDO..
      ..OdeDdeDdeDdO..
      ...ODdeDdeDdO...
      ...OOOOOOOOOO...
      ................'''),
  'ready': _full('''
      ................
      ................
      .............OO.
      ............OWO.
      ...........OlgO.
      ..........OlgO..
      ..OO.....OlgO...
      .OlgO...OlgO....
      .OglgO.OlgO.....
      ..OglgOlgO......
      ...OglggO.......
      ....OggO........
      .....OO.........
      ................
      ................
      ................'''),
  'frost': _mirrored('''
      ........
      ......OO
      ....OOOW
      ..OOWOOW
      ..OWbWOW
      .OOOWbWW
      .OWOOWbW
      OWWWWWWb
      OWWWWWWb
      .OWOOWbW
      .OOOWbWW
      ..OWbWOW
      ..OOWOOW
      ....OOOW
      ......OO
      ........'''),

  // Weather.
  ..._weatherIcons(),
  ...landscapeSprites(),
};

/// Files of the Android widget: its icons, enlarged so that Android does not
/// blur them, and the pictures shown before the first game.
Future<void> _writeWidgetFiles(Map<String, Image> sprites) async {
  const folder = 'android/app/src/main/res/drawable-nodpi';
  for (final MapEntry(key: name, value: sprite) in sprites.entries) {
    final isIcon = ['ready', 'thirsty', 'frost'].contains(name);
    if (!isIcon && !name.startsWith('weather_')) continue;
    final icon = copyResize(
      sprite,
      width: sprite.width * 8,
      interpolation: Interpolation.nearest,
    );
    // Android only takes names in lower case.
    final file = name.replaceAllMapped(
      RegExp('[A-Z]'),
      (match) => '_${match[0]!.toLowerCase()}',
    );
    File('$folder/widget_$file.png').writeAsBytesSync(encodePng(icon));
  }
  Future<Uint8List> load(String name) async => encodePng(sprites[name]!);
  File('$folder/widget_scene.png').writeAsBytesSync(
    await drawWidgetScene(Scene.sunny, isDay: true, loadSprite: load),
  );
  File('$folder/widget_garden.png').writeAsBytesSync(
    await drawWidgetGarden(
      const [
        Plot(crop: Crop.lettuce, growth: 24),
        Plot(crop: Crop.tomato, growth: 72),
        Plot(crop: Crop.pumpkin, growth: 120),
        Plot(crop: Crop.lettuce, growth: 8),
      ],
      isDay: true,
      loadSprite: load,
    ),
  );
}

Future<void> main() async {
  final sprites = _sprites();
  for (final MapEntry(key: name, value: image) in sprites.entries) {
    File('assets/sprites/$name.png').writeAsBytesSync(encodePng(image));
  }
  await _writeWidgetFiles(sprites);
}

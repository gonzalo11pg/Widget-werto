// Makes the soft sounds of the game, from simple waves, into assets/sounds/.
//
//   dart run tool/generate_sounds.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const _rate = 22050;

/// One tone: when it starts, how long it rings (in seconds), its frequency at
/// the start and at the end, and its strength.
typedef _Tone = (
  double start,
  double ring,
  double from,
  double to,
  double gain,
);

const _sounds = <String, List<_Tone>>{
  // Two pats on the soil.
  'plant': [(0, .16, 210, 130, .9), (.11, .2, 260, 150, .7)],
  // Drops.
  'water': [
    (0, .09, 760, 1180, .5),
    (.07, .08, 980, 1500, .4),
    (.15, .1, 690, 1060, .5),
    (.22, .08, 1120, 1640, .35),
    (.3, .13, 820, 1270, .4),
  ],
  // A chord that goes up: C, E, G, C.
  'harvest': [
    (0, .45, 523.25, 523.25, .5),
    (.07, .45, 659.25, 659.25, .5),
    (.14, .5, 783.99, 783.99, .5),
    (.21, .6, 1046.5, 1046.5, .45),
  ],
  'coin': [(0, .18, 987.77, 987.77, .4), (.08, .5, 1318.51, 1318.51, .45)],
};

void main() {
  for (final MapEntry(key: name, value: tones) in _sounds.entries) {
    File('assets/sounds/$name.wav').writeAsBytesSync(_wav(_mix(tones)));
  }
}

List<double> _mix(List<_Tone> tones) {
  final length = tones.map((tone) => tone.$1 + tone.$2).reduce(max);
  final samples = List.filled((length * _rate).ceil() + 1, 0.0);
  for (final (start, ring, from, to, gain) in tones) {
    var phase = 0.0;
    final count = (ring * _rate).floor();
    for (var i = 0; i < count; i++) {
      final part = i / count;
      phase += 2 * pi * (from + (to - from) * part) / _rate;
      // A quick but not sudden start, and a fading end.
      final attack = min(1.0, i / (_rate * .006));
      final decay = pow(1 - part, 2.2);
      final wave = sin(phase) + .22 * sin(2 * phase) + .08 * sin(3 * phase);
      samples[(start * _rate).floor() + i] += wave * attack * decay * gain;
    }
  }
  return samples;
}

Uint8List _wav(List<double> samples) {
  final loudest = samples.map((sample) => sample.abs()).reduce(max);
  final size = samples.length * 2;
  final data = ByteData(44 + size);
  void text(int at, String value) {
    for (var i = 0; i < value.length; i++) {
      data.setUint8(at + i, value.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, 36 + size, Endian.little);
  text(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, _rate, Endian.little)
    ..setUint32(28, _rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, size, Endian.little);
  for (final (i, sample) in samples.indexed) {
    data.setInt16(
      44 + i * 2,
      (sample / loudest * .7 * 32767).round(),
      Endian.little,
    );
  }
  return data.buffer.asUint8List();
}

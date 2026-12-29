import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('lib/game is pure Dart: no Flutter, network, files or clock', () {
    final forbidden = RegExp(
      r'package:flutter|dart:(ui|io|html|js)|package:http|DateTime\.now|Random\(',
    );
    final files = Directory('lib/game')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.dart'));
    expect(files, isNotEmpty);
    for (final file in files) {
      expect(
        file.readAsStringSync(),
        isNot(contains(forbidden)),
        reason: file.path,
      );
    }
  });
}

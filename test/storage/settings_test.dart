import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/storage/settings.dart';

void main() {
  late Directory directory;
  late FileSettingsStore store;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('huerto');
    store = FileSettingsStore(directory);
  });
  tearDown(() => directory.deleteSync(recursive: true));

  test('at first there is sound and no notices', () async {
    final settings = await store.load();
    expect(settings.hasSound, isTrue);
    expect(settings.warnsOfFrost, isFalse);
  });

  test('keeps what the player chooses', () async {
    const chosen = Settings(hasSound: false, warnsOfFrost: true);
    await store.save(chosen);
    expect(await store.load(), chosen);
  });

  test('goes back to the start if the file is damaged', () async {
    for (final content in ['{"has', '[]', '{"hasSound": 3}']) {
      File('${directory.path}/settings.json').writeAsStringSync(content);
      expect(await store.load(), const Settings());
    }
  });
}

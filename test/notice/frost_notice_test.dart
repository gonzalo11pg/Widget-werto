import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/l10n/app_localizations_es.dart';
import 'package:huerto/notice/frost_notice.dart';
import 'package:huerto/storage/saved_game.dart';

import '../fakes.dart';

void main() {
  late Directory directory;
  late FakeNotifier notifier;

  setUp(() {
    directory = Directory.systemTemp.createTempSync('huerto');
    notifier = FakeNotifier();
  });
  tearDown(() => directory.deleteSync(recursive: true));

  Future<void> sendAt(DateTime now, {double temperature = -2}) async {
    final report = await (FakeWeather()..temperature = temperature).fetch(
      madrid,
      since: now,
      now: now,
    );
    await sendFrostNotice(
      SavedGame(
        city: madrid,
        state: GameState(
          plots: const [Plot(crop: Crop.tomato)],
          coins: 0,
          lastSimulatedHour: now,
        ),
        report: report,
      ),
      notifier: notifier,
      log: FrostNoticeLog(directory),
      now: now,
    );
  }

  test('one notice per evening, and none in the morning', () async {
    await sendAt(DateTime(2026, 1, 10, 9));
    expect(notifier.shown, isEmpty);
    await sendAt(DateTime(2026, 1, 10, 19));
    await sendAt(DateTime(2026, 1, 10, 20));
    await sendAt(DateTime(2026, 1, 10, 23, 30));
    expect(notifier.shown, [Crop.tomato]);
    await sendAt(DateTime(2026, 1, 11, 18, 5));
    expect(notifier.shown, hasLength(2));
  });

  test('nothing if it will not freeze or the weather is unknown', () async {
    final evening = DateTime(2026, 1, 10, 19);
    await sendAt(evening, temperature: 4);
    await sendFrostNotice(
      SavedGame(
        city: madrid,
        state: GameState.newGame(now: evening),
      ),
      notifier: notifier,
      log: FrostNoticeLog(directory),
      now: evening,
    );
    expect(notifier.shown, isEmpty);
  });

  test('names the plants, kindly', () {
    final l10n = AppLocalizationsEs();
    expect(
      [for (final crop in Crop.values) l10n.frostNoticeBody(crop.name)],
      [
        'Tus lechugas agradecerían un plástico.',
        'Tus tomates agradecerían un plástico.',
        'Tus calabazas agradecerían un plástico.',
      ],
    );
  });
}

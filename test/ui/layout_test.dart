import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/storage/saved_game.dart';
import 'package:huerto/ui/app.dart';
import 'package:huerto/ui/garden_controller.dart';
import 'package:huerto/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../fakes.dart';
import '../game/helpers.dart';

/// Tests draw every letter as a wide square, which is no good to know what is
/// in sight in a real phone.
Future<void> _loadFonts() async {
  final flutter = Platform.environment['FLUTTER_ROOT'];
  final fonts = {
    pixelFont: 'assets/fonts/Jersey15-Regular.ttf',
    'Roboto': '$flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
  };
  for (final MapEntry(key: family, value: path) in fonts.entries) {
    final bytes = File(path).readAsBytesSync();
    await (FontLoader(
      family,
    )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
  }
}

void main() {
  setUpAll(_loadFonts);

  // Phones from the smallest in use to a large one.
  for (final size in const [
    Size(360, 640),
    Size(360, 740),
    Size(390, 844),
    Size(412, 915),
  ]) {
    for (final count in [4, 6, 9]) {
      testWidgets('$count plots and the frost warning are in sight in $size', (
        tester,
      ) async {
        tester.view
          ..devicePixelRatio = 2
          ..physicalSize = size * 2
          ..padding = const FakeViewPadding(top: 48, bottom: 48);
        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearAllTestValues);
        final state = garden(
          plots: List.filled(count, const Plot(crop: Crop.tomato)),
          coins: 12345,
          harvest: {Crop.lettuce: 12},
        );
        final controller = GardenController(
          weather: FakeWeather()..temperature = -2,
          store: MemoryStore(SavedGame(city: madrid, state: state)),
          settingsStore: MemorySettings(),
          clock: FakeClock(start).call,
        );
        await tester.pumpWidget(HuertoApp(controller: controller));
        await tester.pumpAndSettle();
        final notice = tester.getRect(find.textContaining('Se esperan'));
        final plot = tester.getRect(find.byKey(ValueKey('plot-${count - 1}')));
        final shop = tester.getRect(find.text('Tienda'));
        expect(notice.bottom, lessThan(shop.top));
        expect(plot.bottom, lessThan(notice.top));
        expect(plot.width, greaterThanOrEqualTo(60));
      });
    }
  }
}

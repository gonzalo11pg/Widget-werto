import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:huerto/game/models.dart';
import 'package:huerto/sound/sounds.dart';
import 'package:huerto/storage/saved_game.dart';
import 'package:huerto/ui/app.dart';
import 'package:huerto/ui/garden_controller.dart';
import 'package:huerto/ui/sprite.dart';
import 'package:huerto/weather/scene.dart';
import 'package:huerto/weather/weather_source.dart';
import 'package:image/image.dart' show decodePng;
import 'package:material_ui/material_ui.dart';

import '../fakes.dart';

void main() {
  late FakeClock clock;
  late FakeWeather weather;
  late MemoryStore store;
  late FakePublisher publisher;
  late MemorySettings settings;
  late FakeSounds sounds;
  late FakeNotifier notifier;

  setUp(() {
    clock = FakeClock(DateTime.utc(2026, 3, 10, 18, 20));
    weather = FakeWeather();
    store = MemoryStore();
    publisher = FakePublisher();
    settings = MemorySettings();
    sounds = FakeSounds();
    notifier = FakeNotifier();
  });

  Future<GardenController> open(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
    bool isAnimated = false,
  }) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2;
    // The garden never stops moving, so pumpAndSettle needs it still.
    tester.platformDispatcher
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: !isAnimated,
      )
      ..textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final controller = GardenController(
      weather: weather,
      store: store,
      settingsStore: settings,
      sounds: sounds,
      notifier: notifier,
      clock: clock.call,
    );
    await tester.pumpWidget(
      HuertoApp(controller: controller, widgetPublisher: publisher),
    );
    if (isAnimated) {
      await tester.pump(const Duration(seconds: 1));
    } else {
      await tester.pumpAndSettle();
    }
    return controller;
  }

  SavedGame saved({
    List<Plot> plots = const [Plot(), Plot(), Plot(), Plot()],
    int coins = 20,
    Map<Crop, int> harvest = const {},
    bool hasGreenhouse = false,
  }) => SavedGame(
    city: madrid,
    state: GameState(
      plots: plots,
      coins: coins,
      harvest: harvest,
      hasGreenhouse: hasGreenhouse,
      lastSimulatedHour: DateTime.utc(2026, 3, 10, 17),
    ),
  );

  Finder key(String name) => find.byKey(ValueKey(name));

  /// Nine plots showing every situation.
  final fullGarden = [
    const Plot(),
    const Plot(moisture: 0, hasPlastic: true),
    const Plot(crop: Crop.lettuce, growth: 9, moisture: 5),
    const Plot(crop: Crop.lettuce, growth: 24),
    const Plot(crop: Crop.tomato, growth: 50, hasPlastic: true),
    const Plot(crop: Crop.tomato, growth: 72),
    const Plot(crop: Crop.pumpkin),
    const Plot(crop: Crop.pumpkin, growth: 80),
    const Plot(crop: Crop.pumpkin, growth: 120, hasPlastic: true),
  ];

  testWidgets('from choosing a city to selling the first harvest', (
    tester,
  ) async {
    final controller = await open(tester);
    expect(find.text('¿Dónde está tu huerto?'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'madrid');
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comunidad Autónoma de Madrid, España'));
    await tester.pumpAndSettle();
    expect(find.text('15 °C · Soleado'), findsOneWidget);
    expect(find.text('20'), findsOneWidget);

    await tester.tap(key('plot-0'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(key('sow-pumpkin')).onPressed,
      isNull,
      reason: 'costs 30 and there are 20 coins',
    );
    await tester.tap(key('sow-lettuce'));
    await tester.pumpAndSettle();
    expect(controller.state.plots.first.crop, Crop.lettuce);
    expect(find.text('15'), findsOneWidget);

    await tester.tap(key('plot-0'));
    await tester.pumpAndSettle();
    expect(controller.state.plots.first.moisture, 100);
    expect(find.textContaining('Humedad: del 50 al 100 %'), findsOneWidget);
    expect(
      find.textContaining('Estará lista en unas 24 horas'),
      findsOneWidget,
    );

    clock.advance(const Duration(hours: 24));
    await controller.refresh();
    await tester.pumpAndSettle();
    await tester.tap(key('plot-0'));
    await tester.pumpAndSettle();
    expect(controller.state.harvest, {Crop.lettuce: 1});
    expect(find.text('A la cesta: Lechuga'), findsOneWidget);

    // Lets the message go away, as it covers the button.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tienda'));
    await tester.pumpAndSettle();
    await tester.tap(key('sell-one-lettuce'));
    await tester.pumpAndSettle();
    expect(controller.state.coins, 35);
    expect(find.textContaining('Está vacía'), findsOneWidget);
    expect(store.saved!.state, controller.state);
  });

  testWidgets('the shop sells everything it should', (tester) async {
    tester.view.physicalSize = const Size(780, 4000);
    store.saved = saved(
      coins: 40 + 100 + 600 + 15,
      harvest: {Crop.tomato: 3},
      plots: const [
        Plot(hasPlastic: true),
        Plot(crop: Crop.tomato),
        Plot(),
        Plot(),
      ],
    );
    final controller = await open(tester, size: const Size(390, 2000));
    await tester.tap(find.text('Tienda'));
    await tester.pumpAndSettle();

    await tester.tap(key('buy-plastic'));
    await tester.pumpAndSettle();
    // It is chosen in the garden.
    expect(find.textContaining('Toca la parcela'), findsOneWidget);
    await tester.tap(key('plot-0'));
    await tester.pump();
    expect(find.textContaining('ya tiene plástico'), findsOneWidget);
    await tester.tap(key('plot-1'));
    await tester.pumpAndSettle();
    expect(controller.state.plots[1].hasPlastic, isTrue);
    expect(controller.state.plots[1].moisture, lessThan(100));
    expect(find.textContaining('Toca la parcela'), findsNothing);
    await tester.tap(find.text('Tienda'));
    await tester.pumpAndSettle();

    await tester.tap(key('buy-plot'));
    await tester.tap(key('buy-greenhouse'));
    await tester.pumpAndSettle();
    expect(controller.state.plots, hasLength(5));
    expect(controller.state.hasGreenhouse, isTrue);
    expect(key('buy-plastic'), findsNothing);
    expect(find.text('Ya lo tienes'), findsOneWidget);

    await tester.tap(key('buy-tomato'));
    await tester.pumpAndSettle();
    expect(controller.state.seeds, {Crop.tomato: 1});
    expect(controller.state.coins, 0);
    expect(tester.widget<FilledButton>(key('buy-lettuce')).onPressed, isNull);

    await tester.tap(key('sell-all-tomato'));
    await tester.pumpAndSettle();
    expect(controller.state.coins, 165);
  });

  testWidgets('covering a plot can be cancelled', (tester) async {
    store.saved = saved(coins: 50);
    final controller = await open(tester, size: const Size(390, 2000));
    for (final cancel in [
      () => tester.tap(find.text('Cancelar')),
      () => tester.binding.handlePopRoute(),
    ]) {
      await tester.tap(find.text('Tienda'));
      await tester.pumpAndSettle();
      await tester.tap(key('buy-plastic'));
      await tester.pumpAndSettle();
      await cancel();
      await tester.pumpAndSettle();
      expect(find.textContaining('Toca la parcela'), findsNothing);
      expect(find.text('Tienda'), findsOneWidget);
    }
    expect(controller.state.coins, 50);
  });

  testWidgets('sells the basket without leaving the garden', (tester) async {
    store.saved = saved(harvest: {Crop.lettuce: 2, Crop.tomato: 1});
    final controller = await open(tester);
    await tester.tap(key('basket'));
    await tester.pumpAndSettle();
    await tester.tap(key('basket-sell-lettuce'));
    await tester.pumpAndSettle();
    expect(controller.state.coins, 40);
    // Twice, as an impatient player would.
    final all = find.text('Vender todo por 75');
    await tester.tap(all);
    await tester.tap(all, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(controller.state.coins, 115);
    expect(key('basket'), findsNothing);
    expect(find.text('Tienda'), findsOneWidget);
  });

  testWidgets('tells what to do when nothing is growing', (tester) async {
    store.saved = saved(coins: 4, harvest: {Crop.lettuce: 1});
    final controller = await open(tester);
    expect(find.textContaining('Vende tu cosecha'), findsOneWidget);
    controller.sellAll();
    await tester.pumpAndSettle();
    expect(find.text('Toca una parcela para plantar.'), findsOneWidget);
    controller.plant(0, Crop.lettuce);
    await tester.pumpAndSettle();
    expect(find.text('Toca una parcela para plantar.'), findsNothing);
  });

  testWidgets('says that a plant waits for the cold to end', (tester) async {
    weather.temperature = -9;
    store.saved = saved(plots: const [Plot(crop: Crop.tomato)]);
    await open(tester);
    expect(find.textContaining('Se esperan heladas'), findsNothing);
    await tester.tap(key('plot-0'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Duerme por el frío'), findsOneWidget);
  });

  testWidgets('does not blame the connection if the service fails', (
    tester,
  ) async {
    weather
      ..isOnline = false
      ..problem = WeatherProblem.service;
    await open(tester);
    await tester.enterText(find.byType(TextField), 'madrid');
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('El servicio del tiempo'), findsOneWidget);

    weather.isOnline = true;
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Comunidad Autónoma de Madrid, España'));
    await tester.pumpAndSettle();
    clock.advance(const Duration(hours: 2));
    weather.isOnline = false;
    await tester.pump(const Duration(minutes: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('no responde · dato de las'), findsOneWidget);
  });

  testWidgets('moves the garden to another city', (tester) async {
    store.saved = saved();
    final controller = await open(tester);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Open-Meteo.com'), findsOneWidget);
    expect(find.textContaining('Política completa'), findsOneWidget);
    await tester.tap(find.text('Cambiar de ciudad'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'oslo');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    clock.advance(const Duration(hours: 2));
    weather.isOnline = false;
    await tester.tap(find.text('Noruega'));
    await tester.pumpAndSettle();
    expect(find.textContaining('hace falta conexión'), findsOneWidget);
    expect(controller.city, madrid);

    weather.isOnline = true;
    await tester.tap(find.text('Noruega'));
    await tester.pumpAndSettle();
    expect(controller.city, oslo);
    expect(find.text('Cambiar de ciudad'), findsOneWidget);
  });

  testWidgets('explains when a city is not found or there is no connection', (
    tester,
  ) async {
    await open(tester);
    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No encontramos esa ciudad'), findsOneWidget);
    weather.isOnline = false;
    await tester.tap(find.text('Buscar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No hemos podido buscar'), findsOneWidget);
  });

  testWidgets('offline it shows the last weather and can be played', (
    tester,
  ) async {
    store.saved = saved();
    final controller = await open(tester);
    clock.advance(const Duration(hours: 3));
    weather.isOnline = false;
    await controller.refresh();
    await tester.pumpAndSettle();
    expect(find.textContaining('Sin conexión · dato de'), findsOneWidget);
    await tester.tap(key('plot-3'));
    await tester.pumpAndSettle();
    await tester.tap(key('sow-lettuce'));
    await tester.pumpAndSettle();
    expect(controller.state.plots[3].crop, Crop.lettuce);
  });

  testWidgets('the widget gets new weather at once and actions on leaving', (
    tester,
  ) async {
    store.saved = saved();
    final controller = await open(tester);
    expect(publisher.published, hasLength(1));

    controller.plant(0, Crop.lettuce);
    await tester.pumpAndSettle();
    expect(publisher.published, hasLength(1));
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(publisher.published, hasLength(2));
    expect(publisher.published.last.state, controller.state);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('a widget that cannot be updated does not stop the game', (
    tester,
  ) async {
    store.saved = saved();
    publisher.fails = true;
    await open(tester);
    expect(find.text('Madrid'), findsOneWidget);
  });

  testWidgets('shows the forecast of the day', (tester) async {
    weather
      ..weatherCode = 61
      ..temperature = 12;
    store.saved = saved();
    await open(tester);
    expect(find.text('Máx. 12° · Mín. 12°'), findsOneWidget);
    final hours = find.descendant(
      of: key('next-hours'),
      matching: find.text('12°'),
    );
    expect(hours, findsNWidgets(24));
    expect(hours.last.hitTestable(), findsNothing);
    await tester.drag(key('next-hours'), const Offset(-3000, 0));
    await tester.pumpAndSettle();
    expect(hours.last.hitTestable(), findsOneWidget);
  });

  testWidgets('everything moves, also what the player does', (tester) async {
    weather.weatherCode = 73;
    store.saved = saved(plots: fullGarden);
    final controller = await open(tester, isAnimated: true);
    Matrix4 leanOf(int index) => tester
        .widget<Transform>(
          find.descendant(
            of: key('plot-$index'),
            matching: find.byType(Transform),
          ),
        )
        .transform;
    final before = leanOf(4);
    await tester.pump(const Duration(milliseconds: 600));
    expect(leanOf(4), isNot(before));

    Finder sprite(String name) => find.byWidgetPredicate(
      (widget) => widget is Sprite && widget.name == name,
    );
    controller
      ..waterPlot(2)
      ..harvestPlot(5);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(sprite(Sprites.drop), findsWidgets);
    expect(
      sprite(Sprites.crop(Crop.tomato, GrowthStage.mature)),
      findsOneWidget,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(sprite(Sprites.drop), findsNothing);
    expect(sprite(Sprites.crop(Crop.tomato, GrowthStage.mature)), findsNothing);
  });

  testWidgets('actions sound, unless the player turns it off', (tester) async {
    store.saved = saved(harvest: {Crop.lettuce: 2});
    final controller = await open(tester);
    controller
      ..plant(0, Crop.lettuce)
      ..waterPlot(0)
      ..harvestPlot(0) // it is not mature
      ..sell(Crop.lettuce);
    expect(sounds.played, [Sound.plant, Sound.water, Sound.coin]);

    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sonido'));
    await tester.pumpAndSettle();
    expect(settings.saved.hasSound, isFalse);
    controller.sell(Crop.lettuce);
    expect(sounds.played, hasLength(3));
  });

  testWidgets('notices of frost need the permission of the phone', (
    tester,
  ) async {
    store.saved = saved();
    await open(tester);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    notifier.isAllowed = false;
    await tester.tap(find.text('Avisar de las heladas'));
    await tester.pumpAndSettle();
    expect(settings.saved.warnsOfFrost, isFalse);
    expect(find.textContaining('no deja enviar avisos'), findsOneWidget);

    notifier.isAllowed = true;
    await tester.tap(find.text('Avisar de las heladas'));
    await tester.pumpAndSettle();
    expect(settings.saved.warnsOfFrost, isTrue);
  });

  test('every sound exists', () {
    for (final sound in Sound.values) {
      final file = File('assets/sounds/${sound.name}.wav');
      expect(file.lengthSync(), greaterThan(1000));
    }
  });

  testWidgets('a game that cannot be opened can be retried', (tester) async {
    store
      ..saved = saved()
      ..failsToLoad = true;
    await open(tester);
    expect(find.textContaining('No hemos podido abrir'), findsOneWidget);
    store.failsToLoad = false;
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Madrid'), findsOneWidget);
  });

  testWidgets('plots tell screen readers what the drawing shows', (
    tester,
  ) async {
    weather.temperature = -3;
    store.saved = saved(plots: fullGarden);
    await open(tester);
    String labelOf(int index) => tester.getSemantics(key('plot-$index')).label;
    expect(labelOf(0), startsWith('Parcela 1, vacía, humedad'));
    expect(labelOf(2), contains('tiene sed, duerme por el frío'));
    expect(labelOf(3), contains('Lechuga, lista para cosechar'));
    expect(labelOf(4), endsWith('con plástico'));
    expect(find.textContaining('Se esperan heladas'), findsOneWidget);
  });

  // A small phone, a normal one, a tablet, and a phone on its side.
  for (final size in const [
    Size(320, 568),
    Size(390, 844),
    Size(820, 1180),
    Size(844, 390),
  ]) {
    for (final textScale in [1.0, 2.0]) {
      testWidgets('everything fits in $size with text at $textScale', (
        tester,
      ) async {
        weather.temperature = -3;
        store.saved = saved(
          plots: fullGarden,
          coins: 12345,
          harvest: {for (final crop in Crop.values) crop: 12},
        );
        // An overflow makes the test fail on its own.
        final controller = await open(tester, size: size, textScale: textScale);
        await tester.tap(find.text('Tienda'));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView), const Offset(0, -3000));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Ajustes'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        if (key('plot-0').evaluate().isEmpty) {
          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -3000),
          );
          await tester.pumpAndSettle();
        }
        await tester.ensureVisible(key('plot-0'));
        final plot = tester.getSize(key('plot-0'));
        expect(plot.width, greaterThanOrEqualTo(48));
        await tester.pumpAndSettle();
        await tester.tap(key('plot-0'));
        await tester.pumpAndSettle();
        expect(find.text('¿Qué plantamos?'), findsOneWidget);
        expect(controller.state.plots, hasLength(9));
      });
    }
  }

  test('every sprite exists with the size of docs/arte.md', () {
    void expectSprite(String name, int width, int height) {
      final file = File('assets/sprites/$name.png');
      final image = decodePng(file.readAsBytesSync())!;
      expect((image.width, image.height), (width, height), reason: name);
    }

    for (final crop in Crop.values) {
      for (final stage in GrowthStage.values) {
        final isTall = crop == Crop.tomato && stage.index >= 2;
        expectSprite(Sprites.crop(crop, stage), 16, isTall ? 24 : 16);
      }
    }
    for (final scene in Scene.values) {
      for (final isDay in [true, false]) {
        expectSprite(Sprites.background(scene, isDay: isDay), 216, 160);
        for (final (shape, (width, height)) in Sprites.cloudSizes.indexed) {
          expectSprite(
            Sprites.cloud(shape, scene, isDay: isDay),
            width,
            height,
          );
        }
      }
    }
    expectSprite(Sprites.sun, 40, 40);
    expectSprite(Sprites.moon, 40, 40);
    for (final name in [
      Sprites.soilDry,
      Sprites.soilWet,
      Sprites.sleeping,
      Sprites.plastic,
      Sprites.greenhouse,
      Sprites.wateringCan,
      Sprites.basket,
      Sprites.coin,
      Sprites.thirsty,
      Sprites.ready,
      Sprites.frost,
    ]) {
      expectSprite(name, 16, 16);
    }
    expectSprite(Sprites.drop, 4, 6);
    expectSprite(Sprites.flake, 3, 3);
  });
}

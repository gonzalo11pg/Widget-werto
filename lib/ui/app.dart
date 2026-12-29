import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../weather/weather_source.dart';
import '../widget/widget_publisher.dart';
import 'city_screen.dart';
import 'garden_controller.dart';
import 'garden_screen.dart';
import 'theme.dart';

class HuertoApp extends StatefulWidget {
  const HuertoApp({super.key, required this.controller, this.widgetPublisher});

  final GardenController controller;

  /// Null where there is no home screen widget.
  final WidgetPublisher? widgetPublisher;

  @override
  State<HuertoApp> createState() => _HuertoAppState();
}

class _HuertoAppState extends State<HuertoApp> {
  late final AppLifecycleListener _lifecycle;
  late final Timer _timer;
  WeatherReport? _publishedReport;

  @override
  void initState() {
    super.initState();
    widget.controller
      ..addListener(_publishNewWeather)
      ..start();
    _lifecycle = AppLifecycleListener(
      onResume: widget.controller.refresh,
      onHide: _publish,
    );
    // For whoever leaves the app open. It only asks for data once per hour.
    _timer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => widget.controller.refresh(),
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_publishNewWeather);
    _timer.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  /// Actions reach the widget on leaving the app; new weather, at once.
  void _publishNewWeather() {
    final report = widget.controller.game?.report;
    if (report == null || report == _publishedReport) return;
    _publishedReport = report;
    _publish();
  }

  Future<void> _publish() async {
    final game = widget.controller.game;
    if (game == null) return;
    try {
      await widget.widgetPublisher?.publish(game, now: widget.controller.now);
    } on Exception catch (error) {
      // The game goes on, and it will be tried again.
      debugPrint('Widget not updated: $error');
    }
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    localizationsDelegates: const [
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ],
    supportedLocales: AppLocalizations.supportedLocales,
    theme: gardenTheme(),
    home: ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => switch (widget.controller.status) {
        GardenStatus.loading => const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
        GardenStatus.loadFailed => _LoadFailed(
          onRetry: widget.controller.start,
        ),
        GardenStatus.needsCity => CityScreen(controller: widget.controller),
        GardenStatus.playing => GardenScreen(controller: widget.controller),
      },
    ),
  );
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(l10n.loadFailed, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(onPressed: onRetry, child: Text(l10n.retry)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

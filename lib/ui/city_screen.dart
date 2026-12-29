import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../weather/weather_source.dart';
import 'garden_controller.dart';

/// Chooses the city, either to start the game or to move the garden.
class CityScreen extends StatefulWidget {
  const CityScreen({super.key, required this.controller});

  final GardenController controller;

  @override
  State<CityScreen> createState() => _CityScreenState();
}

class _CityScreenState extends State<CityScreen> {
  final _name = TextEditingController();
  bool _isBusy = false;

  /// Null until the first search.
  List<City>? _cities;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final name = _name.text.trim();
    if (name.isEmpty || _isBusy) return;
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _isBusy = true;
      _error = null;
      _cities = null;
    });
    List<City>? cities;
    String? error;
    try {
      cities = await widget.controller.searchCities(name);
      if (cities.isEmpty) error = l10n.cityNotFound;
    } on WeatherException catch (exception) {
      error = switch (exception.problem) {
        WeatherProblem.offline => l10n.citySearchFailed,
        WeatherProblem.service => l10n.serviceFailed,
      };
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _cities = cities;
      _error = error;
    });
  }

  Future<void> _choose(City city) async {
    if (_isBusy) return;
    final l10n = AppLocalizations.of(context);
    final isMoving = widget.controller.status == GardenStatus.playing;
    setState(() {
      _isBusy = true;
      _error = null;
    });
    final isDone = await widget.controller.chooseCity(city);
    // When starting, this screen is replaced by the garden on its own.
    if (!mounted) return;
    if (isDone && isMoving) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isBusy = false;
      _error = isDone
          ? null
          : widget.controller.weatherProblem == WeatherProblem.service
          ? l10n.serviceFailed
          : l10n.cityChangeFailed;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: Navigator.of(context).canPop() ? AppBar() : null,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            if (widget.controller.saveWasDamaged) ...[
              Text(l10n.saveDamaged),
              const SizedBox(height: 20),
            ],
            Text(l10n.cityTitle, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(l10n.cityIntro, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 20),
            TextField(
              controller: _name,
              textInputAction: TextInputAction.search,
              textCapitalization: TextCapitalization.words,
              autocorrect: false,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                labelText: l10n.cityHint,
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _isBusy ? null : _search,
              child: Text(l10n.citySearch),
            ),
            const SizedBox(height: 20),
            if (_isBusy) const Center(child: CircularProgressIndicator()),
            if (_error case final error?)
              Semantics(liveRegion: true, child: Text(error)),
            for (final city in _cities ?? const <City>[])
              ListTile(
                contentPadding: EdgeInsets.zero,
                enabled: !_isBusy,
                title: Text(city.name),
                subtitle: city.details.isEmpty ? null : Text(city.details),
                onTap: () => _choose(city),
              ),
          ],
        ),
      ),
    );
  }
}

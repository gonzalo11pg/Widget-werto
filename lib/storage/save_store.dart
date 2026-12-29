import 'dart:convert';
import 'dart:io';

import 'saved_game.dart';

/// What was found on opening the app. [game] is null if there is no game, or
/// if [wasDamaged] and it could not be read.
typedef LoadedGame = ({SavedGame? game, bool wasDamaged});

abstract interface class SaveStore {
  Future<LoadedGame> load();

  Future<void> save(SavedGame game);

  /// The saved game, or null if there is none or it cannot be read. Unlike
  /// [load] it changes nothing, so it is safe while the app is closed.
  Future<SavedGame?> peek();

  /// Weather left by the background task, or null if there is none.
  Future<CachedWeather?> loadWeather();

  Future<void> saveWeather(CachedWeather weather);
}

/// Keeps the game in a JSON file inside [directory].
class FileSaveStore implements SaveStore {
  FileSaveStore(this.directory);

  final Directory directory;
  Future<void> _lastWrite = Future.value();

  /// Completes when everything asked to be saved so far has been written.
  Future<void> get idle => _lastWrite;

  File get _file => File('${directory.path}/save.json');

  @override
  Future<LoadedGame> load() async {
    if (!await _file.exists()) return (game: null, wasDamaged: false);
    final bytes = await _file.readAsBytes();
    try {
      final game = SavedGame.fromJson(jsonDecode(utf8.decode(bytes)));
      return (game: game, wasDamaged: false);
    } on FormatException {
      // Kept aside, never deleted, in case it can be recovered.
      await _file.rename(await _freeBackupPath());
      return (game: null, wasDamaged: true);
    }
  }

  @override
  Future<SavedGame?> peek() async {
    try {
      return SavedGame.fromJson(jsonDecode(await _file.readAsString()));
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Saves one at a time and in order. The file is replaced in one step, so
  /// closing the app halfway leaves the previous game untouched.
  @override
  Future<void> save(SavedGame game) {
    final write = _lastWrite.then((_) async {
      final temporary = File('${_file.path}.tmp');
      await temporary.writeAsString(jsonEncode(game.toJson()), flush: true);
      await temporary.rename(_file.path);
    });
    // A failed write must not stop the next ones.
    _lastWrite = write.then((_) {}, onError: (_) {});
    return write;
  }

  File get _weatherFile => File('${directory.path}/weather.json');

  @override
  Future<CachedWeather?> loadWeather() async {
    try {
      return CachedWeather.fromJson(
        jsonDecode(await _weatherFile.readAsString()),
      );
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> saveWeather(CachedWeather weather) async {
    final temporary = File('${_weatherFile.path}.tmp');
    await temporary.writeAsString(jsonEncode(weather.toJson()), flush: true);
    await temporary.rename(_weatherFile.path);
  }

  Future<String> _freeBackupPath() async {
    for (var i = 1; ; i++) {
      final path = '${directory.path}/save.damaged-$i.json';
      if (!await File(path).exists()) return path;
    }
  }
}

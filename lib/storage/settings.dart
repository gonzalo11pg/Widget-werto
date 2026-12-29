import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';

/// What the player chooses, apart from the game itself.
class Settings extends Equatable {
  const Settings({this.hasSound = true, this.warnsOfFrost = false});

  final bool hasSound;

  /// Whether to send a notification the evening before a frost.
  final bool warnsOfFrost;

  Settings copyWith({bool? hasSound, bool? warnsOfFrost}) => Settings(
    hasSound: hasSound ?? this.hasSound,
    warnsOfFrost: warnsOfFrost ?? this.warnsOfFrost,
  );

  @override
  List<Object?> get props => [hasSound, warnsOfFrost];
}

abstract interface class SettingsStore {
  Future<Settings> load();

  Future<void> save(Settings settings);
}

/// Keeps them in a small file. If it cannot be read, the initial settings are
/// good enough.
class FileSettingsStore implements SettingsStore {
  FileSettingsStore(Directory directory)
    : _file = File('${directory.path}/settings.json');

  final File _file;

  @override
  Future<Settings> load() async {
    try {
      final json = jsonDecode(await _file.readAsString());
      return switch (json) {
        {'hasSound': final bool sound, 'warnsOfFrost': final bool frost} =>
          Settings(hasSound: sound, warnsOfFrost: frost),
        _ => const Settings(),
      };
    } on FileSystemException {
      return const Settings();
    } on FormatException {
      return const Settings();
    }
  }

  @override
  Future<void> save(Settings settings) async {
    final temporary = File('${_file.path}.tmp');
    await temporary.writeAsString(
      jsonEncode({
        'hasSound': settings.hasSound,
        'warnsOfFrost': settings.warnsOfFrost,
      }),
      flush: true,
    );
    await temporary.rename(_file.path);
  }
}

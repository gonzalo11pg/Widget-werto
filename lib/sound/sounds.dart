import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// The names are those of the files in assets/sounds/.
enum Sound { plant, water, harvest, coin }

abstract interface class SoundPlayer {
  void play(Sound sound);
}

/// Short sounds that mix with the music of the player and follow the silent
/// mode of the phone.
class AssetSoundPlayer implements SoundPlayer {
  final Map<Sound, AudioPlayer> _players = {};

  static final _context = AudioContext(
    android: const AudioContextAndroid(
      contentType: AndroidContentType.sonification,
      usageType: AndroidUsageType.assistanceSonification,
      audioFocus: AndroidAudioFocus.none,
    ),
    iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
  );

  @override
  Future<void> play(Sound sound) async {
    try {
      final player = _players[sound] ??= AudioPlayer();
      await player.stop();
      await player.play(
        AssetSource('sounds/${sound.name}.wav'),
        volume: 0.6,
        ctx: _context,
        mode: PlayerMode.lowLatency,
      );
    } on Exception catch (error) {
      // The game is the same without sound.
      debugPrint('Sound not played: $error');
    }
  }
}

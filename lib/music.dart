import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import 'style.dart';

/// What the app asks of a player. Kept behind an interface so the tests can
/// watch the calls without a speaker: a build that looks right and makes no
/// sound is the failure this is meant to catch.
abstract class MusicEngine {
  Future<void> start(String asset);
  Future<void> setMuted(bool muted);
  Future<void> dispose();
}

/// The real one: one looping track at a low volume.
class PlayerEngine implements MusicEngine {
  final AudioPlayer _player = AudioPlayer();
  bool _looped = false;

  @override
  Future<void> start(String asset) async {
    if (!_looped) {
      await _player.setReleaseMode(ReleaseMode.loop);
      _looped = true;
    }
    await _player.setVolume(Music.level);
    await _player.play(AssetSource(asset));
  }

  @override
  Future<void> setMuted(bool muted) => _player.setVolume(muted ? 0 : Music.level);

  @override
  Future<void> dispose() => _player.dispose();
}

/// The soundtrack: one calm track, looped, quiet, and off until it is asked
/// for.
///
/// It used to start on the first tap anywhere in the app, which meant a 4.8MB
/// download on the way to the first card. Nothing about opening the app needs
/// audio: the speaker in the corner is the only thing that fetches it now, and
/// tapping it is also the user gesture a browser needs before it will play
/// anything at all.
class Music {
  static const String asset = 'music/incantation.mp3';

  /// Quiet enough to sit under the app rather than over it.
  static const double level = 0.32;

  static MusicEngine engine = PlayerEngine();

  /// True while the music is audible. False is the state the app opens in.
  static final ValueNotifier<bool> playing = ValueNotifier<bool>(false);

  static bool _started = false;
  static bool get started => _started;

  /// The speaker: the first tap fetches the track and plays it, later taps
  /// mute and unmute it. A failure is swallowed on purpose: no sound is
  /// better than a crash over a soundtrack.
  static Future<void> toggle() async {
    if (!_started) {
      _started = true;
      playing.value = true;
      try {
        await engine.start(asset);
      } catch (e) {
        debugPrint('music: could not start: $e');
        playing.value = false;
      }
      return;
    }
    playing.value = !playing.value;
    try {
      await engine.setMuted(!playing.value);
    } catch (e) {
      debugPrint('music: could not set volume: $e');
    }
  }

  @visibleForTesting
  static void resetForTest(MusicEngine replacement) {
    engine = replacement;
    _started = false;
    playing.value = false;
  }
}

/// The speaker in the corner: music on or off, one tap.
class MusicButton extends StatelessWidget {
  const MusicButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Music.playing,
      builder: (context, on, _) => IconButton(
        tooltip: on ? 'اقفل الموسيقى' : 'شغّل الموسيقى',
        onPressed: Music.toggle,
        iconSize: 20,
        visualDensity: VisualDensity.compact,
        color: on ? gold : muted,
        icon: Icon(on ? Icons.volume_up_rounded : Icons.volume_off_rounded),
      ),
    );
  }
}

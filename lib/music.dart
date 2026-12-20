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

/// The soundtrack: one calm track, looped, quiet, and off until the first tap.
///
/// It waits for a tap because a browser will not start audio before the page
/// has been touched, and because a phone that starts playing the moment it
/// opens is not a calm thing. The player lives here rather than on a screen,
/// so moving between the cards, the spread and a single reading never
/// interrupts it.
class Music {
  static const String asset = 'music/incantation.mp3';

  /// Quiet enough to sit under the app rather than over it.
  static const double level = 0.32;

  static MusicEngine engine = PlayerEngine();

  static final ValueNotifier<bool> muted = ValueNotifier<bool>(false);

  static bool _started = false;
  static bool get started => _started;

  /// Called on every pointer down in the app; only the first one starts the
  /// music. A failure is swallowed on purpose: no sound is better than a
  /// crash over a soundtrack.
  static Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      await engine.start(asset);
      if (muted.value) await engine.setMuted(true);
    } catch (e) {
      debugPrint('music: could not start: $e');
    }
  }

  static Future<void> toggleMute() async {
    muted.value = !muted.value;
    try {
      await engine.setMuted(muted.value);
    } catch (e) {
      debugPrint('music: could not set volume: $e');
    }
  }

  @visibleForTesting
  static void resetForTest(MusicEngine replacement) {
    engine = replacement;
    _started = false;
    muted.value = false;
  }
}

/// The speaker in the corner: music on or off, one tap.
class MusicButton extends StatelessWidget {
  const MusicButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: Music.muted,
      builder: (context, isMuted, _) => IconButton(
        tooltip: isMuted ? 'شغّل الموسيقى' : 'اقفل الموسيقى',
        onPressed: Music.toggleMute,
        iconSize: 20,
        visualDensity: VisualDensity.compact,
        color: isMuted ? muted : gold,
        icon: Icon(isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded),
      ),
    );
  }
}

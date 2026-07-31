import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';

/// Short feedback sounds and vibrations, all gated on the Sound Effects
/// setting. Turning the setting off really does silence the app rather than
/// just hiding a toggle.
class SoundEffects {
  SoundEffects._();

  // ── Clip lengths ──────────────────────────────────────────────────────────
  // ADJUST HERE. These are how long the mp3 files in assets/audio/ actually
  // run. Nothing measures the files at runtime — the roulette reads these
  // numbers to time its wheel against the sound, so the wheel coasts to a stop
  // on the same beat spinning_wheel.mp3 ends, and the winner banner waits out
  // success.mp3 before it settles.
  //
  // If you swap in a longer or shorter clip, change the matching value below
  // and the animation follows it. Nothing else needs touching.

  /// Length of `assets/audio/spinning_wheel.mp3` — 3.5 seconds.
  static const Duration spinLength = Duration(milliseconds: 3500);

  /// Length of `assets/audio/success.mp3` — 1.5 seconds.
  static const Duration successLength = Duration(milliseconds: 1500);

  // Paths are relative to `assets/` — audioplayers adds that prefix itself.
  static const String _spinAsset = 'audio/spinning_wheel.mp3';
  static const String _successAsset = 'audio/success.mp3';

  // One player per clip. Sharing a single player would make the winner sound
  // cut off the spin sound's own release and stutter on the handover.
  static final AudioPlayer _spinPlayer = AudioPlayer(playerId: 'sfx_spin');
  static final AudioPlayer _successPlayer = AudioPlayer(playerId: 'sfx_success');

  static bool get _on => AppSettings.soundEffects.value;

  /// A tap on a button, chip or switch. Still the platform click — it needs to
  /// be instant, and a bundled file would lag behind the finger.
  static void tap() {
    if (!_on) return;
    SystemSound.play(SystemSoundType.click);
    HapticFeedback.selectionClick();
  }

  /// The roulette starting to spin. Runs for [spinLength].
  static void spin() {
    if (!_on) return;
    HapticFeedback.mediumImpact();
    unawaited(_play(_spinPlayer, _spinAsset));
  }

  /// A result landing — the winner, a saved change, a finished upload.
  /// Runs for [successLength].
  static void success() {
    if (!_on) return;
    HapticFeedback.heavyImpact();
    unawaited(stopSpin());
    unawaited(_play(_successPlayer, _successAsset));
  }

  /// Cuts the spin clip short, for a wheel that is stopped early or a screen
  /// that goes away mid-spin.
  static Future<void> stopSpin() async {
    try {
      await _spinPlayer.stop();
    } catch (_) {
      // Nothing was playing, or the platform has no audio route.
    }
  }

  static Future<void> _play(AudioPlayer player, String asset) async {
    try {
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (_) {
      // A missing file or a silenced device should never take the UI down.
      // The haptic above has already given the user something to feel.
    }
  }
}

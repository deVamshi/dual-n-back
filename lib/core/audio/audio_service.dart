import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../features/game/engine/models.dart';
import '../../features/settings/app_settings.dart';

/// All sound and vibration goes through here so that every cue is gated by
/// its setting in one place.
class AudioService {
  AudioService(this._settings);

  final AppSettings Function() _settings;
  final Map<String, AudioPlayer> _players = {};
  FlutterTts? _tts;

  Future<void> init() async {
    try {
      // Without this, a button click would cut off the spoken letter.
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
            .build(),
      );
    } catch (_) {
      // Unsupported on some platforms; playback still works.
    }
  }

  Future<void> speakLetter(int letter) async {
    final s = _settings();
    if (s.masterMute || s.letterVolume == 0) return;
    final name = kLetters[letter];
    try {
      await _play('${name.toLowerCase()}.wav', s.letterVolume);
    } catch (_) {
      await _speakWithTts(name, s.letterVolume);
    }
  }

  void click() {
    final s = _settings();
    if (s.hapticPress) HapticFeedback.selectionClick();
    if (!s.masterMute && s.clickSound) _playQuietly('click.wav', 0.5);
  }

  void feedback({required bool correct}) {
    final s = _settings();
    if (!correct && s.hapticError) HapticFeedback.heavyImpact();
    if (!s.masterMute && s.feedbackSound) {
      _playQuietly(correct ? 'correct.wav' : 'wrong.wav', 0.4);
    }
  }

  /// Level ups and other milestones.
  void celebrate() {
    final s = _settings();
    if (!s.celebrations) return;
    if (s.hapticPress) HapticFeedback.mediumImpact();
    if (!s.masterMute) _playQuietly('levelup.wav', 0.5);
  }

  Future<void> _playQuietly(String file, double volume) async {
    try {
      await _play(file, volume);
    } catch (_) {
      // A missing UI sound must never interrupt a session.
    }
  }

  Future<void> _play(String file, double volume) async {
    final player = _players.putIfAbsent(file, AudioPlayer.new);
    await player.stop();
    await player.play(AssetSource('audio/$file'), volume: volume);
  }

  Future<void> _speakWithTts(String text, double volume) async {
    try {
      final tts = _tts ??= FlutterTts();
      await tts.setVolume(volume);
      await tts.speak(text);
    } catch (_) {
      // No speech engine available.
    }
  }

  void dispose() {
    for (final p in _players.values) {
      p.dispose();
    }
    _tts?.stop();
  }
}

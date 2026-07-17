import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'letter_speech_map.dart';

/// Ses motoru sözleşmesi — gerçek çalar veya test double.
abstract class AudioEngine {
  Future<void> initialize();
  Future<void> startBackgroundMusic();
  Future<void> pauseBackground();
  Future<void> resumeBackground();
  Future<void> playLetterWithDuck(String assetPath);
  Future<void> playSfx(String assetPath);
  Future<void> playSuccess();
  Future<void> playSoftTap();
  Future<void> playReward();
  Future<void> playSurahSnippet();
  Future<void> dispose();

  /// Ebeveyn paneli: tüm sesleri kapat/aç.
  bool get soundEnabled;
  set soundEnabled(bool value);
}

/// Arka plan müziği + ön plan harf sesi + audio ducking motoru.
///
/// Fon müziği kesilmez; ön plan sesi çalarken volume geçici olarak düşer.
/// Harf sesleri: önce asset WAV, yoksa Arapça TTS.
class AudioService implements AudioEngine {
  AudioService({
    AudioPlayer? backgroundPlayer,
    AudioPlayer? foregroundPlayer,
    AudioPlayer? sfxPlayer,
  })  : _bg = backgroundPlayer ?? AudioPlayer(playerId: 'elifba_bg'),
        _fg = foregroundPlayer ?? AudioPlayer(playerId: 'elifba_fg'),
        _sfx = sfxPlayer ?? AudioPlayer(playerId: 'elifba_sfx');

  final AudioPlayer _bg;
  final AudioPlayer _fg;
  final AudioPlayer _sfx;
  final FlutterTts _tts = FlutterTts();

  static const _bgPath = 'audio/background_loop.wav';
  static const _bgVolume = 0.28;
  static const _duckedVolume = 0.08;
  static const _fgVolume = 1.0;

  bool _initialized = false;
  bool _bgStarted = false;
  bool _soundEnabled = true;
  Timer? _unduckTimer;
  StreamSubscription<void>? _fgCompleteSub;

  @override
  bool get soundEnabled => _soundEnabled;

  @override
  set soundEnabled(bool value) {
    _soundEnabled = value;
    if (!value) {
      pauseBackground();
      try {
        _tts.stop();
      } catch (_) {}
      try {
        _fg.stop();
      } catch (_) {}
      try {
        _sfx.stop();
      } catch (_) {}
    } else if (_bgStarted) {
      resumeBackground();
    }
  }

  @override
  Future<void> initialize() async {
    if (_initialized) return;

    await _bg.setReleaseMode(ReleaseMode.loop);
    await _bg.setVolume(_bgVolume);
    await _fg.setReleaseMode(ReleaseMode.stop);
    await _fg.setVolume(_fgVolume);
    await _sfx.setReleaseMode(ReleaseMode.stop);
    await _sfx.setVolume(0.9);

    _fgCompleteSub = _fg.onPlayerComplete.listen((_) {
      _restoreBackgroundVolume();
    });

    try {
      await _tts.setLanguage('ar-SA');
      await _tts.setSpeechRate(0.4);
      await _tts.setVolume(1.0);
      _tts.setCompletionHandler(_restoreBackgroundVolume);
    } catch (e) {
      debugPrint('AudioService: TTS unavailable ($e)');
    }

    _initialized = true;
  }

  @override
  Future<void> startBackgroundMusic() async {
    if (!_soundEnabled) return;
    if (!_initialized) await initialize();
    if (_bgStarted) {
      await resumeBackground();
      return;
    }
    try {
      await _bg.play(AssetSource(_bgPath));
      await _bg.setVolume(_bgVolume);
      _bgStarted = true;
    } catch (e) {
      debugPrint('AudioService: background music unavailable ($e)');
      _bgStarted = true;
    }
  }

  @override
  Future<void> pauseBackground() async {
    try {
      await _bg.pause();
    } catch (_) {}
  }

  @override
  Future<void> resumeBackground() async {
    if (!_soundEnabled) return;
    try {
      await _bg.resume();
      await _bg.setVolume(_bgVolume);
    } catch (_) {}
  }

  @override
  Future<void> playLetterWithDuck(String assetPath) async {
    if (!_soundEnabled) return;
    if (!_initialized) await initialize();
    final path = _normalize(assetPath);

    _unduckTimer?.cancel();
    try {
      await _bg.setVolume(_duckedVolume);
    } catch (_) {}

    // Önce kayıtlı / sentez WAV asset; yoksa TTS.
    final played = await _tryPlayForeground(path);
    if (played) {
      _unduckTimer =
          Timer(const Duration(seconds: 4), _restoreBackgroundVolume);
      return;
    }

    final speech = speechTextForAudioPath(path);
    if (speech != null) {
      try {
        await _tts.stop();
        await _tts.speak(speech);
        _unduckTimer =
            Timer(const Duration(seconds: 4), _restoreBackgroundVolume);
      } catch (e) {
        debugPrint('AudioService: TTS speak failed ($e)');
        _restoreBackgroundVolume();
      }
      return;
    }

    _restoreBackgroundVolume();
  }

  Future<bool> _tryPlayForeground(String path) async {
    try {
      await _fg.stop();
      await _fg.play(AssetSource(path));
      return true;
    } catch (e) {
      debugPrint('AudioService: letter asset unavailable $path ($e)');
      return false;
    }
  }

  @override
  Future<void> playSfx(String assetPath) async {
    if (!_soundEnabled) return;
    final path = _normalize(assetPath);
    try {
      await _sfx.stop();
      await _sfx.play(AssetSource(path));
    } catch (e) {
      debugPrint('AudioService: sfx unavailable $path ($e)');
    }
  }

  @override
  Future<void> playSuccess() => playSfx('audio/sfx/success.wav');

  @override
  Future<void> playSoftTap() => playSfx('audio/sfx/soft_tap.wav');

  @override
  Future<void> playReward() => playSfx('audio/sfx/reward.wav');

  @override
  Future<void> playSurahSnippet() async {
    if (!_soundEnabled) return;
    await _duckAndPlay('audio/sfx/surah_snippet.wav', isLetter: true);
  }

  Future<void> _duckAndPlay(String path, {required bool isLetter}) async {
    if (!_soundEnabled) return;
    _unduckTimer?.cancel();
    try {
      await _bg.setVolume(_duckedVolume);
    } catch (_) {}

    try {
      final player = isLetter ? _fg : _sfx;
      await player.stop();
      await player.play(AssetSource(path));
      _unduckTimer =
          Timer(const Duration(seconds: 4), _restoreBackgroundVolume);
    } catch (e) {
      debugPrint('AudioService: foreground unavailable $path ($e)');
      _restoreBackgroundVolume();
    }
  }

  void _restoreBackgroundVolume() {
    _unduckTimer?.cancel();
    if (_soundEnabled) {
      _bg.setVolume(_bgVolume);
    }
  }

  String _normalize(String path) {
    if (path.startsWith('assets/')) {
      return path.substring('assets/'.length);
    }
    return path;
  }

  @override
  Future<void> dispose() async {
    _unduckTimer?.cancel();
    await _fgCompleteSub?.cancel();
    try {
      await _tts.stop();
    } catch (_) {}
    await _bg.dispose();
    await _fg.dispose();
    await _sfx.dispose();
  }
}

/// Birim testler için sessiz motor.
class SilentAudioEngine implements AudioEngine {
  final List<String> playedLetters = [];
  bool _soundEnabled = true;

  @override
  bool get soundEnabled => _soundEnabled;

  @override
  set soundEnabled(bool value) => _soundEnabled = value;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> startBackgroundMusic() async {}

  @override
  Future<void> pauseBackground() async {}

  @override
  Future<void> resumeBackground() async {}

  @override
  Future<void> playLetterWithDuck(String assetPath) async {
    playedLetters.add(assetPath);
  }

  @override
  Future<void> playSfx(String assetPath) async {}

  @override
  Future<void> playSuccess() async {}

  @override
  Future<void> playSoftTap() async {}

  @override
  Future<void> playReward() async {}

  @override
  Future<void> playSurahSnippet() async {}

  @override
  Future<void> dispose() async {}
}

final audioServiceProvider = Provider<AudioEngine>((ref) {
  final service = AudioService();
  ref.onDispose(() => service.dispose());
  return service;
});

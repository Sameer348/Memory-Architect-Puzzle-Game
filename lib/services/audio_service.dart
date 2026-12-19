import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'local_storage_service.dart';

/// Every sound in assets/audio (synthesised by tool/generate_audio.dart).
enum Sfx { click, place, rotate, paint, remove, tick, whoosh, star, coin, complete, fail }

/// Sound effects and the music loop. Silent until [init] runs, so widget
/// tests never touch the audio plugin. The game works fully without audio.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  static const _voices = 2;
  final Map<Sfx, List<AudioPlayer>> _fx = {};
  final Map<Sfx, int> _next = {};
  AudioPlayer? _music;
  bool _ready = false;
  bool _foreground = true;

  LocalStorageService get _s => LocalStorageService.instance;
  double get _sfxVol => _s.muted ? 0 : _s.sfxVolume;
  double get _musicVol => _s.muted ? 0 : _s.musicVolume * 0.5;

  Future<void> init() async {
    if (_ready) return;
    try {
      // iOS ambient respects the silent switch; Android never steals focus.
      await AudioPlayer.global.setAudioContext(
        AudioContext(
          iOS: AudioContextIOS(category: AVAudioSessionCategory.ambient),
          android: const AudioContextAndroid(
            contentType: AndroidContentType.sonification,
            usageType: AndroidUsageType.game,
            audioFocus: AndroidAudioFocus.none,
          ),
        ),
      );
      for (final s in Sfx.values) {
        final players = <AudioPlayer>[];
        for (var i = 0; i < _voices; i++) {
          final p = AudioPlayer();
          await p.setPlayerMode(PlayerMode.lowLatency);
          await p.setReleaseMode(ReleaseMode.stop);
          await p.setSource(AssetSource('audio/${s.name}.wav'));
          players.add(p);
        }
        _fx[s] = players;
      }
      _ready = true;
      await refresh();
    } catch (e) {
      debugPrint('Audio unavailable: $e');
    }
  }

  void play(Sfx s) {
    final players = _fx[s];
    if (!_ready || players == null || _sfxVol == 0 || !_foreground) return;
    final i = _next[s] ?? 0;
    _next[s] = (i + 1) % players.length;
    final p = players[i];
    unawaited(p.stop().then((_) => p.setVolume(_sfxVol)).then((_) => p.resume()).catchError((_) {}));
  }

  Future<void> setForeground(bool fg) async {
    _foreground = fg;
    await refresh();
  }

  Future<void> refresh() async {
    if (!_ready) return;
    try {
      if (_musicVol == 0 || !_foreground) {
        await _music?.pause();
        return;
      }
      var m = _music;
      if (m == null) {
        m = _music = AudioPlayer();
        await m.setReleaseMode(ReleaseMode.loop);
        await m.setSource(AssetSource('audio/music.m4a'));
      }
      await m.setVolume(_musicVol);
      if (m.state != PlayerState.playing) await m.resume();
    } catch (e) {
      debugPrint('Music unavailable: $e');
    }
  }
}

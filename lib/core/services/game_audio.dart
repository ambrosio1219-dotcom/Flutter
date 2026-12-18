import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../models/song.dart';

/// 버튼·결과 효과음. 파일은 assets/audio/<이름>.wav.
enum Sfx { tap, coin, clear, gameOver }

/// 게임의 모든 소리: 드럼 패드, 노래, 효과음.
/// 테스트에서는 [SilentGameAudio]로 바꾼다.
abstract class GameAudio {
  /// 엔진을 켜고 드럼·효과음을 미리 불러 둔다.
  Future<void> init();

  /// [init]이 끝났는지 (실패해도 true, 그때는 소리 없이 진행).
  bool get isReady;

  void sfx(Sfx s);

  /// 패드 소리는 누르는 즉시 나야 하므로 가장 짧은 길로 낸다.
  void pad(Pad p, {double volume = 1});

  Future<void> loadSong(String asset);
  void startSong({double volume = 1});
  void pauseSong(bool paused);
  void stopSong();
  void setSongVolume(double volume);

  /// 지금 귀에 들리는 곡 위치(ms). 엔진이 모르면 null.
  double? heardSongMs();
}

/// SoLoud(miniaudio) 엔진. 안드로이드는 AAudio 저지연 경로를 쓴다.
class SoLoudGameAudio implements GameAudio {
  final _drums = <Pad, AudioSource>{};
  final _sfx = <Sfx, AudioSource>{};
  AudioSource? _song;
  String? _songAsset;
  SoundHandle? _songHandle;
  bool _ready = false;
  bool _ok = false;
  Future<void>? _initFuture;

  SoLoud get _s => SoLoud.instance;

  @override
  bool get isReady => _ready;

  @override
  Future<void> init() => _initFuture ??= _init();

  Future<void> _init() async {
    try {
      if (!_s.isInitialized) {
        // 큰 섞기 버퍼 + 작은 장치 주기: 누른 소리를 이미 섞어 둔 구간에 바로 끼워 넣는다.
        await _s.init(bufferSize: 2048, devicePeriodFrames: 256, renderAheadFrames: 2048, lowLatency: true);
      }
      _s.setMaxActiveVoiceCount(48);
      for (final p in Pad.values) {
        _drums[p] = await _s.loadAsset('assets/drums/${p.file}.wav');
      }
      for (final s in Sfx.values) {
        final name = s == Sfx.gameOver ? 'gameover' : s.name;
        _sfx[s] = await _s.loadAsset('assets/audio/$name.wav');
      }
      _ok = true;
    } catch (e) {
      debugPrint('소리 엔진을 켜지 못함: $e');
    } finally {
      _ready = true;
    }
  }

  void _guard(void Function() f) {
    if (!_ok) return;
    try {
      f();
    } catch (e) {
      debugPrint('소리 오류: $e');
    }
  }

  @override
  void sfx(Sfx s) => _guard(() {
        final src = _sfx[s];
        if (src != null) _s.play(src, volume: s == Sfx.tap ? 0.4 : 0.7);
      });

  @override
  void pad(Pad p, {double volume = 1}) => _guard(() {
        final src = _drums[p];
        if (src == null) return;
        // 같은 소리가 너무 기계적으로 들리지 않게 높이·크기를 아주 조금 흔든다.
        final jitter = (DateTime.now().microsecond % 100) / 100.0;
        final v = (volume * (0.92 + jitter * 0.08)).clamp(0.0, 1.0);
        final scale = 0.985 + jitter * 0.03;
        if (kIsWeb) {
          _s.play(src, volume: v, scale: scale);
        } else {
          _s.playScheduled(src, Duration.zero, volume: v, scale: scale);
        }
      });

  @override
  Future<void> loadSong(String asset) async {
    await init();
    if (!_ok || _songAsset == asset) return;
    stopSong();
    final old = _song;
    _song = null;
    _songAsset = null;
    if (old != null) {
      try {
        await _s.disposeSource(old);
      } catch (_) {}
    }
    try {
      _song = await _s.loadAsset(asset);
      _songAsset = asset;
    } catch (e) {
      debugPrint('노래를 불러오지 못함: $e');
    }
  }

  @override
  void startSong({double volume = 1}) => _guard(() {
        final src = _song;
        if (src == null) return;
        final h = _songHandle;
        if (h != null) unawaited(_s.stop(h));
        _songHandle = _s.play(src, volume: volume);
        _s.setProtectVoice(_songHandle!, true);
      });

  @override
  void pauseSong(bool paused) => _guard(() {
        final h = _songHandle;
        if (h != null && _s.getIsValidVoiceHandle(h)) _s.setPause(h, paused);
      });

  @override
  void stopSong() => _guard(() {
        final h = _songHandle;
        _songHandle = null;
        if (h != null) unawaited(_s.stop(h, fadeOut: const Duration(milliseconds: 120)));
      });

  @override
  void setSongVolume(double volume) => _guard(() {
        final h = _songHandle;
        if (h != null && _s.getIsValidVoiceHandle(h)) _s.setVolume(h, volume);
      });

  @override
  double? heardSongMs() {
    final h = _songHandle;
    if (!_ok || h == null) return null;
    try {
      if (!_s.getIsValidVoiceHandle(h)) return null;
      final pos = _s.getPosition(h).inMicroseconds / 1000.0;
      // 엔진이 섞은 위치에서, 스피커까지 가는 데 걸리는 시간을 뺀다.
      final lag = (_s.getOutputLatency() + _s.getHardwareOutputLatency()).inMicroseconds / 1000.0;
      return pos - lag;
    } catch (_) {
      return null;
    }
  }
}

/// 소리를 내지 않고 무엇을 불렀는지만 적어 둔다 (테스트용).
class SilentGameAudio implements GameAudio {
  final List<Sfx> played = [];
  final List<Pad> pads = [];
  String? loadedSong;
  bool songPlaying = false;
  bool songPaused = false;

  @override
  Future<void> init() async {}
  @override
  bool get isReady => true;
  @override
  void sfx(Sfx s) => played.add(s);
  @override
  void pad(Pad p, {double volume = 1}) => pads.add(p);
  @override
  Future<void> loadSong(String asset) async => loadedSong = asset;
  @override
  void startSong({double volume = 1}) => songPlaying = true;
  @override
  void pauseSong(bool paused) => songPaused = paused;
  @override
  void stopSong() => songPlaying = false;
  @override
  void setSongVolume(double volume) {}
  @override
  double? heardSongMs() => null;
}

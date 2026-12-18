import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// 배경 음악, 빗소리, 효과음. 소리를 못 내는 환경에서는 조용히 넘어간다.
class Sound {
  Sound._();
  static final Sound i = Sound._();

  static const tracks = [
    ('waves', 'Waves', 'HoliznaCC0'),
    ('summer_wind', 'Summer Wind', 'HoliznaCC0'),
    ('once_more_with_you', 'Once more with you', 'Loyalty Freak Music'),
  ];

  bool enabled = true;
  bool _ready = false;
  bool _starting = false;
  final Map<String, AudioSource> _sfx = {};
  AudioSource? _rain;
  SoundHandle? _rainHandle;
  SoundHandle? _bgmHandle;
  int track = 0;
  bool musicOn = true;

  /// 첫 터치 때 부른다 (웹은 사용자가 누른 뒤에만 소리를 낼 수 있다).
  Future<void> start() async {
    if (!enabled || _ready || _starting) return;
    _starting = true;
    try {
      await SoLoud.instance.init();
      for (final n in ['tap', 'ok', 'wrong', 'page', 'coin', 'coffee', 'purr', 'guitar', 'door', 'sleep']) {
        _sfx[n] = await SoLoud.instance.loadAsset('assets/sfx/$n.ogg');
      }
      _rain = await SoLoud.instance.loadAsset('assets/sfx/rain.ogg');
      _ready = true;
      _rainHandle = SoLoud.instance.play(_rain!, volume: .22, looping: true);
      await _playTrack();
    } catch (e) {
      debugPrint('소리 준비 실패: $e');
      enabled = false;
    } finally {
      _starting = false;
    }
  }

  Future<void> _playTrack() async {
    if (!_ready) return;
    if (_bgmHandle != null) {
      await SoLoud.instance.stop(_bgmHandle!);
      _bgmHandle = null;
    }
    if (!musicOn) return;
    try {
      final src = await SoLoud.instance.loadAsset('assets/music/${tracks[track].$1}.ogg');
      _bgmHandle = SoLoud.instance.play(src, volume: .32, looping: true);
    } catch (e) {
      debugPrint('음악 실패: $e');
    }
  }

  /// 라디오: 다음 곡, 마지막 곡 다음에는 끄기.
  Future<String> nextTrack() async {
    if (!musicOn) {
      musicOn = true;
      track = 0;
    } else if (track == tracks.length - 1) {
      musicOn = false;
    } else {
      track++;
    }
    await _playTrack();
    return musicOn ? '${tracks[track].$2} · ${tracks[track].$3}' : '음악 끔 (빗소리만)';
  }

  void play(String name, {double volume = .7}) {
    if (!_ready) return;
    final s = _sfx[name];
    if (s == null) return;
    SoLoud.instance.play(s, volume: volume);
  }

  void setRainVolume(double v) {
    if (!_ready || _rainHandle == null) return;
    SoLoud.instance.setVolume(_rainHandle!, v);
  }
}

import 'dart:math';
import 'dart:typed_data';

/// 기타 줄 소리를 직접 만든다 (카플러스-스트롱: 짧은 잡음을 되먹임으로 걸러 줄이 떨리는 소리를 낸다).
/// 녹음 파일 없이 음 높이마다 만들어서 쓴다. 저작권 걱정이 없고 용량도 0.
class GuitarSynth {
  static const int rate = 22050;

  /// 미디 음 번호 → 주파수.
  static double freq(int midi) => 440 * pow(2, (midi - 69) / 12).toDouble();

  /// 한 줄을 튕긴 소리 (16비트 모노 WAV). [muted]면 팜뮤트처럼 짧고 둔하게, [harmonic]이면 맑은 배음.
  static Uint8List pluck(
    int midi, {
    double seconds = 1.8,
    bool muted = false,
    bool harmonic = false,
    int seed = 1,
    double tone = .5,
  }) {
    final f = freq(harmonic ? midi + 12 : midi);
    final n = (rate * (muted ? .35 : seconds)).round();
    final period = max(2, (rate / f).round());
    final rnd = Random(seed * 7919 + midi);
    final buf = Float64List(period);
    for (var i = 0; i < period; i++) {
      // 처음 잡음을 살짝 걸러서 덜 날카롭게
      buf[i] = rnd.nextDouble() * 2 - 1;
    }
    if (harmonic) {
      // 배음은 맑은 사인에 가깝게
      for (var i = 0; i < period; i++) {
        buf[i] = sin(2 * pi * i / period) * .8 + buf[i] * .2;
      }
    }
    final out = Float64List(n);
    var idx = 0;
    final damp = muted ? .90 : (harmonic ? .998 : .993 + tone * .005);
    for (var i = 0; i < n; i++) {
      final next = (idx + 1) % period;
      final v = buf[idx];
      buf[idx] = (v + buf[next]) * .5 * damp;
      out[i] = v;
      idx = next;
    }
    // 몸통 울림: 아주 약한 저역 강조와 끝을 부드럽게
    var lp = 0.0;
    for (var i = 0; i < n; i++) {
      lp += (out[i] - lp) * (muted ? .25 : .35 + tone * .45);
      final fadeOut = i > n - 600 ? (n - i) / 600 : 1.0;
      final attack = i < 40 ? i / 40 : 1.0;
      out[i] = lp * fadeOut * attack;
    }
    return _wav(out);
  }

  /// 줄을 손으로 막고 긁은 '착' 소리 (뮤트 스트로크).
  static Uint8List scratch({int seed = 3}) {
    final n = (rate * .09).round();
    final rnd = Random(seed);
    final out = Float64List(n);
    var lp = 0.0;
    for (var i = 0; i < n; i++) {
      lp += ((rnd.nextDouble() * 2 - 1) - lp) * .3;
      out[i] = lp * pow(1 - i / n, 3) * .9;
    }
    return _wav(out);
  }

  static Uint8List _wav(Float64List s) {
    var peak = 1e-6;
    for (final v in s) {
      peak = max(peak, v.abs());
    }
    final k = .85 / peak;
    final data = ByteData(44 + s.length * 2);
    void str(int o, String t) {
      for (var i = 0; i < t.length; i++) {
        data.setUint8(o + i, t.codeUnitAt(i));
      }
    }

    str(0, 'RIFF');
    data.setUint32(4, 36 + s.length * 2, Endian.little);
    str(8, 'WAVE');
    str(12, 'fmt ');
    data.setUint32(16, 16, Endian.little);
    data.setUint16(20, 1, Endian.little);
    data.setUint16(22, 1, Endian.little);
    data.setUint32(24, rate, Endian.little);
    data.setUint32(28, rate * 2, Endian.little);
    data.setUint16(32, 2, Endian.little);
    data.setUint16(34, 16, Endian.little);
    str(36, 'data');
    data.setUint32(40, s.length * 2, Endian.little);
    for (var i = 0; i < s.length; i++) {
      data.setInt16(44 + i * 2, (s[i] * k * 32767).round().clamp(-32768, 32767), Endian.little);
    }
    return data.buffer.asUint8List();
  }
}

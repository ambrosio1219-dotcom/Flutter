/// 박자 맞추기: 메트로놈(assets/songs/metronome.ogg)에 맞춰 친 시각을 모아
/// 손이 소리보다 얼마나 늦는지(ms)를 구한다.
class Calibration {
  /// 메트로놈 파일의 박자: 1초부터 0.6초(100 BPM)마다 26번.
  static const firstBeatMs = 1000.0;
  static const beatMs = 600.0;
  static const beats = 26;
  static const lengthMs = 17000.0;

  /// 처음 몇 번은 손이 박자를 찾는 중이라 뺀다.
  static const warmUpBeats = 4;
  static const needTaps = 8;

  final List<double> offsets = [];

  void reset() => offsets.clear();

  /// [ms]에 쳤다 (곡 시계 기준). 가까운 박자와의 차이를 모은다.
  double? addTap(double ms) {
    final i = ((ms - firstBeatMs) / beatMs).round();
    if (i < warmUpBeats || i >= beats) return null;
    final d = ms - (firstBeatMs + i * beatMs);
    if (d.abs() > 250) return null;
    offsets.add(d);
    return d;
  }

  bool get enough => offsets.length >= needTaps;

  /// 가운데 값 (튀는 몇 번에 흔들리지 않게).
  int? get resultMs {
    if (!enough) return null;
    final s = [...offsets]..sort();
    final mid = s.length ~/ 2;
    final m = s.length.isOdd ? s[mid] : (s[mid - 1] + s[mid]) / 2;
    return m.round();
  }

  /// 친 박자들이 얼마나 고른지 (작을수록 믿을 만함).
  double get spreadMs {
    if (offsets.length < 2) return 0;
    final mean = offsets.reduce((a, b) => a + b) / offsets.length;
    var v = 0.0;
    for (final o in offsets) {
      v += (o - mean) * (o - mean);
    }
    return v == 0 ? 0 : _sqrt(v / offsets.length);
  }

  static double _sqrt(double x) {
    var r = x;
    for (var k = 0; k < 20; k++) {
      r = 0.5 * (r + x / r);
    }
    return r;
  }
}

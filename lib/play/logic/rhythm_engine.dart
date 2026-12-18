import '../../core/models/run_models.dart';
import '../../core/models/song.dart';

/// 판정 창 (ms). 노트 시각과 친 시각의 차이가 이 안이면 맞힌 것.
class JudgeWindows {
  static const perfect = 50.0;
  static const good = 110.0;
}

/// 판정 하나가 났을 때 화면·소리에 알리는 내용.
class HitEvent {
  const HitEvent(this.judgement, this.pad, this.offsetMs, this.combo);
  final Judgement judgement;
  final Pad pad;

  /// 친 시각 - 노트 시각 (−면 빨리, +면 늦게). 놓친 노트는 0.
  final double offsetMs;
  final int combo;
}

/// 판정·점수·콤보. 화면과 소리 없이 계산만 한다 (테스트하기 쉽게).
class RhythmEngine {
  RhythmEngine(List<Note> notes) : notes = List.unmodifiable(notes) {
    _judged = List.filled(notes.length, null);
    for (var i = 0; i < notes.length; i++) {
      _byPad[notes[i].pad.index].add(i);
    }
  }

  final List<Note> notes;
  late final List<Judgement?> _judged;
  final _byPad = List.generate(Pad.values.length, (_) => <int>[]);
  final _padCursor = List.filled(Pad.values.length, 0);
  int _missCursor = 0;

  int score = 0;
  int combo = 0;
  int maxCombo = 0;
  int perfect = 0;
  int good = 0;
  int miss = 0;

  int get judgedCount => perfect + good + miss;
  bool get allJudged => judgedCount >= notes.length;
  Judgement? judgementOf(int i) => _judged[i];
  int get lastNoteMs => notes.isEmpty ? 0 : notes.last.timeMs;

  /// 콤보가 쌓일수록 한 노트의 점수가 조금씩 커진다 (최대 2배).
  double get _multiplier => 1 + (combo ~/ 25).clamp(0, 4) * 0.25;

  /// 지나가 버린 노트를 놓침으로 처리한다.
  List<HitEvent> update(double nowMs) {
    final out = <HitEvent>[];
    while (_missCursor < notes.length) {
      final i = _missCursor;
      if (_judged[i] != null) {
        _missCursor++;
        continue;
      }
      if (notes[i].timeMs + JudgeWindows.good < nowMs) {
        _judged[i] = Judgement.miss;
        miss++;
        combo = 0;
        out.add(HitEvent(Judgement.miss, notes[i].pad, 0, 0));
        _missCursor++;
      } else {
        break;
      }
    }
    return out;
  }

  /// [pad]를 [hitMs]에 쳤다. 맞힌 노트가 없으면 null (빈 타격은 벌점 없음).
  HitEvent? hit(Pad pad, double hitMs) {
    final list = _byPad[pad.index];
    var c = _padCursor[pad.index];
    while (c < list.length && _judged[list[c]] != null) {
      c++;
    }
    _padCursor[pad.index] = c;
    // 판정 창 안에서 가장 가까운 아직 안 친 노트.
    int? bestIdx;
    var bestDiff = double.infinity;
    for (var k = c; k < list.length; k++) {
      final i = list[k];
      if (_judged[i] != null) continue;
      final d = hitMs - notes[i].timeMs;
      if (d < -JudgeWindows.good) break;
      if (d.abs() <= JudgeWindows.good && d.abs() < bestDiff) {
        bestDiff = d.abs();
        bestIdx = i;
      }
    }
    if (bestIdx == null) return null;
    final offset = hitMs - notes[bestIdx].timeMs;
    final j = offset.abs() <= JudgeWindows.perfect ? Judgement.perfect : Judgement.good;
    _judged[bestIdx] = j;
    combo++;
    if (combo > maxCombo) maxCombo = combo;
    if (j == Judgement.perfect) {
      perfect++;
      score += (300 * _multiplier).round();
    } else {
      good++;
      score += (100 * _multiplier).round();
    }
    return HitEvent(j, pad, offset, combo);
  }

  /// 남은 노트를 모두 놓침으로 치고 결과를 만든다.
  RunResult finish(RunSetup setup, {bool quit = false}) {
    if (!quit) update(double.infinity);
    return RunResult(
      setup: setup,
      score: score,
      perfect: perfect,
      good: good,
      miss: quit ? notes.length - perfect - good : miss,
      maxCombo: maxCombo,
      quit: quit,
    );
  }
}

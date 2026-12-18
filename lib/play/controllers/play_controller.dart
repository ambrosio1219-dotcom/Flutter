import 'package:flutter/foundation.dart';

import '../../core/controllers/feedback_controller.dart';
import '../../core/models/run_models.dart';
import '../../core/models/song.dart';
import '../../core/services/feedback_service.dart';
import '../logic/rhythm_engine.dart';
import '../logic/song_clock.dart';

enum PlayPhase { loading, countIn, playing, paused, finished }

/// 화면에 잠깐 보이는 효과 (판정 글자, 패드 불빛).
class HitFx {
  const HitFx(this.event, this.atMs);
  final HitEvent event;
  final double atMs;
}

/// 한 판: 곡 시계, 판정, 소리·진동을 묶는다. 화면은 이것만 보고 그린다.
class PlayController extends ChangeNotifier {
  PlayController({
    required this.setup,
    required List<Note> notes,
    required this.feedback,
    required this.onFinished,
    this.leadInMs = 2000,
  }) : engine = RhythmEngine(notes),
       clock = SongClock(startMs: -leadInMs.toDouble());

  final RunSetup setup;
  final RhythmEngine engine;
  final SongClock clock;
  final FeedbackController feedback;
  final void Function(RunResult result) onFinished;

  /// 곡이 시작되기 전 기다리는 시간 (3, 2, 1).
  final int leadInMs;

  PlayPhase phase = PlayPhase.loading;
  bool _songStarted = false;

  /// 패드마다 마지막으로 친 시각 (불빛용).
  final lastPadHit = List<double>.filled(Pad.values.length, -1e9);

  /// 최근 판정들 (글자·불꽃용). 오래된 것은 지운다.
  final List<HitFx> effects = [];
  HitFx? lastJudgement;

  double get nowMs => clock.nowMs;

  /// 손이 늦는 만큼 판정 시각을 당긴다.
  double get _offset => feedback.progress.state.latencyOffsetMs.toDouble();
  double get judgeNowMs => nowMs - _offset;

  /// 노트가 위에서 판정선까지 내려오는 시간.
  double get approachMs => 1500 / feedback.progress.state.noteSpeed;

  /// 끝나는 시각: 마지막 노트 뒤 3초 또는 곡 끝.
  double get endMs {
    final dur = setup.song.durationMs.toDouble();
    if (engine.notes.isEmpty) return dur;
    final byNotes = engine.lastNoteMs + 3000.0;
    return byNotes < dur ? byNotes : dur;
  }

  double get progress => (nowMs / endMs).clamp(0.0, 1.0);

  Future<void> load() async {
    await feedback.audio.loadSong(setup.song.audioAsset);
    if (phase == PlayPhase.loading) {
      phase = PlayPhase.countIn;
      notifyListeners();
    }
  }

  /// 프레임마다 부른다. [dtMs]: 지난 프레임부터 흐른 시간.
  void tick(double dtMs) {
    if (phase != PlayPhase.countIn && phase != PlayPhase.playing) return;
    // 한 번에 너무 크게 건너뛰지 않게 (앱이 잠깐 멈췄다 돌아온 경우).
    final dt = dtMs.clamp(0.0, 100.0);
    clock.tick(dt, audioMs: _songStarted ? feedback.audio.heardSongMs() : null);
    if (!_songStarted && nowMs >= 0) {
      _songStarted = true;
      phase = PlayPhase.playing;
      feedback.audio.startSong(volume: feedback.progress.state.musicVolume);
      clock.jumpTo(0);
    }
    for (final e in engine.update(judgeNowMs)) {
      _addFx(e);
    }
    effects.removeWhere((f) => nowMs - f.atMs > 600);
    if (_songStarted && nowMs >= endMs) {
      _finish();
      return;
    }
    notifyListeners();
  }

  void _addFx(HitEvent e) {
    final fx = HitFx(e, nowMs);
    effects.add(fx);
    lastJudgement = fx;
  }

  /// 패드를 눌렀다. 소리는 언제나 바로 난다.
  void hit(Pad pad) {
    if (phase == PlayPhase.paused || phase == PlayPhase.finished || phase == PlayPhase.loading) return;
    feedback.pad(pad);
    lastPadHit[pad.index] = nowMs;
    final e = engine.hit(pad, judgeNowMs);
    if (e != null) {
      _addFx(e);
      if (e.combo > 0 && e.combo % 50 == 0) {
        feedback.buzz(Buzz.medium);
      } else {
        feedback.buzz(e.judgement == Judgement.perfect ? Buzz.light : Buzz.tick);
      }
    } else {
      feedback.buzz(Buzz.tick);
    }
    notifyListeners();
  }

  void pause() {
    if (phase != PlayPhase.playing && phase != PlayPhase.countIn) return;
    phase = PlayPhase.paused;
    clock.paused = true;
    feedback.audio.pauseSong(true);
    notifyListeners();
  }

  void resume() {
    if (phase != PlayPhase.paused) return;
    phase = _songStarted ? PlayPhase.playing : PlayPhase.countIn;
    clock.paused = false;
    feedback.audio.pauseSong(false);
    notifyListeners();
  }

  void togglePause() => phase == PlayPhase.paused ? resume() : pause();

  /// 그만두기: 결과 없이 끝낸다.
  void quit() {
    if (phase == PlayPhase.finished) return;
    phase = PlayPhase.finished;
    feedback.audio.stopSong();
    notifyListeners();
  }

  void _finish() {
    if (phase == PlayPhase.finished) return;
    phase = PlayPhase.finished;
    feedback.audio.stopSong();
    notifyListeners();
    onFinished(engine.finish(setup));
  }

  /// 바로 끝내기 (테스트와 개발 확인용).
  void debugFinish() => _finish();

  @override
  void dispose() {
    if (phase != PlayPhase.finished) feedback.audio.stopSong();
    super.dispose();
  }
}

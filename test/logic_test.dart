import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hero_dash/core/controllers/progress_controller.dart';
import 'package:hero_dash/core/models/progress.dart';
import 'package:hero_dash/core/models/run_models.dart';
import 'package:hero_dash/core/models/song.dart';
import 'package:hero_dash/core/services/progress_service.dart';
import 'package:hero_dash/play/logic/rhythm_engine.dart';
import 'package:hero_dash/play/logic/song_clock.dart';
import 'package:hero_dash/settings/logic/calibration.dart';

const _song = Song(
  id: 't',
  title: 'T',
  artist: 'A',
  album: 'B',
  license: 'CC0',
  licenseUrl: '',
  source: '',
  mood: '',
  bpm: 120,
  durationMs: 60000,
  noteCounts: {},
);

RunResult _result({int perfect = 10, int good = 0, int miss = 0, bool quit = false, int score = 3000}) => RunResult(
  setup: const RunSetup(song: _song, difficulty: Difficulty.normal),
  score: score,
  perfect: perfect,
  good: good,
  miss: miss,
  maxCombo: perfect + good,
  quit: quit,
);

void main() {
  group('RhythmEngine', () {
    final notes = [
      const Note(1000, Pad.kick),
      const Note(1500, Pad.snare),
      const Note(2000, Pad.kick),
    ];

    test('판정: 50ms 안은 퍼펙트, 110ms 안은 굿', () {
      final e = RhythmEngine(notes);
      expect(e.hit(Pad.kick, 1030)!.judgement, Judgement.perfect);
      expect(e.hit(Pad.snare, 1590)!.judgement, Judgement.good);
      expect(e.combo, 2);
      expect(e.score, 400);
    });

    test('다른 패드나 먼 시각은 노트를 건드리지 않는다', () {
      final e = RhythmEngine(notes);
      expect(e.hit(Pad.hihat, 1000), isNull);
      expect(e.hit(Pad.kick, 1300), isNull);
      expect(e.combo, 0);
    });

    test('지나간 노트는 미스가 되고 콤보가 끊긴다', () {
      final e = RhythmEngine(notes);
      e.hit(Pad.kick, 1000);
      final missed = e.update(1700);
      expect(missed.single.judgement, Judgement.miss);
      expect(e.combo, 0);
      e.update(5000);
      expect(e.allJudged, isTrue);
      final r = e.finish(const RunSetup(song: _song, difficulty: Difficulty.easy));
      expect(r.perfect, 1);
      expect(r.miss, 2);
      expect(r.cleared, isFalse);
    });

    test('같은 패드는 가장 가까운 노트를 친다', () {
      final e = RhythmEngine([const Note(1000, Pad.kick), const Note(1100, Pad.kick)]);
      final h = e.hit(Pad.kick, 1090)!;
      expect(h.judgement, Judgement.perfect);
      expect(e.judgementOf(1), Judgement.perfect);
      expect(e.judgementOf(0), isNull);
    });

    test('콤보가 길수록 점수 배율이 오른다', () {
      final many = [for (var i = 0; i < 30; i++) Note(1000 + i * 200, Pad.snare)];
      final e = RhythmEngine(many);
      for (final n in many) {
        e.hit(Pad.snare, n.timeMs.toDouble());
      }
      expect(e.maxCombo, 30);
      expect(e.score, greaterThan(30 * 300));
    });
  });

  group('SongClock', () {
    test('프레임 시간으로 가고, 크게 어긋나면 바로 맞춘다', () {
      final c = SongClock(startMs: 0);
      c.tick(16);
      expect(c.nowMs, 16);
      c.tick(16, audioMs: 200);
      expect(c.nowMs, 200);
    });

    test('조금 어긋나면 천천히 맞춘다', () {
      final c = SongClock(startMs: 1000);
      c.tick(0, audioMs: 1040);
      expect(c.nowMs, closeTo(1003.2, 0.01));
    });

    test('멈추면 가지 않는다', () {
      final c = SongClock(startMs: 0)..paused = true;
      c.tick(500);
      expect(c.nowMs, 0);
    });
  });

  group('Calibration', () {
    test('늦게 친 만큼을 가운데 값으로 구한다', () {
      final c = Calibration();
      for (var i = 4; i < 14; i++) {
        c.addTap(Calibration.firstBeatMs + i * Calibration.beatMs + 80 + (i.isEven ? 5 : -5));
      }
      expect(c.enough, isTrue);
      expect(c.resultMs, 80);
      expect(c.spreadMs, closeTo(5, 0.01));
    });

    test('처음 박자와 너무 먼 탭은 뺀다', () {
      final c = Calibration();
      expect(c.addTap(Calibration.firstBeatMs), isNull);
      expect(c.addTap(Calibration.firstBeatMs + 5 * Calibration.beatMs + 290), isNull);
      expect(c.offsets, isEmpty);
    });
  });

  test('Chart.fromJson은 시각 순으로 정리하고 잘못된 패드는 뺀다', () {
    final c = Chart.fromJson({
      'easy': [
        [2000, 1],
        [1000, 2],
        [1500, 9],
      ],
    });
    expect(c.notesFor(Difficulty.easy).map((n) => n.timeMs), [1000, 2000]);
    expect(c.notesFor(Difficulty.easy).first.pad, Pad.kick);
    expect(c.notesFor(Difficulty.hard), isEmpty);
  });

  test('결과: 등급·클리어·풀콤보·보너스', () {
    expect(_result().rank, 'S');
    expect(_result().fullCombo, isTrue);
    expect(_result().clearBonus, 20 + 15 + 30);
    expect(_result(perfect: 5, good: 2, miss: 3).rank, 'D');
    expect(_result(perfect: 2, miss: 8).cleared, isFalse);
    expect(_result(quit: true).cleared, isFalse);
  });

  test('진행 상황은 저장했다 다시 읽어도 같다', () {
    const p = Progress(coins: 42, unlockedSongs: 4, latencyOffsetMs: 35, best: {
      't/normal': BestRecord(score: 9000, accuracy: 0.97, rank: 'S', fullCombo: true),
    });
    final back = Progress.fromJson(p.toJson());
    expect(back.coins, 42);
    expect(back.unlockedSongs, 4);
    expect(back.latencyOffsetMs, 35);
    expect(back.best['t/normal']!.fullCombo, isTrue);
  });

  test('클리어하면 다음 곡이 열리고 동전이 들어온다', () async {
    final p = ProgressController(service: MemoryProgressService());
    await p.initialize();
    expect(p.state.unlockedSongs, 3);
    final opened = p.claimReward(_result(), songIndex: 2, songCount: 8);
    expect(opened, 3);
    expect(p.state.unlockedSongs, 4);
    expect(p.state.coins, 3 + 65);
    expect(p.claimReward(_result(), songIndex: 0, songCount: 8), isNull);
    expect(p.claimReward(_result(perfect: 1, miss: 9), songIndex: 3, songCount: 8), isNull);
  });

  test('기록은 높은 점수만 남긴다', () async {
    final p = ProgressController(service: MemoryProgressService());
    await p.initialize();
    p.recordBest(_result(score: 5000));
    p.recordBest(_result(score: 3000, perfect: 5, miss: 1));
    expect(p.bestOf('t/normal')!.score, 5000);
    p.recordBest(_result(score: 9000, quit: true));
    expect(p.bestOf('t/normal')!.score, 5000);
  });

  test('실제 곡 파일: 모든 곡에 세 난이도 채보가 있고 곡 길이 안에 있다', () {
    final list = jsonDecode(File('assets/songs/songs.json').readAsStringSync()) as List;
    expect(list.length, greaterThanOrEqualTo(8));
    for (final raw in list) {
      final song = Song.fromJson((raw as Map).cast<String, dynamic>());
      expect(File(song.audioAsset).existsSync(), isTrue, reason: song.id);
      expect(song.license, isNotEmpty);
      final chart = Chart.fromJson((jsonDecode(File(song.chartAsset).readAsStringSync()) as Map).cast<String, dynamic>());
      var prev = 0;
      for (final d in Difficulty.values) {
        final notes = chart.notesFor(d);
        expect(notes.length, greaterThan(prev), reason: '${song.id} ${d.name}');
        expect(notes.length, song.noteCounts[d], reason: '${song.id} ${d.name}');
        expect(notes.last.timeMs, lessThan(song.durationMs));
        prev = notes.length;
      }
    }
    for (final p in Pad.values) {
      expect(File('assets/drums/${p.file}.wav').existsSync(), isTrue, reason: p.name);
    }
  });
}

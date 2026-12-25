import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/audio/guitar_synth.dart';
import 'package:dev_life/game/economy.dart';
import 'package:dev_life/game/guitar.dart';
import 'package:dev_life/model/progress.dart';
import 'package:dev_life/ui/guitar_view.dart';

void main() {
  test('가상 브랜드 기타는 첫 기타가 있어야 사고, 사면 바로 든다', () {
    final p = Progress()
      ..poorStart = true
      ..money = 1000;
    expect(cantBuy(p, shopItem('g_noeul')), contains('먼저'));
    buy(p, shopItem('f_guitar'));
    expect(p.guitar, 'f_guitar');
    expect(cantBuy(p, shopItem('g_noeul')), isNull);
    buy(p, shopItem('g_noeul'));
    expect(p.guitar, 'g_noeul');
    expect(owns(p, 'g_noeul'), isTrue);
    expect(guitarModel('g_noeul').bendRange, 3);
    final back = Progress.decode(p.encode());
    expect(back.guitar, 'g_noeul');
    for (final g in guitarModels) {
      expect(['펜더', '깁슨', '야마하', '테일러', '마틴', 'Fender', 'Gibson'].any((x) => g.brand.contains(x)), isFalse);
    }
  });

  test('줄 소리는 올바른 WAV 이고 음 높이가 맞다', () {
    final wav = GuitarSynth.pluck(45); // A2 110Hz
    final b = ByteData.sublistView(wav);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(b.getUint32(24, Endian.little), GuitarSynth.rate);
    final n = (wav.length - 44) ~/ 2;
    final s = [for (var i = 0; i < n; i++) b.getInt16(44 + i * 2, Endian.little).toDouble()];
    // 자기상관으로 주기 찾기
    final want = GuitarSynth.rate / GuitarSynth.freq(45);
    var best = 0, bestV = -1e18;
    for (var lag = 100; lag < 400; lag++) {
      var acc = 0.0;
      for (var i = 2000; i < 8000; i++) {
        acc += s[i] * s[i + lag];
      }
      if (acc > bestV) {
        bestV = acc;
        best = lag;
      }
    }
    expect((best - want).abs(), lessThan(4));
    expect(GuitarSynth.pluck(45, muted: true).length, lessThan(wav.length ~/ 3), reason: '팜뮤트는 짧다');
  });

  test('코드는 줄마다 음이 있고, 실력이 오르면 더 많은 코드가 열린다', () {
    expect(chordByName('C').notes, [48, 52, 55, 60, 64]);
    expect(chords.where((c) => c.level <= 0).length, 4);
    expect(chords.where((c) => c.level <= guitarLevel(200)).length, greaterThan(4));
    expect(guitarLevel(0), 0);
    expect(guitarLevel(xpForLevel(3)), 3);
  });

  test('박자 판정은 처음엔 느슨하다', () {
    expect(judgeStrum(want: 'C', held: 'C', offsetSec: .25, level: 0), 2);
    expect(judgeStrum(want: 'C', held: 'C', offsetSec: .25, level: 6), 1);
    expect(judgeStrum(want: 'C', held: 'G', offsetSec: 0, level: 0), 0);
  });

  testWidgets('연습곡을 박에 맞춰 치면 점수와 실력이 오른다', (tester) async {
    tester.view.physicalSize = const Size(720, 1440);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    int? gained;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(width: 360, height: 720, child: GuitarView(xp: 0, onClose: (s, x, _, _) => gained = x)),
      ),
    );
    await tester.tap(find.text('연습곡'));
    await tester.pump();
    await tester.tap(find.textContaining('빗소리 루프'));
    await tester.pump();
    final st = tester.state<GuitarViewState>(find.byType(GuitarView));
    final song = st.song!;
    // 세는 박이 끝날 때까지
    st.advanceForTest(4 * song.beatSec);
    for (var beat = 0; beat < song.beats; beat++) {
      st.held = song.chordAt(beat);
      st.strumForTest();
      st.advanceForTest(song.beatSec);
    }
    st.advanceForTest(1);
    await tester.pump();
    expect(st.song, isNull);
    expect(st.note, contains('끝'));
    expect(st.xpGain, greaterThan(3));
    await tester.tap(find.text('내려놓기'));
    expect(gained, st.xpGain);
  });

  testWidgets('지판 위 손가락으로 밴딩·슬라이드·해머링·풀링오프를 한다', (tester) async {
    tester.view.physicalSize = const Size(720, 1440);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    Set<String>? techs;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(width: 360, height: 720, child: GuitarView(xp: 0, onClose: (_, _, _, t) => techs = t)),
      ),
    );
    await tester.tap(find.text('리프'));
    await tester.pump();
    Offset at(int s, int f) => Offset(
      (GuitarViewState.fretX(f) + GuitarViewState.fretX(f - 1)) / 2,
      GuitarViewState.stringY(s, GuitarViewState.neck),
    );
    // 밴딩: 짚고 위로 밀기
    var g = await tester.startGesture(at(2, 3));
    await tester.pump();
    await g.moveBy(const Offset(0, -6));
    await g.moveBy(const Offset(0, -14));
    await tester.pump();
    await g.up();
    // 슬라이드: 짚고 옆으로 끌기
    g = await tester.startGesture(at(3, 2));
    await g.moveTo(at(3, 4) + const Offset(0, 2));
    await tester.pump();
    await g.up();
    // 해머링과 풀링오프: 낮은 자리를 짚고 울리는 동안 높은 자리를 두드렸다 떼기
    final low = await tester.startGesture(at(1, 2));
    await tester.pump(const Duration(milliseconds: 100));
    final high = await tester.startGesture(at(1, 4));
    await tester.pump(const Duration(milliseconds: 100));
    await high.up();
    await tester.pump();
    await low.up();
    await tester.pump();
    await tester.tap(find.text('내려놓기'));
    expect(techs, containsAll(['bend', 'slide', 'hammer', 'pull', 'tap']));
  });
}

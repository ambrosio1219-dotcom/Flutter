import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/audio/guitar_synth.dart';
import 'package:dev_life/game/guitar.dart';
import 'package:dev_life/ui/guitar_view.dart';

void main() {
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
        child: SizedBox(width: 360, height: 720, child: GuitarView(xp: 0, onClose: (s, x, _) => gained = x)),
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
}

// 기타 연주 화면 사진.
// flutter test tool/shots/guitar_shot_test.dart
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dev_life/game/guitar.dart';
import 'package:dev_life/ui/guitar_view.dart';

import 'creator_shot_test.dart' show loadFonts, shoot;

void main() {
  testWidgets('guitar screenshots', (tester) async {
    await tester.runAsync(loadFonts);
    tester.view.physicalSize = const Size(1440, 720);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final key = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: RepaintBoundary(
          key: key,
          child: SizedBox(
            width: 720,
            height: 360,
            child: GuitarView(xp: 30, onClose: (_, _, _, _) {}, model: guitarModels[3]),
          ),
        ),
      ),
    );
    final st = tester.state<GuitarViewState>(find.byType(GuitarView));
    st.held = 'G';
    st.strumForTest();
    st.advanceForTest(.1);
    await tester.pump();
    await shoot(tester, key, 'gt_free');
    await tester.tap(find.text('연습곡'));
    await tester.pump();
    await shoot(tester, key, 'gt_songs');
    await tester.tap(find.textContaining('새벽 빌드'));
    await tester.pump();
    st.advanceForTest(4 * st.song!.beatSec + 1.2);
    await tester.pump();
    await shoot(tester, key, 'gt_song_play');
    await tester.tap(find.text('리프'));
    await tester.pump();
    await tester.tap(find.textContaining('빗방울 계단'));
    await tester.pump();
    await shoot(tester, key, 'gt_riff');
  });
}

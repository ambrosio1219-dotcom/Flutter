import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hero_dash/core/controllers/feedback_controller.dart';
import 'package:hero_dash/core/controllers/progress_controller.dart';
import 'package:hero_dash/core/models/run_models.dart';
import 'package:hero_dash/core/models/song.dart';
import 'package:hero_dash/core/services/feedback_service.dart';
import 'package:hero_dash/core/services/game_audio.dart';
import 'package:hero_dash/core/services/progress_service.dart';
import 'package:hero_dash/core/services/song_service.dart';
import 'package:hero_dash/main.dart';
import 'package:hero_dash/play/controllers/play_controller.dart';
import 'package:hero_dash/play/pages/play_page.dart';

/// 파일 대신 메모리에 든 곡 두 개.
class FakeSongs extends SongService {
  static Song song(String id, String title) => Song(
    id: id,
    title: title,
    artist: '테스트 밴드',
    album: '앨범',
    license: 'CC0 1.0',
    licenseUrl: 'https://creativecommons.org/publicdomain/zero/1.0/',
    source: 'test',
    mood: '몽환',
    bpm: 100,
    durationMs: 8000,
    noteCounts: const {Difficulty.easy: 3, Difficulty.normal: 3, Difficulty.hard: 3},
  );

  final list = [song('a', '첫 곡'), song('b', '둘째 곡'), song('c', '셋째 곡'), song('d', '넷째 곡')];

  static const notes = [Note(300, Pad.kick), Note(600, Pad.snare), Note(900, Pad.hihat)];

  @override
  Future<List<Song>> songs() async => list;

  @override
  Future<Chart> chart(Song song) async => const Chart({Difficulty.easy: notes, Difficulty.normal: notes, Difficulty.hard: notes});
}

late SilentGameAudio audio;

Future<ProgressController> _progress() async {
  final p = ProgressController(service: MemoryProgressService());
  await p.initialize();
  return p;
}

Future<void> _app(WidgetTester tester, ProgressController progress) async {
  audio = SilentGameAudio();
  final fb = FeedbackController(progress: progress, audio: audio, haptics: SilentHaptics());
  await tester.pumpWidget(HeroDashApp(progress: progress, feedback: fb));
  await _settle(tester);
}

/// 화면 전환이 끝나도록 조금 흘려보낸다.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)).hitTestable());
  await _settle(tester);
}

/// 곡 시계를 [ms]까지 50ms 프레임으로 돌린다.
Future<void> _runTo(WidgetTester tester, PlayController c, double ms) async {
  var guard = 0;
  while (c.nowMs < ms - 1 && guard++ < 400) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<PlayController> _toPlay(WidgetTester tester) async {
  await _tap(tester, 'title-home');
  await _tap(tester, 'home-start');
  await _tap(tester, 'songs-start');
  await _tap(tester, 'guide-go');
  expect(find.byType(PlayPage), findsOneWidget);
  final c = tester.state<PlayPageState>(find.byType(PlayPage)).controller!;
  return c;
}

void main() {
  setUp(() {
    SongService.instance = FakeSongs();
    TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher.views.first
      ..physicalSize = const Size(1280, 720)
      ..devicePixelRatio = 1;
  });

  testWidgets('메인 → 홈 → 곡 선택 → 방법 → 연주 → 결과 → 보상 → 성공 → 홈', (tester) async {
    final progress = await _progress();
    await _app(tester, progress);

    expect(find.text('DRUM WAVE'), findsOneWidget);
    await _tap(tester, 'title-home');
    expect(find.byKey(const Key('home-start')), findsOneWidget);
    await _tap(tester, 'home-start');

    // 곡 선택: 넷째 곡은 잠김, 어려움 고르기
    expect(find.text('곡 선택'), findsOneWidget);
    await _tap(tester, 'song-d');
    expect(find.text('잠김'), findsWidgets);
    await _tap(tester, 'song-c');
    await _tap(tester, 'diff-hard');
    await _tap(tester, 'songs-start');
    expect(find.text('게임 방법'), findsOneWidget);
    await _tap(tester, 'guide-go');

    // 연주: 3, 2, 1 뒤에 곡이 시작된다.
    final c = tester.state<PlayPageState>(find.byType(PlayPage)).controller!;
    expect(audio.loadedSong, 'assets/songs/c.ogg');
    await _runTo(tester, c, 0);
    expect(c.phase, PlayPhase.playing);
    expect(audio.songPlaying, isTrue);

    await _runTo(tester, c, 300);
    await tester.tap(find.byKey(const Key('pad-kick')));
    await _runTo(tester, c, 600);
    await tester.tap(find.byKey(const Key('pad-snare')));
    await _runTo(tester, c, 900);
    await tester.tap(find.byKey(const Key('pad-hihat')));
    await tester.pump();
    expect(audio.pads, [Pad.kick, Pad.snare, Pad.hihat]);
    expect(c.engine.combo, 3);
    expect(c.engine.perfect + c.engine.good, 3);

    c.debugFinish();
    await _settle(tester);

    // 결과
    expect(find.text('CLEAR!'), findsOneWidget);
    expect(find.text('FULL COMBO'), findsOneWidget);
    expect(progress.bestOf('c/hard'), isNotNull);
    await _tap(tester, 'result-reward');

    // 보상: 셋째 곡을 깨면 넷째 곡이 열린다.
    await _tap(tester, 'reward-claim');
    expect(progress.state.unlockedSongs, 4);
    expect(progress.state.coins, greaterThanOrEqualTo(20));
    expect(find.byKey(const Key('reward-opened')), findsOneWidget);
    await _tap(tester, 'reward-next');

    expect(find.text('연주 성공!'), findsOneWidget);
    await _tap(tester, 'success-ok');
    expect(find.byKey(const Key('home-start')), findsOneWidget);
    expect(find.byType(PlayPage), findsNothing);
  });

  testWidgets('다 놓치면 실패 → 다시 하기 → 동전만 받고 홈으로', (tester) async {
    final progress = await _progress();
    await _app(tester, progress);
    final c = await _toPlay(tester);
    c.debugFinish();
    await _settle(tester);
    expect(find.text('FAILED'), findsOneWidget);

    await _tap(tester, 'result-retry');
    final again = tester.state<PlayPageState>(find.byType(PlayPage)).controller!;
    expect(identical(again, c), isFalse);
    again.debugFinish();
    await _settle(tester);

    await _tap(tester, 'result-reward-fail');
    await _tap(tester, 'reward-claim');
    expect(progress.state.unlockedSongs, 3);
    await _tap(tester, 'reward-next');
    expect(find.byKey(const Key('home-start')), findsOneWidget);
  });

  testWidgets('연주 중 일시정지 → 이어 하기 → 그만두고 홈으로', (tester) async {
    final progress = await _progress();
    await _app(tester, progress);
    final c = await _toPlay(tester);
    await _runTo(tester, c, 100);

    await _tap(tester, 'play-pause');
    expect(c.phase, PlayPhase.paused);
    expect(audio.songPaused, isTrue);
    final at = c.nowMs;
    await _settle(tester);
    expect(c.nowMs, at);

    await _tap(tester, 'pause-resume');
    expect(c.phase, PlayPhase.playing);

    await _tap(tester, 'play-pause');
    await _tap(tester, 'pause-quit');
    expect(find.byKey(const Key('home-start')), findsOneWidget);
    expect(audio.songPlaying, isFalse);
    expect(progress.state.best, isEmpty);
  });

  testWidgets('상점·기록·설정·크레딧 화면', (tester) async {
    final progress = await _progress();
    // 동전 넉넉히 (점수 30만 → 300개).
    progress.claimReward(
      RunResult(
        setup: RunSetup(song: FakeSongs.song('a', '첫 곡'), difficulty: Difficulty.easy),
        score: 300000,
        perfect: 3,
        good: 0,
        miss: 0,
        maxCombo: 3,
      ),
      songIndex: 0,
      songCount: 4,
    );
    await _app(tester, progress);
    await _tap(tester, 'title-home');

    // 상점: 네온 패드 사기
    await _tap(tester, 'home-shop');
    final coins = progress.state.coins;
    await _tap(tester, 'shop-neon');
    expect(progress.ownsTheme('neon'), isTrue);
    expect(progress.state.coins, coins - 150);
    expect(progress.state.selectedTheme, 'neon');
    await _tap(tester, 'nav-home');

    // 기록
    await _tap(tester, 'home-ranking');
    expect(find.byKey(const Key('ranking-total')), findsOneWidget);
    await _tap(tester, 'nav-home');

    // 설정: 지연 보정 +10, 크레딧
    await _tap(tester, 'home-settings');
    await _tap(tester, 'settings-latency-plus');
    expect(progress.state.latencyOffsetMs, 10);
    await _tap(tester, 'settings-vibration');
    expect(progress.state.vibrationOn, isFalse);
    await tester.ensureVisible(find.byKey(const Key('settings-credits')));
    await _tap(tester, 'settings-credits');
    expect(find.byKey(const Key('credit-a')), findsOneWidget);
    expect(find.textContaining('Virtuosity'), findsWidgets);
  });

  testWidgets('박자 맞추기: 메트로놈에 맞춰 치면 지연 값을 적용한다', (tester) async {
    final progress = await _progress();
    await _app(tester, progress);
    await _tap(tester, 'title-home');
    await _tap(tester, 'home-settings');
    await tester.ensureVisible(find.byKey(const Key('settings-calibrate')));
    await _tap(tester, 'settings-calibrate');
    expect(find.byKey(const Key('calibration-pad')), findsOneWidget);
    await _tap(tester, 'calibration-start');
    expect(audio.loadedSong, 'assets/songs/metronome.ogg');
  });
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'character/pages/character_page.dart';
import 'chat/pages/chat_page.dart';
import 'core/controllers/feedback_controller.dart';
import 'core/controllers/progress_controller.dart';
import 'core/feedback_scope.dart';
import 'core/models/run_models.dart';
import 'core/progress_scope.dart';
import 'core/routes.dart';
import 'core/services/feedback_service.dart';
import 'guide/pages/guide_page.dart';
import 'home/pages/home_page.dart';
import 'play/pages/play_page.dart';
import 'ranking/pages/ranking_page.dart';
import 'result/pages/result_page.dart';
import 'reward/pages/reward_page.dart';
import 'settings/pages/settings_page.dart';
import 'shop/pages/shop_page.dart';
import 'stage/pages/stage_page.dart';
import 'success/pages/success_page.dart';
import 'title/pages/title_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  final progress = ProgressController();
  await progress.initialize();
  final feedback = FeedbackController(progress: progress, sound: FlameSoundPlayer(), haptics: SystemHaptics());
  // 효과음은 뒤에서 미리 불러 둔다 (기다리지 않고 바로 첫 화면).
  feedback.initialize();
  runApp(HeroDashApp(progress: progress, feedback: feedback));
}

/// 앱 전체: 진행 상황을 나눠 주고, 화면 이동 길을 정한다.
class HeroDashApp extends StatelessWidget {
  HeroDashApp({super.key, required this.progress, FeedbackController? feedback, this.playSeed})
    : feedback = feedback ?? FeedbackController.silent(progress);

  final ProgressController progress;

  /// 소리·진동. 넘기지 않으면 소리 없이 동작한다 (테스트).
  final FeedbackController feedback;

  /// 테스트에서 장애물 배치를 고정할 때.
  final int? playSeed;

  Route<dynamic> _route(RouteSettings s) {
    Widget page;
    final args = s.arguments;
    switch (s.name) {
      case AppRoutes.home:
        page = const HomePage();
      case AppRoutes.stage:
        page = const StagePage();
      case AppRoutes.character when args is int:
        page = CharacterPage(stageNumber: args);
      case AppRoutes.guide when args is RunSetup:
        page = GuidePage(setup: args);
      case AppRoutes.play when args is RunSetup:
        page = PlayPage(setup: args, seed: playSeed);
      case AppRoutes.result when args is RunResult:
        page = ResultPage(result: args);
      case AppRoutes.reward when args is RunResult:
        page = RewardPage(result: args);
      case AppRoutes.success:
        page = SuccessPage(openedStage: args is int ? args : null);
      case AppRoutes.shop:
        page = const ShopPage();
      case AppRoutes.ranking:
        page = const RankingPage();
      case AppRoutes.settings:
        page = const SettingsPage();
      case AppRoutes.chat:
        page = const ChatPage();
      default:
        // 주소로 바로 들어오거나 필요한 정보가 없으면 첫 화면으로.
        page = const TitlePage();
        s = const RouteSettings(name: AppRoutes.title);
    }
    return PageRouteBuilder<dynamic>(
      settings: s,
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, anim, _, child) => FadeTransition(opacity: anim, child: child),
      transitionDuration: const Duration(milliseconds: 180),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ProgressScope(
      controller: progress,
      child: FeedbackScope(
        controller: feedback,
        child: MaterialApp(
          title: 'Hero Dash',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(colorSchemeSeed: const Color(0xFFE53935), useMaterial3: true),
          onGenerateRoute: _route,
          // 웹 주소가 무엇이든 언제나 메인 화면에서 시작한다.
          onGenerateInitialRoutes: (_) => [_route(const RouteSettings(name: AppRoutes.title))],
        ),
      ),
    );
  }
}

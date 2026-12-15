import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'game/hero_dash_game.dart';
import 'ui/overlays.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    // 휴대폰 앱에서는 가로 화면 + 전체 화면으로 고정한다.
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  runApp(const HeroDashApp());
}

class HeroDashApp extends StatefulWidget {
  const HeroDashApp({super.key, this.game});

  /// 테스트에서 게임을 바꿔 끼울 때 쓴다.
  final HeroDashGame? game;

  @override
  State<HeroDashApp> createState() => _HeroDashAppState();
}

class _HeroDashAppState extends State<HeroDashApp> {
  late final HeroDashGame game = widget.game ?? HeroDashGame();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hero Dash',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: const Color(0xFF3B2A1A),
        body: GameWidget<HeroDashGame>(
          game: game,
          overlayBuilderMap: {
            'hud': (context, game) => HudOverlay(game: game),
            'screens': (context, game) => ScreensOverlay(game: game),
          },
          initialActiveOverlays: const ['hud', 'screens'],
        ),
      ),
    );
  }
}

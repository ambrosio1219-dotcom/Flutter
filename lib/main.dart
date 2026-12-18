import 'package:flutter/widgets.dart';

import 'game/game_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupSystemUi();
  runApp(const DevLifeApp());
}

class DevLifeApp extends StatelessWidget {
  const DevLifeApp({super.key, this.audio = true});
  final bool audio;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      title: '개발자 키우기',
      color: const Color(0xff1c1826),
      debugShowCheckedModeBanner: false,
      textStyle: const TextStyle(fontFamily: 'Galmuri'),
      pageRouteBuilder: <T>(RouteSettings settings, WidgetBuilder builder) =>
          PageRouteBuilder<T>(settings: settings, pageBuilder: (context, _, _) => builder(context)),
      home: GameScreen(audio: audio),
    );
  }
}

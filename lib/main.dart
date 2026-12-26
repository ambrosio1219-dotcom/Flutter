import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';

import 'game/game_screen.dart';
import 'game/iso_painter.dart' show IsoPen;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  setupSystemUi();
  // 웹에서는 화면 읽기용 정보를 늘 켜 둔다 (캔버스 게임이라 이게 없으면 버튼을 못 찾는다).
  if (kIsWeb) SemanticsBinding.instance.ensureSemantics();
  // 성능 비교용: 주소 끝에 ?hd=0 을 붙이면 예전 그림으로 그린다.
  if (Uri.base.queryParameters['hd'] == '0') IsoPen.hd = false;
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

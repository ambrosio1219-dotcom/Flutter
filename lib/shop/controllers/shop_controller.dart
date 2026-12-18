import 'package:flutter/foundation.dart';

import '../../core/controllers/progress_controller.dart';
import '../../core/models/pad_theme.dart';

/// 상점: 게임 동전으로 패드 색을 산다 (진짜 돈 결제 없음).
class ShopController extends ChangeNotifier {
  ShopController(this._progress);
  final ProgressController _progress;
  String? message;

  List<PadTheme> get themes => PadTheme.all;
  int get coins => _progress.state.coins;
  bool owns(PadTheme t) => _progress.ownsTheme(t.id);
  bool isSelected(PadTheme t) => _progress.state.selectedTheme == t.id;

  void initialize() => _progress.addListener(notifyListeners);

  void tap(PadTheme t) {
    if (owns(t)) {
      _progress.selectTheme(t.id);
      message = '${t.name}(으)로 바꿨어요';
    } else if (_progress.buyTheme(t)) {
      message = '${t.name}을(를) 샀어요!';
    } else {
      message = '동전이 ${t.price - coins}개 모자라요';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _progress.removeListener(notifyListeners);
    super.dispose();
  }
}

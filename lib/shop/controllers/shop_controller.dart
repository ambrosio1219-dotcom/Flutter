import 'package:flutter/foundation.dart';

import '../../core/controllers/progress_controller.dart';
import '../../core/models/skin.dart';

/// 상점: 게임 동전으로 캐릭터를 산다 (진짜 돈 결제 없음).
class ShopController extends ChangeNotifier {
  ShopController(this._progress);
  final ProgressController _progress;
  String? message;

  List<Skin> get skins => Skin.all;
  int get coins => _progress.state.coins;
  bool owns(Skin s) => _progress.ownsSkin(s.id);
  bool isSelected(Skin s) => _progress.state.selectedSkin == s.id;

  void initialize() => _progress.addListener(notifyListeners);

  void tap(Skin s) {
    if (owns(s)) {
      _progress.selectSkin(s.id);
      message = '${s.name}(으)로 바꿨어요';
    } else if (_progress.buySkin(s)) {
      message = '${s.name}을(를) 샀어요!';
    } else {
      message = '동전이 ${s.price - coins}개 모자라요';
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _progress.removeListener(notifyListeners);
    super.dispose();
  }
}

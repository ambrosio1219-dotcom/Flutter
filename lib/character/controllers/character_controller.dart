import 'package:flutter/foundation.dart';

import '../../core/controllers/progress_controller.dart';
import '../../core/models/run_models.dart';
import '../../core/models/skin.dart';

/// 캐릭터 고르기: 가진 옷 중에서 하나.
class CharacterController extends ChangeNotifier {
  CharacterController(this._progress, this.stageNumber);
  final ProgressController _progress;
  final int stageNumber;

  List<Skin> get owned => Skin.all.where((s) => _progress.ownsSkin(s.id)).toList();
  String get selected => _progress.state.selectedSkin;

  void initialize() => _progress.addListener(notifyListeners);

  void select(Skin s) => _progress.selectSkin(s.id);

  RunSetup get setup => RunSetup(stageNumber: stageNumber, skinId: selected);

  @override
  void dispose() {
    _progress.removeListener(notifyListeners);
    super.dispose();
  }
}

import 'package:flutter/widgets.dart';

import 'controllers/progress_controller.dart';

/// 화면 어디서든 ProgressScope.of(context)로 진행 상황을 꺼내 쓴다.
class ProgressScope extends InheritedNotifier<ProgressController> {
  const ProgressScope({super.key, required ProgressController controller, required super.child})
      : super(notifier: controller);

  static ProgressController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ProgressScope>();
    assert(scope != null, 'ProgressScope가 위에 없어요');
    return scope!.notifier!;
  }

  /// 다시 그리기를 구독하지 않고 꺼낸다 (버튼 눌렀을 때, initState 등).
  static ProgressController read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<ProgressScope>();
    assert(scope != null, 'ProgressScope가 위에 없어요');
    return scope!.notifier!;
  }
}

import 'package:flutter/widgets.dart';

import 'controllers/feedback_controller.dart';

/// 화면 어디서나 소리·진동을 낼 수 있게 나눠 준다.
class FeedbackScope extends InheritedWidget {
  const FeedbackScope({super.key, required this.controller, required super.child});

  final FeedbackController controller;

  /// 없으면 null (소리 없이 동작).
  static FeedbackController? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<FeedbackScope>()?.controller;

  @override
  bool updateShouldNotify(FeedbackScope oldWidget) => controller != oldWidget.controller;
}

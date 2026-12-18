import 'dart:ui';

import 'song.dart';

/// 패드 색 묶음. 상점에서 동전으로 산다.
class PadTheme {
  const PadTheme({required this.id, required this.name, required this.colors, required this.price});

  final String id;
  final String name;

  /// 패드 순서(하이햇, 스네어, 킥, 하이탐, 로우탐, 심벌)대로.
  final List<Color> colors;
  final int price;

  Color colorOf(Pad p) => colors[p.index % colors.length];

  static const defaultTheme = PadTheme(
    id: 'wave',
    name: '새벽 파도',
    colors: [Color(0xFF7DD3FC), Color(0xFFF9A8D4), Color(0xFFFDE68A), Color(0xFFA7F3D0), Color(0xFFC4B5FD), Color(0xFFFDBA74)],
    price: 0,
  );

  static const all = [
    defaultTheme,
    PadTheme(
      id: 'neon',
      name: '네온 밤거리',
      colors: [Color(0xFF22D3EE), Color(0xFFF472B6), Color(0xFFA3E635), Color(0xFFFACC15), Color(0xFF818CF8), Color(0xFFFB7185)],
      price: 150,
    ),
    PadTheme(
      id: 'sunset',
      name: '노을 바다',
      colors: [Color(0xFFFFD6A5), Color(0xFFFF9F9F), Color(0xFFFFC75F), Color(0xFFF59E8B), Color(0xFFE38FB8), Color(0xFFFFF1A8)],
      price: 300,
    ),
    PadTheme(
      id: 'mono',
      name: '흑백 필름',
      colors: [Color(0xFFF5F5F5), Color(0xFFD4D4D4), Color(0xFFFFFFFF), Color(0xFFBDBDBD), Color(0xFFA3A3A3), Color(0xFFE5E5E5)],
      price: 500,
    ),
  ];

  static PadTheme byId(String id) => all.firstWhere((t) => t.id == id, orElse: () => all.first);
}

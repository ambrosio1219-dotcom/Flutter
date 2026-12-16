import 'dart:ui';

/// 주인공 옷(캐릭터). 상점에서 동전으로 산다.
class Skin {
  const Skin({
    required this.id,
    required this.name,
    required this.body,
    required this.cape,
    required this.band,
    required this.price,
  });

  final String id;
  final String name;
  final Color body;
  final Color cape;
  final Color band;
  final int price;

  static const defaultSkin = Skin(id: 'red', name: '레드 히어로', body: Color(0xFFE53935), cape: Color(0xFF1E3A8A), band: Color(0xFFFFC107), price: 0);

  static const all = [
    defaultSkin,
    Skin(id: 'ninja', name: '블루 닌자', body: Color(0xFF1565C0), cape: Color(0xFF263238), band: Color(0xFFE0E0E0), price: 100),
    Skin(id: 'ranger', name: '그린 레인저', body: Color(0xFF2E7D32), cape: Color(0xFFF9A825), band: Color(0xFF6D4C41), price: 200),
    Skin(id: 'royal', name: '골드 기사', body: Color(0xFFF9A825), cape: Color(0xFF6A1B9A), band: Color(0xFFD32F2F), price: 400),
  ];

  static Skin byId(String id) => all.firstWhere((s) => s.id == id, orElse: () => all.first);
}

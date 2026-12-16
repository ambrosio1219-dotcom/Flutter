/// 기기에 저장하는 진행 상황.
class Progress {
  const Progress({
    this.coins = 0,
    this.ownedSkins = const {'red'},
    this.selectedSkin = 'red',
    this.unlockedStage = 1,
    this.bestByStage = const {},
    this.soundOn = true,
    this.vibrationOn = true,
  });

  final int coins;
  final Set<String> ownedSkins;
  final String selectedSkin;

  /// 이 번호까지의 스테이지를 할 수 있다.
  final int unlockedStage;
  final Map<int, int> bestByStage;
  final bool soundOn;
  final bool vibrationOn;

  int get bestOverall => bestByStage.values.fold(0, (a, b) => a > b ? a : b);

  Progress copyWith({
    int? coins,
    Set<String>? ownedSkins,
    String? selectedSkin,
    int? unlockedStage,
    Map<int, int>? bestByStage,
    bool? soundOn,
    bool? vibrationOn,
  }) {
    return Progress(
      coins: coins ?? this.coins,
      ownedSkins: ownedSkins ?? this.ownedSkins,
      selectedSkin: selectedSkin ?? this.selectedSkin,
      unlockedStage: unlockedStage ?? this.unlockedStage,
      bestByStage: bestByStage ?? this.bestByStage,
      soundOn: soundOn ?? this.soundOn,
      vibrationOn: vibrationOn ?? this.vibrationOn,
    );
  }

  Map<String, Object> toJson() => {
        'coins': coins,
        'ownedSkins': ownedSkins.toList(),
        'selectedSkin': selectedSkin,
        'unlockedStage': unlockedStage,
        'bestByStage': bestByStage.map((k, v) => MapEntry('$k', v)),
        'soundOn': soundOn,
        'vibrationOn': vibrationOn,
      };

  factory Progress.fromJson(Map<String, dynamic> j) {
    return Progress(
      coins: (j['coins'] as num?)?.toInt() ?? 0,
      ownedSkins: {...((j['ownedSkins'] as List?)?.cast<String>() ?? const ['red']), 'red'},
      selectedSkin: j['selectedSkin'] as String? ?? 'red',
      unlockedStage: (j['unlockedStage'] as num?)?.toInt() ?? 1,
      bestByStage: ((j['bestByStage'] as Map?) ?? const {})
          .map((k, v) => MapEntry(int.parse('$k'), (v as num).toInt())),
      soundOn: j['soundOn'] as bool? ?? true,
      vibrationOn: j['vibrationOn'] as bool? ?? true,
    );
  }
}

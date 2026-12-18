/// 한 곡·한 난이도의 최고 기록.
class BestRecord {
  const BestRecord({required this.score, required this.accuracy, required this.rank, this.fullCombo = false});
  final int score;
  final double accuracy;
  final String rank;
  final bool fullCombo;

  Map<String, Object> toJson() => {'score': score, 'accuracy': accuracy, 'rank': rank, 'fullCombo': fullCombo};

  factory BestRecord.fromJson(Map<String, dynamic> j) => BestRecord(
        score: (j['score'] as num?)?.toInt() ?? 0,
        accuracy: (j['accuracy'] as num?)?.toDouble() ?? 0,
        rank: j['rank'] as String? ?? 'F',
        fullCombo: j['fullCombo'] as bool? ?? false,
      );
}

/// 기기에 저장하는 진행 상황.
class Progress {
  const Progress({
    this.coins = 0,
    this.ownedThemes = const {'wave'},
    this.selectedTheme = 'wave',
    this.unlockedSongs = 3,
    this.best = const {},
    this.soundOn = true,
    this.vibrationOn = true,
    this.latencyOffsetMs = 0,
    this.noteSpeed = 1.0,
    this.musicVolume = 0.8,
    this.drumVolume = 1.0,
  });

  final int coins;
  final Set<String> ownedThemes;
  final String selectedTheme;

  /// 곡 목록에서 앞에서부터 이만큼 열려 있다.
  final int unlockedSongs;

  /// '곡id/난이도' → 최고 기록.
  final Map<String, BestRecord> best;
  final bool soundOn;
  final bool vibrationOn;

  /// 박자 맞추기: 손이 소리보다 이만큼(ms) 늦게 친다 (+면 늦게).
  final int latencyOffsetMs;

  /// 노트가 내려오는 빠르기 (1.0 = 보통).
  final double noteSpeed;
  final double musicVolume;
  final double drumVolume;

  int get bestOverall => best.values.fold(0, (a, b) => a > b.score ? a : b.score);

  Progress copyWith({
    int? coins,
    Set<String>? ownedThemes,
    String? selectedTheme,
    int? unlockedSongs,
    Map<String, BestRecord>? best,
    bool? soundOn,
    bool? vibrationOn,
    int? latencyOffsetMs,
    double? noteSpeed,
    double? musicVolume,
    double? drumVolume,
  }) {
    return Progress(
      coins: coins ?? this.coins,
      ownedThemes: ownedThemes ?? this.ownedThemes,
      selectedTheme: selectedTheme ?? this.selectedTheme,
      unlockedSongs: unlockedSongs ?? this.unlockedSongs,
      best: best ?? this.best,
      soundOn: soundOn ?? this.soundOn,
      vibrationOn: vibrationOn ?? this.vibrationOn,
      latencyOffsetMs: latencyOffsetMs ?? this.latencyOffsetMs,
      noteSpeed: noteSpeed ?? this.noteSpeed,
      musicVolume: musicVolume ?? this.musicVolume,
      drumVolume: drumVolume ?? this.drumVolume,
    );
  }

  Map<String, Object> toJson() => {
        'coins': coins,
        'ownedThemes': ownedThemes.toList(),
        'selectedTheme': selectedTheme,
        'unlockedSongs': unlockedSongs,
        'best': best.map((k, v) => MapEntry(k, v.toJson())),
        'soundOn': soundOn,
        'vibrationOn': vibrationOn,
        'latencyOffsetMs': latencyOffsetMs,
        'noteSpeed': noteSpeed,
        'musicVolume': musicVolume,
        'drumVolume': drumVolume,
      };

  factory Progress.fromJson(Map<String, dynamic> j) {
    double d(String k, double def) => (j[k] as num?)?.toDouble() ?? def;
    return Progress(
      coins: (j['coins'] as num?)?.toInt() ?? 0,
      ownedThemes: {...((j['ownedThemes'] as List?)?.cast<String>() ?? const ['wave']), 'wave'},
      selectedTheme: j['selectedTheme'] as String? ?? 'wave',
      unlockedSongs: (j['unlockedSongs'] as num?)?.toInt() ?? 3,
      best: ((j['best'] as Map?) ?? const {})
          .map((k, v) => MapEntry('$k', BestRecord.fromJson((v as Map).cast<String, dynamic>()))),
      soundOn: j['soundOn'] as bool? ?? true,
      vibrationOn: j['vibrationOn'] as bool? ?? true,
      latencyOffsetMs: (j['latencyOffsetMs'] as num?)?.toInt() ?? 0,
      noteSpeed: d('noteSpeed', 1.0).clamp(0.6, 2.0),
      musicVolume: d('musicVolume', 0.8).clamp(0.0, 1.0),
      drumVolume: d('drumVolume', 1.0).clamp(0.0, 1.0),
    );
  }
}

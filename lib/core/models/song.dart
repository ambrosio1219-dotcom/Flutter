/// 난이도. 곡마다 세 가지 채보가 있다.
enum Difficulty {
  easy('쉬움'),
  normal('보통'),
  hard('어려움');

  const Difficulty(this.label);
  final String label;

  static Difficulty byName(String name) => values.firstWhere((d) => d.name == name, orElse: () => normal);
}

/// 드럼 패드 6개. 왼쪽부터 화면에 놓이는 순서.
enum Pad {
  hihat('하이햇', 'hihat'),
  snare('스네어', 'snare'),
  kick('킥', 'kick'),
  tomHigh('하이탐', 'tom_high'),
  tomLow('로우탐', 'tom_low'),
  crash('심벌', 'crash');

  const Pad(this.label, this.file);
  final String label;

  /// `assets/drums/<file>.wav`
  final String file;
}

/// 곡 하나의 정보 (assets/songs/songs.json).
class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.license,
    required this.licenseUrl,
    required this.source,
    required this.mood,
    required this.bpm,
    required this.durationMs,
    required this.noteCounts,
  });

  final String id;
  final String title;
  final String artist;
  final String album;
  final String license;
  final String licenseUrl;
  final String source;
  final String mood;
  final double bpm;
  final int durationMs;
  final Map<Difficulty, int> noteCounts;

  String get audioAsset => 'assets/songs/$id.ogg';
  String get chartAsset => 'assets/songs/$id.json';

  factory Song.fromJson(Map<String, dynamic> j) {
    final notes = (j['notes'] as Map?) ?? const {};
    return Song(
      id: j['id'] as String,
      title: j['title'] as String,
      artist: j['artist'] as String,
      album: j['album'] as String? ?? '',
      license: j['license'] as String? ?? '',
      licenseUrl: j['licenseUrl'] as String? ?? '',
      source: j['source'] as String? ?? '',
      mood: j['mood'] as String? ?? '',
      bpm: (j['bpm'] as num).toDouble(),
      durationMs: (j['durationMs'] as num).toInt(),
      noteCounts: {for (final d in Difficulty.values) d: (notes[d.name] as num?)?.toInt() ?? 0},
    );
  }
}

/// 노트 하나: 언제(곡 시작부터 ms) 어느 패드를 쳐야 하는지.
class Note {
  const Note(this.timeMs, this.pad);
  final int timeMs;
  final Pad pad;
}

/// 한 곡의 난이도별 채보 (`assets/songs/<id>.json`: `{"easy":[[ms,pad],...], ...}`).
class Chart {
  const Chart(this.byDifficulty);
  final Map<Difficulty, List<Note>> byDifficulty;

  List<Note> notesFor(Difficulty d) => byDifficulty[d] ?? const [];

  factory Chart.fromJson(Map<String, dynamic> j) {
    final out = <Difficulty, List<Note>>{};
    for (final d in Difficulty.values) {
      final raw = (j[d.name] as List?) ?? const [];
      final notes = [
        for (final n in raw)
          if (n is List && n.length >= 2 && (n[1] as num).toInt() >= 0 && (n[1] as num).toInt() < Pad.values.length)
            Note((n[0] as num).toInt(), Pad.values[(n[1] as num).toInt()]),
      ]..sort((a, b) => a.timeMs.compareTo(b.timeMs));
      out[d] = notes;
    }
    return Chart(out);
  }
}

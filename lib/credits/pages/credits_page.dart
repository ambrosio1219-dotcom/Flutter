import 'package:material_ui/material_ui.dart';

import '../../core/models/song.dart';
import '../../core/services/song_service.dart';
import '../../core/widgets/game_ui.dart';

/// 음악·드럼 소리의 출처와 사용 조건.
class CreditsPage extends StatefulWidget {
  const CreditsPage({super.key});

  @override
  State<CreditsPage> createState() => _CreditsPageState();
}

class _CreditsPageState extends State<CreditsPage> {
  late final Future<List<Song>> _songs = SongService.instance.songs();

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      title: '음악·소리 출처',
      showCoins: false,
      onBack: () => Navigator.of(context).maybePop(),
      child: FutureBuilder<List<Song>>(
        future: _songs,
        builder: (context, snap) {
          final songs = snap.data ?? const <Song>[];
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            children: [
              Text('노래', style: gameText(18, color: const Color(0xFFFDE68A))),
              for (final s in songs)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '"${s.title}" — ${s.artist}${s.album.isEmpty ? '' : ' (${s.album})'}\n'
                    '${s.license}\n출처: ${s.source}',
                    key: Key('credit-${s.id}'),
                    style: gameText(13, weight: FontWeight.w600),
                  ),
                ),
              const SizedBox(height: 10),
              Text('드럼 소리', style: gameText(18, color: const Color(0xFFFDE68A))),
              Text(
                'Virtuosity Drums — Versilian Studios & Karoryfer Samples, 연주 Austin McMahon\n'
                'CC0 1.0 (퍼블릭 도메인)\n출처: github.com/sfzinstruments/virtuosity_drums',
                style: gameText(13, weight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Text(
                '노래는 길이를 줄이고 끝을 서서히 작게 했어요. 노트(채보)는 노래의 드럼 소리를 분석해서 만들었어요.',
                style: gameText(12, weight: FontWeight.w500),
              ),
            ],
          );
        },
      ),
    );
  }
}

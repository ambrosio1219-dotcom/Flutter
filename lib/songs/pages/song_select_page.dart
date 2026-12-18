import 'package:material_ui/material_ui.dart';

import '../../core/models/run_models.dart';
import '../../core/models/song.dart';
import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/services/song_service.dart';
import '../../core/widgets/game_ui.dart';

/// 3. 곡 고르기. 왼쪽에서 곡, 오른쪽에서 난이도를 고른다.
/// 잠긴 곡은 바로 앞 곡을 클리어하면 열린다.
class SongSelectPage extends StatefulWidget {
  const SongSelectPage({super.key});

  @override
  State<SongSelectPage> createState() => _SongSelectPageState();
}

class _SongSelectPageState extends State<SongSelectPage> {
  late final Future<List<Song>> _songs = SongService.instance.songs();
  int _selected = 0;
  Difficulty _difficulty = Difficulty.easy;

  @override
  Widget build(BuildContext context) {
    final progress = ProgressScope.of(context);
    return GameScreen(
      title: '곡 선택',
      step: '1/6',
      onBack: () => Navigator.of(context).maybePop(),
      child: FutureBuilder<List<Song>>(
        future: _songs,
        builder: (context, snap) {
          final songs = snap.data;
          if (songs == null) {
            return Center(
              child: snap.hasError
                  ? Text('곡 목록을 읽지 못했어요', style: gameText(18))
                  : const CircularProgressIndicator(color: Colors.white),
            );
          }
          final song = songs[_selected.clamp(0, songs.length - 1)];
          final open = progress.isSongOpen(_selected);
          return Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 5,
                  child: ListView.separated(
                    itemCount: songs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 6),
                    itemBuilder: (context, i) => _SongTile(
                      key: Key('song-${songs[i].id}'),
                      song: songs[i],
                      open: progress.isSongOpen(i),
                      selected: i == _selected,
                      onTap: () => setState(() => _selected = i),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: GamePanel(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(song.title, style: gameText(22)),
                          Text(song.artist, style: gameText(15, weight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('${song.mood} · BPM ${song.bpm.round()} · ${_mmss(song.durationMs)}',
                              style: gameText(13, weight: FontWeight.w600, color: Colors.white70)),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final d in Difficulty.values)
                                ChoiceChip(
                                  key: Key('diff-${d.name}'),
                                  label: Text('${d.label} ${song.noteCounts[d]}'),
                                  selected: d == _difficulty,
                                  onSelected: (_) => setState(() => _difficulty = d),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Builder(builder: (context) {
                            final best = progress.bestOf('${song.id}/${_difficulty.name}');
                            return Text(
                              best == null
                                  ? '아직 기록 없음'
                                  : '최고 ${best.score}점 · ${best.rank} · ${(best.accuracy * 100).toStringAsFixed(1)}%${best.fullCombo ? ' · 풀콤보' : ''}',
                              style: gameText(14, weight: FontWeight.w700, color: const Color(0xFFFDE68A)),
                            );
                          }),
                          const SizedBox(height: 12),
                          Center(
                            child: GameButton(
                              key: const Key('songs-start'),
                              label: open ? '이 곡 연주' : '잠김',
                              icon: open ? Icons.play_arrow_rounded : Icons.lock_rounded,
                              width: 200,
                              onTap: open
                                  ? () => Navigator.of(context).pushNamed(
                                        AppRoutes.guide,
                                        arguments: RunSetup(
                                          song: song,
                                          difficulty: _difficulty,
                                          songIndex: _selected,
                                          songCount: songs.length,
                                        ),
                                      )
                                  : null,
                            ),
                          ),
                          if (!open)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text('바로 위 곡을 클리어하면 열려요', style: gameText(13, weight: FontWeight.w600)),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static String _mmss(int ms) {
    final s = ms ~/ 1000;
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }
}

class _SongTile extends StatelessWidget {
  const _SongTile({super.key, required this.song, required this.open, required this.selected, required this.onTap});
  final Song song;
  final bool open;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0x66D9467A) : const Color(0x44000000),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? Colors.white : const Color(0x44FFFFFF), width: 2),
        ),
        child: Row(
          children: [
            Icon(open ? Icons.music_note_rounded : Icons.lock_rounded, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(song.title, style: gameText(16), overflow: TextOverflow.ellipsis),
                  Text(song.artist, style: gameText(12, weight: FontWeight.w600, color: Colors.white70),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            Text(song.mood, style: gameText(12, weight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

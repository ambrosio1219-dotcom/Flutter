import 'package:flutter/widgets.dart';

import '../audio/sound.dart';
import '../model/settings.dart';
import 'pixel.dart';

/// 게임 설정. 방 위에 메모지처럼 뜬다.
class SettingsView extends StatefulWidget {
  const SettingsView({
    super.key,
    required this.settings,
    required this.onChanged,
    required this.onClose,
    required this.onReset,
    this.showReset = true,
  });
  final bool showReset;
  final Settings settings;
  final VoidCallback onChanged;
  final VoidCallback onClose;
  final VoidCallback onReset;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  bool credits = false;
  bool confirmReset = false;

  Settings get s => widget.settings;

  void _set(VoidCallback f) {
    setState(f);
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    return PixelBox(
      fill: Pal.paper,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('설정', style: px(16, bold: true)),
              const Spacer(),
              PixelButton(label: '닫기', onTap: widget.onClose, size: 11),
            ],
          ),
          const SizedBox(height: 6),
          Container(height: 2, color: Pal.ink),
          Expanded(
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: credits ? _credits() : _main()),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _main() {
    return [
      _head('소리'),
      _row('효과음', [
        for (final (label, v) in const [('끔', 0.0), ('작게', .35), ('보통', .7), ('크게', 1.0)])
          _chip(label, (s.sfx - v).abs() < .01, () => _set(() => s.sfx = v)),
      ]),
      _row('빗소리', [
        for (final (label, v) in const [('끔', 0.0), ('작게', .25), ('보통', .5), ('크게', 1.0)])
          _chip(label, (s.rain - v).abs() < .01, () => _set(() => s.rain = v)),
      ]),
      _row('음악', [
        _chip('끔', !s.music, () => _set(() => s.music = false)),
        for (var i = 0; i < Sound.tracks.length; i++)
          _chip(Sound.tracks[i].$2, s.music && Sound.i.track == i, () {
            Sound.i.pickTrack(i);
            _set(() => s.music = true);
          }),
      ]),
      _head('화면'),
      _row('시점 전환', [
        _chip('켜기', s.closeUp, () => _set(() => s.closeUp = true)),
        _chip('끄기', !s.closeUp, () => _set(() => s.closeUp = false)),
      ], note: '물건 앞에 서면 캐릭터 눈으로 본 장면으로 바뀌어요.'),
      _row('물건 화살표', [
        _chip('늘 보이기', s.arrowsAlways, () => _set(() => s.arrowsAlways = true)),
        _chip('움직일 때만', !s.arrowsAlways, () => _set(() => s.arrowsAlways = false)),
      ], note: '가까이 가면 어느 쪽이든 또렷해져요.'),
      _row('하루 빠르기', [
        for (final (label, v) in const [('느리게', .6), ('보통', 1.0), ('빠르게', 1.5)])
          _chip(label, (s.daySpeed - v).abs() < .01, () => _set(() => s.daySpeed = v)),
      ]),
      _row('초반 가이드', [
        _chip('보이기', s.guide, () => _set(() => s.guide = true)),
        _chip('끄기', !s.guide, () => _set(() => s.guide = false)),
      ], note: '새 게임을 시작하면 알림으로 할 일을 하나씩 알려 줘요.'),
      _head('기타'),
      const SizedBox(height: 4),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          PixelButton(label: '개발자 소개', onTap: () => setState(() => credits = true), size: 11, fill: Pal.paperDark),
          if (widget.showReset)
            PixelButton(
              label: confirmReset ? '정말 지울까요? 한 번 더' : '처음부터 다시 하기',
              onTap: () {
                if (!confirmReset) {
                  setState(() => confirmReset = true);
                } else {
                  setState(() => confirmReset = false);
                  widget.onReset();
                }
              },
              size: 11,
              fill: confirmReset ? Pal.coral : Pal.paperDark,
            ),
        ],
      ),
      if (confirmReset)
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('진행 상황과 산 소품이 모두 지워져요. 설정은 남아요.', style: px(10, color: Pal.coral)),
        ),
      const SizedBox(height: 6),
    ];
  }

  List<Widget> _credits() {
    Widget line(String a, String b) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(a, style: px(11, bold: true)),
          Text(b, style: px(10, color: Pal.inkSoft)),
        ],
      ),
    );
    return [
      const SizedBox(height: 8),
      Row(
        children: [
          Text('개발자 소개', style: px(13, bold: true)),
          const Spacer(),
          PixelButton(label: '돌아가기', onTap: () => setState(() => credits = false), size: 10, fill: Pal.paperDark),
        ],
      ),
      const SizedBox(height: 8),
      PixelBox(
        fill: Pal.note,
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('하지석', style: px(14, bold: true)),
            Text('기획 · 개발 · 플레이 테스트', style: px(10, color: Pal.inkSoft)),
            const SizedBox(height: 4),
            Text(
              '컴퓨터공학을 공부하는 학생 개발자예요. 비 오는 원룸에서 하루하루 자라는 개발자의 이야기를 '
              '직접 플레이하며 만들었어요. 천천히 쉬어 가며 즐겨 주세요.',
              style: px(10, height: 1.5),
            ),
          ],
        ),
      ),
      const SizedBox(height: 10),
      Text('함께 쓴 것들', style: px(11, bold: true, color: Pal.teal)),
      const SizedBox(height: 4),
      line('음악 「Waves」「Summer Wind」', 'HoliznaCC0 · CC0 (Free Music Archive)'),
      line('음악 「Once more with you」', 'Loyalty Freak Music · 퍼블릭 도메인 (Free Music Archive)'),
      line('효과음 · 그림', '게임을 위해 직접 만들었어요.'),
      line('글꼴 Galmuri', 'Minseo Lee · SIL Open Font License 1.1'),
    ];
  }

  Widget _head(String t) => Padding(
    padding: const EdgeInsets.only(top: 10, bottom: 2),
    child: Text(t, style: px(12, bold: true, color: Pal.teal)),
  );

  Widget _row(String label, List<Widget> chips, {String? note}) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: px(11)),
          const SizedBox(height: 3),
          Wrap(spacing: 5, runSpacing: 5, children: chips),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(note, style: px(9, color: Pal.inkSoft)),
            ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback tap) {
    return Semantics(
      selected: on,
      child: PixelButton(label: label, onTap: tap, size: 10, fill: on ? Pal.note : Pal.paperDark),
    );
  }
}

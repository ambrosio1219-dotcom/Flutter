import 'package:material_ui/material_ui.dart';

import '../../core/progress_scope.dart';
import '../../core/routes.dart';
import '../../core/widgets/game_ui.dart';
import '../controllers/stage_controller.dart';

/// 3. 스테이지 고르기. 잠긴 스테이지는 앞 스테이지를 깨면 열린다.
class StagePage extends StatefulWidget {
  const StagePage({super.key});

  @override
  State<StagePage> createState() => _StagePageState();
}

class _StagePageState extends State<StagePage> {
  StageController? _controller;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _controller ??= StageController(ProgressScope.read(context))..initialize();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller!;
    return GameScreen(
      title: '스테이지 선택',
      step: '1/6',
      onBack: () => Navigator.of(context).maybePop(),
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) => Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final s in c.stages)
                  _StageCard(
                    key: Key('stage-${s.number}'),
                    number: s.number,
                    name: s.name,
                    meters: s.goalMeters,
                    best: c.best(s),
                    open: c.isOpen(s),
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.character, arguments: s.number),
                    onLocked: () => ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(content: Text('STAGE ${s.number - 1}을 깨면 열려요'), duration: const Duration(seconds: 2)),
                      ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StageCard extends StatelessWidget {
  const _StageCard({
    super.key,
    required this.number,
    required this.name,
    required this.meters,
    required this.best,
    required this.open,
    required this.onTap,
    required this.onLocked,
  });

  final int number;
  final String name;
  final int meters;
  final int best;
  final bool open;
  final VoidCallback onTap;
  final VoidCallback onLocked;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: open,
      label: open ? '스테이지 $number $name' : '스테이지 $number 잠김',
      child: GestureDetector(
        onTap: open ? onTap : onLocked,
        child: Opacity(
          opacity: open ? 1 : 0.5,
          child: Container(
            width: 150,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: open ? const Color(0xFFFF7043) : const Color(0xFF607D8B),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('STAGE $number', style: gameText(18)),
                Text(name, style: gameText(15, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                if (open) ...[
                  Text('목표 ${meters}m', style: gameText(13, weight: FontWeight.w600)),
                  Text('최고 $best점', style: gameText(13, weight: FontWeight.w600)),
                ] else
                  const Icon(Icons.lock_rounded, color: Colors.white, size: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

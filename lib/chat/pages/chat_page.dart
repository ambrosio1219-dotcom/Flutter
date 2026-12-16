import 'package:material_ui/material_ui.dart';

import '../../core/widgets/game_ui.dart';
import '../controllers/chat_controller.dart';
import '../models/chat_message.dart';

/// 13. 채팅: 지금은 게임 도움말을 알려주는 코치와 대화.
class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late final ChatController _controller = ChatController()..initialize();
  final _input = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    _input.dispose();
    super.dispose();
  }

  void _send() {
    _controller.send(_input.text);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      title: '채팅',
      showCoins: false,
      child: Column(
        children: [
          Expanded(
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) {
                final list = _controller.messages.reversed.toList();
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _Bubble(list[i]),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('chat-input'),
                    controller: _input,
                    onSubmitted: (_) => _send(),
                    textInputAction: TextInputAction.send,
                    decoration: InputDecoration(
                      hintText: '코치에게 물어보기',
                      filled: true,
                      fillColor: Colors.white,
                      isDense: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                RoundIconButton(key: const Key('chat-send'), icon: Icons.send_rounded, tooltip: '보내기', onTap: _send),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.m);
  final ChatMessage m;

  @override
  Widget build(BuildContext context) => Align(
        alignment: m.fromMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          constraints: const BoxConstraints(maxWidth: 420),
          decoration: BoxDecoration(
            color: m.fromMe ? const Color(0xFFFFEB3B) : Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Text(m.text, style: const TextStyle(fontSize: 15, color: Color(0xFF212121))),
        ),
      );
}

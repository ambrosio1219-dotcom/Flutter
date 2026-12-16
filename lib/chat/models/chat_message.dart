/// 채팅 한 줄.
class ChatMessage {
  const ChatMessage({required this.fromMe, required this.text});
  final bool fromMe;
  final String text;
}

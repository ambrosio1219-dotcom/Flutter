import 'package:flutter/foundation.dart';

import '../models/chat_message.dart';
import '../services/chat_service.dart';

class ChatController extends ChangeNotifier {
  ChatController({ChatService? service}) : _service = service ?? ChatService();

  final ChatService _service;
  final List<ChatMessage> _messages = [];

  List<ChatMessage> get messages => List.unmodifiable(_messages);

  void initialize() {
    _messages
      ..clear()
      ..add(ChatService.greeting);
    notifyListeners();
  }

  Future<void> send(String text) async {
    final t = text.trim();
    if (t.isEmpty) return;
    _messages.add(ChatMessage(fromMe: true, text: t));
    notifyListeners();
    _messages.add(await _service.reply(t));
    notifyListeners();
  }
}

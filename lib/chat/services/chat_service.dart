import '../models/chat_model.dart';

class ChatService {
  Future<ChatModel> fetchInitialData() async {
    return const ChatModel();
  }

  ChatModel increment(ChatModel model) {
    return model.copyWith(count: model.count + 1);
  }
}

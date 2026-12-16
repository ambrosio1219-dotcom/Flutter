class ChatModel {
  final String title;
  final int count;

  const ChatModel({
    this.title = 'Chat',
    this.count = 0,
  });

  ChatModel copyWith({
    String? title,
    int? count,
  }) {
    return ChatModel(
      title: title ?? this.title,
      count: count ?? this.count,
    );
  }
}

import '../models/chat_message.dart';

/// 지금은 서버 없이 기기 안에서만 답하는 '코치'.
/// 나중에 진짜 채팅 서버(예: Supabase)로 바꿀 자리.
class ChatService {
  static const greeting = ChatMessage(
    fromMe: false,
    text: '안녕! 나는 대시 코치야. "점프", "대시", "동전", "스테이지"를 물어봐.',
  );

  static const _tips = {
    '점프': '땅에 있을 때 화면을 한 번 누르면 점프해. 바위는 조금 일찍 뛰어!',
    '대시': '공중에서 한 번 더 누르면 앞으로 대시해. 대시 중엔 슬라임과 박쥐를 쓰러뜨리고 다치지 않아.',
    '동전': '동전을 모으면 상점에서 새 캐릭터를 살 수 있어. 스테이지를 깨면 보너스도 있어!',
    '스테이지': '스테이지는 5개야. 앞 스테이지 깃발까지 달리면 다음이 열려.',
    '하트': '하트는 3개야. 다치면 잠깐 깜빡이는 동안은 안 다쳐. 깰 때 남은 하트 하나마다 100점을 더 줘.',
    '콤보': '2.5초 안에 적을 또 쓰러뜨리면 콤보가 이어져. 처치 점수가 x2, x3… 최대 x5까지 올라가!',
    '점수': '달린 거리 1m에 1점, 동전 10점, 적 25점(콤보면 더), 깰 때 남은 하트마다 100점이야.',
  };

  Future<ChatMessage> reply(String text) async {
    for (final e in _tips.entries) {
      if (text.contains(e.key)) return ChatMessage(fromMe: false, text: e.value);
    }
    return const ChatMessage(fromMe: false, text: '음, 그건 아직 몰라. "점프", "대시", "동전", "스테이지", "하트", "콤보", "점수" 중에 물어봐!');
  }
}

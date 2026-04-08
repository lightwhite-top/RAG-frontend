import 'data/chat_models.dart';

/// 单条气泡 VM（与原型 `.msg.user` / `.msg.assistant` 对应）。
class ChatBubbleVm {
  const ChatBubbleVm({
    required this.isUser,
    required this.isError,
    required this.text,
    this.result,
    this.requestId,
  });

  factory ChatBubbleVm.user(String text) => ChatBubbleVm(
        isUser: true,
        isError: false,
        text: text,
      );

  factory ChatBubbleVm.assistant(String text, {ChatCompletionResult? result}) =>
      ChatBubbleVm(
        isUser: false,
        isError: false,
        text: text,
        result: result,
      );

  factory ChatBubbleVm.error(String text) => ChatBubbleVm(
        isUser: false,
        isError: true,
        text: text,
      );

  final bool isUser;
  final bool isError;
  final String text;
  final ChatCompletionResult? result;
  final String? requestId;

  ChatBubbleVm copyWith({
    String? text,
    String? requestId,
    ChatCompletionResult? result,
  }) {
    return ChatBubbleVm(
      isUser: isUser,
      isError: isError,
      text: text ?? this.text,
      result: result ?? this.result,
      requestId: requestId ?? this.requestId,
    );
  }
}

/// 单个对话会话（侧栏「对话记忆」一项）。
class ChatConversation {
  const ChatConversation({
    required this.id,
    required this.title,
    required this.apiMessages,
    required this.bubbles,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final List<ChatMessageItem> apiMessages;
  final List<ChatBubbleVm> bubbles;
  final DateTime updatedAt;

  ChatConversation copyWith({
    String? title,
    List<ChatMessageItem>? apiMessages,
    List<ChatBubbleVm>? bubbles,
    DateTime? updatedAt,
  }) {
    return ChatConversation(
      id: id,
      title: title ?? this.title,
      apiMessages: apiMessages ?? this.apiMessages,
      bubbles: bubbles ?? this.bubbles,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class ChatSessionsState {
  const ChatSessionsState({
    required this.conversations,
    required this.activeId,
    this.isStreaming = false,
  });

  final List<ChatConversation> conversations;
  final String activeId;
  final bool isStreaming;

  ChatConversation? get active {
    for (final c in conversations) {
      if (c.id == activeId) return c;
    }
    return null;
  }

  ChatSessionsState copyWith({
    List<ChatConversation>? conversations,
    String? activeId,
    bool? isStreaming,
  }) {
    return ChatSessionsState(
      conversations: conversations ?? this.conversations,
      activeId: activeId ?? this.activeId,
      isStreaming: isStreaming ?? this.isStreaming,
    );
  }
}

String truncateChatTitle(String raw) {
  var s = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (s.isEmpty) return '新对话';
  if (s.length > 22) return '${s.substring(0, 22)}…';
  return s;
}

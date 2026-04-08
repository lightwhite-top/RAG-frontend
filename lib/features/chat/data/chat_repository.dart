import 'chat_models.dart';

/// RAG 聊天补全，实现类 [DioChatRepository]。
abstract class ChatRepository {
  Future<ChatCompletionResult> complete({
    required List<ChatMessageItem> messages,
    int? retrievalSize,
    double? temperature,
  });

  Future<ChatStreamCompletion> completeStream({
    required List<ChatMessageItem> messages,
    required void Function(String chunk) onDelta,
    int? retrievalSize,
    double? temperature,
  });
}

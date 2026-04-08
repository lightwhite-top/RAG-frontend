import 'chat_models.dart';

/// 预留：`GET/POST /conversations`、消息分页等；**当前 Baozhi RAG OpenAPI（制作流程 §8.8）未提供会话 CRUD**，
/// 若产品需要需与后端另定契约。对接后可命名 `DioConversationsRepository`，路径见 `core/api/api_endpoints.dart`。
abstract class ConversationsRepository {
  /// GET /conversations
  Future<List<Map<String, dynamic>>> listConversations();

  /// POST /conversations
  Future<Map<String, dynamic>> createConversation({String? title});

  /// GET /conversations/:id/messages
  Future<List<ChatMessageItem>> listMessages(String conversationId);
}

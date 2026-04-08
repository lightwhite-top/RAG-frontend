/// Baozhi RAG Service OpenAPI 路径（与 `docs/RAG/制作流程.md` §8.2 对齐，不含 baseUrl）。
abstract final class ApiEndpoints {
  ApiEndpoints._();

  // —— 服务信息 / 健康 ——
  static const root = '/';
  static const healthLive = '/health/live';

  // —— 认证（auth）——
  static const authLogin = '/auth/login';
  static const authRegister = '/auth/register';
  static const authRegisterCode = '/auth/register/code';
  static const authMe = '/auth/me';
  static const authPassword = '/auth/password';

  /// OpenAPI 中未提供；仅客户端清理 Token，勿发请求。
  static const authLogout = '/auth/logout';
  static const authRefresh = '/auth/refresh';

  // —— 文件（files）——
  static const filesGlobal = '/files/global';
  static const filesMine = '/files/mine';
  static const filesUpload = '/files/upload';
  static const filesUploadTasks = '/files/upload-tasks';
  static String filesUploadTask(String taskId) => '/files/upload-tasks/$taskId';
  static String filesUploadTaskRetry(String taskId) =>
      '/files/upload-tasks/$taskId/retry';
  static String fileById(String fileId) => '/files/$fileId';

  // —— 检索（search）——
  static const searchChunks = '/search/chunks';

  // —— 对话（chat）——
  static const chatCompletions = '/chat/completions';

  // —— 管理端用户（admin-users）——
  static const adminUsers = '/admin/users';
  static String adminUserById(String userId) => '/admin/users/$userId';

  /// 尚未在后端 OpenAPI 中提供，预留会话同步用。
  static const conversations = '/conversations';
  static String conversationMessages(String id) => '/conversations/$id/messages';
}

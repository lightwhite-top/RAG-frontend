/// 运行时配置：通过 `--dart-define=KEY=value` 注入。
///
/// Base URL 与 `docs/RAG/制作流程.md` §8.9 一致：优先 `API_BASE_URL`，兼容旧名 `BASE_URL`。
abstract final class AppConfig {
  AppConfig._();

  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: String.fromEnvironment(
      'BASE_URL',
      defaultValue: 'http://122.152.231.116:6888',
    ),
  );

  /// 为 `true` 时未登录访问 `/chat` 等将重定向到 `/login`（需先完成登录写入 Token）。
  static const bool requireAuth = bool.fromEnvironment(
    'REQUIRE_AUTH',
    defaultValue: false,
  );

  /// 为 `true` 时使用内存 Mock 认证，不调 `/auth/*`（仅本地演示）。
  /// 发送验证码、注册、登录要走真实接口时请保持 `false`（默认），或不要传 `USE_MOCK_AUTH=true`。
  static const bool useMockAuth = bool.fromEnvironment(
    'USE_MOCK_AUTH',
    defaultValue: false,
  );
}

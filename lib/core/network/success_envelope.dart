import 'api_exception.dart';

/// 解析统一壳 `SuccessResponse<T>`：`state == success`（§8.1）。
Map<String, dynamic> unwrapSuccessEnvelope(Map<String, dynamic>? root) {
  if (root == null) {
    throw ApiException(message: '空响应');
  }
  final state = root['state'] as String?;
  if (state == 'error') {
    throw ApiException.fromEnvelope(root);
  }
  if (state != null && state != 'success') {
    throw ApiException(
      message: root['message'] as String? ?? '未知状态: $state',
      requestId: root['request_id'] as String?,
    );
  }
  return root;
}

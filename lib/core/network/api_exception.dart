import 'package:dio/dio.dart';

/// 与后端通用错误壳对齐时的客户端异常。
class ApiException implements Exception {
  ApiException({
    required this.message,
    this.code,
    this.requestId,
    this.details,
  });

  final String message;
  final String? code;
  final String? requestId;
  final Object? details;

  @override
  String toString() => message;

  factory ApiException.fromEnvelope(Map<String, dynamic> json) {
    return ApiException(
      message: json['message'] as String? ?? '请求失败',
      code: json['code'] as String?,
      requestId: json['request_id'] as String?,
      details: json['details'],
    );
  }

  /// FastAPI 422：`{ "detail": [ { "loc", "msg", "type" } ] }` 或 `detail` 为字符串。
  static String? _messageFromValidationMap(Map<String, dynamic> map) {
    final detail = map['detail'];
    if (detail is String && detail.isNotEmpty) return detail;
    if (detail is! List || detail.isEmpty) return null;
    final first = detail.first;
    if (first is Map) {
      final msg = first['msg'];
      if (msg is String && msg.isNotEmpty) return msg;
    }
    return null;
  }

  factory ApiException.fromDio(DioException e) {
    final data = e.response?.data;
    if (data is Map) {
      final m = Map<String, dynamic>.from(data);
      final validationMsg = _messageFromValidationMap(m);
      if (validationMsg != null) {
        return ApiException(
          message: validationMsg,
          requestId: e.response?.headers.value('x-request-id'),
          details: m['detail'],
        );
      }
      if (m.containsKey('state') || m.containsKey('message')) {
        return ApiException.fromEnvelope(m);
      }
    }
    return ApiException(
      message: e.message ?? '网络错误',
      requestId: e.response?.headers.value('x-request-id'),
    );
  }
}

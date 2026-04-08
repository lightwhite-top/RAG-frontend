/// GET / 成功响应 `data`（服务名、环境、版本、文档地址）。
class ServiceInfoData {
  const ServiceInfoData({
    required this.service,
    required this.environment,
    required this.version,
    required this.docsUrl,
    required this.message,
    required this.requestId,
  });

  final String service;
  final String environment;
  final String version;
  final String docsUrl;
  final String message;
  final String requestId;

  factory ServiceInfoData.fromSuccessJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const FormatException('缺少 data');
    }
    return ServiceInfoData(
      service: data['service'] as String? ?? '',
      environment: data['environment'] as String? ?? '',
      version: data['version'] as String? ?? '',
      docsUrl: data['docs_url'] as String? ?? '',
      message: json['message'] as String? ?? '',
      requestId: json['request_id'] as String? ?? '',
    );
  }
}

/// GET /health/live 成功响应 `data`。
class HealthLiveData {
  const HealthLiveData({
    required this.status,
    required this.service,
    required this.environment,
    required this.version,
    required this.message,
    required this.requestId,
  });

  final String status;
  final String service;
  final String environment;
  final String version;
  final String message;
  final String requestId;

  factory HealthLiveData.fromSuccessJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const FormatException('缺少 data');
    }
    return HealthLiveData(
      status: data['status'] as String? ?? '',
      service: data['service'] as String? ?? '',
      environment: data['environment'] as String? ?? '',
      version: data['version'] as String? ?? '',
      message: json['message'] as String? ?? '',
      requestId: json['request_id'] as String? ?? '',
    );
  }
}

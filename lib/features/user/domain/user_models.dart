/// `GET /auth/me` 返回的 `data` 段。
class UserProfile {
  const UserProfile({
    required this.id,
    required this.email,
    required this.username,
    required this.role,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String email;
  final String username;
  final String role;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id']?.toString() ?? '',
      email: json['email'] as String? ?? '',
      username: json['username'] as String? ?? '',
      role: json['role'] as String? ?? 'user',
      createdAt: _parse(json['created_at']),
      updatedAt: _parse(json['updated_at']),
    );
  }

  static DateTime? _parse(Object? v) {
    if (v is String) return DateTime.tryParse(v);
    return null;
  }
}

/// 预留：设备管理若后端未提供接口可继续用静态占位。
class UserSessionDevice {
  const UserSessionDevice({
    required this.id,
    required this.label,
    required this.detail,
    required this.isCurrent,
  });

  final String id;
  final String label;
  final String detail;
  final bool isCurrent;
}

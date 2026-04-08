import '../../auth/domain/auth_models.dart';

/// `GET /admin/users` 列表 `data`（§8.7）。
class AdminUserListData {
  const AdminUserListData({
    required this.items,
    this.meta,
  });

  final List<AuthUser> items;
  final Map<String, dynamic>? meta;

  factory AdminUserListData.fromSuccessData(Map<String, dynamic> data) {
    final raw = data['items'] as List<dynamic>? ?? [];
    return AdminUserListData(
      items: raw
          .map((e) => AuthUser.fromJson(e as Map<String, dynamic>))
          .toList(),
      meta: data['meta'] as Map<String, dynamic>?,
    );
  }
}

/// `POST /admin/users`
class AdminCreateUserRequest {
  const AdminCreateUserRequest({
    required this.email,
    required this.password,
    required this.username,
    required this.role,
  });

  final String email;
  final String password;
  final String username;
  final String role;

  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
        'username': username,
        'role': role,
      };
}

/// `PATCH /admin/users/{user_id}`（部分更新）
class AdminUpdateUserRequest {
  const AdminUpdateUserRequest({
    this.email,
    this.username,
    this.role,
    this.password,
  });

  final String? email;
  final String? username;
  final String? role;
  final String? password;

  Map<String, dynamic> toJson() {
    final m = <String, dynamic>{};
    if (email != null) m['email'] = email;
    if (username != null) m['username'] = username;
    if (role != null) m['role'] = role;
    if (password != null) m['password'] = password;
    return m;
  }
}

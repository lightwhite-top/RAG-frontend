import '../../auth/domain/auth_models.dart';
import 'admin_user_models.dart';

/// 管理端用户 CRUD（§8.7），需管理员 Bearer。
abstract class AdminUsersRepository {
  Future<AdminUserListData> listUsers({
    String? q,
    int page = 1,
    int pageSize = 20,
  });

  Future<AuthUser> getUser(String userId);

  Future<AuthUser> createUser(AdminCreateUserRequest body);

  Future<AuthUser> updateUser(String userId, AdminUpdateUserRequest body);

  Future<void> deleteUser(String userId);
}

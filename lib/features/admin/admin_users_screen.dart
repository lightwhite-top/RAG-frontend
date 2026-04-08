import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/api_feedback.dart';
import '../auth/domain/auth_models.dart';
import 'admin_providers.dart';
import 'data/admin_user_models.dart';

/// 管理端用户：`/admin/users`（§8.7）。
class AdminUsersScreen extends ConsumerStatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  ConsumerState<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends ConsumerState<AdminUsersScreen> {
  int _page = 1;
  static const int _pageSize = 20;
  final _qCtrl = TextEditingController();

  List<AuthUser> _items = [];
  bool _loading = false;
  Map<String, dynamic>? _meta;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _qCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final data = await ref.read(adminUsersRepositoryProvider).listUsers(
            q: _qCtrl.text.trim().isEmpty ? null : _qCtrl.text.trim(),
            page: _page,
            pageSize: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _items = data.items;
        _meta = data.meta;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showApiErrorSnackBar(context, e);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showApiErrorSnackBar(context, e);
    }
  }

  Future<void> _confirmDelete(AuthUser u) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('删除用户'),
        content: Text('确定删除 ${u.email}？'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('取消')),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.red600),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(adminUsersRepositoryProvider).deleteUser(u.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已删除')),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      showApiErrorSnackBar(context, e);
    }
  }

  Future<void> _openCreate() async {
    final email = TextEditingController();
    final username = TextEditingController();
    final password = TextEditingController();
    String role = 'user';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('新建用户'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: email,
                  decoration: const InputDecoration(labelText: '邮箱'),
                ),
                TextField(
                  controller: username,
                  decoration: const InputDecoration(labelText: '用户名'),
                ),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: '密码 8～128'),
                ),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(labelText: '角色'),
                  items: const [
                    DropdownMenuItem(value: 'user', child: Text('user')),
                    DropdownMenuItem(value: 'admin', child: Text('admin')),
                  ],
                  onChanged: (v) => setS(() => role = v ?? 'user'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('取消')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('创建')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(adminUsersRepositoryProvider).createUser(
            AdminCreateUserRequest(
              email: email.text.trim(),
              username: username.text.trim(),
              password: password.text,
              role: role,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已创建')),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      showApiErrorSnackBar(context, e);
    }
  }

  Future<void> _openEdit(AuthUser u) async {
    final username = TextEditingController(text: u.username);
    final email = TextEditingController(text: u.email);
    String role = u.role;
    final pw = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: const Text('编辑用户'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: email,
                  decoration: const InputDecoration(labelText: '邮箱'),
                ),
                TextField(
                  controller: username,
                  decoration: const InputDecoration(labelText: '用户名'),
                ),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(labelText: '角色'),
                  items: const [
                    DropdownMenuItem(value: 'user', child: Text('user')),
                    DropdownMenuItem(value: 'admin', child: Text('admin')),
                  ],
                  onChanged: (v) => setS(() => role = v ?? 'user'),
                ),
                TextField(
                  controller: pw,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: '新密码（可选）',
                    hintText: '留空则不修改',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('取消')),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('保存')),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(adminUsersRepositoryProvider).updateUser(
            u.id,
            AdminUpdateUserRequest(
              email: email.text.trim(),
              username: username.text.trim(),
              role: role,
              password: pw.text.isEmpty ? null : pw.text,
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已保存')),
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      showApiErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.mutedBg,
      appBar: AppBar(
        title: Text('用户管理', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.settings),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loading ? null : _load,
          ),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilledButton.icon(
              onPressed: _loading ? null : _openCreate,
              icon: const Icon(Icons.person_add_outlined, size: 18),
              label: const Text('新建'),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _qCtrl,
                    decoration: InputDecoration(
                      hintText: '邮箱/用户名关键词',
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      prefixIcon: const Icon(Icons.search, size: 20),
                    ),
                    onSubmitted: (_) {
                      _page = 1;
                      _load();
                    },
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _loading
                      ? null
                      : () {
                          _page = 1;
                          _load();
                        },
                  child: const Text('搜索'),
                ),
              ],
            ),
          ),
          if (_loading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: _items.isEmpty && !_loading
                ? Center(
                    child: Text(
                      '暂无数据',
                      style: GoogleFonts.inter(color: AppColors.gray500),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _items.length,
                    itemBuilder: (c, i) {
                      final u = _items[i];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          title: Text(
                            u.username,
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${u.email} · ${u.role}',
                            style: GoogleFonts.inter(fontSize: 13),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit_outlined, size: 20),
                                onPressed: () => _openEdit(u),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete_outline, size: 20, color: AppColors.red600),
                                onPressed: () => _confirmDelete(u),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          _pager(),
        ],
      ),
    );
  }

  Widget _pager() {
    final meta = _meta;
    int? total;
    if (meta != null) {
      final t = meta['total'];
      if (t is int) total = t;
      if (t is num) total = t.toInt();
    }
    final hasMore = total != null
        ? _page * _pageSize < total
        : _items.length >= _pageSize;

    return Material(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Text(
              total != null ? '共 $total 条 · 第 $_page 页' : '第 $_page 页',
              style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray600),
            ),
            const Spacer(),
            TextButton(
              onPressed: _page <= 1 || _loading
                  ? null
                  : () {
                      _page--;
                      _load();
                    },
              child: const Text('上一页'),
            ),
            TextButton(
              onPressed: !hasMore || _loading
                  ? null
                  : () {
                      _page++;
                      _load();
                    },
              child: const Text('下一页'),
            ),
          ],
        ),
      ),
    );
  }
}

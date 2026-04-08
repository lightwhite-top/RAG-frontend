import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../auth/application/auth_notifier.dart';
import '../auth/domain/auth_models.dart';
import '../chat/chat_providers.dart';
import '../shell/app_sidebar.dart';
import '../user/application/user_providers.dart';

/// 对齐 `docs/RAG` 中 `Settings.tsx`。
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  /// 0 个人资料，1 账号安全，2 对话设置
  int _settingsTab = 0;
  bool _saved = false;
  bool _showCur = false;
  bool _showNew = false;
  bool _showConf = false;

  late final TextEditingController _usernameCtrl = TextEditingController();
  late final TextEditingController _curPwCtrl = TextEditingController();
  late final TextEditingController _newPwCtrl = TextEditingController();
  late final TextEditingController _confPwCtrl = TextEditingController();
  late final TextEditingController _chatTempCtrl = TextEditingController();
  final FocusNode _chatTempFocus = FocusNode();

  String _emailDisplay = '';
  bool _profileLoading = false;
  bool _pwChanging = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile());
  }

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _curPwCtrl.dispose();
    _newPwCtrl.dispose();
    _confPwCtrl.dispose();
    _chatTempCtrl.dispose();
    _chatTempFocus.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    if (AppConfig.useMockAuth) {
      final u = ref.read(authNotifierProvider).userOrNull;
      if (u != null) {
        setState(() {
          _usernameCtrl.text = u.username;
          _emailDisplay = u.email;
        });
      }
      return;
    }
    setState(() => _profileLoading = true);
    try {
      final p = await ref.read(userRepositoryProvider).getMe();
      if (!mounted) return;
      setState(() {
        _usernameCtrl.text = p.username;
        _emailDisplay = p.email;
        _profileLoading = false;
      });
      ref.read(authNotifierProvider.notifier).setUser(
            AuthUser(
              id: p.id,
              email: p.email,
              username: p.username,
              role: p.role,
              createdAt: p.createdAt,
              updatedAt: p.updatedAt,
            ),
          );
    } on ApiException catch (_) {
      if (mounted) setState(() => _profileLoading = false);
    } catch (_) {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  int get _strength {
    final p = _newPwCtrl.text;
    if (p.isEmpty) return 0;
    if (p.length < 6) return 1;
    if (p.length < 10) return 2;
    return 3;
  }

  Future<void> _saveProfile() async {
    if (AppConfig.useMockAuth) {
      final u = ref.read(authNotifierProvider).userOrNull;
      if (u != null) {
        ref.read(authNotifierProvider.notifier).setUser(
              AuthUser(
                id: u.id,
                email: u.email,
                username: _usernameCtrl.text.trim(),
                role: u.role,
                createdAt: u.createdAt,
                updatedAt: u.updatedAt,
              ),
            );
      }
      setState(() => _saved = true);
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (mounted) setState(() => _saved = false);
      });
      return;
    }
    setState(() => _profileLoading = true);
    try {
      final updated = await ref.read(userRepositoryProvider).updateUsername(_usernameCtrl.text.trim());
      if (!mounted) return;
      ref.read(authNotifierProvider.notifier).setUser(
            AuthUser(
              id: updated.id,
              email: updated.email,
              username: updated.username,
              role: updated.role,
              createdAt: updated.createdAt,
              updatedAt: updated.updatedAt,
            ),
          );
      setState(() {
        _emailDisplay = updated.email;
        _profileLoading = false;
        _saved = true;
      });
      Future<void>.delayed(const Duration(seconds: 3), () {
        if (mounted) setState(() => _saved = false);
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _profileLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (mounted) setState(() => _profileLoading = false);
    }
  }

  Future<void> _changePassword() async {
    final cur = _curPwCtrl.text;
    final nw = _newPwCtrl.text;
    final cf = _confPwCtrl.text;
    if (cur.isEmpty || nw.isEmpty || cf.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写完整密码字段')),
      );
      return;
    }
    if (nw != cf) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('两次新密码不一致')),
      );
      return;
    }
    setState(() => _pwChanging = true);
    try {
      await ref.read(userRepositoryProvider).changePassword(
            currentPassword: cur,
            newPassword: nw,
          );
      if (!mounted) return;
      _curPwCtrl.clear();
      _newPwCtrl.clear();
      _confPwCtrl.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('密码已更新')),
      );
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _pwChanging = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<ChatPrefs>(chatPreferencesProvider, (prev, next) {
      if (_chatTempFocus.hasFocus) return;
      if (_chatTempCtrl.text != next.temperatureText) {
        _chatTempCtrl.text = next.temperatureText;
      }
    });

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSidebar(
          currentBranchIndex: 0,
          onGoBranch: (i) {
            if (i == 0) context.go(AppRoutes.chat);
            if (i == 1) context.go(AppRoutes.knowledge);
          },
        ),
        Expanded(
          child: Stack(
            children: [
              ColoredBox(
                color: const Color(0xFFF9F9FA),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      height: 72,
                      padding: const EdgeInsets.symmetric(horizontal: 32),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        border: Border(bottom: BorderSide(color: AppColors.gray100)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              TextButton(
                                onPressed: () => context.go(AppRoutes.chat),
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  minimumSize: Size.zero,
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: Text('首页', style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray400)),
                              ),
                              Icon(Icons.chevron_right, size: 14, color: AppColors.gray400),
                              const SizedBox(width: 4),
                              Text('账号设置', style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray600)),
                            ],
                          ),
                          Text(
                            '账号设置',
                            style: GoogleFonts.inter(
                              fontSize: 22,
                              fontWeight: FontWeight.w600,
                              color: AppColors.gray900,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(32, 40, 32, 120),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 900),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    _tab('个人资料', _settingsTab == 0,
                                        () => setState(() => _settingsTab = 0)),
                                    const SizedBox(width: 28),
                                    _tab('账号安全', _settingsTab == 1,
                                        () => setState(() => _settingsTab = 1)),
                                    const SizedBox(width: 28),
                                    _tab('对话设置', _settingsTab == 2,
                                        () => setState(() => _settingsTab = 2)),
                                    const Spacer(),
                                  ],
                                ),
                                Container(height: 1, color: AppColors.gray200),
                                const SizedBox(height: 32),
                                if (_settingsTab == 0)
                                  _profileCard()
                                else if (_settingsTab == 1)
                                  _securityCards()
                                else
                                  _chatPrefsCard(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 32,
                bottom: 32,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.white,
                    foregroundColor: AppColors.red600,
                    elevation: 4,
                    shadowColor: const Color(0x26EF4444),
                    side: BorderSide(color: AppColors.red500.withValues(alpha: 0.2)),
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
                  ),
                  onPressed: () async {
                    await ref.read(authNotifierProvider.notifier).logout();
                    if (!context.mounted) return;
                    context.go(AppRoutes.login);
                  },
                  icon: const Icon(Icons.logout, size: 18),
                  label: Text('退出登录', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _tab(String label, bool sel, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: sel ? AppColors.blue600 : AppColors.gray500,
              ),
            ),
            const SizedBox(height: 10),
            Container(
              height: 2,
              width: 72,
              decoration: BoxDecoration(
                color: sel ? AppColors.blue600 : Colors.transparent,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chatPrefsCard() {
    final prefs = ref.watch(chatPreferencesProvider);
    final notifier = ref.read(chatPreferencesProvider.notifier);

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gray100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '对话与检索',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.gray900,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '以下参数用于每次对话请求；temperature 留空则由服务端默认。',
            style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray500),
          ),
          const SizedBox(height: 24),
          Text(
            '检索条数 retrieval_size（1–20）',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.gray700,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '${prefs.retrievalSize}',
                  style: GoogleFonts.inter(fontSize: 14, color: AppColors.gray600),
                ),
              ),
              Expanded(
                child: Slider(
                  min: 1,
                  max: 20,
                  divisions: 19,
                  label: '${prefs.retrievalSize}',
                  value: prefs.retrievalSize.toDouble(),
                  onChanged: (v) => notifier.setRetrievalSize(v.round()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'temperature（可选，0–2）',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: AppColors.gray700,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _chatTempCtrl,
            focusNode: _chatTempFocus,
            decoration: _input(hint: '留空则使用服务端默认'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            onChanged: notifier.setTemperatureText,
          ),
          ],
        ),
      ),
    );
  }

  Widget _profileCard() {
    final avatarChar = _usernameCtrl.text.isNotEmpty
        ? String.fromCharCode(_usernameCtrl.text.runes.first)
        : '?';
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gray100),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_profileLoading)
              const LinearProgressIndicator(minHeight: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 96,
                child: Text('头像', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.gray700)),
              ),
              Row(
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.avatarGradient,
                      boxShadow: const [BoxShadow(blurRadius: 4, offset: Offset(0, 1))],
                    ),
                    alignment: Alignment.center,
                    child: Text(avatarChar, style: GoogleFonts.inter(fontSize: 22, fontWeight: FontWeight.w500, color: Colors.white)),
                  ),
                  const SizedBox(width: 20),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('头像', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.gray800)),
                      const SizedBox(height: 4),
                      Text('与用户名首字同步展示', style: GoogleFonts.inter(fontSize: 12, color: AppColors.gray400)),
                    ],
                  ),
                ],
              ),
            ],
          ),
          Divider(height: 48, color: AppColors.gray50),
          _profileRow(
            '邮箱',
            Text(
              _emailDisplay.isEmpty ? '—' : _emailDisplay,
              style: GoogleFonts.inter(fontSize: 14, color: AppColors.gray600),
            ),
          ),
          const SizedBox(height: 16),
          _profileRow(
            '用户名',
            TextField(
              controller: _usernameCtrl,
              onChanged: (_) => setState(() {}),
              decoration: _input(hint: '用户名'),
            ),
          ),
          const SizedBox(height: 28),
          Row(
            children: [
              FilledButton(
                onPressed: _profileLoading ? null : _saveProfile,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('保存修改', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500)),
              ),
              const SizedBox(width: 12),
              OutlinedButton(
                onPressed: _profileLoading ? null : _loadProfile,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                  side: BorderSide(color: AppColors.gray200),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('重置', style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.gray700)),
              ),
              if (_saved) ...[
                const SizedBox(width: 16),
                Icon(Icons.check_circle, size: 18, color: AppColors.emerald600),
                const SizedBox(width: 6),
                Text('保存成功', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.emerald600)),
              ],
            ],
          ),
          if (ref.watch(authNotifierProvider).userOrNull?.role == 'admin') ...[
            Divider(height: 48, color: AppColors.gray50),
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => context.push(AppRoutes.adminUsers),
                borderRadius: BorderRadius.circular(12),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Icon(Icons.admin_panel_settings_outlined,
                          color: AppColors.blue600),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '用户管理',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '管理员：增删改用户',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: AppColors.gray500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right, color: AppColors.gray400),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
        ),
      ),
    );
  }

  Widget _profileRow(String label, Widget field) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(label, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.gray700)),
          ),
        ),
        Expanded(child: field),
      ],
    );
  }

  InputDecoration _input({String? hint}) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.searchFill,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.gray200)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: AppColors.gray200)),
    );
  }

  Widget _securityCards() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('修改登录密码', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray900)),
              const SizedBox(height: 20),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('当前密码', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.gray700)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _curPwCtrl,
                      obscureText: !_showCur,
                      decoration: _input().copyWith(
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _showCur = !_showCur),
                          icon: Icon(_showCur ? Icons.visibility_off : Icons.visibility, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('新密码', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.gray700)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _newPwCtrl,
                      obscureText: !_showNew,
                      onChanged: (_) => setState(() {}),
                      decoration: _input(hint: '至少8位，包含字母与数字').copyWith(
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _showNew = !_showNew),
                          icon: Icon(_showNew ? Icons.visibility_off : Icons.visibility, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _pwBar(1)),
                        const SizedBox(width: 6),
                        Expanded(child: _pwBar(2)),
                        const SizedBox(width: 6),
                        Expanded(child: _pwBar(3)),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text('确认新密码', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.gray700)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _confPwCtrl,
                      obscureText: !_showConf,
                      decoration: _input().copyWith(
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _showConf = !_showConf),
                          icon: Icon(_showConf ? Icons.visibility_off : Icons.visibility, size: 18),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton(
                        onPressed: _pwChanging ? null : _changePassword,
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _pwChanging
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : Text('确认修改', style: GoogleFonts.inter(fontSize: 14)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('绑定联系方式', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray900)),
              const SizedBox(height: 20),
              _bindTile(Icons.smartphone_outlined, '手机号码', '已绑定：138****8888'),
              const SizedBox(height: 12),
              _bindTile(Icons.mail_outline, '电子邮箱', _emailDisplay.isEmpty ? '登录邮箱' : '已绑定：$_emailDisplay'),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('登录设备管理', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray900)),
                  TextButton(
                    onPressed: () {},
                    child: Text('退出所有非当前设备', style: GoogleFonts.inter(fontSize: 13, color: AppColors.red600)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.gray100),
                ),
                child: Column(
                  children: [
                    _deviceRow('MacBook Pro (当前设备)', 'IP: 192.168.1.100 · 刚刚登录 · 北京市', online: true),
                    Divider(height: 1, color: AppColors.gray100),
                    _deviceRow('iPhone 14 Pro', 'IP: 10.0.0.5 · 2 小时前登录 · 上海市', online: false),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('账号注销', style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.w600, color: AppColors.gray900)),
              const SizedBox(height: 8),
              Text(
                '注销账号将永久删除您的所有个人信息、知识库文档及历史对话数据，且无法恢复。为保障企业数据安全，此操作需经过二次验证。请谨慎操作。',
                style: GoogleFonts.inter(fontSize: 13, height: 1.55, color: AppColors.gray500),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () {},
                icon: const Icon(Icons.warning_amber_outlined, size: 18),
                label: Text('账号注销', style: GoogleFonts.inter(fontSize: 14)),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.gray500,
                  side: BorderSide(color: AppColors.gray200),
                  backgroundColor: AppColors.gray50,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _pwBar(int level) {
    final ok = _strength >= level;
    Color c;
    if (!ok) {
      return Container(height: 4, decoration: BoxDecoration(color: AppColors.gray200, borderRadius: BorderRadius.circular(999)));
    }
    if (level == 1) {
      c = const Color(0xFFF87171);
    } else if (level == 2) {
      c = const Color(0xFFFBBF24);
    } else {
      c = AppColors.emerald600;
    }
    return Container(height: 4, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(999)));
  }

  Widget _card({required Widget child}) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Container(
        padding: const EdgeInsets.all(28),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.gray100),
          boxShadow: [
            BoxShadow(color: Colors.black.withValues(alpha: 0.03), blurRadius: 8, offset: const Offset(0, 2)),
          ],
        ),
        child: child,
      ),
    );
  }

  Widget _bindTile(IconData icon, String title, String sub) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF9F9FA),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gray100),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gray100),
              boxShadow: const [BoxShadow(blurRadius: 4, offset: Offset(0, 1), color: Color(0x0A000000))],
            ),
            child: Icon(icon, size: 20, color: AppColors.gray600),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.gray900)),
                const SizedBox(height: 4),
                Text(sub, style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray500)),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              side: BorderSide(color: AppColors.gray200),
            ),
            child: Text('更换绑定', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.gray700)),
          ),
        ],
      ),
    );
  }

  Widget _deviceRow(String title, String sub, {required bool online}) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(online ? Icons.desktop_windows_outlined : Icons.smartphone_outlined,
              size: 32, color: online ? AppColors.blue500 : AppColors.gray400),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(title, style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.gray900)),
                    ),
                    if (online) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.emerald50,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.emerald100),
                        ),
                        child: Text('在线', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.w500, color: AppColors.emerald600)),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(sub, style: GoogleFonts.inter(fontSize: 12, color: AppColors.gray500)),
              ],
            ),
          ),
          if (!online)
            OutlinedButton(
              onPressed: () {},
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text('下线设备', style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray600)),
            ),
        ],
      ),
    );
  }
}

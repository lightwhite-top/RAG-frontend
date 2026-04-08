import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/network/api_exception.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import 'application/auth_notifier.dart';

/// 登录 / 注册：对齐 OpenAPI `POST /auth/login`、`/auth/register`、`/auth/register/code`。
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _isLogin = true;
  bool _showPassword = false;
  bool _showConfirm = false;
  bool _rememberMe = false;
  String _regPasswordForStrength = '';
  bool _loading = false;
  bool _codeSending = false;
  int _resendSeconds = 0;
  Timer? _resendTimer;

  late final TextEditingController _loginEmail = TextEditingController();
  late final TextEditingController _loginPassword = TextEditingController();

  late final TextEditingController _regEmail = TextEditingController();
  late final TextEditingController _regCode = TextEditingController();
  late final TextEditingController _regUsername = TextEditingController();
  late final TextEditingController _regPassword = TextEditingController();
  late final TextEditingController _regConfirm = TextEditingController();

  @override
  void dispose() {
    _resendTimer?.cancel();
    _loginEmail.dispose();
    _loginPassword.dispose();
    _regEmail.dispose();
    _regCode.dispose();
    _regUsername.dispose();
    _regPassword.dispose();
    _regConfirm.dispose();
    super.dispose();
  }

  int get _strength {
    final p = _regPasswordForStrength;
    if (p.isEmpty) return 0;
    if (p.length < 6) return 1;
    if (p.length < 10) return 2;
    return 3;
  }

  void _startResendCountdown(int seconds) {
    _resendTimer?.cancel();
    setState(() => _resendSeconds = seconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_resendSeconds <= 1) {
        t.cancel();
        setState(() => _resendSeconds = 0);
      } else {
        setState(() => _resendSeconds--);
      }
    });
  }

  Future<void> _sendVerificationCode() async {
    final email = _regEmail.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先填写邮箱')),
      );
      return;
    }
    setState(() => _codeSending = true);
    try {
      final result = await ref.read(authNotifierProvider.notifier).sendRegisterVerificationCode(email);
      if (!mounted) return;
      final after = result.resendAfter ?? 60;
      _startResendCountdown(after);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('验证码已发送${result.expiresIn != null ? '，${result.expiresIn}s 内有效' : ''}')),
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
      if (mounted) setState(() => _codeSending = false);
    }
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (_isLogin) {
      final email = _loginEmail.text.trim();
      final password = _loginPassword.text;
      if (email.isEmpty || password.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('请填写邮箱与密码')),
        );
        return;
      }
      setState(() => _loading = true);
      try {
        await ref.read(authNotifierProvider.notifier).login(
              email: email,
              password: password,
              rememberMe: _rememberMe,
            );
        if (!mounted) return;
        context.go(AppRoutes.chat);
      } on ApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message)),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$e')),
          );
        }
      } finally {
        if (mounted) setState(() => _loading = false);
      }
      return;
    }

    final email = _regEmail.text.trim();
    final code = _regCode.text.trim();
    final username = _regUsername.text.trim();
    final pw = _regPassword.text;
    final confirm = _regConfirm.text;
    if (email.isEmpty || code.isEmpty || username.isEmpty || pw.isEmpty || confirm.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请填写邮箱、验证码、用户名与密码')),
      );
      return;
    }
    if (pw != confirm) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('两次密码不一致')),
      );
      return;
    }
    setState(() => _loading = true);
    try {
      await ref.read(authNotifierProvider.notifier).register(
            email: email,
            password: pw,
            username: username,
            verificationCode: code,
          );
      if (!mounted) return;
      context.go(AppRoutes.chat);
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFF4F4F5),
                  Color(0xFFF9F9FA),
                  Color(0xFFECECED),
                ],
              ),
            ),
          ),
          Positioned(
            top: MediaQuery.paddingOf(context).top + 4,
            left: 8,
            child: TextButton.icon(
              onPressed: () => context.go(AppRoutes.landing),
              icon: Icon(Icons.arrow_back_ios_new, size: 14, color: AppColors.gray600),
              label: Text(
                '返回首页',
                style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray600),
              ),
            ),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(28, 36, 28, 36),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.gray100),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 30,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.blue600,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.blue500.withValues(alpha: 0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: const Icon(Icons.psychology, color: Colors.white, size: 28),
                      ),
                      const SizedBox(height: 16),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: 'NovaRAG',
                              style: GoogleFonts.inter(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.gray900,
                              ),
                            ),
                            TextSpan(
                              text: '.',
                              style: GoogleFonts.inter(
                                fontSize: 24,
                                fontWeight: FontWeight.w700,
                                color: AppColors.blue600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '企业级智能知识库与问答系统',
                        style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray500),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: AppColors.gray100.withValues(alpha: 0.8),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _tabBtn(
                                label: '登录',
                                selected: _isLogin,
                                onTap: () => setState(() => _isLogin = true),
                              ),
                            ),
                            Expanded(
                              child: _tabBtn(
                                label: '注册',
                                selected: !_isLogin,
                                onTap: () => setState(() => _isLogin = false),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _isLogin ? _loginForm(context) : _registerForm(context),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 24,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                      onPressed: () {},
                      child: Text('隐私政策', style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray500)),
                    ),
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: const BoxDecoration(color: Color(0xFFD1D5DB), shape: BoxShape.circle),
                    ),
                    TextButton(
                      onPressed: () {},
                      child: Text('服务条款', style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray500)),
                    ),
                  ],
                ),
                Text(
                  '© 2024 NovaRAG Enterprise. 保留所有权利。',
                  style: GoogleFonts.inter(fontSize: 12, color: AppColors.gray400, letterSpacing: 0.3),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabBtn({
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? AppColors.white : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          alignment: Alignment.center,
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: selected ? AppColors.gray900 : AppColors.gray500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _loginForm(BuildContext context) {
    return Column(
      key: const ValueKey('login'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('邮箱'),
        const SizedBox(height: 6),
        TextField(
          controller: _loginEmail,
          keyboardType: TextInputType.emailAddress,
          autocorrect: false,
          decoration: _fieldDeco(hint: 'name@example.com'),
        ),
        const SizedBox(height: 14),
        _label('密码'),
        const SizedBox(height: 6),
        TextField(
          controller: _loginPassword,
          obscureText: !_showPassword,
          decoration: _fieldDeco(hint: '请输入密码').copyWith(
            suffixIcon: IconButton(
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility, size: 18, color: AppColors.gray400),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: Checkbox(
                    value: _rememberMe,
                    onChanged: (v) =>
                        setState(() => _rememberMe = v ?? false),
                  ),
                ),
                Text('记住我', style: GoogleFonts.inter(fontSize: 13, color: AppColors.gray600)),
              ],
            ),
            const Spacer(),
            TextButton(
              onPressed: () {},
              child: Text('忘记密码？', style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.blue600)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _loading ? null : _submit,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _loading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text('登录', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }

  Widget _registerForm(BuildContext context) {
    return Column(
      key: const ValueKey('reg'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _label('邮箱'),
        const SizedBox(height: 6),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: TextField(
                controller: _regEmail,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                decoration: _fieldDeco(hint: 'name@example.com'),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              height: 48,
              child: OutlinedButton(
                onPressed: (_codeSending || _resendSeconds > 0) ? null : _sendVerificationCode,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _codeSending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _resendSeconds > 0 ? '${_resendSeconds}s' : '发送验证码',
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
                      ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _label('邮箱验证码'),
        const SizedBox(height: 6),
        TextField(
          controller: _regCode,
          // Web 上 TextInputType.number 常导致无法删至空，改用 text + 仅数字
          keyboardType: TextInputType.text,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: _fieldDeco(hint: '请输入邮件中的验证码'),
        ),
        const SizedBox(height: 14),
        _label('用户名'),
        const SizedBox(height: 6),
        TextField(
          controller: _regUsername,
          autocorrect: false,
          decoration: _fieldDeco(hint: '设置登录用用户名'),
        ),
        const SizedBox(height: 14),
        _label('密码'),
        const SizedBox(height: 6),
        TextField(
          controller: _regPassword,
          obscureText: !_showPassword,
          onChanged: (v) => setState(() => _regPasswordForStrength = v),
          decoration: _fieldDeco(hint: '至少8位，包含字母与数字').copyWith(
            suffixIcon: IconButton(
              onPressed: () => setState(() => _showPassword = !_showPassword),
              icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility, size: 18, color: AppColors.gray400),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: _strengthBar(1)),
            const SizedBox(width: 6),
            Expanded(child: _strengthBar(2)),
            const SizedBox(width: 6),
            Expanded(child: _strengthBar(3)),
          ],
        ),
        const SizedBox(height: 14),
        _label('确认密码'),
        const SizedBox(height: 6),
        TextField(
          controller: _regConfirm,
          obscureText: !_showConfirm,
          decoration: _fieldDeco(hint: '请再次输入密码').copyWith(
            suffixIcon: IconButton(
              onPressed: () => setState(() => _showConfirm = !_showConfirm),
              icon: Icon(_showConfirm ? Icons.visibility_off : Icons.visibility, size: 18, color: AppColors.gray400),
            ),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: _loading ? null : _submit,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
          child: _loading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text('注册', style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }

  Widget _strengthBar(int level) {
    final ok = _strength >= level;
    Color c;
    if (!ok) {
      return Container(
        height: 4,
        decoration: BoxDecoration(color: AppColors.gray200, borderRadius: BorderRadius.circular(999)),
      );
    }
    if (level == 1) {
      c = const Color(0xFFF87171);
    } else if (level == 2) {
      c = const Color(0xFFFBBF24);
    } else {
      c = AppColors.emerald600;
    }
    return Container(
      height: 4,
      decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(999)),
    );
  }

  Widget _label(String t) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(t, style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500, color: AppColors.gray700)),
    );
  }

  InputDecoration _fieldDeco({required String hint}) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.inter(fontSize: 14, color: AppColors.gray400),
      filled: true,
      fillColor: AppColors.searchFill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.gray200),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: AppColors.gray200),
      ),
    );
  }
}

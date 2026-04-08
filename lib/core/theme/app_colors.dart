import 'package:flutter/material.dart';

/// 与 `docs/RAG` 中 NovaRAG（Tailwind blue / gray）视觉一致。
abstract final class AppColors {
  AppColors._();

  static const Color white = Color(0xFFFFFFFF);
  static const Color ink = Color(0xFF111827);
  static const Color inkStrong = Color(0xFF030213);

  static const Color gray900 = Color(0xFF111827);
  static const Color gray800 = Color(0xFF1F2937);
  static const Color gray700 = Color(0xFF374151);
  static const Color gray600 = Color(0xFF4B5563);
  static const Color gray500 = Color(0xFF6B7280);
  static const Color gray400 = Color(0xFF9CA3AF);
  static const Color gray200 = Color(0xFFE5E7EB);
  static const Color gray100 = Color(0xFFF3F4F6);
  static const Color gray50 = Color(0xFFF9FAFB);

  /// 侧栏背景 `#f9f9f9`
  static const Color sidebarBg = Color(0xFFF9F9F9);
  static const Color pageBg = Color(0xFFFFFFFF);
  static const Color mutedBg = Color(0xFFF4F4F4);

  static const Color blue500 = Color(0xFF3B82F6);
  static const Color blue600 = Color(0xFF2563EB);
  static const Color blue700 = Color(0xFF1D4ED8);
  static const Color blue800 = Color(0xFF1E40AF);
  static const Color blue100 = Color(0xFFDBEAFE);
  static const Color blue50 = Color(0xFFEFF6FF);

  static const Color emerald600 = Color(0xFF059669);
  static const Color emerald700 = Color(0xFF047857);
  static const Color emerald50 = Color(0xFFECFDF5);
  static const Color emerald100 = Color(0xFFD1FAE5);

  static const Color red500 = Color(0xFFEF4444);
  static const Color red600 = Color(0xFFDC2626);
  static const Color red50 = Color(0xFFFEF2F2);

  static final Color line = Color.fromRGBO(0, 0, 0, 0.1);
  static const Color borderGray = Color(0xFFE5E7EB);

  static const Color primary = blue600;
  static const Color primaryDark = blue700;
  static const Color accent = blue600;
  static const Color accentMid = blue500;
  /// 浅蓝选中底（约 10% 透明度）
  static const Color accentSoft = Color(0x1A3B82F6);
  static const Color onSurface = gray900;
  static const Color onSurfaceVariant = gray500;
  static const Color muted = gray500;
  static const Color outline = gray200;

  static const Color bg = pageBg;
  static const Color bgElevated = gray50;
  static const Color surface = Color(0xF2FFFFFF);

  static const Color background = pageBg;
  static const Color surfaceSolid = white;

  /// 用户消息气泡（原型 `bg-[#f4f4f4]`）
  static const Color userBubble = Color(0xFFF4F4F4);

  /// 输入区灰底 `bg-[#f4f4f4]`
  static const Color inputFill = Color(0xFFF4F4F4);
  static const Color searchFill = Color(0xFFF9F9F9);

  static const Color tableHeaderBg = Color(0xFFFAFAFA);
  static const Color tableFooterBg = Color(0xFFFAFAFA);

  static const LinearGradient avatarGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [blue500, blue600],
  );
}

/// Flutter 旧版本兼容：项目内大量使用 `withValues(alpha: x)`。
extension ColorWithValuesCompat on Color {
  Color withValues({double? alpha, double? red, double? green, double? blue}) {
    var c = this;
    if (red != null || green != null || blue != null) {
      c = Color.fromARGB(
        c.alpha,
        red != null ? (red * 255).round().clamp(0, 255) : c.red,
        green != null ? (green * 255).round().clamp(0, 255) : c.green,
        blue != null ? (blue * 255).round().clamp(0, 255) : c.blue,
      );
    }
    if (alpha != null) {
      return c.withOpacity(alpha.clamp(0, 1).toDouble());
    }
    return c;
  }
}

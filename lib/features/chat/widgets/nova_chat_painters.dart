import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

/// 对话区纸张感背景：渐变 + 极淡点阵。
class NovaChatBackdropPainter extends CustomPainter {
  NovaChatBackdropPainter({this.seed = 0});

  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bg = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFFF8FAFC),
          Color(0xFFF1F5F9),
          Color(0xFFEEF2FF),
        ],
        stops: [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bg);

    final dot = Paint()..color = AppColors.blue600.withValues(alpha: 0.06);
    const step = 22.0;
    var o = (seed % 7) * 0.0;
    for (var x = -o; x < size.width + step; x += step) {
      for (var y = -o; y < size.height + step; y += step) {
        canvas.drawCircle(Offset(x, y), 1.1, dot);
      }
    }

    final vignette = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.2),
        radius: 1.05,
        colors: [
          Colors.transparent,
          AppColors.blue800.withValues(alpha: 0.04),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, vignette);
  }

  @override
  bool shouldRepaint(covariant NovaChatBackdropPainter oldDelegate) =>
      oldDelegate.seed != seed;
}

/// 标题栏底部分割线：中间略亮的细线。
class NovaHeaderUnderlinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 1;
    final grad = Paint()
      ..shader = ui.Gradient.linear(
        Offset(0, y),
        Offset(size.width, y),
        [
          Colors.transparent,
          AppColors.blue500.withValues(alpha: 0.35),
          AppColors.blue600.withValues(alpha: 0.5),
          AppColors.blue500.withValues(alpha: 0.35),
          Colors.transparent,
        ],
        [0, 0.25, 0.5, 0.75, 1],
      );
    canvas.drawLine(Offset(0, y), Offset(size.width, y), grad);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 发送按钮：轻微斜向高光条。
class NovaSendButtonPainter extends CustomPainter {
  NovaSendButtonPainter({required this.pressed});

  final bool pressed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(14),
    );
    final base = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: pressed
            ? [AppColors.blue700, AppColors.blue800]
            : [AppColors.blue500, AppColors.blue700],
      ).createShader(Offset.zero & size);
    canvas.drawRRect(r, base);

    final gloss = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: 0.22),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.55));
    canvas.save();
    canvas.clipRRect(r);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height * 0.5), gloss);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant NovaSendButtonPainter oldDelegate) =>
      oldDelegate.pressed != pressed;
}

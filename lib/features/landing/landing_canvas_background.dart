import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// 落地页全屏动态背景：用 [CustomPainter] 实现（与 Canvas 2D 相同的绘制模型）。
///
/// 渐变底 + 缓慢漂移的光斑 + 粒子与弱连线，嵌入 [Stack] 底层即可。
class LandingCanvasBackground extends StatefulWidget {
  const LandingCanvasBackground({super.key});

  @override
  State<LandingCanvasBackground> createState() =>
      _LandingCanvasBackgroundState();
}

class _LandingCanvasBackgroundState extends State<LandingCanvasBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) {
          return CustomPaint(
            painter: _LandingBgPainter(t: _ctrl.value),
          );
        },
      ),
    );
  }
}

class _LandingBgPainter extends CustomPainter {
  _LandingBgPainter({required this.t});

  /// 0～1 循环
  final double t;

  static const int _particleCount = 42;
  static const double _linkDist = 118;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final w = size.width;
    final h = size.height;
    final rect = Offset.zero & size;

    // --- 基底渐变 ---
    final base = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color(0xFF0A0E1A),
          Color(0xFF111827),
          Color(0xFF1E3A5F),
        ],
      ).createShader(rect);
    canvas.drawRect(rect, base);

    final tau = math.pi * 2 * t;

    // --- 漂移光斑（大径向渐变）---
    final cx1 = w * (0.12 + 0.06 * math.sin(tau * 0.9));
    final cy1 = h * (0.18 + 0.05 * math.cos(tau * 0.75));
    final g1 = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.blue500.withValues(alpha: 0.32),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(cx1, cy1), radius: w * 0.42));
    canvas.drawCircle(Offset(cx1, cy1), w * 0.42, g1);

    final cx2 = w * (0.88 + 0.04 * math.cos(tau * 0.85));
    final cy2 = h * (0.55 + 0.06 * math.sin(tau * 0.65));
    final g2 = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF60A5FA).withValues(alpha: 0.2),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(cx2, cy2), radius: h * 0.38));
    canvas.drawCircle(Offset(cx2, cy2), h * 0.38, g2);

    // --- 粒子位置（确定性 + 缓慢扰动）---
    final points = <Offset>[];
    for (var i = 0; i < _particleCount; i++) {
      final u = (i * 0.6180339887) % 1.0;
      final v = (i * 0.4142135623) % 1.0;
      final ox = u * w + math.sin(tau + i * 0.41) * 14;
      final oy = v * h + math.cos(tau * 0.73 + i * 0.37) * 12;
      points.add(Offset(ox, oy));
    }

    // --- 弱连线 ---
    final linePaint = Paint()
      ..strokeWidth = 0.85
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var i = 0; i < points.length; i++) {
      for (var j = i + 1; j < points.length; j++) {
        final d = (points[i] - points[j]).distance;
        if (d >= _linkDist) continue;
        final a = (1 - d / _linkDist) * 0.14;
        linePaint.color = Colors.white.withValues(alpha: a);
        canvas.drawLine(points[i], points[j], linePaint);
      }
    }

    // --- 粒子点 ---
    for (var i = 0; i < points.length; i++) {
      final r = 1.1 + (i % 4) * 0.35;
      final dot = Paint()
        ..color = Colors.white.withValues(alpha: 0.12 + (i % 5) * 0.03)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 0.6);
      canvas.drawCircle(points[i], r, dot);
    }

    // --- 细颗粒（确定性位置，避免每帧随机闪烁）---
    _drawGrain(canvas, size, t);
  }

  void _drawGrain(Canvas canvas, Size size, double t) {
    final p = Paint()..style = PaintingStyle.fill;
    final n = (size.shortestSide * 0.55).round().clamp(48, 140);
    for (var k = 0; k < n; k++) {
      final u = (k * 0.127) % 1.0;
      final v = (k * 0.379) % 1.0;
      final x = u * size.width + math.sin(t * math.pi * 2 + k * 0.31) * 4;
      final y = v * size.height + math.cos(t * math.pi * 1.6 + k * 0.52) * 4;
      p.color = Colors.white.withValues(alpha: 0.018 + (k % 7) * 0.0028);
      canvas.drawCircle(Offset(x, y), 0.65, p);
    }
  }

  @override
  bool shouldRepaint(covariant _LandingBgPainter oldDelegate) =>
      oldDelegate.t != t;
}

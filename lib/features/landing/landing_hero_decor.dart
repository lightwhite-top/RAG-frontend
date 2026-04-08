import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// 首屏空白区装饰：环境网格、玻璃拟态信息卡、浮动标签与轻量动画。
/// 与主文案分层叠放，不抢阅读焦点。
class LandingHeroDecor extends StatefulWidget {
  const LandingHeroDecor({
    super.key,
    required this.entrance,
    required this.topInset,
  });

  final Animation<double> entrance;
  final double topInset;

  @override
  State<LandingHeroDecor> createState() => _LandingHeroDecorState();
}

class _LandingHeroDecorState extends State<LandingHeroDecor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ambient;

  @override
  void initState() {
    super.initState();
    _ambient = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat();
  }

  @override
  void dispose() {
    _ambient.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: Listenable.merge([widget.entrance, _ambient]),
        builder: (context, child) {
          final e = widget.entrance.value;
          final t = _ambient.value;
          final w = MediaQuery.sizeOf(context).width;
          final h = MediaQuery.sizeOf(context).height;

          return Stack(
            clipBehavior: Clip.none,
            fit: StackFit.expand,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _HeroAmbientPainter(
                    progress: t,
                    fade: e,
                  ),
                ),
              ),
              Positioned(
                right: w > 400 ? 32 : 16,
                bottom: h * 0.18,
                child: Opacity(
                  opacity: (0.25 * e).clamp(0.0, 1.0),
                  child: _orbitDots(t),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _orbitDots(double t) {
    return SizedBox(
      width: 56,
      height: 56,
      child: CustomPaint(
        painter: _OrbitPainter(t: t),
      ),
    );
  }
}

class _HeroAmbientPainter extends CustomPainter {
  _HeroAmbientPainter({
    required this.progress,
    required this.fade,
  });

  final double progress;
  final double fade;

  @override
  void paint(Canvas canvas, Size size) {
    if (fade <= 0.01) return;

    final w = size.width;
    final h = size.height;
    final p = Paint()
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // 淡斜向网格
    const step = 52.0;
    final ox = (progress * step * 2) % step;
    p.color = Colors.white.withValues(alpha: 0.04 * fade);
    for (var x = -step + ox; x < w + step; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x + h * 0.35, h), p);
    }
    p.color = Colors.white.withValues(alpha: 0.035 * fade);
    for (var y = 0.0; y < h; y += step) {
      canvas.drawLine(Offset(0, y), Offset(w, y + step * 0.2), p);
    }

    // 大弧装饰（右下）
    final arc = Path()
      ..addArc(
        Rect.fromCircle(
          center: Offset(w * 0.92, h * 0.88),
          radius: w * 0.28,
        ),
        math.pi * 0.85,
        math.pi * 0.45,
      );
    p
      ..color = AppColors.blue100.withValues(alpha: 0.06 * fade)
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    canvas.drawPath(arc, p);
  }

  @override
  bool shouldRepaint(covariant _HeroAmbientPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.fade != fade;
}

class _OrbitPainter extends CustomPainter {
  _OrbitPainter({required this.t});

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 2;
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.12);

    canvas.drawCircle(c, r * 0.72, p);

    for (var i = 0; i < 3; i++) {
      final a = t * math.pi * 2 + i * (math.pi * 2 / 3);
      final dot = Offset(c.dx + math.cos(a) * r * 0.55, c.dy + math.sin(a) * r * 0.55);
      canvas.drawCircle(
        dot,
        3,
        Paint()
          ..color =
              AppColors.blue500.withValues(alpha: 0.5 + 0.2 * i / 3),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) => oldDelegate.t != t;
}

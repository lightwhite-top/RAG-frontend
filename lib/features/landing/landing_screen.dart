import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/auth/token_storage.dart';
import 'landing_canvas_background.dart';
import 'landing_hero_decor.dart';

/// 应用入口落地页：固定背景 + 滚轮/拖动驱动前景区块渐进切换。
class LandingScreen extends StatefulWidget {
  const LandingScreen({super.key});

  @override
  State<LandingScreen> createState() => _LandingScreenState();
}

class _LandingScreenState extends State<LandingScreen>
    with TickerProviderStateMixin {
  static const _heroMainTitles = ['文档入库', '语义检索', 'RAG对话'];

  /// 与三章对应的完整路径式副文案（随主标题循环）。
  static const _heroPathLines = [
    '企业知识库 · 上传处理 · 任务队列可追踪 · 文档入库',
    '自然语言查询 · 命中片段与分数 · 来源可解释 · 语义检索',
    '检索增强生成 · 流式回答 · request_id 链路可观测 · RAG对话',
  ];
  static const _heroBgAssets = [
    'assets/images/landing/doc.png',
    'assets/images/landing/data.png',
    'assets/images/landing/chat.png',
  ];

  late final AnimationController _heroEntrance;
  late final AnimationController _heroTitleCycle;
  late final AnimationController _snapAnim;
  late final ScrollController _metricsScrollController;
  Timer? _heroAutoTimer;
  Timer? _metricsInertiaTimer;
  double _metricsWheelVelocity = 0;
  final GlobalKey _metricsViewportKey = GlobalKey();
  final GlobalKey _metricsPart1Key = GlobalKey();
  final GlobalKey _metricsPart2Key = GlobalKey();
  final GlobalKey _metricsPart3Key = GlobalKey();
  final GlobalKey _metricsHeaderKey = GlobalKey();
  Offset? _heroPointerPos;
  _HeroPointerZone _heroPointerZone = _HeroPointerZone.center;

  /// 当前首屏大字标题相位（与 [_heroPathLines] 对齐）。
  int _heroCycleIndex = 0;

  /// 非空时表示正在播放「旧文案向上退出 → 新文案进入」的前半段所用文案。
  String? _heroOutgoingTitle;
  String? _heroOutgoingPath;

  /// 大字循环：旧文案向上退出所占时间比（其余为逐字进入）。
  static const double _heroTitleExitFrac = 0.32;

  /// 已落定的页索引。
  int _pageIndex = 0;

  /// 非空表示正在从 [_pageIndex] 过渡到 [_toPage]，[_t] 为线性进度 0→1。
  int? _toPage;
  double _t = 0;
  double _wheelMomentum = 0;
  int _lastWheelMs = 0;

  /// 滚轮/拖动约多少像素行程完成一整页过渡（越大越慢、越跟手）。
  static const double _pixelsPerTransition = 760;

  @override
  void initState() {
    super.initState();
    _metricsScrollController = ScrollController();
    _heroEntrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3400),
    );
    _heroEntrance.addStatusListener(_onHeroEntranceStatus);
    _heroTitleCycle = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    );
    _heroTitleCycle.addStatusListener(_onHeroTitleCycleStatus);
    _snapAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 920));
    _snapAnim.addStatusListener(_onSnapStatus);
    _snapAnim.addListener(_onSnapFrame);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _heroEntrance.forward();
    });
  }

  void _onHeroEntranceStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    _heroTitleCycle.forward(from: 0);
  }

  void _onHeroTitleCycleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) return;
    setState(() {
      _heroOutgoingTitle = null;
      _heroOutgoingPath = null;
    });
    _heroAutoTimer?.cancel();
    _heroAutoTimer = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      setState(() {
        _heroOutgoingTitle = _heroMainTitles[_heroCycleIndex];
        _heroOutgoingPath = _heroPathLines[_heroCycleIndex];
        _heroCycleIndex =
            (_heroCycleIndex + 1) % _heroMainTitles.length;
      });
      _heroTitleCycle.forward(from: 0);
    });
  }

  void _onSnapStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed) return;
    if (!mounted || _toPage == null) return;
    setState(() {
      _pageIndex = _toPage!;
      _toPage = null;
      _t = 0;
    });
    _snapAnim.reset();
  }

  void _onSnapFrame() {
    if (!mounted) return;
    if (!_snapAnim.isAnimating) return;
    setState(() => _t = _snapAnim.value);
  }

  @override
  void dispose() {
    _heroAutoTimer?.cancel();
    _metricsInertiaTimer?.cancel();
    _metricsScrollController.dispose();
    _snapAnim.removeListener(_onSnapFrame);
    _snapAnim.removeStatusListener(_onSnapStatus);
    _snapAnim.dispose();
    _heroEntrance.removeStatusListener(_onHeroEntranceStatus);
    _heroEntrance.dispose();
    _heroTitleCycle.removeStatusListener(_onHeroTitleCycleStatus);
    _heroTitleCycle.dispose();
    super.dispose();
  }

  double _h(BuildContext context) => MediaQuery.sizeOf(context).height;

  /// 首屏 + 第二页长滚动叙事
  int get _pageCount => 2;

  double _smoothT(double t) =>
      Curves.easeInOutCubic.transform(t.clamp(0.0, 1.0));

  /// 用于顶栏 / 指示点：0≈首屏，最后一页≈pageCount-1。
  double _effectivePage() {
    if (_toPage == null) return _pageIndex.toDouble();
    return _pageIndex + _smoothT(_t) * (_toPage! - _pageIndex);
  }

  void _stopSnapIfRunning() {
    if (_snapAnim.isAnimating) {
      _snapAnim.stop();
      setState(() => _t = _snapAnim.value.clamp(0.0, 1.0));
    }
  }

  void _nudgeFromWheel(double dy) {
    if (dy.abs() < 0.05) return;
    _stopSnapIfRunning();
    final now = DateTime.now().millisecondsSinceEpoch;
    final dt = _lastWheelMs == 0 ? 16 : (now - _lastWheelMs).clamp(1, 80);
    _lastWheelMs = now;
    final raw = (dy / _pixelsPerTransition).clamp(-0.22, 0.22);
    final sameDir = _wheelMomentum == 0 || _wheelMomentum.sign == raw.sign;
    final decay = dt > 34 ? 0.6 : 0.8;
    _wheelMomentum = sameDir
        ? (_wheelMomentum * decay + raw * 1.25).clamp(-0.28, 0.28)
        : raw * 0.72;
    final push = (raw + _wheelMomentum * 0.85).clamp(-0.34, 0.34);
    setState(() {
      if (_toPage == null) {
        if (push > 0 && _pageIndex < _pageCount - 1) {
          _toPage = _pageIndex + 1;
          _t = push.clamp(0.0, 0.46);
        } else if (push < 0 && _pageIndex > 0) {
          _toPage = _pageIndex - 1;
          _t = (-push).clamp(0.0, 0.46);
        }
      } else {
        final forward = _toPage! > _pageIndex;
        if (forward) {
          _t = (_t + push).clamp(0.0, 1.0);
        } else {
          _t = (_t - push).clamp(0.0, 1.0);
        }
        if (_t <= 0) {
          _toPage = null;
        } else if (_t >= 1) {
          _pageIndex = _toPage!;
          _toPage = null;
          _t = 0;
        }
      }
    });
    _kickInertiaSnap();
  }

  void _kickInertiaSnap() {
    if (!mounted || _toPage == null || _snapAnim.isAnimating) return;
    if (_t < 0.2) return;
    final remain = (1 - _t).clamp(0.0, 1.0);
    final ms = (280 + 360 * remain).round().clamp(220, 560);
    _snapAnim.duration = Duration(milliseconds: ms);
    _snapAnim.forward(from: _t.clamp(0.0, 1.0));
    _wheelMomentum *= 0.35;
  }

  void _goToPage(int index) {
    final i = index.clamp(0, _pageCount - 1);
    _stopSnapIfRunning();

    if (_toPage != null && i == _pageIndex) {
      setState(() {
        _toPage = null;
        _t = 0;
      });
      return;
    }
    if (_toPage != null && i == _toPage) {
      setState(() {
        _pageIndex = _toPage!;
        _toPage = null;
        _t = 0;
      });
      _snapAnim.stop();
      _snapAnim.reset();
      return;
    }

    var settledIndex = _pageIndex;
    if (_toPage != null) {
      settledIndex = _t >= 0.5 ? _toPage! : _pageIndex;
    }

    if (i == settledIndex && _toPage == null) return;

    final d = i - settledIndex;
    if (d.abs() > 1) {
      setState(() {
        _pageIndex = i;
        _toPage = null;
        _t = 0;
      });
      return;
    }

    setState(() {
      _pageIndex = settledIndex;
      _toPage = i;
      _t = 0;
    });
    _snapAnim.duration = const Duration(milliseconds: 920);
    _snapAnim.forward(from: 0);
  }

  void _onWheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    if (_toPage == null && _pageIndex == 1) {
      final dy = event.scrollDelta.dy;
      if (_canScrollMetrics(dy)) {
        _scrollMetricsWithInertia(dy);
        return;
      }
      // 第二页滚到边界后，继续滚动时把事件透传给页间切换（可回到第一页）。
      _metricsInertiaTimer?.cancel();
      _metricsWheelVelocity = 0;
    }
    _nudgeFromWheel(event.scrollDelta.dy);
  }

  bool _canScrollMetrics(double dy) {
    if (!_metricsScrollController.hasClients) return false;
    final pos = _metricsScrollController.position;
    const eps = 0.5;
    if (dy < 0) {
      // 向上滚（内容下移）：在顶部则不再消费，交给页切换。
      return pos.pixels > pos.minScrollExtent + eps;
    }
    if (dy > 0) {
      // 向下滚（内容上移）：在底部则不再消费。
      return pos.pixels < pos.maxScrollExtent - eps;
    }
    return false;
  }

  void _scrollMetricsWithInertia(double dy) {
    if (!_metricsScrollController.hasClients) return;
    _metricsInertiaTimer?.cancel();
    final pos = _metricsScrollController.position;
    final next = (pos.pixels + dy).clamp(
      pos.minScrollExtent,
      pos.maxScrollExtent,
    );
    _metricsScrollController.jumpTo(next);

    // 记录滚轮输入速度，随后做一小段衰减滚动，提升网页端“惯性”手感。
    _metricsWheelVelocity =
        (_metricsWheelVelocity * 0.48 + dy * 0.54).clamp(-52.0, 52.0);
    _metricsInertiaTimer = Timer.periodic(const Duration(milliseconds: 16), (t) {
      if (!_metricsScrollController.hasClients) {
        t.cancel();
        return;
      }
      // 摩擦阻尼：速度越高衰减越明显，低速阶段缓慢滑行再停下。
      final drag = 0.90 - (_metricsWheelVelocity.abs() / 520).clamp(0.0, 0.06);
      _metricsWheelVelocity *= drag;
      if (_metricsWheelVelocity.abs() < 0.22) {
        _metricsWheelVelocity = 0;
        t.cancel();
        return;
      }
      final p = _metricsScrollController.position;
      final target = (p.pixels + _metricsWheelVelocity).clamp(
        p.minScrollExtent,
        p.maxScrollExtent,
      );
      if ((target - p.pixels).abs() < 0.01 ||
          target <= p.minScrollExtent + 0.1 ||
          target >= p.maxScrollExtent - 0.1) {
        t.cancel();
        _metricsWheelVelocity = 0;
        return;
      }
      _metricsScrollController.jumpTo(target);
    });
  }

  void _manualSwitchHero(bool forward) {
    if (!_heroEntrance.isCompleted || _heroTitleCycle.isAnimating) return;
    _heroAutoTimer?.cancel();
    setState(() {
      _heroOutgoingTitle = _heroMainTitles[_heroCycleIndex];
      _heroOutgoingPath = _heroPathLines[_heroCycleIndex];
      final delta = forward ? 1 : -1;
      _heroCycleIndex =
          (_heroCycleIndex + delta + _heroMainTitles.length) % _heroMainTitles.length;
    });
    _heroTitleCycle.forward(from: 0);
  }

  void _onHeroZoneHover(PointerHoverEvent e, _HeroPointerZone zone) {
    final local = _globalToPageLocal(e.position);
    setState(() {
      _heroPointerZone = zone;
      _heroPointerPos = local;
    });
  }

  void _onHeroZoneExit(PointerExitEvent e) {
    setState(() => _heroPointerPos = null);
  }

  Future<void> _onHeroCenterTap() async {
    final remember = await TokenStorage.readRememberMe();
    final token = await TokenStorage.readAccessToken();
    if (!mounted) return;
    if (remember && token != null && token.isNotEmpty) {
      context.go(AppRoutes.chat);
      return;
    }
    context.go(AppRoutes.login);
  }

  Offset _globalToPageLocal(Offset global) {
    final ro = context.findRenderObject();
    if (ro is RenderBox) {
      return ro.globalToLocal(global);
    }
    return global;
  }

  Widget _heroImageBackground() {
    Widget bgImage(int idx) {
      return DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(_heroBgAssets[idx]),
            fit: BoxFit.cover,
            alignment: Alignment.center,
            colorFilter: ColorFilter.mode(
              Colors.black.withValues(alpha: 0.18),
              BlendMode.darken,
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: _heroTitleCycle,
      builder: (context, _) {
        final hasExit = _heroOutgoingTitle != null && _heroTitleCycle.isAnimating;
        if (!hasExit) {
          return bgImage(_heroCycleIndex);
        }

        final oldIndex =
            (_heroCycleIndex - 1 + _heroMainTitles.length) % _heroMainTitles.length;
        final newIndex = _heroCycleIndex;
        final t = _heroTitleCycle.value.clamp(0.0, 1.0);
        const exitFrac = _heroTitleExitFrac;

        final exitRaw = (t / exitFrac).clamp(0.0, 1.0);
        final enterRaw = ((t - exitFrac) / (1 - exitFrac)).clamp(0.0, 1.0);
        final exitC = Curves.easeInCubic.transform(exitRaw);
        final enterC = Curves.easeOutCubic.transform(enterRaw);

        final oldOpacity = t < exitFrac ? (1 - exitC) : 0.0;
        final newOpacity = t < exitFrac ? 0.0 : (0.58 + 0.42 * enterC);
        final oldDy = lerpDouble(0, -24, exitC) ?? 0;

        return Stack(
          fit: StackFit.expand,
          children: [
            if (oldOpacity > 0.001)
              Opacity(
                opacity: oldOpacity,
                child: Transform.translate(
                  offset: Offset(0, oldDy),
                  child: bgImage(oldIndex),
                ),
              ),
            if (newOpacity > 0.001)
              Opacity(
                opacity: newOpacity,
                child: ClipPath(
                  clipper: _heroTransitionClipper(newIndex, enterC),
                  child: bgImage(newIndex),
                ),
              ),
          ],
        );
      },
    );
  }

  CustomClipper<Path> _heroTransitionClipper(int newIndex, double progress) {
    switch (newIndex % 3) {
      case 0:
        return _DotBloomClipper(progress: progress);
      case 1:
        return _BlindsClipper(progress: progress);
      default:
        return _DiagonalWipeClipper(progress: progress);
    }
  }

  bool _showHeroImageBackground() {
    if (_toPage == null) return _pageIndex == 0;
    return _pageIndex == 0 || _toPage == 0;
  }

  double _blockSlidePx(double viewW) =>
      (viewW * 0.11).clamp(40.0, 92.0);

  /// 进入页区块错开：`incomingT` 为 null 时不做位移（已落定页）。
  Widget _entranceBlock({
    required Widget child,
    required double? incomingT,
    required double start,
    required double end,
    required bool fromLeft,
    required double slidePx,
  }) {
    if (incomingT == null) return child;
    if (end <= start) return child;
    final local = ((incomingT - start) / (end - start)).clamp(0.0, 1.0);
    final curved = Curves.easeOutCubic.transform(local);
    final dx = fromLeft ? -slidePx * (1 - curved) : slidePx * (1 - curved);
    final opacity = local <= 0 ? 0.0 : (0.2 + 0.8 * curved);
    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(dx, 0),
        child: child,
      ),
    );
  }

  /// 进入页区块错开：从底部上移进入。
  Widget _entranceBlockFromBottom({
    required Widget child,
    required double? incomingT,
    required double start,
    required double end,
    required double slidePx,
  }) {
    if (incomingT == null) return child;
    if (end <= start) return child;
    final local = ((incomingT - start) / (end - start)).clamp(0.0, 1.0);
    final curved = Curves.easeOutCubic.transform(local);
    final dy = slidePx * (1 - curved);
    final opacity = local <= 0 ? 0.0 : (0.2 + 0.8 * curved);
    return Opacity(
      opacity: opacity,
      child: Transform.translate(
        offset: Offset(0, dy),
        child: child,
      ),
    );
  }

  Widget _buildSlideForIndex(
    BuildContext context,
    double viewH,
    double viewW,
    EdgeInsets pad,
    int index, {
    double? incomingSt,
    double? outgoingSt,
    bool morphFromPrev = false,
  }) {
    final bp = _blockSlidePx(viewW);
    if (index == 0) {
      return _heroForeground(viewH, pad.top);
    }
    return _metricsForeground(
      viewH,
      incomingSt: incomingSt,
      outgoingSt: outgoingSt,
      blockSlidePx: bp,
    );
  }

  Widget _transitionStack(
    BuildContext context,
    double viewH,
    double viewW,
    EdgeInsets pad,
  ) {
    if (_toPage == null) {
      return _buildSlideForIndex(context, viewH, viewW, pad, _pageIndex);
    }
    final st = _smoothT(_t);
    final from = _pageIndex;
    final to = _toPage!;
    final slide = (viewW * 0.16).clamp(64.0, 140.0);
    final forward = to > from;
    final morphMetricsToCta = forward && from == 1 && to == 2;
    // 前进：当前页向左退出，下一页从右侧进入；后退：相反。
    final Offset fromOffset;
    final Offset toOffset;
    if (morphMetricsToCta) {
      fromOffset = Offset.zero;
      toOffset = Offset.zero;
    } else if (forward) {
      fromOffset = Offset(-slide * st, 0);
      toOffset = Offset(slide * (1 - st), 0);
    } else {
      fromOffset = Offset(slide * st, 0);
      toOffset = Offset(-slide * (1 - st), 0);
    }

    // 第 2 页及以后：进入页用区块左右错开，不再叠加整页平移（避免重复动效）。
    final staggerIncoming = to >= 1;
    final incomingTranslate = staggerIncoming ? Offset.zero : toOffset;

    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.hardEdge,
      children: [
        IgnorePointer(
          ignoring: st > 0.94,
          child: Opacity(
            opacity: 1 - st,
            child: Transform.translate(
              offset: fromOffset,
              child: _buildSlideForIndex(
                context,
                viewH,
                viewW,
                pad,
                from,
                outgoingSt: morphMetricsToCta ? st : null,
              ),
            ),
          ),
        ),
        IgnorePointer(
          ignoring: st < 0.06,
          child: Opacity(
            opacity: st,
            child: Transform.translate(
              offset: incomingTranslate,
              child: _buildSlideForIndex(
                context,
                viewH,
                viewW,
                pad,
                to,
                incomingSt: staggerIncoming ? st : null,
                morphFromPrev: morphMetricsToCta,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final viewH = _h(context);
    final viewW = MediaQuery.sizeOf(context).width;
    final pad = MediaQuery.paddingOf(context);
    final ep = _effectivePage();
    final barOpacity = (ep / 1.15).clamp(0.0, 1.0);

    return Scaffold(
      backgroundColor: AppColors.inkStrong,
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: _showHeroImageBackground()
                ? _heroImageBackground()
                : const LandingCanvasBackground(),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.08),
                    Colors.black.withValues(alpha: 0.18),
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onVerticalDragUpdate: (details) =>
                  _nudgeFromWheel(details.delta.dy),
              child: SizedBox.expand(
                child: _transitionStack(
                  context,
                  viewH,
                  viewW,
                  pad,
                ),
              ),
            ),
          ),
          if (_pageIndex == 0 && _toPage == null)
            Positioned.fill(
              child: _heroHotzones(context, pad),
            ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: _topBar(context, pad, barOpacity),
          ),
          // 盖在最上层：保证滚轮/触控板信号能进 onPointerSignal（deferToChild 时子树未命中会丢事件）
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerSignal: _onWheel,
              child: const SizedBox.expand(),
            ),
          ),
          if (_pageIndex == 0 && _toPage == null && _heroPointerPos != null)
            Positioned.fill(
              child: IgnorePointer(
                child: _heroCursorOverlay(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _heroHotzones(BuildContext context, EdgeInsets pad) {
    final topInset = pad.top + 72;
    return Padding(
      padding: EdgeInsets.only(top: topInset),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: MouseRegion(
              cursor: SystemMouseCursors.none,
              onHover: (e) => _onHeroZoneHover(e, _HeroPointerZone.left),
              onExit: _onHeroZoneExit,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => _manualSwitchHero(false),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          Expanded(
            flex: 4,
            child: MouseRegion(
              cursor: SystemMouseCursors.none,
              onHover: (e) => _onHeroZoneHover(e, _HeroPointerZone.center),
              onExit: _onHeroZoneExit,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: _onHeroCenterTap,
                child: const SizedBox.expand(),
              ),
            ),
          ),
          Expanded(
            flex: 3,
            child: MouseRegion(
              cursor: SystemMouseCursors.none,
              onHover: (e) => _onHeroZoneHover(e, _HeroPointerZone.right),
              onExit: _onHeroZoneExit,
              child: GestureDetector(
                behavior: HitTestBehavior.translucent,
                onTap: () => _manualSwitchHero(true),
                child: const SizedBox.expand(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroCursorOverlay() {
    IconData icon;
    switch (_heroPointerZone) {
      case _HeroPointerZone.left:
        icon = Icons.west_rounded;
        break;
      case _HeroPointerZone.right:
        icon = Icons.east_rounded;
        break;
      case _HeroPointerZone.center:
        icon = Icons.ads_click_rounded;
        break;
    }
    final p = _heroPointerPos!;
    const cursorSize = 88.0;
    return Stack(
      children: [
        Positioned(
          left: p.dx - cursorSize / 2,
          top: p.dy - cursorSize / 2,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: cursorSize,
            height: cursorSize,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.82),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.2),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.36),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              switchInCurve: Curves.easeOutBack,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, anim) {
                return FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.12),
                      end: Offset.zero,
                    ).animate(anim),
                    child: ScaleTransition(
                      scale: Tween<double>(begin: 0.78, end: 1).animate(anim),
                      child: child,
                    ),
                  ),
                );
              },
              child: Icon(
                icon,
                key: ValueKey<_HeroPointerZone>(_heroPointerZone),
                size: 40,
                color: Colors.white.withValues(alpha: 0.96),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _topBar(BuildContext context, EdgeInsets pad, double scrollFade) {
    return ClipRect(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Color.lerp(
            Colors.transparent,
            AppColors.inkStrong.withValues(alpha: 0.92),
            scrollFade,
          ),
          boxShadow: scrollFade > 0.2
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18 * scrollFade),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(28, pad.top + 14, 28, 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.blue600, AppColors.blue500],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.blue500.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    'N',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      height: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Text(
                'NovaRAG',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.4,
                ),
              ),
              Text(
                '.',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.blue500,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => context.go(AppRoutes.login),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white
                        .withValues(alpha: 0.35 + 0.2 * scrollFade),
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                ),
                child: Text(
                  '登录',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 首屏：装饰层 + 「更聪明的」/路径小字/循环主标题。
  Widget _heroForeground(double viewH, double topInset) {
    final bottomPad = 54 + MediaQuery.paddingOf(context).bottom;

    return SizedBox(
      height: viewH,
      width: double.infinity,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: LandingHeroDecor(
              entrance: _heroEntrance,
              topInset: topInset,
            ),
          ),
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.fromLTRB(34, 0, 34, bottomPad),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 860),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedBuilder(
                      animation: _heroEntrance,
                      builder: (context, _) {
                        final t = _heroEntrance.value;
                        const cleverStart = 0.0;
                        const cleverEnd = 0.18;
                        final cleverLocal =
                            ((t - cleverStart) / (cleverEnd - cleverStart))
                                .clamp(0.0, 1.0);
                        final cleverCurved =
                            Curves.easeOutCubic.transform(cleverLocal);
                        final dx =
                            lerpDouble(-40, 0, cleverCurved) ?? 0;
                        final opacity = cleverLocal <= 0
                            ? 0.0
                            : (0.2 + 0.8 * cleverCurved);
                        return Opacity(
                          opacity: opacity,
                          child: Transform.translate(
                            offset: Offset(dx, 0),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 4,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(99),
                                    gradient: const LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        AppColors.blue100,
                                        AppColors.blue600,
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  '更聪明的',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 2.4,
                                    color: AppColors.blue100,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        _heroEntrance,
                        _heroTitleCycle,
                      ]),
                      builder: (context, _) {
                        final pathStyle = GoogleFonts.inter(
                          fontSize: 15,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withValues(alpha: 0.62),
                        );
                        if (!_heroEntrance.isCompleted) {
                          final pt = _heroEntrance.value;
                          final pathReveal =
                              ((pt - 0.12) / 0.22).clamp(0.0, 1.0);
                          final pathCurved =
                              Curves.easeOutCubic.transform(pathReveal);
                          return Opacity(
                            opacity: pathCurved,
                            child: Transform.translate(
                              offset:
                                  Offset(0, lerpDouble(12, 0, pathCurved)!),
                              child: Text(
                                _heroPathLines[0],
                                style: pathStyle,
                              ),
                            ),
                          );
                        }

                        final t = _heroTitleCycle.value;
                        final hasExit = _heroOutgoingPath != null;
                        final exitFrac =
                            hasExit ? _heroTitleExitFrac : 0.0;
                        final pathExiting = hasExit && t < exitFrac;
                        late final String pathLine;
                        late final double pathPhase;
                        late final bool exiting;

                        if (pathExiting) {
                          pathLine = _heroOutgoingPath!;
                          exiting = true;
                          pathPhase = (t / exitFrac).clamp(0.0, 1.0);
                        } else {
                          pathLine = _heroPathLines[_heroCycleIndex];
                          exiting = false;
                          pathPhase = hasExit
                              ? ((t - exitFrac) / (1 - exitFrac))
                                  .clamp(0.0, 1.0)
                              : 1.0;
                        }

                        if (exiting) {
                          final c =
                              Curves.easeInCubic.transform(pathPhase);
                          final dy = lerpDouble(0, -16, c)!;
                          final op = lerpDouble(1, 0, c)!;
                          return Opacity(
                            opacity: op,
                            child: Transform.translate(
                              offset: Offset(0, dy),
                              child: Text(pathLine, style: pathStyle),
                            ),
                          );
                        }

                        final enterC = Curves.easeOutCubic.transform(
                          hasExit
                              ? ((pathPhase - 0.08) / 0.42).clamp(0.0, 1.0)
                              : 1.0,
                        );
                        final dyIn = lerpDouble(12, 0, enterC)!;
                        final opIn = hasExit
                            ? lerpDouble(0, 1,
                                (pathPhase / 0.38).clamp(0.0, 1.0))!
                            : 1.0;
                        return Opacity(
                          opacity: opIn,
                          child: Transform.translate(
                            offset: Offset(0, dyIn),
                            child: Text(pathLine, style: pathStyle),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    AnimatedBuilder(
                      animation: Listenable.merge([
                        _heroEntrance,
                        _heroTitleCycle,
                      ]),
                      builder: (context, _) {
                        final titlePhaseReady = _heroEntrance.isCompleted;
                        if (!titlePhaseReady) {
                          return const SizedBox(height: 74);
                        }
                        final t = _heroTitleCycle.value;
                        final hasExit = _heroOutgoingTitle != null;
                        final exitFrac =
                            hasExit ? _heroTitleExitFrac : 0.0;

                        TextStyle outfitTitle() => GoogleFonts.outfit(
                              fontSize: 68,
                              height: 1.04,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: -1.5,
                            );

                        if (hasExit && t < exitFrac) {
                          final out = _heroOutgoingTitle!;
                          final exitT = (t / exitFrac).clamp(0.0, 1.0);
                          final curved =
                              Curves.easeInCubic.transform(exitT);
                          final dy = lerpDouble(0, -36, curved)!;
                          final opacity = lerpDouble(1, 0, curved)!;
                          return Transform.translate(
                            offset: Offset(0, dy),
                            child: Opacity(
                              opacity: opacity,
                              child: Wrap(
                                spacing: 0,
                                runSpacing: 0,
                                children: List.generate(out.length, (i) {
                                  return Text(
                                    out[i],
                                    style: outfitTitle(),
                                  );
                                }),
                              ),
                            ),
                          );
                        }

                        final heroText =
                            _heroMainTitles[_heroCycleIndex];
                        final enterT = hasExit
                            ? ((t - exitFrac) / (1 - exitFrac))
                                .clamp(0.0, 1.0)
                            : t;
                        final n = heroText.length;
                        return Wrap(
                          spacing: 0,
                          runSpacing: 0,
                          children: List.generate(n, (i) {
                            final ch = heroText[i];
                            final start =
                                n <= 1 ? 0.0 : (i / (n - 1)) * 0.54;
                            final local =
                                ((enterT - start) / 0.19).clamp(0.0, 1.0);
                            final curved =
                                Curves.easeOutCubic.transform(local);
                            final dy = lerpDouble(24, 0, curved)!;
                            final opacity =
                                lerpDouble(0, 1, curved)!;
                            return Transform.translate(
                              offset: Offset(0, dy),
                              child: Opacity(
                                opacity: opacity,
                                child: Text(
                                  ch,
                                  style: outfitTitle(),
                                ),
                              ),
                            );
                          }),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 各屏统一的章节标题区（竖条点缀 + Outfit 大标题）。
  Widget _sectionHeader({
    required String eyebrow,
    required String title,
    String? subtitle,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [AppColors.blue600, AppColors.blue500],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              eyebrow,
              style: GoogleFonts.inter(
                fontSize: 11,
                letterSpacing: 3,
                fontWeight: FontWeight.w600,
                color: AppColors.blue700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          title,
          style: GoogleFonts.outfit(
            fontSize: 68,
            height: 1.08,
            fontWeight: FontWeight.w700,
            color: AppColors.gray900,
            letterSpacing: -1.4,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 12),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 15,
              height: 1.5,
              color: AppColors.gray600.withValues(alpha: 0.92),
            ),
          ),
        ],
      ],
    );
  }

  Widget _metricsForeground(
    double sectionH, {
    double? incomingSt,
    double? outgoingSt,
    required double blockSlidePx,
  }) {
    final leaveT = outgoingSt == null
        ? 0.0
        : Curves.easeInOutCubic.transform(outgoingSt.clamp(0.0, 1.0));
    final pageEnterT = incomingSt == null
        ? 1.0
        : Curves.easeOutCubic.transform(incomingSt.clamp(0.0, 1.0));

    final header = _entranceBlock(
      incomingT: incomingSt,
      start: 0.0,
      end: 0.22,
      fromLeft: true,
      slidePx: blockSlidePx,
      child: _sectionHeader(
        eyebrow: '滚动叙事',
        title: '从规模到稳定，三段式体验',
        subtitle: '向下滚动查看每个环节如何支撑你的 RAG 流程。',
      ),
    );

    Widget animatedPart({
      required GlobalKey key,
      required double minHeight,
      required Widget Function(double t) builder,
    }) {
      return Container(
        key: key,
        constraints: BoxConstraints(minHeight: minHeight),
        child: AnimatedBuilder(
          animation: _metricsScrollController,
          builder: (context, _) {
            final viewportTop = _metricsViewportGlobalTop();
            // 仅在拿不到布局坐标的首帧先兜底显示；拿到后按滚动进度进入。
            final vis = viewportTop == null
                ? 1.0
                : _metricsSectionEnterT(key, viewportTop, sectionH);
            final t = (vis * pageEnterT).clamp(0.0, 1.0);
            return Align(
              alignment: Alignment.center,
              child: builder(t),
            );
          },
        ),
      );
    }

    return SizedBox(
      height: sectionH,
      width: double.infinity,
      child: Transform.translate(
        offset: Offset(0, lerpDouble(0, -46, leaveT)!),
        child: Opacity(
          opacity: lerpDouble(1.0, 0.38, leaveT)!,
          child: Container(
            key: _metricsViewportKey,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(32),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.blue50, AppColors.white],
              ),
              border: Border.all(
                color: AppColors.blue600.withValues(alpha: 0.16),
                width: 1,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(32),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _metricsScrollController,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _MetricsFxPainter(
                              progress: _metricsScrollProgress(),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  SingleChildScrollView(
                    controller: _metricsScrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      32,
                      // 顶栏为覆盖层，需要给滚动内容一个“避让”顶部空间
                      56 + MediaQuery.paddingOf(context).top + 24,
                      32,
                      160,
                    ),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: (MediaQuery.sizeOf(context).width * 0.9)
                              .clamp(820.0, 1320.0),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        animatedPart(
                          key: _metricsHeaderKey,
                          minHeight: sectionH * 0.88,
                          builder: (t) {
                            final dx = lerpDouble(-120, 0, t)!;
                            return Opacity(
                              opacity: t,
                              child: Transform.translate(
                                offset: Offset(dx, 0),
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: header,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 34),
                        animatedPart(
                          key: _metricsPart1Key,
                          minHeight: sectionH * 0.88,
                          builder: (t) {
                            return _metricStorySection(
                              minHeight: sectionH * 0.82,
                              alignRight: false,
                              mergeT: t,
                              mergeDistance: 220,
                              intro: '第一段 · 入库吞吐',
                              narrative:
                                  '从上传、解析到向量化入库，我们先把“规模能力”跑稳：索引更新稳定、可回滚、可追踪。\n\n同时把每个任务的状态与失败原因落地，让你随时知道知识是否已经真正进入系统。',
                              bullets: const [
                                '批量解析与并行任务队列',
                                '增量向量化入库与可回滚索引',
                                '状态可观测、失败可定位'
                              ],
                              footer: '规模稳定后，后续检索才有一致的证据面。',
                              card: SizedBox(
                                height: 340,
                                child: _metricCard(
                                  icon: Icons.layers_outlined,
                                  value: '500+',
                                  title: '企业文档处理能力',
                                  sub: '支持更大规模知识入库与任务队列，弹性扩展吞吐。',
                                  tag: '规模',
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 34),
                        animatedPart(
                          key: _metricsPart2Key,
                          minHeight: sectionH * 0.88,
                          builder: (t) {
                            return _metricStorySection(
                              minHeight: sectionH * 0.82,
                              alignRight: true,
                              mergeT: t,
                              mergeDistance: 220,
                              intro: '第二段 · 检索可信',
                              narrative:
                                  '自然语言转成查询语义后，系统把“命中证据”一并返回：来源片段 + 相似度 + request_id。\n\n因此每次召回都可解释可审计，回答偏离证据时也能快速定位到引用范围。',
                              bullets: const [
                                '来源片段与相似度分数',
                                'request_id 链路可追踪',
                                '可解释筛选与审计'
                              ],
                              footer: '让模型回答“可验证”，而不是只给结论。',
                              card: SizedBox(
                                height: 340,
                                child: _metricCard(
                                  icon: Icons.troubleshoot_outlined,
                                  value: '99%',
                                  title: '检索命中可解释',
                                  sub: '命中结果带来源片段、相似度分数与 request_id，便于审计。',
                                  tag: '可信',
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 34),
                        animatedPart(
                          key: _metricsPart3Key,
                          minHeight: sectionH * 0.88,
                          builder: (t) {
                            return _metricStorySection(
                              minHeight: sectionH * 0.82,
                              alignRight: false,
                              mergeT: t,
                              mergeDistance: 220,
                              intro: '第三段 · 运行稳定',
                              narrative:
                                  '上线后靠可观测体系把风险前移：健康检查、错误反馈、链路追踪形成闭环。\n\n当线上出现波动，你能快速定位问题链路并持续联调，而不是等用户反馈后才排查。',
                              bullets: const [
                                '健康检查与告警机制',
                                '错误反馈与链路追踪闭环',
                                '持续联调与稳定性保障'
                              ],
                              footer: '稳定运行，让 RAG 体验持续变好。',
                              card: SizedBox(
                                height: 340,
                                child: _metricCard(
                                  icon: Icons.monitor_heart_outlined,
                                  value: '24h',
                                  title: '持续联调可观测',
                                  sub: '健康检查、错误反馈与链路追踪形成闭环，随时掌握线上状态。',
                                  tag: '稳定',
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 48),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  double? _metricsViewportGlobalTop() {
    final ctx = _metricsViewportKey.currentContext;
    if (ctx == null) return null;
    final ro = ctx.findRenderObject();
    if (ro is RenderBox) {
      return ro.localToGlobal(Offset.zero).dy;
    }
    return null;
  }

  double _metricsSectionEnterT(GlobalKey key, double viewportTop, double viewportH) {
    final ctx = key.currentContext;
    if (ctx == null) return 0;
    final ro = ctx.findRenderObject();
    if (ro is! RenderBox) return 0;
    final top = ro.localToGlobal(Offset.zero).dy;
    final viewportBottom = viewportTop + viewportH;
    // 仅在该段进入视口后才开始进入动画，滚动越深入透明度/位移越接近落位。
    final raw = (viewportBottom - top) / (viewportH * 0.78);
    return Curves.easeOutCubic.transform(raw.clamp(0.0, 1.0));
  }

  double _metricsScrollProgress() {
    if (!_metricsScrollController.hasClients) return 0.0;
    final p = _metricsScrollController.position;
    if (p.maxScrollExtent <= 0) return 0.0;
    return (p.pixels / p.maxScrollExtent).clamp(0.0, 1.0);
  }

  Widget _metricStorySection({
    required double minHeight,
    required bool alignRight,
    required double mergeT,
    required double mergeDistance,
    required String intro,
    required String narrative,
    List<String>? bullets,
    String? footer,
    required Widget card,
  }) {
    Widget textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          intro,
          style: GoogleFonts.inter(
            fontSize: 24,
            letterSpacing: 0.4,
            fontWeight: FontWeight.w700,
            color: AppColors.blue700,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          narrative,
          style: GoogleFonts.inter(
            fontSize: 19,
            height: 1.72,
            color: AppColors.gray700.withValues(alpha: 0.96),
          ),
        ),
        if (bullets != null && bullets.isNotEmpty) ...[
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: bullets.map((b) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: AppColors.blue500.withValues(alpha: 0.09),
                  border: Border.all(
                    color: AppColors.blue600.withValues(alpha: 0.18),
                    width: 1,
                  ),
                ),
                child: Text(
                  b,
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    color: AppColors.blue700,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
        if (footer != null) ...[
          const SizedBox(height: 12),
          Text(
            footer,
            style: GoogleFonts.inter(
              fontSize: 16,
              color: AppColors.gray600.withValues(alpha: 0.92),
              height: 1.6,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ],
    );

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Align(
        alignment: Alignment.center,
        child: LayoutBuilder(
          builder: (context, c) {
            final horizontal = c.maxWidth >= 760;
            if (!horizontal) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  textBlock,
                  const SizedBox(height: 18),
                  card,
                ],
              );
            }
            final rowChildren = <Widget>[
              Expanded(
                flex: 12,
                child: Transform.translate(
                  offset: Offset(
                    lerpDouble(-mergeDistance, 0, mergeT)!,
                    0,
                  ),
                  child: Opacity(
                    opacity: mergeT,
                    child: textBlock,
                  ),
                ),
              ),
              const SizedBox(width: 26),
              Expanded(
                flex: 9,
                child: Transform.translate(
                  offset: Offset(
                    lerpDouble(mergeDistance, 0, mergeT)!,
                    0,
                  ),
                  child: Opacity(
                    opacity: mergeT,
                    child: card,
                  ),
                ),
              ),
            ];
            if (alignRight) {
              rowChildren.insert(0, rowChildren.removeLast());
              rowChildren.insert(1, rowChildren.removeAt(2));
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: rowChildren,
            );
          },
        ),
      ),
    );
  }

  Widget _metricCard({
    required IconData icon,
    required String value,
    required String title,
    required String sub,
    required String tag,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            padding: const EdgeInsets.fromLTRB(22, 28, 22, 24),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: AppColors.blue600.withValues(alpha: 0.14),
              ),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.blue50.withValues(alpha: 0.95),
                  AppColors.white.withValues(alpha: 0.62),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 16),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: AppColors.blue500.withValues(alpha: 0.08),
                        border: Border.all(
                          color: AppColors.blue600.withValues(alpha: 0.18),
                        ),
                      ),
                      child: Icon(
                        icon,
                        size: 26,
                        color: AppColors.blue600,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(99),
                        color: AppColors.blue500.withValues(alpha: 0.12),
                        border: Border.all(
                          color: AppColors.blue600.withValues(alpha: 0.28),
                        ),
                      ),
                      child: Text(
                        tag,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.blue700,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                Text(
                  value,
                  style: GoogleFonts.outfit(
                    fontSize: 52,
                    height: 1,
                    fontWeight: FontWeight.w700,
                    color: AppColors.blue700,
                    letterSpacing: -1.2,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    color: AppColors.gray900.withValues(alpha: 0.96),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  sub,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    height: 1.55,
                    color: AppColors.gray600.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: List.generate(
                    5,
                    (i) => Padding(
                      padding: EdgeInsets.only(right: i < 4 ? 5 : 0),
                      child: Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.blue600.withValues(
                            alpha: 0.10 + (i % 3) * 0.06,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.blue500.withValues(alpha: 0.9),
                    AppColors.blue600,
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ctaForeground(
    BuildContext context,
    double sectionH,
    double bottomInset, {
    double? incomingSt,
    bool morphFromPrev = false,
    required double blockSlidePx,
  }) {
    final particleLayer = _ctaParticleConvergeLayer(incomingSt);
    Widget incomingPiece({
      required Widget child,
      required double start,
      required double end,
      required bool fromLeft,
    }) {
      if (!morphFromPrev) {
        return _entranceBlock(
          incomingT: incomingSt,
          start: start,
          end: end,
          fromLeft: fromLeft,
          slidePx: blockSlidePx,
          child: child,
        );
      }
      return _entranceFromCenter(
        incomingT: incomingSt,
        start: start,
        end: end,
        child: child,
      );
    }

    final iconBlock = incomingPiece(
      start: 0.0,
      end: 0.26,
      fromLeft: true,
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.blue500.withValues(alpha: 0.18),
            border: Border.all(
              color: AppColors.blue100.withValues(alpha: 0.25),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.blue500.withValues(alpha: 0.35),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Icon(
            Icons.rocket_launch_rounded,
            size: 48,
            color: AppColors.blue100.withValues(alpha: 0.95),
          ),
        ),
      ),
    );

    final titleBlock = incomingPiece(
      start: 0.08,
      end: 0.4,
      fromLeft: false,
      child: Text(
        '准备开始使用',
        textAlign: TextAlign.center,
        style: GoogleFonts.outfit(
          fontSize: 38,
          height: 1.12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
          letterSpacing: -0.8,
        ),
      ),
    );

    final subBlock = incomingPiece(
      start: 0.16,
      end: 0.5,
      fromLeft: true,
      child: Text(
        '登录后即可使用完整能力：知识库、检索与对话一站打通。',
        textAlign: TextAlign.center,
        style: GoogleFonts.inter(
          fontSize: 16,
          height: 1.6,
          color: Colors.white.withValues(alpha: 0.68),
        ),
      ),
    );

    final primaryBtn = incomingPiece(
      start: 0.22,
      end: 0.62,
      fromLeft: false,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppColors.blue500.withValues(alpha: 0.5),
              blurRadius: 32,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: FilledButton(
          onPressed: () => context.go(AppRoutes.login),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.blue500,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 54),
            padding: const EdgeInsets.symmetric(
              horizontal: 56,
              vertical: 20,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            elevation: 0,
          ),
          child: Text(
            '前往登录',
            style: GoogleFonts.inter(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.2,
            ),
          ),
        ),
      ),
    );

    return SizedBox(
      height: sectionH,
      width: double.infinity,
      child: Padding(
        padding: EdgeInsets.fromLTRB(32, 48, 32, 28 + bottomInset),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                padding: const EdgeInsets.fromLTRB(40, 48, 40, 44),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.16),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Colors.white.withValues(alpha: 0.12),
                      Colors.white.withValues(alpha: 0.04),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.48),
                      blurRadius: 48,
                      offset: const Offset(0, 24),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned.fill(child: particleLayer),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        iconBlock,
                        const SizedBox(height: 26),
                        titleBlock,
                        const SizedBox(height: 18),
                        subBlock,
                        const SizedBox(height: 36),
                        primaryBtn,
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ctaParticleConvergeLayer(double? incomingSt) {
    final t = incomingSt == null
        ? 1.0
        : Curves.easeOutCubic.transform(incomingSt.clamp(0.0, 1.0));
    final dots = <(double x, double y, double size, double alpha)>[
      (-0.82, -0.72, 4.0, 0.42),
      (-0.74, 0.68, 3.0, 0.35),
      (-0.58, -0.12, 5.0, 0.48),
      (-0.32, 0.84, 4.0, 0.32),
      (-0.08, -0.86, 3.0, 0.35),
      (0.12, 0.78, 5.0, 0.4),
      (0.36, -0.66, 4.0, 0.4),
      (0.58, 0.18, 3.0, 0.3),
      (0.74, -0.24, 4.0, 0.36),
      (0.84, 0.62, 5.0, 0.45),
      (-0.9, 0.08, 2.0, 0.28),
      (0.92, -0.1, 2.0, 0.28),
    ];

    return IgnorePointer(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final h = c.maxHeight;
            return Stack(
              children: [
                for (final d in dots)
                  Positioned(
                    left: (w * 0.5) + ((d.$1 * (1 - t)) * w * 0.5) - d.$3,
                    top: (h * 0.5) + ((d.$2 * (1 - t)) * h * 0.5) - d.$3,
                    child: Opacity(
                      opacity: (d.$4 * (0.35 + 0.65 * t)).clamp(0.0, 1.0),
                      child: Container(
                        width: d.$3 * (0.85 + 0.25 * t),
                        height: d.$3 * (0.85 + 0.25 * t),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.blue100.withValues(alpha: d.$4),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.blue500.withValues(
                                alpha: d.$4 * 0.7,
                              ),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _entranceFromCenter({
    required Widget child,
    required double? incomingT,
    required double start,
    required double end,
  }) {
    if (incomingT == null) return child;
    if (end <= start) return child;
    final local = ((incomingT - start) / (end - start)).clamp(0.0, 1.0);
    final curved = Curves.easeOutCubic.transform(local);
    final scale = lerpDouble(0.78, 1.0, curved)!;
    final opacity = local <= 0 ? 0.0 : (0.16 + 0.84 * curved);
    return Opacity(
      opacity: opacity,
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.center,
        child: child,
      ),
    );
  }
}

/// 点状花型过渡：新图通过点阵圆形扩散显现（PPT 风格）。
class _DotBloomClipper extends CustomClipper<Path> {
  const _DotBloomClipper({required this.progress});

  final double progress;

  @override
  Path getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return Path();
    if (p >= 0.999) {
      return Path()..addRect(Offset.zero & size);
    }

    final path = Path();
    const spacing = 72.0;
    const minR = 2.0;
    const maxR = 62.0;
    final cx = size.width / 2;
    final cy = size.height / 2;
    final maxDist = (cx + cy).clamp(1.0, double.infinity);
    final eased = Curves.easeOutCubic.transform(p);
    final rows = (size.height / spacing).ceil() + 2;
    final cols = (size.width / spacing).ceil() + 2;

    for (var r = -1; r < rows; r++) {
      final y = r * spacing;
      final odd = r.isOdd;
      for (var c = -1; c < cols; c++) {
        final x = c * spacing + (odd ? spacing * 0.5 : 0.0);
        final dx = (x - cx).abs();
        final dy = (y - cy).abs();
        final distN = (dx + dy) / maxDist;
        final delay = (distN * 0.42).clamp(0.0, 0.42);
        final local = ((eased - delay) / (1 - delay)).clamp(0.0, 1.0);
        if (local <= 0) continue;
        final radius = lerpDouble(minR, maxR, Curves.easeOut.transform(local))!;
        path.addOval(Rect.fromCircle(center: Offset(x, y), radius: radius));
      }
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _DotBloomClipper oldClipper) =>
      oldClipper.progress != progress;
}

/// 百叶窗转场：竖向条带分段展开（PPT 风格）。
class _BlindsClipper extends CustomClipper<Path> {
  const _BlindsClipper({required this.progress});

  final double progress;

  @override
  Path getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return Path();
    if (p >= 0.999) return Path()..addRect(Offset.zero & size);

    final path = Path();
    const strips = 14;
    final stripW = size.width / strips;
    final eased = Curves.easeOutCubic.transform(p);
    for (var i = 0; i < strips; i++) {
      final delay = (i / strips) * 0.28;
      final local = ((eased - delay) / (1 - delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final h = size.height * Curves.easeOut.transform(local);
      final x = i * stripW;
      path.addRect(Rect.fromLTWH(x, 0, stripW + 0.8, h));
    }
    return path;
  }

  @override
  bool shouldReclip(covariant _BlindsClipper oldClipper) =>
      oldClipper.progress != progress;
}

/// 对角擦除转场：左上到右下逐步显现（PPT 风格）。
class _DiagonalWipeClipper extends CustomClipper<Path> {
  const _DiagonalWipeClipper({required this.progress});

  final double progress;

  @override
  Path getClip(Size size) {
    final p = progress.clamp(0.0, 1.0);
    if (p <= 0) return Path();
    if (p >= 0.999) return Path()..addRect(Offset.zero & size);

    final eased = Curves.easeOutCubic.transform(p);
    final travel = size.width + size.height;
    final d = travel * eased;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(d, 0)
      ..lineTo(0, d)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(covariant _DiagonalWipeClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _MetricsFxPainter extends CustomPainter {
  _MetricsFxPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final p = progress.clamp(0.0, 1.0);
    final rect = Offset.zero & size;
    final shift = lerpDouble(0, -96, p)!;

    final framePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = AppColors.blue600.withValues(alpha: 0.2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(10), const Radius.circular(24)),
      framePaint,
    );

    final gridPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = AppColors.blue500.withValues(alpha: 0.12);
    const step = 46.0;
    for (double x = shift % step; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }
    for (double y = (shift * 0.55) % step; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final tracePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..shader = LinearGradient(
        colors: [
          AppColors.blue500.withValues(alpha: 0.35),
          AppColors.blue600.withValues(alpha: 0.72),
          AppColors.blue500.withValues(alpha: 0.35),
        ],
      ).createShader(rect);
    final path = Path()
      ..moveTo(size.width * 0.08, size.height * (0.28 + p * 0.06))
      ..quadraticBezierTo(
        size.width * 0.36,
        size.height * (0.1 + p * 0.12),
        size.width * 0.62,
        size.height * (0.34 + p * 0.05),
      )
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * (0.5 + p * 0.04),
        size.width * 0.92,
        size.height * (0.42 + p * 0.08),
      );
    canvas.drawPath(path, tracePaint);

    final dotPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 26; i++) {
      final u = (i * 0.381966) % 1.0;
      final v = (i * 0.618033) % 1.0;
      final phase = p * math.pi * 2 + i * 0.37;
      final x = size.width * u + math.cos(phase) * 8;
      final y = size.height * v + math.sin(phase * 0.82) * 8;
      final r = 1.8 + (i % 3) * 0.75;
      dotPaint.color = AppColors.blue600.withValues(alpha: 0.14 + (i % 4) * 0.06);
      canvas.drawCircle(Offset(x, y), r, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _MetricsFxPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

enum _HeroPointerZone { left, center, right }


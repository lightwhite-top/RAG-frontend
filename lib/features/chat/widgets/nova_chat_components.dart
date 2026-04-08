import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lottie/lottie.dart';

import '../../../core/theme/app_colors.dart';
import '../../shell/health_toolbar_chips.dart';
import '../../shell/user_profile_menu.dart';
import '../chat_session_models.dart';
import 'formatted_chat_markdown.dart';
import 'nova_chat_painters.dart';

// —— 字体：对话页统一使用 Plus Jakarta Sans，与侧栏 Inter 区分层次 ——
TextStyle _novaText(double size, FontWeight w, Color c, {double h = 1.5}) =>
    GoogleFonts.plusJakartaSans(fontSize: size, fontWeight: w, height: h, color: c);

/// 全屏点阵渐变底。
class NovaChatBackdrop extends StatelessWidget {
  const NovaChatBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: NovaChatBackdropPainter(seed: DateTime.now().day),
    );
  }
}

/// 顶部标题区：自定义触发条 + 渐变底线。
class NovaChatHeader extends StatelessWidget {
  const NovaChatHeader({
    super.key,
    required this.title,
  });

  final String title;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.92),
      elevation: 0,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(
                  color: AppColors.blue800.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 28,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(4),
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [AppColors.blue500, AppColors.blue700],
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '当前会话',
                          style: _novaText(
                              11, FontWeight.w600, AppColors.gray400),
                        ),
                        const SizedBox(height: 2),
                        ConstrainedBox(
                          constraints:
                              const BoxConstraints(maxWidth: 420),
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: _novaText(
                                15, FontWeight.w700, AppColors.gray900),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const UserProfileMenu(),
              ],
            ),
          ),
          SizedBox(
            height: 2,
            width: double.infinity,
            child: CustomPaint(
              painter: NovaHeaderUnderlinePainter(),
            ),
          ),
        ],
      ),
    );
  }
}

/// 后端不可用提示条。
class NovaOfflineRibbon extends StatelessWidget {
  const NovaOfflineRibbon({super.key});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF7ED),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFEDD5),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(Icons.cloud_off_rounded,
                  size: 18, color: Colors.orange.shade900),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                '后端未通过存活检查，发送已禁用',
                style: _novaText(13, FontWeight.w600, const Color(0xFF9A3412)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 空列表占位。
class NovaChatEmptyState extends StatelessWidget {
  const NovaChatEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 120,
                height: 88,
                child: Lottie.asset(
                  'assets/animations/chat.json',
                  fit: BoxFit.contain,
                  repeat: true,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                '开始一段对话',
                textAlign: TextAlign.center,
                style: _novaText(22, FontWeight.w700, AppColors.gray900),
              ),
              const SizedBox(height: 12),
              Text(
                '在下方输入问题；侧栏可新建会话。检索与温度在「账号设置 → 对话设置」。',
                textAlign: TextAlign.center,
                style: _novaText(14, FontWeight.w500, AppColors.gray500, h: 1.65),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 单条消息（用户 / 助手 / 错误）。
class NovaChatMessageRow extends StatelessWidget {
  const NovaChatMessageRow({
    super.key,
    required this.bubble,
    required this.isLastStreaming,
  });

  final ChatBubbleVm bubble;
  final bool isLastStreaming;

  @override
  Widget build(BuildContext context) {
    if (bubble.isError) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 24),
        child: NovaChatErrorBanner(message: bubble.text),
      );
    }

    if (bubble.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 28),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: NovaUserBubble(text: bubble.text),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const NovaAssistantAvatar(),
          const SizedBox(width: 14),
          Expanded(
            child: NovaAssistantCard(
              bubble: bubble,
              isLastStreaming: isLastStreaming,
            ),
          ),
        ],
      ),
    );
  }
}

class NovaUserBubble extends StatelessWidget {
  const NovaUserBubble({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(6),
        ),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.userBubble,
            AppColors.gray100.withValues(alpha: 0.9),
          ],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: AppColors.gray900.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: SelectableText(
        text,
        style: _novaText(15, FontWeight.w500, AppColors.gray900, h: 1.55),
      ),
    );
  }
}

class NovaAssistantAvatar extends StatelessWidget {
  const NovaAssistantAvatar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 36,
      height: 36,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.blue500, AppColors.blue700],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue600.withValues(alpha: 0.35),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.85),
          width: 2,
        ),
      ),
      child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
    );
  }
}

class NovaAssistantCard extends StatelessWidget {
  const NovaAssistantCard({
    super.key,
    required this.bubble,
    required this.isLastStreaming,
  });

  final ChatBubbleVm bubble;
  final bool isLastStreaming;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(6),
          topRight: Radius.circular(22),
          bottomLeft: Radius.circular(22),
          bottomRight: Radius.circular(22),
        ),
        border: Border.all(color: AppColors.gray100),
        boxShadow: [
          BoxShadow(
            color: AppColors.blue800.withValues(alpha: 0.05),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NovaAssistantBody(
            text: bubble.text,
            streaming: isLastStreaming && bubble.text.isEmpty,
            fastStreamMode: isLastStreaming && bubble.result == null,
          ),
          if (bubble.result != null && bubble.result!.citations.isNotEmpty) ...[
            const SizedBox(height: 12),
            ...bubble.result!.citations.map(
              (c) => Padding(
                padding: const EdgeInsets.only(top: 8),
                child: NovaCitationTile(
                  filename: c.sourceFilename,
                  content: c.content,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class NovaCitationTile extends StatefulWidget {
  const NovaCitationTile({
    super.key,
    required this.filename,
    required this.content,
  });

  final String filename;
  final String content;

  @override
  State<NovaCitationTile> createState() => _NovaCitationTileState();
}

class _NovaCitationTileState extends State<NovaCitationTile> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.gray50,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => setState(() => _open = !_open),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border(
              left: const BorderSide(color: AppColors.blue500, width: 3),
              top: BorderSide(color: AppColors.gray200),
              right: BorderSide(color: AppColors.gray200),
              bottom: BorderSide(color: AppColors.gray200),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.description_outlined,
                      size: 16, color: AppColors.blue600),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.filename,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _novaText(13, FontWeight.w700, AppColors.gray800),
                    ),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(Icons.expand_more_rounded,
                        color: AppColors.gray500, size: 22),
                  ),
                ],
              ),
              if (_open) ...[
                const SizedBox(height: 10),
                FormattedChatMarkdown(data: widget.content),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class NovaAssistantBody extends StatelessWidget {
  const NovaAssistantBody({
    super.key,
    required this.text,
    required this.streaming,
    required this.fastStreamMode,
  });

  final String text;
  final bool streaming;
  final bool fastStreamMode;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: fastStreamMode
              ? SelectableText(
                  text,
                  style: _novaText(15, FontWeight.w500, AppColors.gray900, h: 1.55),
                )
              : FormattedChatMarkdown(data: text),
        ),
        if (streaming)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 2),
            child: const NovaBlinkCursor(),
          ),
      ],
    );
  }
}

class NovaBlinkCursor extends StatefulWidget {
  const NovaBlinkCursor({super.key});

  @override
  State<NovaBlinkCursor> createState() => _NovaBlinkCursorState();
}

class _NovaBlinkCursorState extends State<NovaBlinkCursor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 820))
        ..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.18).animate(_c),
      child: Container(
        width: 6,
        height: 17,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.blue500, AppColors.blue700],
          ),
        ),
      ),
    );
  }
}

/// 错误条。
class NovaChatErrorBanner extends StatelessWidget {
  const NovaChatErrorBanner({super.key, required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.red50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.red500.withValues(alpha: 0.35)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, color: AppColors.red600, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: SelectableText(
              message,
              style: _novaText(14, FontWeight.w600, AppColors.red600, h: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// 底部输入区。
class NovaChatComposer extends StatefulWidget {
  const NovaChatComposer({
    super.key,
    required this.controller,
    required this.enabled,
    required this.loading,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool enabled;
  final bool loading;
  final VoidCallback onSend;

  @override
  State<NovaChatComposer> createState() => _NovaChatComposerState();
}

class _NovaChatComposerState extends State<NovaChatComposer> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(() => setState(() {}));
    HardwareKeyboard.instance.addHandler(_onHardwareKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onHardwareKey);
    _focusNode.dispose();
    super.dispose();
  }

  static bool _controlDown() {
    final keys = HardwareKeyboard.instance.logicalKeysPressed;
    return keys.contains(LogicalKeyboardKey.controlLeft) ||
        keys.contains(LogicalKeyboardKey.controlRight);
  }

  void _insertNewline() {
    final c = widget.controller;
    final text = c.text;
    final sel = c.selection;
    if (!sel.isValid) {
      final newText = '$text\n';
      c.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
      return;
    }
    final newText = text.replaceRange(sel.start, sel.end, '\n');
    final newOffset = sel.start + 1;
    c.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }

  bool _onHardwareKey(KeyEvent event) {
    if (event is! KeyDownEvent) return false;
    if (!_focusNode.hasFocus) return false;
    final k = event.logicalKey;
    if (k != LogicalKeyboardKey.enter && k != LogicalKeyboardKey.numpadEnter) {
      return false;
    }
    if (_controlDown()) {
      _insertNewline();
      return true;
    }
    if (widget.enabled && !widget.loading) {
      widget.onSend();
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focusNode.hasFocus;
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              AppColors.white,
              AppColors.white.withValues(alpha: 0.97),
              AppColors.white.withValues(alpha: 0),
            ],
            stops: const [0.0, 0.4, 1.0],
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 768),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                  decoration: BoxDecoration(
                    color: AppColors.inputFill,
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _ComposerIconChip(
                        icon: Icons.image_outlined,
                        tooltip: '图片',
                        onPressed: widget.enabled ? () {} : null,
                      ),
                      _ComposerIconChip(
                        icon: Icons.attach_file_rounded,
                        tooltip: '附件',
                        onPressed: widget.enabled ? () {} : null,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: 8, horizontal: 4),
                          child: TextField(
                            controller: widget.controller,
                            focusNode: _focusNode,
                            minLines: 1,
                            maxLines: 6,
                            enabled: widget.enabled,
                            style: _novaText(
                                15, FontWeight.w500, AppColors.gray900, h: 24 / 15),
                            decoration: InputDecoration(
                              hintText: '输入问题，Enter 发送 · Ctrl+Enter 换行',
                              hintStyle: _novaText(
                                  14, FontWeight.w500, AppColors.gray400),
                              isCollapsed: true,
                              isDense: true,
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              disabledBorder: InputBorder.none,
                              errorBorder: InputBorder.none,
                              focusedErrorBorder: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOut,
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: (!widget.enabled || widget.loading)
                              ? AppColors.gray200
                              : (focused
                                  ? AppColors.blue600
                                  : AppColors.blue500.withValues(alpha: 0.9)),
                          boxShadow: [
                            BoxShadow(
                              color: (!widget.enabled || widget.loading)
                                  ? Colors.transparent
                                  : AppColors.blue700.withValues(alpha: 0.18),
                              blurRadius: 12,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: (!widget.enabled || widget.loading)
                                ? null
                                : widget.onSend,
                            borderRadius: BorderRadius.circular(14),
                            child: Center(
                              child: widget.loading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.arrow_upward_rounded,
                                      color: Colors.white,
                                      size: 19,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '生成内容仅供参考 · 重要信息请核对',
                  textAlign: TextAlign.center,
                  style: _novaText(11, FontWeight.w600, AppColors.gray400),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ComposerIconChip extends StatelessWidget {
  const _ComposerIconChip({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2, right: 2),
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: AppColors.white.withValues(alpha: 0.01),
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            onTap: onPressed,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Icon(icon, size: 21, color: AppColors.gray400),
            ),
          ),
        ),
      ),
    );
  }
}

/// 右下角帮助按钮（描边圆环）。
class NovaChatHelpFab extends StatelessWidget {
  const NovaChatHelpFab({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Ink(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.white,
            border: Border.all(color: AppColors.gray200, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.blue800.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: CustomPaint(
              size: const Size(22, 22),
              painter: _HelpIconPainter(),
            ),
          ),
        ),
      ),
    );
  }
}

class _HelpIconPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = AppColors.blue600;
    canvas.drawCircle(c, size.width * 0.42, ring);
    final dot = Paint()..color = AppColors.blue600;
    canvas.drawCircle(Offset(c.dx, c.dy - 2), 2.2, dot);
    final path = Path()
      ..moveTo(c.dx - 4, c.dy + 2)
      ..lineTo(c.dx + 4, c.dy + 2)
      ..lineTo(c.dx, c.dy + 7)
      ..close();
    canvas.drawPath(path, dot);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// 快捷操作底栏内容（不含 showModal）。
class NovaChatOptionsSheet extends StatelessWidget {
  const NovaChatOptionsSheet({super.key, required this.onClearChat});

  final VoidCallback onClearChat;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.gray200,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              '快捷操作',
              style: _novaText(17, FontWeight.w700, AppColors.gray900),
            ),
            const SizedBox(height: 6),
            Text(
              '服务状态与对话管理',
              style: _novaText(13, FontWeight.w500, AppColors.gray400),
            ),
            const SizedBox(height: 16),
            const HealthToolbarChips(),
            const SizedBox(height: 20),
            Material(
              color: AppColors.red50,
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                onTap: onClearChat,
                borderRadius: BorderRadius.circular(14),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.delete_sweep_rounded,
                          color: AppColors.red600, size: 22),
                      const SizedBox(width: 10),
                      Text(
                        '清空当前对话',
                        style: _novaText(15, FontWeight.w700, AppColors.red600),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

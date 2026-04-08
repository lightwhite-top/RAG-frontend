import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../chat/chat_providers.dart';

/// 对齐 `docs/RAG/src/app/components/Sidebar.tsx`：260px、新建对话、历史分组、底部知识库卡片。
class AppSidebar extends ConsumerStatefulWidget {
  const AppSidebar({
    super.key,
    required this.currentBranchIndex,
    required this.onGoBranch,
  });

  /// 0 = 对话，1 = 知识库（与 [StatefulNavigationShell.currentIndex] 一致）。
  final int currentBranchIndex;
  final void Function(int branchIndex) onGoBranch;

  static const double expandedWidth = 260;
  static const double collapsedWidth = 78;

  @override
  ConsumerState<AppSidebar> createState() => _AppSidebarState();
}

class _AppSidebarState extends ConsumerState<AppSidebar> {
  bool _collapsed = false;
  bool _newChatHover = false;
  bool _newChatPressed = false;

  @override
  Widget build(BuildContext context) {
    final idx = widget.currentBranchIndex;
    final sessions = ref.watch(chatSessionsProvider);
    final sn = ref.read(chatSessionsProvider.notifier);
    final width =
        _collapsed ? AppSidebar.collapsedWidth : AppSidebar.expandedWidth;
    final sorted = [...sessions.conversations]
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final today = <ChatConversation>[];
    final week = <ChatConversation>[];
    for (final c in sorted) {
      final d = c.updatedAt;
      if (!d.isBefore(todayStart)) {
        today.add(c);
      } else {
        week.add(c);
      }
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: width,
      decoration: BoxDecoration(
        color: AppColors.sidebarBg,
        border: Border(right: BorderSide(color: AppColors.gray200)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding:
                EdgeInsets.fromLTRB(_collapsed ? 12 : 20, 18, _collapsed ? 12 : 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: _collapsed ? 30 : 32,
                  height: _collapsed ? 30 : 32,
                  decoration: BoxDecoration(
                    color: AppColors.blue500,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.06),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.psychology, color: Colors.white, size: 20),
                ),
                if (!_collapsed) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'NovaRAG',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: AppColors.gray900,
                            ),
                          ),
                          TextSpan(
                            text: '.',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.blue500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => setState(() => _collapsed = !_collapsed),
                    borderRadius: BorderRadius.circular(10),
                    child: Ink(
                      width: _collapsed ? 24 : 28,
                      height: _collapsed ? 24 : 28,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.gray200),
                      ),
                      child: Icon(
                        _collapsed
                            ? Icons.keyboard_double_arrow_right_rounded
                            : Icons.keyboard_double_arrow_left_rounded,
                        size: _collapsed ? 16 : 18,
                        color: AppColors.gray500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(_collapsed ? 10 : 12, 0, _collapsed ? 10 : 12, 12),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: sessions.isStreaming
                    ? null
                    : () {
                        sn.newConversation();
                        widget.onGoBranch(0);
                      },
                onHover: (v) => setState(() => _newChatHover = v),
                onHighlightChanged: (v) => setState(() => _newChatPressed = v),
                borderRadius: BorderRadius.circular(12),
                hoverColor: AppColors.blue50.withValues(alpha: 0.45),
                splashColor: AppColors.blue100.withValues(alpha: 0.55),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: _collapsed ? 10 : 8,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: (_newChatHover || _newChatPressed)
                        ? AppColors.blue50.withValues(alpha: 0.35)
                        : AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (_newChatHover || _newChatPressed)
                          ? AppColors.blue100.withValues(alpha: 0.95)
                          : const Color(0x99E5E7EB),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (_newChatHover || _newChatPressed)
                            ? AppColors.blue500.withValues(alpha: 0.14)
                            : Colors.black.withValues(alpha: 0.02),
                        blurRadius: (_newChatHover || _newChatPressed) ? 8 : 3,
                        offset: const Offset(0, 1.5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.auto_awesome, size: 18, color: AppColors.blue500),
                      if (!_collapsed) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '新建对话',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: AppColors.gray700,
                            ),
                          ),
                        ),
                        Icon(Icons.add, size: 18, color: AppColors.blue500),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(_collapsed ? 8 : 12, 8, _collapsed ? 8 : 12, 8),
              children: [
                _sectionLabel('今天', _collapsed),
                ...today.map(
                  (c) => _historyTile(
                    context,
                    ref,
                    c,
                    sn,
                    sessions,
                    widget.onGoBranch,
                    _collapsed,
                  ),
                ),
                const SizedBox(height: 20),
                _sectionLabel('过往七天', _collapsed),
                ...week.map(
                  (c) => _historyTile(
                    context,
                    ref,
                    c,
                    sn,
                    sessions,
                    widget.onGoBranch,
                    _collapsed,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding:
                EdgeInsets.fromLTRB(_collapsed ? 10 : 16, 0, _collapsed ? 10 : 16, 16),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => widget.onGoBranch(1),
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: EdgeInsets.all(_collapsed ? 10 : 12),
                  decoration: BoxDecoration(
                    color: idx == 1
                        ? AppColors.blue50.withValues(alpha: 0.5)
                        : AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: idx == 1
                          ? AppColors.blue500
                          : AppColors.gray200,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: idx == 1
                              ? AppColors.blue100.withValues(alpha: 0.9)
                              : AppColors.blue50.withValues(alpha: 0.8),
                          border: Border.all(
                            color: idx == 1
                                ? AppColors.blue100
                                : AppColors.blue100.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Icon(
                          Icons.folder_copy_outlined,
                          color: AppColors.blue600,
                          size: 22,
                        ),
                      ),
                      if (!_collapsed) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '知识库入库',
                                style: GoogleFonts.inter(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: idx == 1
                                      ? AppColors.blue700
                                      : AppColors.gray800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '企业文件与数据管理',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  height: 1.35,
                                  color: AppColors.gray500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text, bool collapsed) {
    if (collapsed) {
      return const SizedBox(height: 8);
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
            color: AppColors.gray400,
          ),
        ),
      ),
    );
  }

  Widget _historyTile(
    BuildContext context,
    WidgetRef ref,
    ChatConversation c,
    ChatSessionsNotifier sn,
    ChatSessionsState sessions,
    void Function(int branchIndex) onGoBranch,
    bool collapsed,
  ) {
    final busy = sessions.isStreaming;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                onTap: busy
                    ? null
                    : () {
                        sn.switchConversation(c.id);
                        onGoBranch(0);
                      },
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 16,
                        color: AppColors.gray400,
                      ),
                      if (!collapsed) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            c.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              color: AppColors.gray700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            if (!collapsed)
              PopupMenuButton<String>(
                tooltip: '更多',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(
                  minWidth: 32,
                  minHeight: 32,
                ),
                enabled: !busy,
                onSelected: (value) {
                  if (value == 'delete') {
                    sn.deleteConversation(c.id);
                  }
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Text(
                      '删除对话',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        color: AppColors.gray800,
                      ),
                    ),
                  ),
                ],
                icon: Icon(
                  Icons.more_horiz,
                  size: 18,
                  color: busy
                      ? AppColors.gray400.withValues(alpha: 0.45)
                      : AppColors.gray500,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

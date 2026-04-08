import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';

/// 对话正文与引用片段：将 Markdown / GFM 表格渲染为可读样式（含 `|` 表格）。
class FormattedChatMarkdown extends StatelessWidget {
  const FormattedChatMarkdown({super.key, required this.data});

  final String data;

  @override
  Widget build(BuildContext context) {
    if (data.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final base = GoogleFonts.plusJakartaSans(
      height: 1.55,
      fontSize: 15,
      color: AppColors.gray900,
    );

    return MarkdownBody(
      data: data,
      selectable: true,
      styleSheet: MarkdownStyleSheet(
        p: base,
        tableHead: base.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
        tableBody: base.copyWith(
          fontSize: 13,
          height: 1.45,
        ),
        tableBorder: TableBorder.all(
          color: AppColors.gray200,
          width: 1,
        ),
        tableCellsPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 8,
        ),
        blockSpacing: 10,
        code: base.copyWith(
          fontFamily: 'monospace',
          fontSize: 13,
          backgroundColor: AppColors.gray50,
        ),
        codeblockDecoration: BoxDecoration(
          color: AppColors.gray50,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.gray200),
        ),
        codeblockPadding: const EdgeInsets.all(12),
      ),
    );
  }
}

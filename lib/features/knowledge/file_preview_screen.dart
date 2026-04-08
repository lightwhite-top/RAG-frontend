import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/api_feedback.dart';
import 'data/file_models.dart';
import 'knowledge_providers.dart';

/// 文件详情：展示元数据；若后端提供 `file_url` 可打开原件。正文预览无单独 API 时展示说明。
class FilePreviewScreen extends ConsumerStatefulWidget {
  const FilePreviewScreen({
    super.key,
    required this.file,
    this.onDeleted,
  });

  final KnowledgeFileItem file;
  final VoidCallback? onDeleted;

  @override
  ConsumerState<FilePreviewScreen> createState() => _FilePreviewScreenState();
}

class _FilePreviewScreenState extends ConsumerState<FilePreviewScreen> {
  bool _deleting = false;

  static String _fmtSize(int n) {
    if (n < 1024) return '$n B';
    if (n < 1024 * 1024) return '${(n / 1024).toStringAsFixed(1)} KB';
    return '${(n / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static String _fmtDate(DateTime? d) {
    if (d == null) return '—';
    return d.toIso8601String();
  }

  Future<void> _openUrl() async {
    final u = widget.file.fileUrl;
    if (u == null || u.isEmpty) return;
    final uri = Uri.tryParse(u);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('无法打开链接')),
      );
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('删除文件'),
        content: Text('确定删除「${widget.file.originalFilename}」？'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.red600),
            child: const Text('删除'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(filesRepositoryProvider).deleteFile(widget.file.fileId);
      if (!mounted) return;
      widget.onDeleted?.call();
      Navigator.of(context, rootNavigator: true).maybePop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已删除')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showApiErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.file;
    final ext = _extension(f.originalFilename);

    return Scaffold(
      backgroundColor: AppColors.white,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 72,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.95),
              border: Border(bottom: BorderSide(color: AppColors.gray100)),
            ),
            child: Row(
              children: [
                IconButton(
                  onPressed: () =>
                      Navigator.of(context, rootNavigator: true).maybePop(),
                  icon: Icon(Icons.arrow_back, color: AppColors.gray400),
                  tooltip: '返回',
                ),
                Container(width: 1, height: 32, color: AppColors.gray200),
                const SizedBox(width: 20),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.red50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.red500.withValues(alpha: 0.15),
                    ),
                  ),
                  child: Icon(
                    Icons.description_outlined,
                    color: AppColors.red500,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              f.originalFilename,
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: AppColors.gray900,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.gray100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              ext.toUpperCase(),
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5,
                                color: AppColors.gray600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_fmtSize(f.size)} · 上传于 ${_fmtDate(f.uploadedAt)}',
                        style:
                            GoogleFonts.inter(fontSize: 12, color: AppColors.gray500),
                      ),
                    ],
                  ),
                ),
                if (f.fileUrl != null && f.fileUrl!.isNotEmpty)
                  TextButton.icon(
                    onPressed: _openUrl,
                    icon: Icon(Icons.open_in_new, size: 18, color: AppColors.blue600),
                    label: Text(
                      '打开原件',
                      style: GoogleFonts.inter(fontSize: 13, color: AppColors.blue600),
                    ),
                  ),
                TextButton.icon(
                  onPressed: _deleting ? null : _delete,
                  icon: _deleting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(Icons.delete_outline, size: 18, color: AppColors.red600),
                  label: Text(
                    '删除',
                    style: GoogleFonts.inter(fontSize: 13, color: AppColors.red600),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Container(
              color: AppColors.mutedBg,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 900),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _metaCard(f),
                        const SizedBox(height: 24),
                        _previewPlaceholder(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _extension(String name) {
    final i = name.lastIndexOf('.');
    if (i < 0 || i >= name.length - 1) return 'file';
    return name.substring(i + 1);
  }

  Widget _metaCard(KnowledgeFileItem f) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '元数据',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.gray900,
            ),
          ),
          const SizedBox(height: 12),
          _metaRow('file_id', f.fileId),
          _metaRow('storage_key', f.storageKey ?? '—'),
          _metaRow('chunk_count', '${f.chunkCount ?? '—'}'),
          _metaRow('visibility', f.visibilityScope ?? '—'),
          _metaRow('storage_provider', f.storageProvider ?? '—'),
        ],
      ),
    );
  }

  Widget _metaRow(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: SelectableText(
        '$k: $v',
        style: GoogleFonts.inter(
          fontSize: 13,
          color: AppColors.gray600,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _previewPlaceholder() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '正文预览',
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.gray900,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '后端未提供单独「全文预览」接口时，请在上传完成后通过「打开原件」下载/查看源文件。',
            style: GoogleFonts.inter(
              fontSize: 13,
              height: 1.5,
              color: AppColors.gray600,
            ),
          ),
        ],
      ),
    );
  }
}

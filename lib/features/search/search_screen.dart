import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/api_feedback.dart';
import '../shell/health_toolbar_chips.dart';
import '../shell/user_profile_menu.dart';
import 'data/search_models.dart';
import 'search_providers.dart';

/// Chunk 检索：`GET /search/chunks`（制作流程 §8.5）。
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _qCtrl = TextEditingController();
  final _sizeCtrl = TextEditingController(text: '10');

  ChunkSearchResponse? _result;
  bool _loading = false;
  String? _lastErrorRequestId;
  int? _expandedIndex;

  @override
  void dispose() {
    _qCtrl.dispose();
    _sizeCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch() async {
    final q = _qCtrl.text.trim();
    if (q.isEmpty) {
      showApiErrorSnackBar(context, ApiException(message: '请输入检索语句'));
      return;
    }
    int? size;
    final raw = _sizeCtrl.text.trim();
    if (raw.isNotEmpty) {
      size = int.tryParse(raw);
      if (size == null || size < 1 || size > 50) {
        showApiErrorSnackBar(
          context,
          ApiException(message: 'size 须为 1～50 的整数'),
        );
        return;
      }
    }

    setState(() {
      _loading = true;
      _lastErrorRequestId = null;
      _result = null;
      _expandedIndex = null;
    });
    try {
      final res = await ref.read(searchRepositoryProvider).searchChunks(
            q: q,
            size: size,
          );
      if (!mounted) return;
      setState(() {
        _result = res;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _lastErrorRequestId = e.requestId;
      });
      showApiErrorSnackBar(context, e);
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      showApiErrorSnackBar(context, e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SearchHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 48),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 960),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _qCtrl,
                            minLines: 1,
                            maxLines: 3,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _runSearch(),
                            decoration: InputDecoration(
                              labelText: '检索语句 q',
                              hintText: '例如：免赔额、条款摘要…',
                              filled: true,
                              fillColor: AppColors.searchFill,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 88,
                          child: TextField(
                            controller: _sizeCtrl,
                            keyboardType: TextInputType.text,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: InputDecoration(
                              labelText: 'size',
                              hintText: '≤50',
                              filled: true,
                              fillColor: AppColors.searchFill,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _loading ? null : _runSearch,
                      icon: _loading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.search, size: 18),
                      label: Text(
                        _loading ? '检索中…' : '检索',
                        style: GoogleFonts.inter(fontWeight: FontWeight.w500),
                      ),
                    ),
                    if (_lastErrorRequestId != null &&
                        _lastErrorRequestId!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      _requestIdRow(theme, _lastErrorRequestId!),
                    ],
                    if (_result != null) ...[
                      const SizedBox(height: 24),
                      Text(
                        '「${_result!.query}」· ${_result!.hits.length} 条命中'
                        '${_result!.size != null ? ' · size=${_result!.size}' : ''}',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray800,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_result!.hits.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 32),
                          child: Text(
                            '无结果，可更换关键词后重试。',
                            style: GoogleFonts.inter(color: AppColors.gray500),
                          ),
                        )
                      else
                        ...List.generate(_result!.hits.length, (i) {
                          final h = _result!.hits[i];
                          final open = _expandedIndex == i;
                          return _hitCard(h, i, open, () {
                            setState(() {
                              _expandedIndex = open ? null : i;
                            });
                          });
                        }),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _hitCard(
    ChunkSearchHitItem h,
    int index,
    bool expanded,
    VoidCallback onToggle,
  ) {
    final title = h.sourceFilename?.isNotEmpty == true
        ? h.sourceFilename!
        : '文件 ${h.fileId}';
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.gray200),
      ),
      child: InkWell(
        onTap: onToggle,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.gray900,
                      ),
                    ),
                  ),
                  if (h.score != null)
                    Text(
                      h.score!.toStringAsFixed(4),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: AppColors.gray500,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                expanded ? h.content : _ellipsis(h.content, 160),
                style: GoogleFonts.inter(
                  fontSize: 13,
                  height: 1.45,
                  color: AppColors.gray600,
                ),
              ),
              if (h.mergedTerms != null && h.mergedTerms!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: h.mergedTerms!
                      .map(
                        (t) => Chip(
                          label: Text(
                            t,
                            style: GoogleFonts.inter(fontSize: 11),
                          ),
                          visualDensity: VisualDensity.compact,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      )
                      .toList(),
                ),
              ],
              if (expanded) ...[
                const SizedBox(height: 12),
                Divider(height: 1, color: AppColors.gray100),
                const SizedBox(height: 8),
                _metaLine('chunk_id', h.chunkId),
                _metaLine('file_id', h.fileId),
                if (h.storageKey != null)
                  _metaLine('storage_key', h.storageKey!),
                if (h.chunkIndex != null)
                  _metaLine('chunk_index', '${h.chunkIndex}'),
                if (h.charCount != null)
                  _metaLine('char_count', '${h.charCount}'),
              ],
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.centerRight,
                child: Text(
                  expanded ? '点击收起' : '点击展开全文与元数据',
                  style: GoogleFonts.inter(fontSize: 11, color: AppColors.blue600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metaLine(String k, String v) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: SelectableText(
        '$k: $v',
        style: const TextStyle(
          fontSize: 12,
          color: AppColors.gray500,
          fontFamily: 'monospace',
        ),
      ),
    );
  }

  static String _ellipsis(String s, int max) {
    if (s.length <= max) return s;
    return '${s.substring(0, max)}…';
  }
}

class _SearchHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white.withValues(alpha: 0.95),
      child: Container(
        height: 60,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.gray100)),
        ),
        child: Row(
          children: [
            Text(
              '知识块检索',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.gray900,
              ),
            ),
            const Spacer(),
            const HealthToolbarChips(),
            const SizedBox(width: 12),
            const UserProfileMenu(),
          ],
        ),
      ),
    );
  }
}

Widget _requestIdRow(ThemeData theme, String id) {
  return Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.gray50,
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: AppColors.gray200),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('request_id', style: theme.textTheme.labelSmall),
              SelectableText(
                id,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: () =>
              Clipboard.setData(ClipboardData(text: id)),
          child: const Text('复制'),
        ),
      ],
    ),
  );
}

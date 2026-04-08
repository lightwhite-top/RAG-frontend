import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/health/health_providers.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/api_feedback.dart';
import '../shell/health_toolbar_chips.dart';
import '../shell/user_profile_menu.dart';
import 'data/file_models.dart';
import 'data/upload_task_models.dart';
import 'file_preview_screen.dart';
import 'knowledge_providers.dart';

/// 知识库：`GET /files/mine`、上传与任务轮询（制作流程 §8.4）。
class KnowledgeScreen extends ConsumerStatefulWidget {
  const KnowledgeScreen({super.key});

  @override
  ConsumerState<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends ConsumerState<KnowledgeScreen> {
  final TextEditingController _searchFieldController = TextEditingController();

  List<PlatformFile> _picked = [];
  List<KnowledgeFileItem> _libraryFiles = [];
  Map<String, dynamic>? _listMeta;
  int _page = 1;
  static const int _pageSize = 20;

  bool _uploading = false;
  double? _uploadProgress;
  String? _uploadError;

  bool _listLoading = false;
  List<UploadTaskItem> _trackedTasks = [];
  Timer? _taskPollTimer;
  int _pollTicks = 0;

  @override
  void initState() {
    super.initState();
    _searchFieldController.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadLibrary());
  }

  @override
  void dispose() {
    _taskPollTimer?.cancel();
    _searchFieldController.dispose();
    super.dispose();
  }

  List<KnowledgeFileItem> get _filteredFiles {
    final q = _searchFieldController.text.trim().toLowerCase();
    if (q.isEmpty) return _libraryFiles;
    return _libraryFiles
        .where(
          (f) => f.originalFilename.toLowerCase().contains(q),
        )
        .toList();
  }

  int? get _totalCount {
    final m = _listMeta;
    if (m == null) return null;
    final t = m['total'];
    if (t is int) return t;
    if (t is num) return t.toInt();
    return null;
  }

  bool get _hasNextPage {
    final total = _totalCount;
    if (total != null) {
      return _page * _pageSize < total;
    }
    return _libraryFiles.length >= _pageSize;
  }

  Future<void> _loadLibrary() async {
    if (!ref.read(isBackendHealthyProvider)) return;
    setState(() => _listLoading = true);
    try {
      final data = await ref.read(filesRepositoryProvider).listMine(
            page: _page,
            pageSize: _pageSize,
          );
      if (!mounted) return;
      setState(() {
        _libraryFiles = data.items;
        _listMeta = data.meta;
        _listLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _listLoading = false);
      showApiErrorSnackBar(context, e);
    } catch (e) {
      if (!mounted) return;
      setState(() => _listLoading = false);
      showApiErrorSnackBar(context, e);
    }
  }

  void _stopTaskPoll() {
    _taskPollTimer?.cancel();
    _taskPollTimer = null;
    _pollTicks = 0;
  }

  bool _taskTerminal(UploadTaskItem t) {
    final s = t.status?.toLowerCase() ?? '';
    if (s == 'completed' ||
        s == 'failed' ||
        s == 'error' ||
        s == 'success') {
      return true;
    }
    if (t.errorMessage != null && t.errorMessage!.trim().isNotEmpty) {
      return true;
    }
    if (t.completedAt != null) return true;
    return false;
  }

  Future<void> _pollTasksOnce() async {
    if (_trackedTasks.isEmpty) return;
    final hadOpen = _trackedTasks.any((t) => !_taskTerminal(t));
    final repo = ref.read(filesRepositoryProvider);
    final next = <UploadTaskItem>[];
    for (final t in _trackedTasks) {
      if (_taskTerminal(t)) {
        next.add(t);
        continue;
      }
      try {
        final fresh = await repo.getUploadTask(t.taskId);
        next.add(fresh);
      } catch (_) {
        next.add(t);
      }
    }
    if (!mounted) return;
    setState(() => _trackedTasks = next);
    _pollTicks++;
    final stillOpen = next.any((t) => !_taskTerminal(t));
    if (_pollTicks > 90 || !stillOpen) {
      _stopTaskPoll();
      await _loadLibrary();
      if (mounted && hadOpen && !stillOpen) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('上传任务已结束，列表已刷新')),
        );
      }
    }
  }

  void _startTaskTracking(List<UploadTaskItem> initial) {
    _stopTaskPoll();
    if (initial.isEmpty) return;
    setState(() => _trackedTasks = List.from(initial));
    _taskPollTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _pollTasksOnce(),
    );
  }

  Future<void> _retryTask(String taskId) async {
    try {
      final t =
          await ref.read(filesRepositoryProvider).retryUploadTask(taskId);
      if (!mounted) return;
      setState(() {
        final i = _trackedTasks.indexWhere((x) => x.taskId == taskId);
        if (i >= 0) {
          _trackedTasks = [..._trackedTasks]..[i] = t;
        }
      });
      _startTaskTracking(_trackedTasks);
    } on ApiException catch (e) {
      if (!mounted) return;
      showApiErrorSnackBar(context, e);
    }
  }

  static String _fmtSize(int n) {
    if (n < 1024) return '$n B';
    if (n < 1024 * 1024) return '${(n / 1024).toStringAsFixed(1)} KB';
    return '${(n / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  static String _fmtDate(DateTime? d) {
    if (d == null) return '—';
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    final h = d.hour.toString().padLeft(2, '0');
    final min = d.minute.toString().padLeft(2, '0');
    return '$y-$m-$day $h:$min';
  }

  Future<void> _pickFiles() async {
    if (!ref.read(isBackendHealthyProvider)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('服务未就绪：请先等待存活检查通过')),
      );
      return;
    }
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      withData: kIsWeb,
      type: FileType.custom,
      allowedExtensions: const ['doc', 'docx'],
    );
    if (result == null || result.files.isEmpty) return;
    setState(() {
      _picked = result.files;
      _uploadError = null;
    });
  }

  Future<void> _upload() async {
    if (!ref.read(isBackendHealthyProvider)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('服务未就绪：请先等待存活检查通过')),
      );
      return;
    }
    if (_picked.isEmpty) return;
    setState(() {
      _uploading = true;
      _uploadError = null;
      _uploadProgress = 0;
    });
    try {
      final repo = ref.read(filesRepositoryProvider);
      final res = await repo.uploadFiles(
        _picked,
        onSendProgress: (sent, total) {
          if (!mounted || total <= 0) return;
          setState(() => _uploadProgress = sent / total);
        },
      );
      if (!mounted) return;
      setState(() {
        _uploading = false;
        _picked = [];
        _uploadProgress = null;
      });
      if (res.tasks.isNotEmpty) {
        _startTaskTracking(res.tasks);
      } else {
        await _loadLibrary();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            res.message.isNotEmpty
                ? res.message
                : (res.tasks.isNotEmpty ? '已提交处理任务' : '上传成功'),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _uploadError = e.message;
        _uploading = false;
        _uploadProgress = null;
      });
      showApiErrorSnackBar(context, e);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _uploadError = e.toString();
        _uploading = false;
        _uploadProgress = null;
      });
      showApiErrorSnackBar(context, e);
    }
  }

  Future<void> _deleteFile(KnowledgeFileItem f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('删除文件'),
        content: Text('确定从知识库删除「${f.originalFilename}」？'),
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
    try {
      await ref.read(filesRepositoryProvider).deleteFile(f.fileId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('已删除')),
      );
      await _loadLibrary();
    } on ApiException catch (e) {
      if (!mounted) return;
      showApiErrorSnackBar(context, e);
    }
  }

  void _openPreview(KnowledgeFileItem f) {
    Navigator.of(context, rootNavigator: true).push<void>(
      MaterialPageRoute<void>(
        builder: (c) => FilePreviewScreen(
          file: f,
          onDeleted: () {
            if (mounted) _loadLibrary();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final backendOk = ref.watch(isBackendHealthyProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FilesHeader(),
        if (!backendOk)
          Material(
            color: Colors.orange.shade100,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  Icon(Icons.cloud_off, size: 18, color: Colors.orange.shade900),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '后端未通过存活检查，上传与列表已禁用',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.orange.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadLibrary,
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 40),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1024),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LayoutBuilder(
                        builder: (context, c) {
                          final narrow = c.maxWidth < 560;
                          return Flex(
                            direction: narrow ? Axis.vertical : Axis.horizontal,
                            crossAxisAlignment: narrow
                                ? CrossAxisAlignment.stretch
                                : CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              if (narrow) ...[
                                _searchBar(backendOk),
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: _uploadButton(backendOk),
                                ),
                              ] else ...[
                                Expanded(child: _searchBar(backendOk)),
                                const SizedBox(width: 8),
                                _uploadButton(backendOk),
                              ],
                            ],
                          );
                        },
                      ),
                      if (_picked.isNotEmpty || _uploading) ...[
                        const SizedBox(height: 16),
                        _uploadStatusCard(theme, backendOk),
                      ],
                      if (_uploadError != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _uploadError!,
                            style: TextStyle(
                              color: Colors.red.shade800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),
                      if (_listLoading)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else
                        _filesTable(theme),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _searchBar(bool backendOk) {
    return TextField(
      controller: _searchFieldController,
      enabled: backendOk,
      decoration: InputDecoration(
        hintText: '筛选已加载的文件名…',
        hintStyle: GoogleFonts.inter(fontSize: 14, color: AppColors.gray400),
        prefixIcon: Icon(Icons.filter_alt_outlined, size: 18, color: AppColors.gray400),
        filled: true,
        fillColor: AppColors.searchFill,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.gray200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: AppColors.gray200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.blue500, width: 1.5),
        ),
      ),
    );
  }

  Widget _uploadButton(bool backendOk) {
    return FilledButton.icon(
      onPressed: (!backendOk || _uploading) ? null : _pickFiles,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.blue600,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      icon: const Icon(Icons.upload, size: 18),
      label: Text(
        '上传新文档',
        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.w500),
      ),
    );
  }

  Widget _uploadStatusCard(ThemeData theme, bool backendOk) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.gray200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _picked.isEmpty ? '正在上传…' : '已选择 ${_picked.length} 个文件',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 14),
          ),
          if (_picked.isNotEmpty) ...[
            const SizedBox(height: 8),
            ..._picked.map(
              (f) => Text(
                '· ${f.name} (${_fmtSize(f.size)})',
                style: theme.textTheme.bodySmall,
              ),
            ),
          ],
          if (_uploading && _uploadProgress != null)
            LinearProgressIndicator(value: _uploadProgress),
          if (_uploading && _uploadProgress == null)
            const LinearProgressIndicator(),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton(
              onPressed:
                  (_uploading || _picked.isEmpty || !backendOk) ? null : _upload,
              child: Text(_uploading ? '上传中…' : '确认上传到知识库'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filesTable(ThemeData theme) {
    final visible = _filteredFiles;
    String norm(String s) => s.trim().toLowerCase();
    final taskByFilename = <String, UploadTaskItem>{};
    for (final t in _trackedTasks.reversed) {
      final name = t.originalFilename;
      if (name == null || name.trim().isEmpty) continue;
      taskByFilename[norm(name)] = t;
    }
    final visibleNames = visible.map((f) => norm(f.originalFilename)).toSet();
    final pendingOnly = _trackedTasks.where((t) {
      final name = t.originalFilename;
      if (name == null || name.trim().isEmpty) return false;
      final key = norm(name);
      if (visibleNames.contains(key)) return false;
      final q = _searchFieldController.text.trim().toLowerCase();
      return q.isEmpty || key.contains(q);
    }).toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final avail = constraints.maxWidth;
        final tableW = (!avail.isFinite || avail <= 0)
            ? 720.0
            : (avail < 720 ? 720.0 : avail);

        return Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.gray200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableW,
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(2.2),
                      1: FlexColumnWidth(0.6),
                      2: FlexColumnWidth(1),
                      3: FlexColumnWidth(1.05),
                      4: FixedColumnWidth(52),
                    },
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [
                      TableRow(
                        decoration: BoxDecoration(
                          color: AppColors.tableHeaderBg,
                          border:
                              Border(bottom: BorderSide(color: AppColors.gray100)),
                        ),
                        children: [
                          _th('文档名称'),
                          _th('大小'),
                          _th('上传时间'),
                          _th('状态'),
                          _th('操作', align: TextAlign.right),
                        ],
                      ),
                      ...visible.map((f) {
                        final task = taskByFilename[norm(f.originalFilename)];
                        return TableRow(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.gray50),
                            ),
                          ),
                          children: [
                            Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () => _openPreview(f),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 16,
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: AppColors.white,
                                          borderRadius: BorderRadius.circular(8),
                                          border:
                                              Border.all(color: AppColors.gray100),
                                          boxShadow: const [
                                            BoxShadow(
                                              blurRadius: 4,
                                              offset: Offset(0, 1),
                                              color: Color(0x0A000000),
                                            ),
                                          ],
                                        ),
                                        child: Icon(
                                          Icons.description_outlined,
                                          size: 20,
                                          color: AppColors.blue600,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          f.originalFilename,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                            color: AppColors.gray900,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            _td(_fmtSize(f.size)),
                            _td(_fmtDate(f.uploadedAt), mono: true),
                            _taskStatusBadge(task),
                            Padding(
                              padding: const EdgeInsets.only(right: 16),
                              child: IconButton(
                                onPressed: () => _deleteFile(f),
                                icon: Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: AppColors.gray400,
                                ),
                                tooltip: '删除',
                              ),
                            ),
                          ],
                        );
                      }),
                      ...pendingOnly.map((t) {
                        final done = _taskTerminal(t);
                        return TableRow(
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: AppColors.gray50),
                            ),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 24,
                                vertical: 16,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppColors.white,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: AppColors.gray100),
                                    ),
                                    child: Icon(
                                      Icons.schedule_outlined,
                                      size: 20,
                                      color: AppColors.blue600,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      t.originalFilename ?? t.taskId,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.inter(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                        color: AppColors.gray900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _td(t.size != null ? _fmtSize(t.size!) : '—'),
                            _td(_fmtDate(t.updatedAt ?? t.createdAt), mono: true),
                            _taskStatusBadge(t),
                            Padding(
                              padding: const EdgeInsets.only(right: 16),
                              child: done
                                  ? const SizedBox.shrink()
                                  : TextButton(
                                      onPressed: () => _retryTask(t.taskId),
                                      child: const Text('重试'),
                                    ),
                            ),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
              ),
              if (visible.isEmpty && _libraryFiles.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(
                    '当前筛选无匹配文件',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(color: AppColors.gray500),
                  ),
                ),
              if (_libraryFiles.isEmpty && !_listLoading)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  child: Text(
                    '暂无已入库文件，请先上传。',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(color: AppColors.gray500),
                  ),
                ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: AppColors.tableFooterBg,
                  border: Border(top: BorderSide(color: AppColors.gray100)),
                ),
                child: Row(
                  children: [
                    Text(
                      _totalCount != null
                          ? '共 $_totalCount 条 · 本页 ${visible.length} 条'
                          : '本页 ${visible.length} 条',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppColors.gray500,
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _page <= 1 || _listLoading
                          ? null
                          : () {
                              _page--;
                              _loadLibrary();
                            },
                      child: Text(
                        '上一页',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.gray500,
                        ),
                      ),
                    ),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.gray200),
                        boxShadow: const [
                          BoxShadow(
                            blurRadius: 2,
                            offset: Offset(0, 1),
                            color: Color(0x0A000000),
                          ),
                        ],
                      ),
                      child: Text(
                        '$_page',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.gray900,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: !_hasNextPage || _listLoading
                          ? null
                          : () {
                              _page++;
                              _loadLibrary();
                            },
                      child: Text(
                        '下一页',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          color: AppColors.gray500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _th(String t, {TextAlign align = TextAlign.left}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
      child: Text(
        t,
        textAlign: align,
        style: GoogleFonts.inter(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppColors.gray500,
        ),
      ),
    );
  }

  Widget _td(String t, {bool mono = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: Text(
        t,
        style: GoogleFonts.inter(
          fontSize: 13,
          color: AppColors.gray500,
          fontFeatures: mono ? [const FontFeature.tabularFigures()] : null,
        ),
      ),
    );
  }

  Widget _tdBadge(String t, {required Color bg, required Color fg}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(
                color: fg.withValues(alpha: 0.35),
              ),
            ),
            child: Text(
              t,
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: fg,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _taskStatusBadge(UploadTaskItem? t) {
    if (t == null) return _parsedBadge();
    final s = (t.status ?? '').toLowerCase();
    final failed = s == 'failed' || s == 'error' || (t.errorMessage?.isNotEmpty ?? false);
    final completed = s == 'completed' || s == 'success' || t.completedAt != null;
    if (failed) return _failedBadge();
    if (completed) return _parsedBadge();
    return _parsingBadge();
  }

  Widget _parsingBadge() {
    return _tdBadge(
      '解析中',
      bg: AppColors.blue50,
      fg: AppColors.blue700,
    );
  }

  Widget _parsedBadge() {
    return _tdBadge(
      '已解析',
      bg: AppColors.emerald50,
      fg: AppColors.emerald700,
    );
  }

  Widget _failedBadge() {
    return _tdBadge(
      '失败',
      bg: AppColors.red50,
      fg: AppColors.red600,
    );
  }
}

class _FilesHeader extends StatelessWidget {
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
              '企业知识库管理',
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


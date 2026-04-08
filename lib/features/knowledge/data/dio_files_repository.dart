import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import '../../../core/api/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/success_envelope.dart';
import 'file_models.dart';
import 'files_repository.dart';
import 'upload_models.dart';
import 'upload_task_models.dart';

class DioFilesRepository implements FilesRepository {
  DioFilesRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<KnowledgeFileListData> listGlobal({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.filesGlobal,
        queryParameters: {'page': page, 'page_size': pageSize},
      );
      final root = unwrapSuccessEnvelope(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return KnowledgeFileListData.fromSuccessData(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<KnowledgeFileListData> listMine({
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.filesMine,
        queryParameters: {'page': page, 'page_size': pageSize},
      );
      final root = unwrapSuccessEnvelope(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return KnowledgeFileListData.fromSuccessData(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<void> deleteFile(String fileId) async {
    try {
      final response = await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.fileById(fileId),
      );
      unwrapSuccessEnvelope(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<UploadTaskItem> getUploadTask(String taskId) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.filesUploadTask(taskId),
      );
      final root = unwrapSuccessEnvelope(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return UploadTaskItem.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<UploadTaskListData> listUploadTasks() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.filesUploadTasks,
      );
      final root = unwrapSuccessEnvelope(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return UploadTaskListData.fromSuccessData(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<UploadTaskItem> retryUploadTask(String taskId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.filesUploadTaskRetry(taskId),
      );
      final root = unwrapSuccessEnvelope(response.data);
      final data = root['data'] as Map<String, dynamic>?;
      if (data == null) {
        throw ApiException(
          message: root['message'] as String? ?? '缺少 data',
          requestId: root['request_id'] as String?,
        );
      }
      return UploadTaskItem.fromJson(data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  @override
  Future<UploadFilesResult> uploadFiles(
    List<PlatformFile> picked, {
    void Function(int sent, int total)? onSendProgress,
  }) async {
    if (picked.isEmpty) {
      throw ArgumentError('请至少选择一个文件');
    }

    final formData = FormData();

    for (final f in picked) {
      if (kIsWeb) {
        final bytes = f.bytes;
        if (bytes == null || bytes.isEmpty) continue;
        formData.files.add(
          MapEntry(
            'files',
            MultipartFile.fromBytes(bytes, filename: f.name),
          ),
        );
      } else {
        final path = f.path;
        if (path == null) continue;
        formData.files.add(
          MapEntry(
            'files',
            await MultipartFile.fromFile(path, filename: f.name),
          ),
        );
      }
    }

    if (formData.files.isEmpty) {
      throw ArgumentError('无法读取文件内容（请重试或检查权限）');
    }

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.filesUpload,
        data: formData,
        onSendProgress: onSendProgress,
        options: Options(
          contentType: 'multipart/form-data',
          validateStatus: (s) => s != null && s >= 200 && s < 300,
        ),
      );

      final data = response.data;
      if (data == null) {
        throw ApiException(message: '空响应');
      }

      final state = data['state'] as String?;
      if (state == 'error') {
        throw ApiException.fromEnvelope(data);
      }
      if (state != null && state != 'success') {
        throw ApiException(
          message: data['message'] as String? ?? '未知状态: $state',
          requestId: data['request_id'] as String?,
        );
      }

      try {
        return UploadFilesResult.fromSuccessJson(data);
      } on FormatException catch (e) {
        throw ApiException(
          message: e.message,
          requestId: data['request_id'] as String?,
        );
      }
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

import 'package:file_picker/file_picker.dart';

import 'file_models.dart';
import 'upload_models.dart';
import 'upload_task_models.dart';

/// 知识库文件：与 §8.4 `files` 对齐；实现见 [DioFilesRepository]。
abstract class FilesRepository {
  /// `GET /files/mine`
  Future<KnowledgeFileListData> listMine({int page = 1, int pageSize = 20});

  /// `GET /files/global`
  Future<KnowledgeFileListData> listGlobal({int page = 1, int pageSize = 20});

  /// `POST /files/upload`（多为 **202**）。
  Future<UploadFilesResult> uploadFiles(
    List<PlatformFile> picked, {
    void Function(int sent, int total)? onSendProgress,
  });

  /// `GET /files/upload-tasks`
  Future<UploadTaskListData> listUploadTasks();

  /// `GET /files/upload-tasks/{task_id}`
  Future<UploadTaskItem> getUploadTask(String taskId);

  /// `POST /files/upload-tasks/{task_id}/retry`
  Future<UploadTaskItem> retryUploadTask(String taskId);

  /// `DELETE /files/{file_id}`
  Future<void> deleteFile(String fileId);
}

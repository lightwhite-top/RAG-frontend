import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/dio_files_repository.dart';
import 'data/files_repository.dart';

final filesRepositoryProvider = Provider<FilesRepository>((ref) {
  return DioFilesRepository(dio: ref.watch(dioProvider));
});

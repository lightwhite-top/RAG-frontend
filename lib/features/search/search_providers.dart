import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/dio_search_repository.dart';
import 'data/search_repository.dart';

final searchRepositoryProvider = Provider<SearchRepository>((ref) {
  return DioSearchRepository(dio: ref.watch(dioProvider));
});

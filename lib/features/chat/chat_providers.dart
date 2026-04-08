import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/dio_provider.dart';
import 'data/chat_repository.dart';
import 'data/dio_chat_repository.dart';

export 'chat_preferences_notifier.dart';
export 'chat_session_models.dart';
export 'chat_sessions_notifier.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  return DioChatRepository(dio: ref.watch(dioProvider));
});

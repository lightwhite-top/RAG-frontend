import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'chat_session_models.dart';
import 'data/chat_models.dart';

final chatSessionsProvider =
    NotifierProvider<ChatSessionsNotifier, ChatSessionsState>(
  ChatSessionsNotifier.new,
);

class ChatSessionsNotifier extends Notifier<ChatSessionsState> {
  String _genId() {
    final r = Random();
    return 'm_${DateTime.now().millisecondsSinceEpoch}_'
        '${r.nextInt(1 << 20)}';
  }

  @override
  ChatSessionsState build() {
    final id = _genId();
    final now = DateTime.now();
    final first = ChatConversation(
      id: id,
      title: '新对话',
      apiMessages: const [],
      bubbles: const [],
      updatedAt: now,
    );
    return ChatSessionsState(
      conversations: [first],
      activeId: id,
    );
  }

  ChatConversation? get active => state.active;

  void newConversation() {
    if (state.isStreaming) return;
    final id = _genId();
    final c = ChatConversation(
      id: id,
      title: '新对话',
      apiMessages: const [],
      bubbles: const [],
      updatedAt: DateTime.now(),
    );
    state = ChatSessionsState(
      conversations: [c, ...state.conversations],
      activeId: id,
    );
  }

  void switchConversation(String id) {
    if (state.isStreaming) return;
    if (id == state.activeId) return;
    final exists = state.conversations.any((c) => c.id == id);
    if (!exists) return;
    state = state.copyWith(activeId: id);
  }

  void deleteConversation(String id) {
    if (state.isStreaming) return;
    var list = List<ChatConversation>.from(state.conversations);
    if (list.length <= 1) {
      final only = list.first;
      if (only.id == id) {
        list = [
          only.copyWith(
            title: '新对话',
            apiMessages: const [],
            bubbles: const [],
            updatedAt: DateTime.now(),
          ),
        ];
        state = ChatSessionsState(
          conversations: list,
          activeId: only.id,
        );
      }
      return;
    }
    list = list.where((c) => c.id != id).toList();
    var activeId = state.activeId;
    if (activeId == id) {
      activeId = list.first.id;
    }
    state = ChatSessionsState(
      conversations: list,
      activeId: activeId,
    );
  }

  void setStreaming(bool v) {
    state = state.copyWith(isStreaming: v);
  }

  void _replaceAt(int index, ChatConversation c) {
    final list = List<ChatConversation>.from(state.conversations);
    list[index] = c;
    state = state.copyWith(conversations: list);
  }

  int _indexOf(String id) =>
      state.conversations.indexWhere((c) => c.id == id);

  void appendUserAndBubble(ChatMessageItem apiMsg, ChatBubbleVm userBubble) {
    final i = _indexOf(state.activeId);
    if (i < 0) return;
    final c = state.conversations[i];
    final next = c.copyWith(
      apiMessages: [...c.apiMessages, apiMsg],
      bubbles: [...c.bubbles, userBubble],
    );
    var titled = next;
    String? firstUser;
    for (final m in next.apiMessages) {
      if (m.role == ChatMessageItem.roleUser) {
        firstUser = m.content;
        break;
      }
    }
    if (firstUser != null && firstUser.isNotEmpty) {
      titled = next.copyWith(title: truncateChatTitle(firstUser));
    }
    final bumped = titled.copyWith(updatedAt: DateTime.now());
    _replaceAt(i, bumped);
    _promoteActiveToFront();
  }

  void _promoteActiveToFront() {
    final a = state.active;
    if (a == null) return;
    final rest =
        state.conversations.where((c) => c.id != a.id).toList(growable: false);
    state = state.copyWith(
      conversations: [a, ...rest],
    );
  }

  void clearActiveMessages() {
    if (state.isStreaming) return;
    final i = _indexOf(state.activeId);
    if (i < 0) return;
    final c = state.conversations[i];
    _replaceAt(
      i,
      c.copyWith(
        title: '新对话',
        apiMessages: const [],
        bubbles: const [],
        updatedAt: DateTime.now(),
      ),
    );
  }

  void appendAssistantBubble(ChatBubbleVm bubble) {
    final i = _indexOf(state.activeId);
    if (i < 0) return;
    final c = state.conversations[i];
    _replaceAt(
      i,
      c.copyWith(
        bubbles: [...c.bubbles, bubble],
        updatedAt: DateTime.now(),
      ),
    );
  }

  void updateLastBubble(ChatBubbleVm Function(ChatBubbleVm last) fn) {
    final i = _indexOf(state.activeId);
    if (i < 0) return;
    final c = state.conversations[i];
    if (c.bubbles.isEmpty) return;
    final last = c.bubbles.last;
    final bubbles = List<ChatBubbleVm>.from(c.bubbles);
    bubbles[bubbles.length - 1] = fn(last);
    _replaceAt(i, c.copyWith(bubbles: bubbles));
  }

  void appendApiAssistant(ChatMessageItem msg) {
    final i = _indexOf(state.activeId);
    if (i < 0) return;
    final c = state.conversations[i];
    _replaceAt(
      i,
      c.copyWith(
        apiMessages: [...c.apiMessages, msg],
        updatedAt: DateTime.now(),
      ),
    );
    _promoteActiveToFront();
  }

  void setLastBubbleRequestId(String? requestId) {
    updateLastBubble((last) => last.copyWith(requestId: requestId));
  }

  void appendErrorBubble(String message) {
    appendAssistantBubble(ChatBubbleVm.error(message));
  }
}

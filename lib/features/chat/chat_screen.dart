import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/health/health_providers.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_colors.dart';
import 'chat_providers.dart';
import 'data/chat_models.dart';
import 'widgets/nova_chat_components.dart';

/// 对话页：自定义 Nova 视觉组件（背景 / 标题栏 / 气泡 / 输入区 / 帮助）。
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  bool _loading = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _loading) return;
    if (!ref.read(isBackendHealthyProvider)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('服务未就绪：请先等待存活检查通过')),
      );
      return;
    }

    final sessions = ref.read(chatSessionsProvider.notifier);
    final userMsg = ChatMessageItem(
      role: ChatMessageItem.roleUser,
      content: text,
    );

    sessions.appendUserAndBubble(userMsg, ChatBubbleVm.user(text));
    _input.clear();
    setState(() => _loading = true);
    sessions.setStreaming(true);
    _scrollToBottom();

    final repo = ref.read(chatRepositoryProvider);
    final prefs = ref.read(chatPreferencesProvider);
    final temp = prefs.temperatureValue;
    final rSize = prefs.retrievalSize.clamp(1, 20);

    try {
      final active = ref.read(chatSessionsProvider).active;
      if (active == null) {
        sessions.setStreaming(false);
        if (mounted) setState(() => _loading = false);
        return;
      }

      sessions.appendAssistantBubble(ChatBubbleVm.assistant(''));
      var acc = '';
      final streamResult = await repo.completeStream(
        messages: List<ChatMessageItem>.from(active.apiMessages),
        retrievalSize: rSize,
        temperature: temp,
        onDelta: (chunk) {
          acc += chunk;
          sessions.updateLastBubble((last) => last.copyWith(text: acc));
          _scrollToBottom(jump: true);
        },
      );
      final finalText = streamResult.answer.isNotEmpty
          ? streamResult.answer
          : acc;
      final completion =
          ChatCompletionResult.fromStreamCompletion(streamResult);
      sessions.updateLastBubble(
        (last) => last.copyWith(
          text: finalText,
          result: completion,
          requestId: streamResult.requestId.isNotEmpty
              ? streamResult.requestId
              : last.requestId,
        ),
      );
      sessions.appendApiAssistant(
        ChatMessageItem(
          role: ChatMessageItem.roleAssistant,
          content: finalText,
        ),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('完成')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        sessions.appendErrorBubble(e.message);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Colors.red.shade800,
            content: Text(e.message),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        sessions.appendErrorBubble('$e');
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        sessions.setStreaming(false);
        _scrollToBottom();
      }
    }
  }

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final max = _scroll.position.maxScrollExtent;
      if (jump) {
        _scroll.jumpTo(max);
      } else {
        _scroll.animateTo(
          max,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final backendOk = ref.watch(isBackendHealthyProvider);
    final sess = ref.watch(chatSessionsProvider);
    final conv = sess.active;
    final bubbles = conv?.bubbles ?? const <ChatBubbleVm>[];
    final title = conv?.title ?? '对话';

    return Stack(
      fit: StackFit.expand,
      children: [
        const Positioned.fill(child: NovaChatBackdrop()),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NovaChatHeader(
              title: title,
            ),
            if (!backendOk) const NovaOfflineRibbon(),
            Expanded(
              child: bubbles.isEmpty
                  ? const NovaChatEmptyState()
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(16, 28, 16, 140),
                      itemCount: bubbles.length,
                      itemBuilder: (context, i) => NovaChatMessageRow(
                        bubble: bubbles[i],
                        isLastStreaming: _loading &&
                            i == bubbles.length - 1 &&
                            !bubbles[i].isUser &&
                            !bubbles[i].isError,
                      ),
                    ),
            ),
            NovaChatComposer(
              controller: _input,
              enabled: backendOk && !_loading,
              loading: _loading,
              onSend: _send,
            ),
          ],
        ),
        Positioned(
          right: 24,
          bottom: 100,
          child: NovaChatHelpFab(
            onTap: () {
              showAboutDialog(
                context: context,
                applicationName: 'NovaRAG',
                applicationVersion: '',
                children: [
                  Text(
                    '检索条数与温度可在「账号设置 → 对话设置」中配置。标题栏菜单可清空对话并查看服务状态。',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      height: 1.5,
                      color: AppColors.gray600,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

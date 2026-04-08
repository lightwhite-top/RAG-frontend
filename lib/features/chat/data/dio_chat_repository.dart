import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import 'chat_models.dart';
import 'chat_repository.dart';

/// `POST /chat/completions`（JSON 或 SSE）。
class DioChatRepository implements ChatRepository {
  DioChatRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  @override
  Future<ChatCompletionResult> complete({
    required List<ChatMessageItem> messages,
    int? retrievalSize,
    double? temperature,
  }) async {
    final body = ChatCompletionRequest(
      messages: messages,
      stream: false,
      retrievalSize: retrievalSize,
      temperature: temperature,
    ).toJson();

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.chatCompletions,
        data: body,
        options: Options(contentType: Headers.jsonContentType),
      );

      final data = response.data;
      if (data == null) {
        throw ApiException(message: '空响应');
      }

      final state = data['state'] as String?;
      if (state == 'error') {
        throw ApiException.fromEnvelope(data);
      }
      if (state != 'success') {
        throw ApiException(
          message: data['message'] as String? ?? '未知状态: $state',
        );
      }

      try {
        return ChatCompletionResult.fromSuccessJson(data);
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

  @override
  Future<ChatStreamCompletion> completeStream({
    required List<ChatMessageItem> messages,
    required void Function(String chunk) onDelta,
    int? retrievalSize,
    double? temperature,
  }) async {
    final body = ChatCompletionRequest(
      messages: messages,
      stream: true,
      retrievalSize: retrievalSize,
      temperature: temperature,
    ).toJson();

    try {
      final response = await _dio.post<ResponseBody>(
        ApiEndpoints.chatCompletions,
        data: body,
        options: Options(
          responseType: ResponseType.stream,
          headers: <String, String>{
            Headers.acceptHeader: 'text/event-stream',
          },
          contentType: Headers.jsonContentType,
        ),
      );

      final byteStream = response.data?.stream;
      if (byteStream == null) {
        throw ApiException(message: '无流式响应体');
      }

      final accum = _SseStreamAccum();
      String? pendingEvent;

      await for (final line in utf8.decoder
          .bind(byteStream)
          .transform(const LineSplitter())) {
        final trimmed = line.trim();
        if (trimmed.isEmpty) continue;

        if (trimmed.startsWith('event:')) {
          pendingEvent = trimmed.substring(6).trim();
          continue;
        }
        if (!trimmed.startsWith('data:')) continue;

        final payload = trimmed.substring(5).trim();
        if (payload == '[DONE]') break;

        final Map<String, dynamic> map;
        try {
          final decoded = jsonDecode(payload);
          if (decoded is! Map<String, dynamic>) continue;
          map = decoded;
        } catch (_) {
          continue;
        }

        final ev = pendingEvent ?? _inferSseEventName(map);
        pendingEvent = null;

        switch (ev) {
          case 'message.start':
            accum.applyMessageStart(map);
            break;
          case 'citation.add':
            accum.applyCitationAdd(map);
            break;
          case 'message.delta':
            accum.applyMessageDelta(map, onDelta);
            break;
          case 'message.end':
            accum.applyMessageEnd(map);
            break;
          default:
            final legacy = _extractLegacyDelta(map);
            if (legacy != null && legacy.isNotEmpty) {
              accum.appendRaw(legacy, onDelta);
            }
        }
      }

      return accum.finish();
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }
}

/// 与后端 SSE `event:` 名称对齐；无 `event:` 行时按字段猜测。
String? _inferSseEventName(Map<String, dynamic> json) {
  if (json.containsKey('assistant_message')) return 'message.end';
  if (json.containsKey('citation') &&
      (json.containsKey('message_id') || json.containsKey('request_id'))) {
    return 'citation.add';
  }
  if (json['text'] is String &&
      (json.containsKey('seq') ||
          json.containsKey('offset') ||
          json.containsKey('message_id'))) {
    return 'message.delta';
  }
  if (json.containsKey('retrieval_query') &&
      (json.containsKey('model') || json.containsKey('original_query'))) {
    return 'message.start';
  }
  return null;
}

String? _extractLegacyDelta(Map<String, dynamic> json) {
  final direct = json['answer'];
  if (direct is String && direct.isNotEmpty) return direct;

  final content = json['content'];
  if (content is String && content.isNotEmpty) return content;

  final delta = json['delta'];
  if (delta is Map) {
    final c = delta['content'];
    if (c is String && c.isNotEmpty) return c;
  }

  final choices = json['choices'];
  if (choices is List && choices.isNotEmpty) {
    final first = choices.first;
    if (first is Map) {
      final d = first['delta'];
      if (d is Map) {
        final c = d['content'];
        if (c is String && c.isNotEmpty) return c;
      }
    }
  }

  final data = json['data'];
  if (data is Map) {
    final a = data['answer'];
    if (a is String && a.isNotEmpty) return a;
  }

  final text = json['text'];
  if (text is String && text.isNotEmpty) return text;

  return null;
}

class _SseStreamAccum {
  final StringBuffer _text = StringBuffer();
  String? requestId;
  String retrievalQuery = '';
  final List<ChatCitationItem> citations = [];
  String? finishReason;

  void applyMessageStart(Map<String, dynamic> m) {
    final rid = m['request_id'] as String?;
    if (rid != null && rid.isNotEmpty) requestId = rid;
    final rq = m['retrieval_query'] as String?;
    if (rq != null && rq.isNotEmpty) retrievalQuery = rq;
  }

  void applyCitationAdd(Map<String, dynamic> m) {
    final rid = m['request_id'] as String?;
    if (rid != null && rid.isNotEmpty) requestId = rid;
    final raw = m['citation'];
    if (raw is Map<String, dynamic>) {
      try {
        citations.add(ChatCitationItem.fromJson(raw));
      } catch (_) {}
    }
  }

  void applyMessageDelta(Map<String, dynamic> m, void Function(String) onDelta) {
    final rid = m['request_id'] as String?;
    if (rid != null && rid.isNotEmpty) requestId = rid;
    final t = m['text'];
    if (t is String && t.isNotEmpty) {
      _text.write(t);
      onDelta(t);
    }
  }

  void applyMessageEnd(Map<String, dynamic> m) {
    final rid = m['request_id'] as String?;
    if (rid != null && rid.isNotEmpty) requestId = rid;

    final am = m['assistant_message'];
    if (am is Map<String, dynamic>) {
      final pt = am['plain_text'] as String?;
      if (pt != null) {
        _text
          ..clear()
          ..write(pt);
      }
      final fr = am['finish_reason'] as String?;
      if (fr != null && fr.isNotEmpty) finishReason = fr;

      final cites = am['citations'] as List<dynamic>?;
      if (cites != null && cites.isNotEmpty) {
        citations.clear();
        for (final e in cites) {
          if (e is Map<String, dynamic>) {
            try {
              citations.add(ChatCitationItem.fromJson(e));
            } catch (_) {}
          }
        }
      }
    }

    final tr = m['trace'];
    if (tr is Map<String, dynamic>) {
      final rq = tr['retrieval_query'] as String?;
      if (rq != null && rq.isNotEmpty) retrievalQuery = rq;
      final trid = tr['request_id'] as String?;
      if (trid != null && trid.isNotEmpty) requestId = trid;
    }
  }

  void appendRaw(String chunk, void Function(String) onDelta) {
    _text.write(chunk);
    onDelta(chunk);
  }

  ChatStreamCompletion finish() {
    return ChatStreamCompletion(
      requestId: requestId ?? '',
      answer: _text.toString(),
      retrievalQuery: retrievalQuery,
      citations: List<ChatCitationItem>.from(citations),
      finishReason: finishReason,
    );
  }
}

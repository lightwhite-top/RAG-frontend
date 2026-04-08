/// POST /chat/completions 请求与响应（非流式 JSON）。
class ChatMessageItem {
  const ChatMessageItem({required this.role, required this.content});

  final String role;
  final String content;

  Map<String, dynamic> toJson() => {
        'role': role,
        'content': content,
      };

  static const String roleSystem = 'system';
  static const String roleUser = 'user';
  static const String roleAssistant = 'assistant';
}

/// 请求体字段与 OpenAPI 一致。
class ChatCompletionRequest {
  const ChatCompletionRequest({
    required this.messages,
    this.stream = false,
    this.retrievalSize,
    this.temperature,
  });

  final List<ChatMessageItem> messages;
  final bool stream;
  final int? retrievalSize;
  final double? temperature;

  Map<String, dynamic> toJson() {
    final m = <String, dynamic>{
      'messages': messages.map((e) => e.toJson()).toList(),
      'stream': stream,
    };
    if (retrievalSize != null) {
      m['retrieval_size'] = retrievalSize;
    }
    if (temperature != null) {
      m['temperature'] = temperature;
    }
    return m;
  }
}

/// 成功响应 `data` 段。
class ChatCompletionResult {
  const ChatCompletionResult({
    required this.message,
    required this.answer,
    required this.retrievalQuery,
    required this.citationCount,
    required this.citations,
    required this.finishReason,
    required this.requestId,
  });

  final String message;
  final String answer;
  final String retrievalQuery;
  final int citationCount;
  final List<ChatCitationItem> citations;
  final String finishReason;
  final String requestId;

  /// 流式结束后由 [ChatStreamCompletion] 组装，与非流式共用展示结构。
  factory ChatCompletionResult.fromStreamCompletion(ChatStreamCompletion s) {
    return ChatCompletionResult(
      message: '',
      answer: s.answer,
      retrievalQuery: s.retrievalQuery,
      citationCount: s.citations.length,
      citations: s.citations,
      finishReason: s.finishReason ?? '',
      requestId: s.requestId,
    );
  }

  factory ChatCompletionResult.fromSuccessJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>?;
    if (data == null) {
      throw const FormatException('缺少 data');
    }
    final raw = data['citations'] as List<dynamic>? ?? [];
    final citations = raw
        .map((e) => ChatCitationItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return ChatCompletionResult(
      message: json['message'] as String? ?? '',
      answer: data['answer'] as String? ?? '',
      retrievalQuery: data['retrieval_query'] as String? ?? '',
      citationCount: _asInt(data['citation_count']),
      citations: citations,
      finishReason: data['finish_reason'] as String? ?? '',
      requestId: json['request_id'] as String? ?? '',
    );
  }
}

/// `POST /chat/completions` 流式（SSE）结束后的汇总结果。
class ChatStreamCompletion {
  const ChatStreamCompletion({
    required this.requestId,
    required this.answer,
    required this.retrievalQuery,
    required this.citations,
    this.finishReason,
  });

  final String requestId;
  final String answer;
  final String retrievalQuery;
  final List<ChatCitationItem> citations;
  final String? finishReason;
}

class ChatCitationItem {
  const ChatCitationItem({
    required this.chunkId,
    required this.fileId,
    required this.sourceFilename,
    required this.storageKey,
    required this.chunkIndex,
    required this.charCount,
    required this.content,
    required this.mergedTerms,
    required this.score,
  });

  final String chunkId;
  final String fileId;
  final String sourceFilename;
  final String storageKey;
  final int chunkIndex;
  final int charCount;
  final String content;
  final List<String> mergedTerms;
  final double score;

  factory ChatCitationItem.fromJson(Map<String, dynamic> json) {
    final terms = json['merged_terms'];
    List<String> mergedTerms = [];
    if (terms is List) {
      mergedTerms = terms.map((e) => e.toString()).toList();
    }
    return ChatCitationItem(
      chunkId: json['chunk_id'] as String? ?? '',
      fileId: json['file_id'] as String? ?? '',
      sourceFilename: json['source_filename'] as String? ?? '',
      storageKey: json['storage_key'] as String? ?? '',
      chunkIndex: _asInt(json['chunk_index']),
      charCount: _asInt(json['char_count']),
      content: json['content'] as String? ?? '',
      mergedTerms: mergedTerms,
      score: _asDouble(json['score']),
    );
  }
}

int _asInt(Object? v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is double) return v.round();
  return int.tryParse(v.toString()) ?? 0;
}

double _asDouble(Object? v) {
  if (v == null) return 0;
  if (v is double) return v;
  if (v is int) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0;
}

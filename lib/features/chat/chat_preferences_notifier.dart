import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 对话请求默认参数（持久化在本机）。
class ChatPrefs {
  const ChatPrefs({
    required this.retrievalSize,
    required this.temperatureText,
  });

  final int retrievalSize;
  final String temperatureText;

  static const ChatPrefs defaults =
      ChatPrefs(retrievalSize: 5, temperatureText: '');

  ChatPrefs copyWith({
    int? retrievalSize,
    String? temperatureText,
  }) =>
      ChatPrefs(
        retrievalSize: retrievalSize ?? this.retrievalSize,
        temperatureText: temperatureText ?? this.temperatureText,
      );

  /// 空或非合法数字则视为不传 temperature。
  double? get temperatureValue {
    final t = temperatureText.trim();
    if (t.isEmpty) return null;
    return double.tryParse(t);
  }
}

final chatPreferencesProvider =
    NotifierProvider<ChatPreferencesNotifier, ChatPrefs>(
  ChatPreferencesNotifier.new,
);

class ChatPreferencesNotifier extends Notifier<ChatPrefs> {
  static const _kRetrieval = 'chat_retrieval_size';
  static const _kTemp = 'chat_temperature';

  @override
  ChatPrefs build() {
    Future.microtask(_hydrate);
    return ChatPrefs.defaults;
  }

  Future<void> _hydrate() async {
    final sp = await SharedPreferences.getInstance();
    state = ChatPrefs(
      retrievalSize: (sp.getInt(_kRetrieval) ?? 5).clamp(1, 20),
      temperatureText: sp.getString(_kTemp) ?? '',
    );
  }

  Future<void> setRetrievalSize(int v) async {
    final n = v.clamp(1, 20);
    state = state.copyWith(retrievalSize: n);
    final sp = await SharedPreferences.getInstance();
    await sp.setInt(_kRetrieval, n);
  }

  Future<void> setTemperatureText(String t) async {
    state = state.copyWith(temperatureText: t);
    final sp = await SharedPreferences.getInstance();
    final trimmed = t.trim();
    if (trimmed.isEmpty) {
      await sp.remove(_kTemp);
    } else {
      await sp.setString(_kTemp, t);
    }
  }
}

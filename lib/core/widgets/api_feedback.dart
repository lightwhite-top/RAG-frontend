import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../network/api_exception.dart';

/// 展示 API 错误与人类可读 [message]；若有 [ApiException.requestId] 则提供「复制 ID」。
void showApiErrorSnackBar(BuildContext context, Object error) {
  if (!context.mounted) return;
  if (error is ApiException) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: Colors.red.shade800,
        content: Text(error.message, maxLines: 4, overflow: TextOverflow.ellipsis),
        action: error.requestId != null && error.requestId!.isNotEmpty
            ? SnackBarAction(
                label: '复制 ID',
                textColor: Colors.white,
                onPressed: () => Clipboard.setData(
                  ClipboardData(text: error.requestId!),
                ),
              )
            : null,
      ),
    );
    return;
  }
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('$error')),
  );
}

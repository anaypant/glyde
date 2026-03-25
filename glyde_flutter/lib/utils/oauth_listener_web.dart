import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// Listens for postMessage from OAuth callback (web popup).
void initOAuthListener(void Function(String token, String accountId) onLogin) {
  web.window.onmessage = ((web.Event event) {
    final e = event as web.MessageEvent;
    final data = e.data;
    if (data != null) {
      final dartData = data.dartify();
      if (dartData is Map && dartData['type'] == 'acs_fub_login') {
        final token = dartData['token'] as String?;
        final accountId = dartData['account_id'] as String?;
        if (token != null && accountId != null) {
          onLogin(token, accountId);
        }
      }
    }
  }).toJS;
}

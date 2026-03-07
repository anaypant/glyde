// ignore: avoid_web_libraries_in_flutter
import 'dart:html' as html;

/// Listens for postMessage from OAuth callback (web popup).
void initOAuthListener(void Function(String token, String accountId) onLogin) {
  html.window.onMessage.listen((e) {
    final data = e.data;
    if (data is Map && data['type'] == 'acs_fub_login') {
      final token = data['token'] as String?;
      final accountId = data['account_id'] as String?;
      if (token != null && accountId != null) {
        onLogin(token, accountId);
      }
    }
  });
}

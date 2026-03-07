import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/nexus_config.dart';

/// Thrown when login fails.
class AuthException implements Exception {
  AuthException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Manages ACS client authentication (Firebase Auth via backend /login).
class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  static const _storageKeyToken = 'acs_auth_token';
  static const _storageKeyAccountId = 'acs_account_id';

  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  String? _cachedAccountId;
  String? _cachedToken;

  String get _loginUrl => '${NexusConfig.acsApiBaseUrl}/login';

  /// Current account ID (user_id for API calls). Null if not logged in.
  String? get accountId => _cachedAccountId;

  /// Current auth token. Null if not logged in.
  String? get token => _cachedToken;

  /// Whether the user is logged in.
  bool get isLoggedIn => _cachedAccountId != null && _cachedToken != null;

  /// Initialize auth state from storage. Call on app startup.
  Future<void> init() async {
    try {
      _cachedToken = await _storage.read(key: _storageKeyToken);
      _cachedAccountId = await _storage.read(key: _storageKeyAccountId);
    } catch (_) {
      _cachedToken = null;
      _cachedAccountId = null;
    }
  }

  /// Log in with email and password.
  /// Throws [AuthException] on failure.
  Future<void> login(String email, String password) async {
    debugPrint('[Auth] Login attempt to $_loginUrl');
    http.Response response;
    try {
      response = await http.post(
        Uri.parse(_loginUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email.trim(),
          'password': password,
          'provider': 'email',
        }),
      );
    } catch (e) {
      debugPrint('[Auth] Network error: $e');
      final msg = e.toString().toLowerCase();
      if (msg.contains('err_name_not_resolved') ||
          msg.contains('failed host lookup') ||
          msg.contains('connection refused') ||
          msg.contains('connection reset') ||
          msg.contains('socketexception')) {
        throw AuthException(
          'Cannot reach server. Check your connection or use --dart-define=ACS_API_URL for local dev.',
        );
      }
      rethrow;
    }

    debugPrint('[Auth] Response: ${response.statusCode}');
    if (response.statusCode != 200) {
      debugPrint('[Auth] Error body: ${response.body}');
      String? error;
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>?;
        error = json?['error'] as String?;
      } catch (_) {}
      throw AuthException(
        error ?? 'Login failed (${response.statusCode})',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>?;
    if (json == null) {
      throw AuthException('Invalid response from server.');
    }

    final token = json['token'] as String?;
    final accountId = json['account_id'] as String?;

    if (token == null || token.isEmpty || accountId == null || accountId.isEmpty) {
      throw AuthException('Missing token or account_id in response.');
    }

    await _storage.write(key: _storageKeyToken, value: token);
    await _storage.write(key: _storageKeyAccountId, value: accountId);
    _cachedToken = token;
    _cachedAccountId = accountId;
  }

  /// Store credentials from FUB OAuth login (token + account_id).
  void storeFubLogin(String token, String accountId) {
    _cachedToken = token;
    _cachedAccountId = accountId;
  }

  /// Persist FUB credentials to storage. Call after storing.
  Future<void> persistFubCredentials() async {
    if (_cachedToken != null && _cachedAccountId != null) {
      await _storage.write(key: _storageKeyToken, value: _cachedToken);
      await _storage.write(key: _storageKeyAccountId, value: _cachedAccountId);
    }
  }

  /// Log out and clear stored credentials.
  Future<void> logout() async {
    await _storage.delete(key: _storageKeyToken);
    await _storage.delete(key: _storageKeyAccountId);
    _cachedToken = null;
    _cachedAccountId = null;
  }
}

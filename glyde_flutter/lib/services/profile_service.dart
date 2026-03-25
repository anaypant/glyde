import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/nexus_config.dart';
import 'auth_service.dart';

/// User profile including safe_mode (autonomy level 1–4).
class UserProfile {
  UserProfile({
    required this.safeMode,
  });

  final int safeMode;

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final safeModeRaw = json['safe_mode'];
    int safeMode = 1;
    if (safeModeRaw != null) {
      try {
        if (safeModeRaw is int) {
          safeMode = safeModeRaw.clamp(1, 4);
        } else if (safeModeRaw is num) {
          safeMode = safeModeRaw.toInt().clamp(1, 4);
        } else if (safeModeRaw is String) {
          final parsed = int.tryParse(safeModeRaw);
          if (parsed != null) safeMode = parsed.clamp(1, 4);
        }
      } catch (_) {
        safeMode = 1;
      }
    }
    return UserProfile(safeMode: safeMode);
  }
}

/// Service for fetching and updating user profile (including safe_mode).
class ProfileService {
  ProfileService._();

  static String get _baseUrl => NexusConfig.acsApiBaseUrl;

  static Map<String, String> get _headers {
    final accountId = AuthService.instance.accountId;
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (accountId != null && accountId.isNotEmpty) 'X-User-ID': accountId,
      if (AuthService.instance.token != null)
        'Authorization': 'Bearer ${AuthService.instance.token}',
    };
    return headers;
  }

  /// Fetch user profile. Returns safe_mode (1–4), defaulting to 1.
  static Future<UserProfile> getProfile() async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null || accountId.isEmpty) {
      throw Exception('Not logged in');
    }
    final uri = Uri.parse('$_baseUrl/realtor/profile').replace(
      queryParameters: {'userId': accountId},
    );
    final resp = await http.get(uri, headers: _headers);
    if (resp.statusCode != 200) {
      final err = jsonDecode(resp.body) as Map<String, dynamic>?;
      throw Exception(err?['error'] ?? 'Failed to fetch profile: ${resp.statusCode}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final profile = data['data']?['profile'] as Map<String, dynamic>?;
    if (profile == null) {
      return UserProfile(safeMode: 1);
    }
    return UserProfile.fromJson(profile);
  }

  /// Update safe_mode (1–4).
  static Future<void> updateSafeMode(int safeMode) async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null || accountId.isEmpty) {
      throw Exception('Not logged in');
    }
    final clamped = safeMode.clamp(1, 4);
    final uri = Uri.parse('$_baseUrl/realtor/update-profile');
    final resp = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode({'userId': accountId, 'safe_mode': clamped}),
    );
    if (resp.statusCode != 200) {
      final err = jsonDecode(resp.body) as Map<String, dynamic>?;
      throw Exception(err?['error'] ?? 'Failed to update profile: ${resp.statusCode}');
    }
  }
}

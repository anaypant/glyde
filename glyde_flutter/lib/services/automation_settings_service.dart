import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/nexus_config.dart';
import 'auth_service.dart';

/// Automation item returned from the settings API.
class AutomationItem {
  AutomationItem({
    required this.id,
    required this.name,
    required this.description,
    required this.enabled,
    required this.connected,
  });

  final String id;
  final String name;
  final String description;
  final bool enabled;
  final bool connected;

  factory AutomationItem.fromJson(Map<String, dynamic> json) {
    return AutomationItem(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      enabled: json['enabled'] as bool? ?? false,
      connected: json['connected'] as bool? ?? false,
    );
  }
}

/// Service for fetching and toggling automation settings.
class AutomationSettingsService {
  AutomationSettingsService._();

  static String get _baseUrl => NexusConfig.nexusApiBaseUrl;

  static Map<String, String> get _headers {
    final accountId = AuthService.instance.accountId;
    final headers = <String, String>{
      'Content-Type': 'application/json',
      if (accountId != null && accountId.isNotEmpty) 'X-User-ID': accountId,
      if (AuthService.instance.token != null)
        'Authorization': 'Bearer ${AuthService.instance.token}',
    };
    final key = NexusConfig.nexusApiKey;
    if (key != null && key.isNotEmpty) {
      headers['x-goog-api-key'] = key;
    }
    return headers;
  }

  /// Fetch exposed automations with user's enabled state.
  static Future<List<AutomationItem>> getAutomations() async {
    final uri = Uri.parse('$_baseUrl/nexus/settings/automations');
    final resp = await http.get(uri, headers: _headers);
    if (resp.statusCode != 200) {
      final err = jsonDecode(resp.body);
      throw Exception(err['error'] ?? err['message'] ?? 'Failed to fetch automations: ${resp.statusCode}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = data['automations'] as List<dynamic>? ?? [];
    return list.map((e) => AutomationItem.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Toggle an automation on or off.
  static Future<void> setEnabled(String automationId, bool enabled) async {
    final uri = Uri.parse('$_baseUrl/nexus/settings/automations/toggle');
    final resp = await http.post(
      uri,
      headers: _headers,
      body: jsonEncode({'automation_id': automationId, 'enabled': enabled}),
    );
    if (resp.statusCode != 200) {
      final err = jsonDecode(resp.body);
      throw Exception(err['error'] ?? err['message'] ?? 'Failed to toggle: ${resp.statusCode}');
    }
  }
}

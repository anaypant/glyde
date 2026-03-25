import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/nexus_config.dart';
import '../models/task.dart';
import 'auth_service.dart';

/// Service for fetching ACS-recommended tasks.
///
/// Tasks are suggestions when ACS is not certain enough to auto-execute
/// (per safe mode). Backend: GET /nexus/tasks/recommended.
class TaskService {
  TaskService._();

  static String get _baseUrl => NexusConfig.nexusApiBaseUrl;

  static Map<String, String> _headers(String accountId) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'X-User-ID': accountId,
    };
    final token = AuthService.instance.token;
    if (token != null && token.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
    }
    final key = NexusConfig.nexusApiKey;
    if (key != null && key.isNotEmpty) {
      h['x-goog-api-key'] = key;
    }
    return h;
  }

  /// Fetch recommended tasks for the realtor.
  static Future<List<Task>> getRecommendedTasks(String accountId) async {
    final uri = Uri.parse('$_baseUrl/nexus/tasks/recommended');
    final resp = await http.get(uri, headers: _headers(accountId));
    if (resp.statusCode != 200) {
      String? msg;
      try {
        final j = jsonDecode(resp.body) as Map<String, dynamic>?;
        msg = j?['error'] as String? ?? j?['message'] as String?;
      } catch (_) {}
      throw Exception(msg ?? 'Failed to fetch tasks: ${resp.statusCode}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = data['tasks'] as List<dynamic>? ?? [];
    return list.map((e) => Task.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Dismiss a task.
  static Future<void> dismissTask(String accountId, String taskId) async {
    final uri = Uri.parse('$_baseUrl/nexus/tasks/$taskId/dismiss');
    final resp = await http.post(uri, headers: _headers(accountId));
    if (resp.statusCode != 200) {
      String? msg;
      try {
        final j = jsonDecode(resp.body) as Map<String, dynamic>?;
        msg = j?['error'] as String? ?? j?['message'] as String?;
      } catch (_) {}
      throw Exception(msg ?? 'Failed to dismiss task: ${resp.statusCode}');
    }
  }

  /// Complete a task.
  static Future<void> completeTask(String accountId, String taskId) async {
    final uri = Uri.parse('$_baseUrl/nexus/tasks/$taskId/complete');
    final resp = await http.post(uri, headers: _headers(accountId));
    if (resp.statusCode != 200) {
      String? msg;
      try {
        final j = jsonDecode(resp.body) as Map<String, dynamic>?;
        msg = j?['error'] as String? ?? j?['message'] as String?;
      } catch (_) {}
      throw Exception(msg ?? 'Failed to complete task: ${resp.statusCode}');
    }
  }

  /// Update task (title, description, priority).
  static Future<void> updateTask(
    String accountId,
    String taskId, {
    String? title,
    String? description,
    int? priority,
  }) async {
    final uri = Uri.parse('$_baseUrl/nexus/tasks/$taskId');
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title;
    if (description != null) body['description'] = description;
    if (priority != null) body['priority'] = priority;
    if (body.isEmpty) return;
    final resp = await http.patch(
      uri,
      headers: _headers(accountId),
      body: jsonEncode(body),
    );
    if (resp.statusCode != 200) {
      String? msg;
      try {
        final j = jsonDecode(resp.body) as Map<String, dynamic>?;
        msg = j?['error'] as String? ?? j?['message'] as String?;
      } catch (_) {}
      throw Exception(msg ?? 'Failed to update task: ${resp.statusCode}');
    }
  }

  /// Snooze a task until the given date/time.
  static Future<void> snoozeTask(String accountId, String taskId, DateTime until) async {
    final uri = Uri.parse('$_baseUrl/nexus/tasks/$taskId/snooze');
    final body = jsonEncode({'snoozed_until': until.toUtc().toIso8601String()});
    final resp = await http.post(
      uri,
      headers: _headers(accountId),
      body: body,
    );
    if (resp.statusCode != 200) {
      String? msg;
      try {
        final j = jsonDecode(resp.body) as Map<String, dynamic>?;
        msg = j?['error'] as String? ?? j?['message'] as String?;
      } catch (_) {}
      throw Exception(msg ?? 'Failed to snooze task: ${resp.statusCode}');
    }
  }
}

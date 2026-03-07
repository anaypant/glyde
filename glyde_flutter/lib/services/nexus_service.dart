import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/nexus_config.dart';
import 'auth_service.dart';

/// Response from Nexus chat API.
class NexusChatResponse {
  NexusChatResponse({
    required this.response,
    required this.toolsUsed,
    this.threadId,
    this.executionId,
  });

  final String response;
  final List<String> toolsUsed;
  final String? threadId;
  final String? executionId;

  factory NexusChatResponse.fromJson(Map<String, dynamic> json) {
    final tools = json['tools_used'];
    return NexusChatResponse(
      response: json['response'] as String? ?? '',
      toolsUsed: tools is List ? tools.map((e) => e.toString()).toList() : [],
      threadId: json['thread_id'] as String?,
      executionId: json['execution_id'] as String?,
    );
  }
}

/// Service for sending messages to Nexus chat API.
class NexusService {
  NexusService._();

  static final NexusService instance = NexusService._();

  String get _chatUrl {
    final base = '${NexusConfig.nexusApiBaseUrl}/nexus/chat';
    final key = NexusConfig.nexusApiKey;
    if (key != null && key.isNotEmpty) {
      final uri = Uri.parse(base);
      return uri.replace(queryParameters: {...uri.queryParameters, 'key': key}).toString();
    }
    return base;
  }

  Map<String, String> get _headers {
    final headers = <String, String>{
      'Content-Type': 'application/json',
    };
    // API key for gateway (also sent as query param; header backup for some gateways)
    final key = NexusConfig.nexusApiKey;
    if (key != null && key.isNotEmpty) {
      headers['x-goog-api-key'] = key;
    }
    // Prefer AuthService (logged-in user), fallback to NexusConfig (dev dart-define)
    final userId = AuthService.instance.accountId ?? NexusConfig.userId;
    if (userId != null && userId.isNotEmpty) {
      headers['X-User-ID'] = userId;
    }
    final token = AuthService.instance.token;
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  /// Send messages to Nexus chat. Returns the AI response.
  /// Throws on network or API errors.
  Future<NexusChatResponse> sendMessage(
    List<Map<String, String>> messages, {
    String? threadId,
  }) async {
    final body = <String, dynamic>{
      'messages': messages,
    };
    if (threadId != null && threadId.isNotEmpty) {
      body['thread_id'] = threadId;
    }

    final response = await http.post(
      Uri.parse(_chatUrl),
      headers: _headers,
      body: jsonEncode(body),
    );

    if (response.statusCode == 401) {
      final hasKey = NexusConfig.nexusApiKey != null && NexusConfig.nexusApiKey!.isNotEmpty;
      throw NexusServiceException(
        hasKey ? 'Please sign in.' : 'Nexus API key missing. Add NEXUS_API_KEY to .env.local and do a full restart.',
      );
    }
    if (response.statusCode >= 400) {
      String? error;
      try {
        final json = jsonDecode(response.body) as Map<String, dynamic>?;
        error = json?['error'] as String?;
      } catch (_) {}
      throw NexusServiceException(
        error ?? 'Request failed (${response.statusCode})',
      );
    }

    final json = jsonDecode(response.body) as Map<String, dynamic>?;
    if (json == null) {
      throw NexusServiceException('Invalid response from server.');
    }
    if (json['success'] != true) {
      throw NexusServiceException(
        json['error'] as String? ?? 'Something went wrong.',
      );
    }

    return NexusChatResponse.fromJson(json);
  }
}

class NexusServiceException implements Exception {
  NexusServiceException(this.message);
  final String message;
  @override
  String toString() => message;
}

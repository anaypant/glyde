import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/nexus_config.dart';
import 'auth_service.dart';

/// Service for email draft approvals (LCP safe mode).
class EmailDraftService {
  EmailDraftService._();

  static String get _baseUrl => NexusConfig.acsApiBaseUrl;

  static Map<String, String> _headers(String accountId) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'X-User-ID': accountId,
    };
    final token = AuthService.instance.token;
    if (token != null && token.isNotEmpty) {
      h['Authorization'] = 'Bearer $token';
    }
    return h;
  }

  /// Fetch pending drafts for the user.
  static Future<List<EmailDraft>> getPendingDrafts(String accountId) async {
    final uri = Uri.parse('$_baseUrl/email/drafts/pending');
    http.Response resp;
    try {
      resp = await http.get(uri, headers: _headers(accountId));
    } catch (e) {
      rethrow;
    }
    if (resp.statusCode != 200) {
      String? msg;
      try {
        final j = jsonDecode(resp.body) as Map<String, dynamic>?;
        msg = j?['error'] as String? ?? j?['message'] as String?;
      } catch (_) {}
      throw Exception(msg ?? 'Failed to fetch drafts: ${resp.statusCode}');
    }
    final data = jsonDecode(resp.body) as Map<String, dynamic>;
    final list = data['drafts'] as List<dynamic>? ?? [];
    return list.map((e) => EmailDraft.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// Approve and send a draft.
  static Future<void> approve(String accountId, String draftId) async {
    final uri = Uri.parse('$_baseUrl/email/draft/approve');
    final resp = await http.post(
      uri,
      headers: _headers(accountId),
      body: jsonEncode({'draft_id': draftId}),
    );
    if (resp.statusCode != 200) {
      String? msg;
      try {
        final j = jsonDecode(resp.body) as Map<String, dynamic>?;
        msg = j?['error'] as String? ?? j?['message'] as String?;
      } catch (_) {}
      throw Exception(msg ?? 'Failed to approve: ${resp.statusCode}');
    }
  }

  /// Deny a draft.
  static Future<void> deny(String accountId, String draftId) async {
    final uri = Uri.parse('$_baseUrl/email/draft/deny');
    final resp = await http.post(
      uri,
      headers: _headers(accountId),
      body: jsonEncode({'draft_id': draftId}),
    );
    if (resp.statusCode != 200) {
      String? msg;
      try {
        final j = jsonDecode(resp.body) as Map<String, dynamic>?;
        msg = j?['error'] as String? ?? j?['message'] as String?;
      } catch (_) {}
      throw Exception(msg ?? 'Failed to deny: ${resp.statusCode}');
    }
  }

  /// Edit and send a draft.
  static Future<void> editAndSend(
    String accountId,
    String draftId, {
    String? editedBody,
    String? editedSubject,
  }) async {
    final uri = Uri.parse('$_baseUrl/email/draft/edit-and-send');
    final body = <String, dynamic>{'draft_id': draftId};
    if (editedBody != null) body['edited_body'] = editedBody;
    if (editedSubject != null) body['edited_subject'] = editedSubject;
    final resp = await http.post(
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
      throw Exception(msg ?? 'Failed to send: ${resp.statusCode}');
    }
  }
}

class EmailDraft {
  final String id;
  final String accountId;
  final String threadId;
  final String originalSubject;
  final String originalFrom;
  final String originalBody;
  final String draftSubject;
  final String draftBody;
  final String status;
  final String? createdAt;

  EmailDraft({
    required this.id,
    required this.accountId,
    required this.threadId,
    required this.originalSubject,
    required this.originalFrom,
    required this.originalBody,
    required this.draftSubject,
    required this.draftBody,
    required this.status,
    this.createdAt,
  });

  factory EmailDraft.fromJson(Map<String, dynamic> json) {
    return EmailDraft(
      id: json['id'] as String? ?? '',
      accountId: json['account_id'] as String? ?? '',
      threadId: json['thread_id'] as String? ?? '',
      originalSubject: json['original_subject'] as String? ?? '',
      originalFrom: json['original_from'] as String? ?? '',
      originalBody: json['original_body'] as String? ?? '',
      draftSubject: json['draft_subject'] as String? ?? '',
      draftBody: json['draft_body'] as String? ?? '',
      status: json['status'] as String? ?? 'pending',
      createdAt: json['created_at'] as String?,
    );
  }
}

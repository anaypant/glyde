import '../models/task.dart';
import 'auth_service.dart';
import 'email_draft_service.dart';
import 'task_service.dart';

/// Result of fetching daily intelligence data.
class DailyIntelligenceResult {
  DailyIntelligenceResult({
    required this.priorityItems,
    required this.handledSummary,
    this.tasks = const [],
    this.error,
  });

  final List<PriorityItem> priorityItems;
  final HandledSummary handledSummary;

  /// ACS-recommended tasks (when not certain enough to auto-execute per safe mode).
  final List<Task> tasks;

  final String? error;
}

/// A pre-processed action ready for user confirmation.
class PriorityItem {
  PriorityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    this.metadata,
  });

  final String id;
  final PriorityItemType type;
  final String title;
  final String subtitle;
  final String actionLabel;
  final Map<String, dynamic>? metadata;

  static PriorityItem fromEmailDraft(EmailDraft draft) {
    return PriorityItem(
      id: draft.id,
      type: PriorityItemType.emailDraft,
      title: _truncate(draft.originalSubject, 50),
      subtitle: 'From ${draft.originalFrom}',
      actionLabel: 'Review',
      metadata: {'draft': draft},
    );
  }
}

enum PriorityItemType { emailDraft, followUp, highIntentLead }

/// Summary of what the system has handled automatically.
class HandledSummary {
  const HandledSummary({
    this.emailsSent = 0,
    this.followUpsScheduled = 0,
    this.leadsProcessed = 0,
  });

  final int emailsSent;
  final int followUpsScheduled;
  final int leadsProcessed;

  bool get isEmpty =>
      emailsSent == 0 && followUpsScheduled == 0 && leadsProcessed == 0;
}

String _truncate(String s, int maxLen) {
  if (s.length <= maxLen) return s;
  return '${s.substring(0, maxLen)}…';
}

/// Service for fetching daily intelligence (priority items, handled summary).
/// Gracefully handles network errors and returns partial data when possible.
class DailyIntelligenceService {
  DailyIntelligenceService._();

  static Future<DailyIntelligenceResult> fetch() async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null || accountId.isEmpty) {
      return DailyIntelligenceResult(
        priorityItems: [],
        handledSummary: HandledSummary(),
        error: 'Not signed in',
      );
    }

    final priorityItems = <PriorityItem>[];
    List<Task> tasks = [];
    String? error;

    try {
      final drafts = await EmailDraftService.getPendingDrafts(accountId);
      for (final d in drafts) {
        priorityItems.add(PriorityItem.fromEmailDraft(d));
      }
    } catch (e) {
      error = _userFriendlyError(e);
    }

    // Tasks: ACS recommendations when not certain enough to auto-execute.
    // Backend API not yet implemented — TaskService uses mock data.
    try {
      tasks = await TaskService.getRecommendedTasks(accountId);
    } catch (_) {
      // Non-fatal; tasks are optional
    }

    // Handled summary: no backend API yet; use placeholder.
    // When API exists, fetch emails sent today, follow-ups scheduled, etc.
    const handledSummary = HandledSummary();

    return DailyIntelligenceResult(
      priorityItems: priorityItems,
      handledSummary: handledSummary,
      tasks: tasks,
      error: error,
    );
  }
}

String _userFriendlyError(Object e) {
  final s = e.toString().toLowerCase();
  if (s.contains('socket') ||
      s.contains('connection') ||
      s.contains('network') ||
      s.contains('failed host')) {
    return 'Connection issue. Check your network.';
  }
  if (s.contains('401') || s.contains('unauthorized')) {
    return 'Please sign in again.';
  }
  if (s.contains('500') || s.contains('server')) {
    return 'Server temporarily unavailable. Try again shortly.';
  }
  return 'Something went wrong. Pull down to retry.';
}


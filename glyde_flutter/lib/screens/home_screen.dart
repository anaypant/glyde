import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../constants/theme.dart';
import '../models/task.dart';
import '../services/auth_service.dart';
import '../services/daily_intelligence_service.dart';
import '../services/task_service.dart';
import '../widgets/tasks_section.dart';
import 'email_approval_screen.dart';
import 'settings_screen.dart';
import 'task_detail_screen.dart';

/// Single consolidated "daily intelligence" surface.
/// Answers: what matters now, what's handled, what needs attention.
/// No dashboards, tabs, or dense data—calm, guided, minimal cognitive load.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onLoggedOut});

  final VoidCallback onLoggedOut;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  DailyIntelligenceResult? _result;
  bool _loading = true;

  /// IDs of tasks optimistically removed before the server confirms dismissal.
  final Set<String> _dismissedTaskIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool isRefresh = false}) async {
    if (!isRefresh) {
      setState(() => _loading = true);
    }
    final result = await DailyIntelligenceService.fetch();
    if (mounted) {
      setState(() {
        _result = result;
        _loading = false;
        _dismissedTaskIds.clear();
      });
    }
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => SettingsScreen(
          onLoggedOut: () {
            Navigator.of(ctx).popUntil((r) => r.isFirst);
            widget.onLoggedOut();
          },
        ),
      ),
    );
  }

  void _openEmailApproval({String? draftId}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => EmailApprovalScreen(draftId: draftId),
      ),
    );
    _load(isRefresh: true);
  }

  void _onTaskTap(Task task) {
    // Email tasks with entityId open the approval screen for that draft
    if (task.type == TaskType.email && task.entityId != null) {
      _openEmailApproval(draftId: task.entityId);
      return;
    }
    // All other tasks show as modal for quick review
    showTaskDetailModal(context, task);
  }

  void _onTaskDismiss(Task task) {
    final accountId = AuthService.instance.accountId;
    if (accountId == null) return;

    setState(() => _dismissedTaskIds.add(task.id));

    TaskService.dismissTask(accountId, task.id).catchError((_) {
      if (mounted) setState(() => _dismissedTaskIds.remove(task.id));
    });
  }

  void _onTaskSnooze(Task task, DateTime until) async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null) return;
    try {
      await TaskService.snoozeTask(accountId, task.id, until);
      _load(isRefresh: true);
    } catch (_) {
      _load(isRefresh: true);
    }
  }

  void _onTaskEdit(Task task) async {
    final accountId = AuthService.instance.accountId;
    if (accountId == null) return;
    final titleController = TextEditingController(text: task.title);
    final descController = TextEditingController(text: task.description);
    final priorityController = TextEditingController(text: '${task.priority ?? 3}');
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit task'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: priorityController,
                decoration: const InputDecoration(labelText: 'Priority (1-5)'),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (saved == true) {
      int? priority;
      final p = int.tryParse(priorityController.text);
      if (p != null && p >= 1 && p <= 5) priority = p;
      try {
        await TaskService.updateTask(
          accountId,
          task.id,
          title: titleController.text.trim().isNotEmpty ? titleController.text.trim() : null,
          description: descController.text.trim().isNotEmpty ? descController.text.trim() : null,
          priority: priority,
        );
        _load(isRefresh: true);
      } catch (_) {
        _load(isRefresh: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.darkBackground : AppColors.lightBackground;
    final text = isDark ? AppColors.darkText : AppColors.lightText;
    final hint = isDark ? AppColors.darkTabIconDefault : AppColors.lightTabIconDefault;
    final tint = isDark ? AppColors.darkTint : AppColors.lightTint;
    final border = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    final width = MediaQuery.sizeOf(context).width;
    final isNarrow = width < 600;
    final horizontalPadding = isNarrow ? 20.0 : 32.0;
    final maxContentWidth = 680.0;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () => _load(isRefresh: true),
          color: tint,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Minimal header
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: maxContentWidth),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(horizontalPadding, isNarrow ? 16 : 20, horizontalPadding, 8),
                      child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Glyde',
                        style: GoogleFonts.roboto(
                          fontSize: isNarrow ? 16 : 18,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                          color: tint,
                        ),
                      ),
                      IconButton(
                        onPressed: _openSettings,
                        icon: Icon(Icons.settings_outlined, size: 22, color: hint),
                        tooltip: 'Settings',
                      ),
                    ],
                  ),
                ),
              ),
            ),
              ),

              if (_loading)
                SliverFillRemaining(
                  child: Center(
                    child: CircularProgressIndicator(color: tint),
                  ),
                )
              else ...[
                SliverToBoxAdapter(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: maxContentWidth),
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                        child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(height: isNarrow ? 12 : 16),
                        // Greeting
                        Text(
                          _greeting(),
                          style: GoogleFonts.roboto(
                            fontSize: isNarrow ? 24 : 28,
                            fontWeight: FontWeight.w300,
                            height: 1.3,
                            color: text,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Here\'s what matters today.',
                          style: GoogleFonts.roboto(
                            fontSize: isNarrow ? 14 : 15,
                            color: text.withValues(alpha: 0.7),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Error banner (subtle)
                        if (_result?.error != null) ...[
                          _ErrorBanner(
                            message: _result!.error!,
                            onRetry: () => _load(isRefresh: true),
                            hintColor: hint,
                            tintColor: tint,
                          ),
                          const SizedBox(height: 24),
                        ],

                        // Priority items (top actions)
                        if ((_result?.priorityItems.length ?? 0) > 0) ...[
                          Text(
                            'Needs your attention',
                            style: GoogleFonts.roboto(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.8,
                              color: hint,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...(_result!.priorityItems.take(5).map((item) =>
                              _PriorityItemCard(
                                item: item,
                                tintColor: tint,
                                textColor: text,
                                hintColor: hint,
                                borderColor: border,
                                onTap: () {
                                  if (item.type == PriorityItemType.emailDraft) {
                                    _openEmailApproval(draftId: item.id);
                                  }
                                },
                              ))),
                          const SizedBox(height: 32),
                        ],

                        // ACS-recommended tasks (when not certain enough to auto-execute)
                        if ((_result?.tasks.where((t) => !_dismissedTaskIds.contains(t.id)).length ?? 0) > 0) ...[
                          TasksSection(
                            tasks: _result!.tasks.where((t) => !_dismissedTaskIds.contains(t.id)).toList(),
                            tintColor: tint,
                            textColor: text,
                            hintColor: hint,
                            borderColor: border,
                            onTaskTap: _onTaskTap,
                            onTaskDismiss: _onTaskDismiss,
                            onTaskSnooze: _onTaskSnooze,
                            onTaskEdit: _onTaskEdit,
                          ),
                          const SizedBox(height: 32),
                        ],

                        // Empty state when no priority items
                        if ((_result?.priorityItems.length ?? 0) == 0 &&
                            (_result?.tasks.where((t) => !_dismissedTaskIds.contains(t.id)).length ?? 0) == 0 &&
                            _result?.error == null) ...[
                          _CalmEmptyState(
                            tintColor: tint,
                            hintColor: hint,
                            textColor: text,
                          ),
                          const SizedBox(height: 32),
                        ],

                        // Handled section (subtle, trust-building)
                        _HandledSection(
                          summary: _result?.handledSummary ?? HandledSummary(),
                          hintColor: hint,
                          textColor: text,
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ),
            ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning.';
    if (hour < 17) return 'Good afternoon.';
    return 'Good evening.';
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({
    required this.message,
    required this.onRetry,
    required this.hintColor,
    required this.tintColor,
  });

  final String message;
  final VoidCallback onRetry;
  final Color hintColor;
  final Color tintColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tintColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tintColor.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 20, color: hintColor),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(fontSize: 14, color: hintColor, height: 1.4),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text('Retry', style: TextStyle(color: tintColor, fontSize: 14)),
          ),
        ],
      ),
    );
  }
}

class _PriorityItemCard extends StatelessWidget {
  const _PriorityItemCard({
    required this.item,
    required this.tintColor,
    required this.textColor,
    required this.hintColor,
    required this.borderColor,
    required this.onTap,
  });

  final PriorityItem item;
  final Color tintColor;
  final Color textColor;
  final Color hintColor;
  final Color borderColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              border: Border.all(color: borderColor),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tintColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    item.type == PriorityItemType.emailDraft
                        ? Icons.mail_outline
                        : Icons.flag_outlined,
                    color: tintColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: textColor,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.subtitle,
                        style: TextStyle(
                          fontSize: 13,
                          color: hintColor,
                          height: 1.3,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: tintColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.actionLabel,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: tintColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CalmEmptyState extends StatelessWidget {
  const _CalmEmptyState({
    required this.tintColor,
    required this.hintColor,
    required this.textColor,
  });

  final Color tintColor;
  final Color hintColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 24),
      child: Column(
        children: [
          Icon(Icons.check_circle_outline, size: 48, color: tintColor.withValues(alpha: 0.6)),
          const SizedBox(height: 16),
          Text(
            'Nothing needs your attention right now.',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w500,
              color: textColor.withValues(alpha: 0.9),
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'The system is handling things. Check back later.',
            style: TextStyle(
              fontSize: 14,
              color: hintColor,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _HandledSection extends StatelessWidget {
  const _HandledSection({
    required this.summary,
    required this.hintColor,
    required this.textColor,
  });

  final HandledSummary summary;
  final Color hintColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    if (summary.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: hintColor.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.auto_awesome, size: 20, color: hintColor.withValues(alpha: 0.7)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'When the system handles emails or follow-ups automatically, they\'ll appear here.',
                style: TextStyle(
                  fontSize: 13,
                  color: hintColor.withValues(alpha: 0.9),
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final parts = <String>[];
    if (summary.emailsSent > 0) parts.add('${summary.emailsSent} email${summary.emailsSent == 1 ? '' : 's'} sent');
    if (summary.followUpsScheduled > 0) parts.add('${summary.followUpsScheduled} follow-up${summary.followUpsScheduled == 1 ? '' : 's'} scheduled');
    if (summary.leadsProcessed > 0) parts.add('${summary.leadsProcessed} lead${summary.leadsProcessed == 1 ? '' : 's'} processed');

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: hintColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Handled today',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
              color: hintColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            parts.join(' • '),
            style: TextStyle(
              fontSize: 14,
              color: textColor.withValues(alpha: 0.8),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

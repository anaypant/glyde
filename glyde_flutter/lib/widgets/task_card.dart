import 'package:flutter/material.dart';

import '../models/task.dart';

/// Card displaying a single ACS-recommended task.
///
/// Tasks are suggestions when ACS is not certain enough to auto-execute.
/// Styled to be visually distinct from priority items (softer, "recommendation" feel).
class TaskCard extends StatelessWidget {
  const TaskCard({
    super.key,
    required this.task,
    required this.tintColor,
    required this.textColor,
    required this.hintColor,
    required this.borderColor,
    required this.onTap,
    this.onDismiss,
    this.onSnooze,
    this.onEdit,
  });

  final Task task;
  final Color tintColor;
  final Color textColor;
  final Color hintColor;
  final Color borderColor;
  final VoidCallback onTap;
  final VoidCallback? onDismiss;
  final void Function(DateTime until)? onSnooze;
  final void Function(Task task)? onEdit;

  IconData _iconForType(TaskType type) {
    switch (type) {
      case TaskType.contact:
        return Icons.person_outline;
      case TaskType.email:
        return Icons.mail_outline;
      case TaskType.text:
        return Icons.sms_outlined;
      case TaskType.followUp:
        return Icons.schedule_outlined;
      case TaskType.lead:
        return Icons.flag_outlined;
      case TaskType.other:
        return Icons.task_alt_outlined;
    }
  }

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
              border: Border.all(color: borderColor.withValues(alpha: 0.7)),
              borderRadius: BorderRadius.circular(16),
              color: tintColor.withValues(alpha: 0.04),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tintColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _iconForType(task.type),
                    color: tintColor.withValues(alpha: 0.9),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: textColor,
                                height: 1.3,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (onDismiss != null || onSnooze != null || onEdit != null)
                            PopupMenuButton<String>(
                              icon: Icon(Icons.more_vert, size: 20, color: hintColor),
                              padding: EdgeInsets.zero,
                              onSelected: (value) async {
                                if (value == 'dismiss' && onDismiss != null) {
                                  onDismiss!();
                                } else if (value == 'snooze_1h' && onSnooze != null) {
                                  onSnooze!(DateTime.now().add(const Duration(hours: 1)));
                                } else if (value == 'snooze_tomorrow' && onSnooze != null) {
                                  final t = DateTime.now();
                                  onSnooze!(DateTime(t.year, t.month, t.day + 1, 9, 0));
                                } else if (value == 'snooze_week' && onSnooze != null) {
                                  onSnooze!(DateTime.now().add(const Duration(days: 7)));
                                } else if (value == 'edit' && onEdit != null) {
                                  onEdit!(task);
                                }
                              },
                              itemBuilder: (ctx) => [
                                if (onSnooze != null) ...[
                                  const PopupMenuItem(value: 'snooze_1h', child: Text('Snooze 1 hour')),
                                  const PopupMenuItem(value: 'snooze_tomorrow', child: Text('Snooze until tomorrow')),
                                  const PopupMenuItem(value: 'snooze_week', child: Text('Snooze 1 week')),
                                ],
                                if (onEdit != null)
                                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                                if (onDismiss != null)
                                  const PopupMenuItem(value: 'dismiss', child: Text('Dismiss')),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        task.description,
                        style: TextStyle(
                          fontSize: 13,
                          color: hintColor,
                          height: 1.3,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (task.reason != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          task.reason!,
                          style: TextStyle(
                            fontSize: 11,
                            color: hintColor.withValues(alpha: 0.8),
                            fontStyle: FontStyle.italic,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: tintColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    task.actionLabel,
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

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/task.dart';
import 'task_card.dart';

/// Section displaying ACS-recommended tasks.
///
/// Tasks appear when ACS is not certain enough to auto-execute an action
/// (per safe mode). They are suggestions for the realtor to review.
class TasksSection extends StatelessWidget {
  const TasksSection({
    super.key,
    required this.tasks,
    required this.tintColor,
    required this.textColor,
    required this.hintColor,
    required this.borderColor,
    required this.onTaskTap,
    this.onTaskDismiss,
    this.onTaskSnooze,
    this.onTaskEdit,
  });

  final List<Task> tasks;
  final Color tintColor;
  final Color textColor;
  final Color hintColor;
  final Color borderColor;
  final void Function(Task task) onTaskTap;
  final void Function(Task task)? onTaskDismiss;
  final void Function(Task task, DateTime until)? onTaskSnooze;
  final void Function(Task task)? onTaskEdit;

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(
              Icons.lightbulb_outline,
              size: 16,
              color: hintColor,
            ),
            const SizedBox(width: 6),
            Text(
              'ACS recommends',
              style: GoogleFonts.roboto(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: hintColor,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          'Suggestions when ACS isn\'t certain enough to act automatically.',
          style: TextStyle(
            fontSize: 12,
            color: hintColor.withValues(alpha: 0.9),
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        ...tasks.take(5).map((task) => TaskCard(
              task: task,
              tintColor: tintColor,
              textColor: textColor,
              hintColor: hintColor,
              borderColor: borderColor,
              onTap: () => onTaskTap(task),
              onDismiss: onTaskDismiss != null ? () => onTaskDismiss!(task) : null,
              onSnooze: onTaskSnooze != null ? (until) => onTaskSnooze!(task, until) : null,
              onEdit: onTaskEdit != null ? (_) => onTaskEdit!(task) : null,
            )),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task_item.dart';
import '../models/task_list.dart';

class TaskTile extends StatelessWidget {
  final TaskItem task;
  final TaskList? list;
  final int subtaskCount;
  final int completedSubtaskCount;
  final int attachmentCount;
  final bool isSelected;
  final bool isMultiSelectMode;
  final bool isCheckedForBatch;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const TaskTile({
    super.key,
    required this.task,
    required this.list,
    required this.subtaskCount,
    required this.completedSubtaskCount,
    required this.attachmentCount,
    required this.isSelected,
    this.isMultiSelectMode = false,
    this.isCheckedForBatch = false,
    required this.onToggle,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  String _formatDueDate(DateTime utcDate) {
    final local = utcDate.toLocal();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(local.year, local.month, local.day);
    final diff = target.difference(today).inDays;

    final hasTime = local.hour != 0 || local.minute != 0;
    final timeStr = hasTime ? ' ${DateFormat('HH:mm').format(local)}' : '';

    if (diff == 0) return '今天$timeStr';
    if (diff == 1) return '明天$timeStr';
    if (diff == -1) return '昨天$timeStr';
    if (local.year == now.year) {
      return '${DateFormat('M月d日').format(local)}$timeStr';
    }
    return '${DateFormat('yyyy/M/d').format(local)}$timeStr';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: (isSelected || isCheckedForBatch)
            ? cs.primary.withAlpha(24)
            : theme.cardColor,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isMultiSelectMode)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Checkbox(
                      value: isCheckedForBatch,
                      onChanged: (_) => onTap(),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                else
                  GestureDetector(
                    onTap: onToggle,
                    behavior: HitTestBehavior.opaque,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 2, right: 12),
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: task.isCompleted
                              ? task.priority.color
                              : Colors.transparent,
                          border: Border.all(
                            color: task.isCompleted
                                ? task.priority.color
                                : (task.priority == TaskPriority.none
                                    ? cs.outline
                                    : task.priority.color),
                            width: 1.8,
                          ),
                        ),
                        child: task.isCompleted
                            ? const Icon(
                                Icons.check,
                                size: 14,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          decoration: task.isCompleted
                              ? TextDecoration.lineThrough
                              : null,
                          color: task.isCompleted
                              ? cs.onSurface.withAlpha(110)
                              : cs.onSurface,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (task.notes.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          task.notes.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: cs.onSurface.withAlpha(140),
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (task.dueDate != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule,
                                  size: 13,
                                  color: task.isOverdue
                                      ? Colors.redAccent
                                      : cs.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  _formatDueDate(task.dueDate!),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: task.isOverdue
                                        ? Colors.redAccent
                                        : cs.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          if (task.reminderAt != null)
                            Icon(
                              Icons.notifications_active_outlined,
                              size: 13,
                              color: cs.onSurface.withAlpha(150),
                            ),
                          if (task.repeatRule != RepeatRule.none)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.repeat,
                                  size: 13,
                                  color: cs.onSurface.withAlpha(150),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  task.repeatRule.label,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurface.withAlpha(150),
                                  ),
                                ),
                              ],
                            ),
                          if (subtaskCount > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.checklist_rounded,
                                  size: 13,
                                  color: cs.onSurface.withAlpha(150),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '$completedSubtaskCount/$subtaskCount',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurface.withAlpha(150),
                                  ),
                                ),
                              ],
                            ),
                          if (attachmentCount > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.attach_file,
                                  size: 13,
                                  color: cs.onSurface.withAlpha(150),
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  '$attachmentCount',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurface.withAlpha(150),
                                  ),
                                ),
                              ],
                            ),
                          if (list != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    color: list!.color,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  list!.name,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: cs.onSurface.withAlpha(150),
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (!isMultiSelectMode) ...[
                  if (onEdit != null)
                    IconButton(
                      tooltip: '编辑任务',
                      visualDensity: VisualDensity.compact,
                      icon: Icon(
                        Icons.edit_outlined,
                        size: 18,
                        color: cs.onSurface.withAlpha(150),
                      ),
                      onPressed: onEdit,
                    ),
                  if (onDelete != null)
                    IconButton(
                      tooltip: '一键删除',
                      visualDensity: VisualDensity.compact,
                      icon: const Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: Colors.redAccent,
                      ),
                      onPressed: onDelete,
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

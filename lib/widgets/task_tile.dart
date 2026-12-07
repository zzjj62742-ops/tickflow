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
  final bool showCompleteButton;
  final VoidCallback onToggle;
  final VoidCallback onTap;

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
    this.showCompleteButton = true,
    required this.onToggle,
    required this.onTap,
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

    final isHighlighted = isSelected || isCheckedForBatch;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: Material(
        color: isHighlighted ? cs.primary.withAlpha(18) : theme.cardColor,
        borderRadius: BorderRadius.circular(10),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onTap,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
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
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Icon(
                      task.priority == TaskPriority.none
                          ? Icons.flag_outlined
                          : Icons.flag,
                      size: 19,
                      color: task.priority == TaskPriority.none
                          ? cs.outline.withAlpha(160)
                          : task.priority.color,
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (task.isPinned)
                            Padding(
                              padding: const EdgeInsets.only(right: 5),
                              child: Icon(
                                Icons.push_pin,
                                size: 14,
                                color: cs.primary,
                              ),
                            ),
                          Expanded(
                            child: Text(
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
                          ),
                        ],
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
                        crossAxisAlignment: WrapCrossAlignment.center,
                        runSpacing: 4,
                        children: [
                          // Column 1: Due date (fixed width for vertical alignment)
                          SizedBox(
                            width: 114,
                            child: task.dueDate != null
                                ? Row(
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
                                      Flexible(
                                        child: Text(
                                          _formatDueDate(task.dueDate!),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: task.isOverdue
                                                ? Colors.redAccent
                                                : cs.primary,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : const SizedBox.shrink(),
                          ),
                          // Column 2: Attachment count (fixed width)
                          SizedBox(
                            width: 38,
                            child: attachmentCount > 0
                                ? Row(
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
                                  )
                                : const SizedBox.shrink(),
                          ),
                          // Column 3: List name (aligned vertically across cards)
                          if (list != null)
                            SizedBox(
                              width: 78,
                              child: Row(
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
                                  Flexible(
                                    child: Text(
                                      list!.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: cs.onSurface.withAlpha(150),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          // Trailing badges (reminder / repeat / subtasks)
                          if (task.reminderAt != null)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Icon(
                                Icons.notifications_active_outlined,
                                size: 13,
                                color: cs.onSurface.withAlpha(150),
                              ),
                            ),
                          if (task.repeatRule != RepeatRule.none)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Row(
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
                        ],
                      ),
                    ],
                  ),
                ),
                if (!isMultiSelectMode && showCompleteButton)
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: _CompleteCheckBox(
                      isCompleted: task.isCompleted,
                      onToggle: onToggle,
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (isHighlighted)
          Positioned(
            left: 0,
            top: 8,
            bottom: 8,
            width: 3,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: cs.primary,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
      ],
    ),
      ),
    );
  }
}

class _CompleteCheckBox extends StatefulWidget {
  final bool isCompleted;
  final VoidCallback onToggle;

  const _CompleteCheckBox({
    required this.isCompleted,
    required this.onToggle,
  });

  @override
  State<_CompleteCheckBox> createState() => _CompleteCheckBoxState();
}

class _CompleteCheckBoxState extends State<_CompleteCheckBox> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final completed = widget.isCompleted;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onToggle,
        behavior: HitTestBehavior.opaque,
        child: Tooltip(
          message: completed ? '标记为未完成' : '标记为已完成',
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              color: completed
                  ? cs.primary
                  : (_hovered ? cs.primary.withAlpha(22) : Colors.transparent),
              border: Border.all(
                color: (completed || _hovered)
                    ? cs.primary
                    : cs.outline.withAlpha(180),
                width: 1.7,
              ),
            ),
            child: completed
                ? const Icon(
                    Icons.check,
                    size: 14,
                    color: Colors.white,
                  )
                : (_hovered
                    ? Icon(
                        Icons.check,
                        size: 14,
                        color: cs.primary.withAlpha(170),
                      )
                    : null),
          ),
        ),
      ),
    );
  }
}

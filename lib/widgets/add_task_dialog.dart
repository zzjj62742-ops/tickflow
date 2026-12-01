import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task_item.dart';
import '../models/task_list.dart';
import '../state/app_controller.dart';

class AddTaskDialog extends StatefulWidget {
  final AppController controller;

  const AddTaskDialog({super.key, required this.controller});

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  final _titleCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  late String _listId;
  TaskPriority _priority = TaskPriority.none;
  DateTime? _dueDate;
  DateTime? _reminderAt;
  RepeatRule _repeatRule = RepeatRule.none;

  @override
  void initState() {
    super.initState();
    _listId = widget.controller.activeListId ?? TaskList.inboxId;
    if (widget.controller.activeSmartFilter == SmartFilter.today) {
      final now = DateTime.now();
      _dueDate = DateTime(now.year, now.month, now.day, 18, 0);
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime({required bool forReminder}) async {
    final initial = (forReminder ? _reminderAt : _dueDate) ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    final combined = DateTime(
      date.year,
      date.month,
      date.day,
      time?.hour ?? 9,
      time?.minute ?? 0,
    );
    setState(() {
      if (forReminder) {
        _reminderAt = combined;
      } else {
        _dueDate = combined;
      }
    });
  }

  Future<void> _submit() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    await widget.controller.createTask(
      title: title,
      listId: _listId,
      notes: _notesCtrl.text.trim(),
      priority: _priority,
      dueDate: _dueDate,
      reminderAt: _reminderAt,
      repeatRule: _repeatRule,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final lists = widget.controller.lists;
    final fmt = DateFormat('M月d日 HH:mm');

    return AlertDialog(
      title: const Text('新建任务'),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: _titleCtrl,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: '准备做什么？',
                  border: OutlineInputBorder(),
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: '备注描述（可选，创建后可继续添加图片、文件与子任务）',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.event, size: 16),
                    label: Text(
                      _dueDate == null ? '截止时间' : fmt.format(_dueDate!),
                    ),
                    onPressed: () => _pickDateTime(forReminder: false),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.notifications_outlined, size: 16),
                    label: Text(
                      _reminderAt == null ? '定时提醒' : fmt.format(_reminderAt!),
                    ),
                    onPressed: () => _pickDateTime(forReminder: true),
                  ),
                  PopupMenuButton<RepeatRule>(
                    onSelected: (r) => setState(() => _repeatRule = r),
                    itemBuilder: (_) => RepeatRule.values
                        .map(
                          (r) => PopupMenuItem(
                            value: r,
                            child: Text(r.label),
                          ),
                        )
                        .toList(),
                    child: Chip(
                      avatar: const Icon(Icons.repeat, size: 16),
                      label: Text(_repeatRule.label),
                    ),
                  ),
                  PopupMenuButton<TaskPriority>(
                    onSelected: (p) => setState(() => _priority = p),
                    itemBuilder: (_) => TaskPriority.values
                        .map(
                          (p) => PopupMenuItem(
                            value: p,
                            child: Row(
                              children: [
                                Icon(Icons.flag, size: 16, color: p.color),
                                const SizedBox(width: 8),
                                Text(p.label),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    child: Chip(
                      avatar: Icon(Icons.flag, size: 16, color: _priority.color),
                      label: Text(_priority.label),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: lists.any((l) => l.id == _listId)
                    ? _listId
                    : (lists.isNotEmpty ? lists.first.id : null),
                decoration: const InputDecoration(
                  labelText: '所属清单',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                items: lists
                    .map(
                      (l) => DropdownMenuItem(
                        value: l.id,
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: l.color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(l.name),
                          ],
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _listId = v);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('取消'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('创建'),
        ),
      ],
    );
  }
}

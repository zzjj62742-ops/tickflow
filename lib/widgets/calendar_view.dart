import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/task_item.dart';
import '../state/app_controller.dart';
import 'task_tile.dart';

class CalendarView extends StatefulWidget {
  final AppController controller;
  final bool isWide;
  final void Function(String taskId) onOpenTask;

  const CalendarView({
    super.key,
    required this.controller,
    required this.isWide,
    required this.onOpenTask,
  });

  @override
  State<CalendarView> createState() => _CalendarViewState();
}

class _CalendarViewState extends State<CalendarView> {
  late DateTime _focusedMonth;
  late DateTime _selectedDay;
  final _quickAddCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDay = DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _quickAddCtrl.dispose();
    super.dispose();
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  List<TaskItem> _tasksForDay(DateTime day) {
    return widget.controller.allTasks.where((t) {
      if (t.isTrashed || t.dueDate == null) return false;
      return _isSameDay(t.dueDate!.toLocal(), day);
    }).toList()
      ..sort((a, b) {
        if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
        return b.priority.value.compareTo(a.priority.value);
      });
  }

  void _prevMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
    });
  }

  void _goToday() {
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month, 1);
      _selectedDay = DateTime(now.year, now.month, now.day);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final firstOfMonth = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final leadingEmpty = firstOfMonth.weekday - 1; // Monday = 1 -> 0 empty
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final totalCells = ((leadingEmpty + daysInMonth + 6) ~/ 7) * 7;

    final selectedTasks = _tasksForDay(_selectedDay);
    final selectedLabel = DateFormat('yyyy年M月d日').format(_selectedDay);

    return Column(
      children: [
        // Month navigation header
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
          child: Row(
            children: [
              IconButton(
                tooltip: '上个月',
                icon: const Icon(Icons.chevron_left),
                onPressed: _prevMonth,
              ),
              Text(
                DateFormat('yyyy年 M月').format(_focusedMonth),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              IconButton(
                tooltip: '下个月',
                icon: const Icon(Icons.chevron_right),
                onPressed: _nextMonth,
              ),
              const Spacer(),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: _goToday,
                child: const Text('今天'),
              ),
            ],
          ),
        ),

        // Weekday labels
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: const ['一', '二', '三', '四', '五', '六', '日']
                .map(
                  (w) => Expanded(
                    child: Center(
                      child: Text(
                        w,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 4),

        // Month grid
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              childAspectRatio: 1.25,
            ),
            itemCount: totalCells,
            itemBuilder: (_, index) {
              final dayNum = index - leadingEmpty + 1;
              if (dayNum < 1 || dayNum > daysInMonth) {
                return const SizedBox.shrink();
              }
              final date = DateTime(
                _focusedMonth.year,
                _focusedMonth.month,
                dayNum,
              );
              final isSelected = _isSameDay(date, _selectedDay);
              final isToday = _isSameDay(date, today);
              final dayTasks = _tasksForDay(date);
              final activeTasks =
                  dayTasks.where((t) => !t.isCompleted).toList();

              return GestureDetector(
                onTap: () => setState(() => _selectedDay = date),
                child: Container(
                  margin: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? cs.primary
                        : (isToday
                            ? cs.primary.withAlpha(28)
                            : Colors.transparent),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$dayNum',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isToday || isSelected
                              ? FontWeight.w700
                              : FontWeight.normal,
                          color: isSelected
                              ? Colors.white
                              : (isToday ? cs.primary : cs.onSurface),
                        ),
                      ),
                      const SizedBox(height: 3),
                      if (dayTasks.isNotEmpty)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ...activeTasks.take(3).map(
                                  (t) => Container(
                                    width: 5,
                                    height: 5,
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isSelected
                                          ? Colors.white
                                          : (t.priority == TaskPriority.none
                                              ? cs.primary
                                              : t.priority.color),
                                    ),
                                  ),
                                ),
                            if (activeTasks.isEmpty)
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected
                                      ? Colors.white70
                                      : Colors.green.withAlpha(180),
                                ),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        const Divider(height: 12),

        // Selected day header + quick add onto selected day
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 6),
          child: Row(
            children: [
              Text(
                '$selectedLabel（${selectedTasks.length}）',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _quickAddCtrl,
                  decoration: InputDecoration(
                    hintText: '+ 添加任务到 $selectedLabel，回车保存',
                    isDense: true,
                    filled: true,
                    fillColor: cs.surfaceContainerHighest.withAlpha(110),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onSubmitted: (val) async {
                    if (val.trim().isEmpty) return;
                    final due = DateTime(
                      _selectedDay.year,
                      _selectedDay.month,
                      _selectedDay.day,
                      18,
                      0,
                    );
                    await widget.controller.createTask(
                      title: val,
                      dueDate: due,
                    );
                    _quickAddCtrl.clear();
                  },
                ),
              ),
            ],
          ),
        ),

        // Tasks for selected day
        Expanded(
          child: selectedTasks.isEmpty
              ? Center(
                  child: Text(
                    '$selectedLabel 暂无任务',
                    style: TextStyle(color: cs.onSurface.withAlpha(130)),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(bottom: 70),
                  itemCount: selectedTasks.length,
                  itemBuilder: (_, idx) {
                    final task = selectedTasks[idx];
                    final subtasks = widget.controller.subtasksForTask(task.id);
                    final attachments =
                        widget.controller.attachmentsForTask(task.id);
                    return TaskTile(
                      task: task,
                      list: widget.controller.getListById(task.listId),
                      subtaskCount: subtasks.length,
                      completedSubtaskCount:
                          subtasks.where((s) => s.isCompleted).length,
                      attachmentCount: attachments.length,
                      isSelected: widget.isWide &&
                          widget.controller.selectedTaskId == task.id,
                      onToggle: () =>
                          widget.controller.toggleTaskCompleted(task),
                      onTap: () => widget.onOpenTask(task.id),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

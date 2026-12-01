import 'package:flutter_test/flutter_test.dart';
import 'package:tickflow/models/attachment_item.dart';
import 'package:tickflow/models/task_item.dart';
import 'package:tickflow/services/sync_service.dart';

void main() {
  group('RepeatRule', () {
    test('daily advances by 1 day', () {
      final base = DateTime(2026, 5, 1, 9, 30);
      expect(RepeatRule.daily.nextOccurrence(base), DateTime(2026, 5, 2, 9, 30));
    });

    test('weekdays skips Saturday and Sunday', () {
      // 2026-05-01 is Friday
      final friday = DateTime(2026, 5, 1, 9, 0);
      expect(
        RepeatRule.weekdays.nextOccurrence(friday),
        DateTime(2026, 5, 4, 9, 0),
      );
    });

    test('monthly clamps end-of-month dates safely', () {
      final jan31 = DateTime(2026, 1, 31, 10, 0);
      expect(
        RepeatRule.monthly.nextOccurrence(jan31),
        DateTime(2026, 2, 28, 10, 0),
      );
    });
  });

  group('AttachmentItem', () {
    test('detects common image extensions', () {
      expect(AttachmentItem.detectIsImage('photo.JPG'), isTrue);
      expect(AttachmentItem.detectIsImage('screenshot.png'), isTrue);
      expect(AttachmentItem.detectIsImage('report.pdf'), isFalse);
    });
  });

  group('SyncService.mergeByUpdatedAt', () {
    test('keeps newer version across local and remote', () {
      final t1 = DateTime.utc(2026, 5, 1, 10, 0);
      final t2 = DateTime.utc(2026, 5, 1, 12, 0);

      final local = [
        TaskItem(
          id: 'a',
          listId: 'inbox',
          title: 'Local Old',
          createdAt: t1,
          updatedAt: t1,
        ),
        TaskItem(
          id: 'b',
          listId: 'inbox',
          title: 'Local New',
          createdAt: t1,
          updatedAt: t2,
        ),
      ];
      final remote = [
        TaskItem(
          id: 'a',
          listId: 'inbox',
          title: 'Remote New',
          createdAt: t1,
          updatedAt: t2,
        ),
        TaskItem(
          id: 'b',
          listId: 'inbox',
          title: 'Remote Old',
          createdAt: t1,
          updatedAt: t1,
        ),
      ];

      final merged = SyncService.mergeByUpdatedAt<TaskItem>(
        local: local,
        remote: remote,
        getId: (e) => e.id,
        getUpdatedAt: (e) => e.updatedAt,
      );

      final byId = {for (final m in merged) m.id: m};
      expect(byId['a']!.title, 'Remote New');
      expect(byId['b']!.title, 'Local New');
    });
  });
}

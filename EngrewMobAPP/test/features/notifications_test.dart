import 'package:engrew_mob_app/features/notifications/data/notifications_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('NotificationItem localizes EN/HE copy and read status', () {
    final item = NotificationItem.fromJson({
      'id': 'n-1',
      'category': 'REMINDER',
      'titleEn': 'Lesson in 1 hour',
      'titleHe': 'השיעור בעוד שעה',
      'bodyEn': 'Join your teacher on Zoom.',
      'bodyHe': 'הצטרפו למורה בזום.',
      'isRead': false,
      'createdAt': '2026-12-24T10:00:00.000Z',
    });

    expect(item.localizedTitle('he'), 'השיעור בעוד שעה');
    expect(item.localizedBody('en'), 'Join your teacher on Zoom.');
    expect(item.isRead, isFalse);
  });
}

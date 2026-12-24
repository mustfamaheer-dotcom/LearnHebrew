import 'package:engrew_mob_app/features/student_core/domain/entities/student_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudentDashboardData', () {
    test('parses balances, upcoming lesson, and pending homework', () {
      final data = StudentDashboardData.fromJson({
        'student': {
          'totalPoints': 520,
          'coins': 50,
          'streakDays': 9,
          'levelModel': {'code': 'A2'},
        },
        'upcomingLessons': [
          {
            'id': 'lesson-1',
            'teacherId': 't-1',
            'scheduledAt': '2026-12-25T16:00:00.000Z',
            'durationMinutes': 40,
            'status': 'SCHEDULED',
            'zoomLink': 'https://zoom.us/j/123456',
            'teacher': {
              'user': {'firstName': 'Noa', 'lastName': 'Levi'},
            },
          },
        ],
        'recentHomework': [
          {'id': 'hw-1', 'title': 'Reading Unit 2', 'status': 'PENDING'},
          {'id': 'hw-2', 'title': 'Reading Unit 1', 'status': 'REVIEWED'},
        ],
        'sessionBalances': [
          {
            'sessionTypeId': 'st-40',
            'balance': 6,
            'sessionType': {
              'id': 'st-40',
              'durationMinutes': 40,
              'labelEn': '40 min',
              'labelHe': '40 דק׳',
            },
          },
        ],
      });

      expect(data.levelCode, 'A2');
      expect(data.coins, 50);
      expect(data.nextLesson?.teacherName, 'Noa Levi');
      expect(data.nextLesson?.durationMinutes, 40);
      expect(data.pendingHomework.length, 1);
      expect(data.sessionBalances.first.labelForLocale('he'), '40 דק׳');
      expect(data.sessionBalances.first.balance, 6);
    });
  });

  group('WalletOverview', () {
    test('parses session ledger deltas accurately', () {
      final wallet = WalletOverview.fromJson({
        'summary': {'totalDeposited': 12, 'totalSpent': 4, 'totalRefunded': 1},
        'transactions': [
          {
            'id': 'tx-1',
            'delta': -1,
            'reason': 'LESSON_BOOKING',
            'description': 'Booked 25m class',
            'createdAt': '2026-12-24T09:00:00.000Z',
          },
          {
            'id': 'tx-2',
            'delta': 1,
            'reason': 'LESSON_REFUND',
            'description': 'Refunded cancelled class',
            'createdAt': '2026-12-24T10:00:00.000Z',
          },
        ],
      });

      expect(wallet.deposited, 12);
      expect(wallet.transactions.length, 2);
      expect(wallet.transactions.first.isCredit, isFalse);
      expect(wallet.transactions.first.deltaLabel, '-1 lesson');
      expect(wallet.transactions.last.isCredit, isTrue);
      expect(wallet.transactions.last.deltaLabel, '+1 lesson');
    });
  });
}

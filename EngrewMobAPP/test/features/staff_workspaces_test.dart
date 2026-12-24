import 'package:engrew_mob_app/features/admin_command/data/admin_command_repository.dart';
import 'package:engrew_mob_app/features/staff_crm/data/staff_crm_repository.dart';
import 'package:engrew_mob_app/features/teacher_workspace/data/teacher_workspace_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('TeacherLessonItem and TeacherStudentRow parse nested payloads', () {
    final lesson = TeacherLessonItem.fromJson({
      'id': 'l1',
      'scheduledAt': '2026-12-24T15:00:00.000Z',
      'durationMinutes': 40,
      'status': 'SCHEDULED',
      'student': {
        'user': {'firstName': 'Lina', 'lastName': 'Haddad'},
      },
    });
    final student = TeacherStudentRow.fromJson({
      'id': 's1',
      'user': {'firstName': 'Lina', 'lastName': 'Haddad'},
      'levelModel': {'code': 'B1'},
      'completedLessons': 12,
    });
    expect(lesson.studentName, 'Lina Haddad');
    expect(student.levelCode, 'B1');
    expect(student.lessonsCount, 12);
  });

  test('FreeTrialItem and PaymentReviewItem parse CRM/Admin models', () {
    final trial = FreeTrialItem.fromJson({
      'id': 'ft1',
      'studentName': 'Omar Ali',
      'studentPhone': '+972500000000',
      'targetLanguage': 'he',
      'status': 'COMPLETED',
      'scheduledAt': '2026-12-24T14:00:00.000Z',
    });
    final payment = PaymentReviewItem.fromJson({
      'id': 'pay1',
      'status': 'PENDING',
      'screenshotUrl': '/uploads/payments/p1.webp',
      'createdAt': '2026-12-24T10:00:00.000Z',
      'student': {
        'user': {'firstName': 'Sara', 'lastName': 'Mizrahi'},
      },
      'package': {'name': 'Gold 12'},
    });
    expect(trial.targetLanguage, 'he');
    expect(trial.status, 'COMPLETED');
    expect(payment.studentName, 'Sara Mizrahi');
    expect(payment.packageName, 'Gold 12');
  });
}

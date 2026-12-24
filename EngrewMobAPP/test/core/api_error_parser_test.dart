import 'package:dio/dio.dart';
import 'package:engrew_mob_app/core/errors/api_error_parser.dart';
import 'package:engrew_mob_app/core/errors/app_failure.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiErrorParser', () {
    test('parses 401 with { error } and remainingAttempts', () {
      final failure = ApiErrorParser.fromResponse(
        statusCode: 401,
        data: {'error': 'Invalid credentials', 'remainingAttempts': 2},
      );
      expect(failure, isA<UnauthorizedFailure>());
      final authFailure = failure as UnauthorizedFailure;
      expect(authFailure.message, 'Invalid credentials');
      expect(authFailure.remainingAttempts, 2);
    });

    test('normalizes { message } fallback for error body', () {
      final failure = ApiErrorParser.fromResponse(
        statusCode: 404,
        data: {'message': 'Lesson not found'},
      );
      expect(failure, isA<NotFoundFailure>());
      expect(failure.message, 'Lesson not found');
    });

    test('parses 429 lockout metadata and retry-after header', () {
      final failure = ApiErrorParser.fromResponse(
        statusCode: 429,
        data: {
          'error': 'Account locked',
          'lockedUntil': '2026-12-24T12:00:00.000Z',
        },
        headers: Headers.fromMap({
          'retry-after': ['900'],
        }),
      );
      expect(failure, isA<LockoutFailure>());
      final lockout = failure as LockoutFailure;
      expect(lockout.retryAfterSeconds, 900);
      expect(lockout.lockedUntil, DateTime.parse('2026-12-24T12:00:00.000Z'));
    });

    test('extracts Zod validation details map', () {
      final failure = ApiErrorParser.fromResponse(
        statusCode: 400,
        data: {
          'error': 'Validation failed',
          'details': [
            {'path': 'email', 'message': 'Invalid email'},
          ],
        },
      );
      expect(failure, isA<ValidationFailure>());
      expect(
        (failure as ValidationFailure).fieldErrors['email'],
        'Invalid email',
      );
    });
  });
}

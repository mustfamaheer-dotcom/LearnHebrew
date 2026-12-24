/// Sealed failure hierarchy shared across repositories and ViewModels.
sealed class AppFailure implements Exception {
  const AppFailure({required this.message, this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() =>
      '$runtimeType(statusCode: $statusCode, message: $message)';
}

final class NetworkFailure extends AppFailure {
  const NetworkFailure({super.message = 'No internet connection.'});
}

final class TimeoutFailure extends AppFailure {
  const TimeoutFailure({
    super.message = 'Request timed out. Please try again.',
  });
}

final class UnauthorizedFailure extends AppFailure {
  const UnauthorizedFailure({
    super.message = 'Session expired. Please sign in again.',
    this.remainingAttempts,
  }) : super(statusCode: 401);

  final int? remainingAttempts;
}

final class ForbiddenFailure extends AppFailure {
  const ForbiddenFailure({
    super.message = 'You do not have permission to perform this action.',
  }) : super(statusCode: 403);
}

final class LockoutFailure extends AppFailure {
  const LockoutFailure({
    required super.message,
    this.retryAfterSeconds = 0,
    this.lockedUntil,
  }) : super(statusCode: 429);

  final int retryAfterSeconds;
  final DateTime? lockedUntil;
}

final class ValidationFailure extends AppFailure {
  const ValidationFailure({required super.message, this.fieldErrors = const {}})
    : super(statusCode: 400);

  final Map<String, String> fieldErrors;
}

final class NotFoundFailure extends AppFailure {
  const NotFoundFailure({super.message = 'Requested resource was not found.'})
    : super(statusCode: 404);
}

final class ConflictFailure extends AppFailure {
  const ConflictFailure({required super.message}) : super(statusCode: 409);
}

final class ServerFailure extends AppFailure {
  const ServerFailure({
    super.message = 'A server error occurred. Please try again later.',
    super.statusCode = 500,
  });
}

final class UnknownFailure extends AppFailure {
  const UnknownFailure({super.message = 'An unexpected error occurred.'});
}

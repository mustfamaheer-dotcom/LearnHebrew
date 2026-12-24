import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/errors/app_failure.dart';
import '../domain/entities/auth_user.dart';

/// Repository encapsulating all `/api/v1/auth/*` calls against the existing
/// Node.js/Express backend without altering any web contract.
class AuthRepository {
  const AuthRepository(this._dio);

  final Dio _dio;

  Future<LoginResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.login,
        data: {'email': email.trim().toLowerCase(), 'password': password},
      );
      final data = response.data;
      if (data == null || data['user'] is! Map<String, dynamic>) {
        throw const ServerFailure(message: 'Invalid login response payload.');
      }
      final accessToken = data['accessToken']?.toString() ?? '';
      final refreshToken = data['refreshToken']?.toString() ?? '';
      if (accessToken.isEmpty || refreshToken.isEmpty) {
        throw const ServerFailure(message: 'Authentication tokens missing.');
      }
      return LoginResult(
        user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<AuthUser> getCurrentUser() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(ApiEndpoints.me);
      final data = response.data;
      if (data == null || data['user'] is! Map<String, dynamic>) {
        throw const ServerFailure(message: 'Invalid profile payload.');
      }
      return AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.changePassword,
        data: {'oldPassword': oldPassword, 'newPassword': newPassword},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<AuthUser> updateProfile({
    String? firstName,
    String? lastName,
    String? languagePref,
    String? avatarUrl,
  }) async {
    try {
      final payload = <String, dynamic>{
        if (firstName != null) 'firstName': firstName.trim(),
        if (lastName != null) 'lastName': lastName.trim(),
        if (languagePref != null) 'languagePref': languagePref,
        if (avatarUrl != null) 'avatarUrl': avatarUrl,
      };
      final response = await _dio.patch<Map<String, dynamic>>(
        ApiEndpoints.profile,
        data: payload,
      );
      final data = response.data;
      if (data == null || data['user'] is! Map<String, dynamic>) {
        throw const ServerFailure(message: 'Invalid profile update payload.');
      }
      return AuthUser.fromJson(data['user'] as Map<String, dynamic>);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<void> logout({String? refreshToken}) async {
    try {
      await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.logout,
        data: {if (refreshToken != null) 'refreshToken': refreshToken},
      );
    } on DioException {
      // Best-effort revocation; local session teardown always proceeds.
    }
  }

  /// Self-service account deletion/deactivation (`DELETE /api/v1/auth/me` — `BE-07`).
  Future<void> deleteMyAccount({required String password}) async {
    try {
      await _dio.delete<Map<String, dynamic>>(
        ApiEndpoints.me,
        data: {'password': password},
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}

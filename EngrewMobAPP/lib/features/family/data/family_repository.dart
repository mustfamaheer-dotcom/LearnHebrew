import 'package:dio/dio.dart';

import '../../../core/constants/api_endpoints.dart';
import '../../../core/errors/api_error_parser.dart';
import '../../../core/errors/app_failure.dart';
import '../../auth/domain/entities/auth_user.dart';
import '../domain/entities/family_profile.dart';

/// Repository for `/api/v1/students/family/*` endpoints.
class FamilyRepository {
  const FamilyRepository(this._dio);

  final Dio _dio;

  Future<FamilyOverview> getFamilyProfiles() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        ApiEndpoints.familyProfiles,
      );
      final data = response.data;
      if (data == null) return FamilyOverview.empty;
      return FamilyOverview.fromJson(data);
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }

  Future<SwitchFamilyResult> switchProfile(String targetUserId) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        ApiEndpoints.familySwitch(targetUserId),
      );
      final data = response.data;
      if (data == null || data['user'] is! Map<String, dynamic>) {
        throw const ServerFailure(message: 'Invalid family switch payload.');
      }
      final token = data['token']?.toString() ?? '';
      if (token.isEmpty) {
        throw const ServerFailure(message: 'Missing access token on switch.');
      }
      return SwitchFamilyResult(
        token: token,
        refreshToken: data['refreshToken']?.toString(),
        user: AuthUser.fromJson(data['user'] as Map<String, dynamic>),
      );
    } on DioException catch (error) {
      throw ApiErrorParser.fromDioException(error);
    }
  }
}

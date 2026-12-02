import 'package:dio/dio.dart';
import 'package:el_csadmin/core/constants/app_string.dart';
import 'package:el_csadmin/core/constants/endpoint.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/data/remote/dio_exception.dart';
import '../../domain/entities/manage_cs_params.dart';
import '../models/cs_user_model.dart';
import '../models/cs_user_suggestion_model.dart';

abstract class ManageCsRemoteDataSource {
  Future<PaginatedResult<ManageCsUsersModel>> fetchUsers(CsUserQuery query);
  Future<List<CsUserSuggestionModel>> fetchSuggestions();

  Future<void> addUser(
    CreateCsUserParams params, {
    required String password,
    required String createdBy,
  });
  Future<void> editUser(UpdateCsUserParams params, {required String modifiedBy});
  Future<void> deleteUser({required String loginId, required String deletedBy});
  Future<void> resetPassword(
    ResetCsPasswordParams params, {
    required String modifiedBy,
  });
}

class ManageCsRemoteDataSourceImpl implements ManageCsRemoteDataSource {
  const ManageCsRemoteDataSourceImpl(this._client);

  final DioClient _client;

  @override
  Future<PaginatedResult<ManageCsUsersModel>> fetchUsers(
    CsUserQuery query,
  ) async {
    final Response<dynamic> response;
    try {
      response = await _client.get(
        Endpoint.getCSList,
        queryParameters: {
          'page': query.page,
          'size': query.size,
          'loginId': query.loginId,
          'employeeId': query.employeeId,
        },
      );
    } on DioExceptions catch (error) {
      if (_isNoData(error.responseData)) {
        return PaginatedResult.empty(
          currentPage: query.page,
          perPage: query.size,
        );
      }
      rethrow;
    }

    final body = response.data;
    final data = body is Map ? body['data'] : null;
    final users = (data is List ? data : const <dynamic>[])
        .whereType<Map>()
        .map((item) => ManageCsUsersModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    final pagination = body is Map ? body['pagination'] : null;
    if (pagination is! Map) {
      return PaginatedResult(
        items: users,
        currentPage: query.page,
        perPage: query.size,
        totalItems: users.length,
        totalPages: users.isEmpty ? 0 : 1,
      );
    }
    return PaginatedResult(
      items: users,
      currentPage: _int(pagination['current_page'], query.page),
      perPage: _int(pagination['per_page'], query.size),
      totalItems: _int(pagination['total_items'], users.length),
      totalPages: _int(pagination['total_pages'], 0),
    );
  }

  @override
  Future<List<CsUserSuggestionModel>> fetchSuggestions() async {
    final Response<dynamic> response;
    try {
      response = await _client.get(
        Endpoint.getCSListSuggestion,
        queryParameters: const {'loginId': '', 'employeeId': ''},
      );
    } on DioExceptions catch (error) {
      if (_isNoData(error.responseData)) return const [];
      rethrow;
    }
    final body = response.data;
    final data = body is Map ? body['data'] : null;
    return (data is List ? data : const <dynamic>[])
        .whereType<Map>()
        .map(
          (item) =>
              CsUserSuggestionModel.fromMap(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  @override
  Future<void> addUser(
    CreateCsUserParams params, {
    required String password,
    required String createdBy,
  }) async {
    final response = await _client.post(
      Endpoint.postAddCs,
      data: {
        'LoginId': params.loginId,
        'Password': password,
        'EmployeeId': params.employeeId,
        'Email': params.email,
        'Permissions': params.permissions,
        'Status': params.isSuspended ? 0 : 1,
        'CreatedBy': createdBy,
      },
    );
    _ensureSuccess(response, 'Failed to add CS user');
  }

  @override
  Future<void> editUser(
    UpdateCsUserParams params, {
    required String modifiedBy,
  }) async {
    final response = await _client.put(
      Endpoint.putEditCs,
      data: {
        'LoginId': params.loginId,
        'EmployeeId': params.employeeId,
        'Email': params.email,
        'Permissions': params.permissions,
        'Status': params.isSuspended ? 0 : 1,
        'ModifiedBy': modifiedBy,
      },
    );
    _ensureSuccess(response, 'Failed to update CS user');
  }

  @override
  Future<void> deleteUser({
    required String loginId,
    required String deletedBy,
  }) async {
    final response = await _client.delete(
      Endpoint.deleteCs,
      queryParameters: {'loginId': loginId, 'deletedBy': deletedBy},
    );
    _ensureSuccess(response, 'Failed to delete CS user');
  }

  @override
  Future<void> resetPassword(
    ResetCsPasswordParams params, {
    required String modifiedBy,
  }) async {
    final response = await _client.put(
      Endpoint.putResetPw,
      data: {
        'LoginId': params.loginId,
        'Password': params.password,
        'ModifiedBy': modifiedBy,
      },
    );
    _ensureSuccess(response, 'Failed to reset CS user password');
  }

  bool _isNoData(dynamic responseData) =>
      responseData is Map &&
      responseData['message']?.toString() == AppString.pagenationNoData;

  int _int(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }

  void _ensureSuccess(Response<dynamic> response, String fallbackMessage) {
    if (response.statusCode == 200 || response.statusCode == 201) return;
    final data = response.data;
    final message = data is Map ? data['message']?.toString() : null;
    throw Exception(message ?? fallbackMessage);
  }
}

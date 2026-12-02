import 'package:dio/dio.dart';
import 'package:el_csadmin/core/constants/app_string.dart';
import 'package:el_csadmin/core/constants/endpoint.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/data/remote/dio_exception.dart';
import '../../domain/entities/cs_log_query.dart';
import '../models/cs_log_model.dart';
import '../models/cs_login_suggestion_model.dart';

abstract class CsLogsRemoteDataSource {
  Future<PaginatedResult<CsLogModel>> fetchLogs(CsLogQuery query);
  Future<List<CsLoginSuggestionModel>> fetchCsLoginSuggestions();
}

class CsLogsRemoteDataSourceImpl implements CsLogsRemoteDataSource {
  const CsLogsRemoteDataSourceImpl(this._client);
  final DioClient _client;

  @override
  Future<PaginatedResult<CsLogModel>> fetchLogs(CsLogQuery query) async {
    final Response<dynamic> response;
    try {
      response = await _client.get(
        Endpoint.getCsLogs,
        queryParameters: {
          'page': query.page,
          'size': query.size,
          'logType': query.filter.logType,
          'csLoginId': query.filter.csLoginId,
          'loginId': query.filter.targetId,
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
    final logs = (data is List ? data : const <dynamic>[])
        .whereType<Map>()
        .map((item) => CsLogModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();

    final pagination = body is Map ? body['pagination'] : null;
    if (pagination is! Map) {
      return PaginatedResult(
        items: logs,
        currentPage: query.page,
        perPage: query.size,
        totalItems: logs.length,
        totalPages: logs.isEmpty ? 0 : 1,
      );
    }
    return PaginatedResult(
      items: logs,
      currentPage: _int(pagination['current_page'], query.page),
      perPage: _int(pagination['per_page'], query.size),
      totalItems: _int(pagination['total_items'], logs.length),
      totalPages: _int(pagination['total_pages'], 0),
    );
  }

  @override
  Future<List<CsLoginSuggestionModel>> fetchCsLoginSuggestions() async {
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
              CsLoginSuggestionModel.fromMap(Map<String, dynamic>.from(item)),
        )
        .toList();
  }

  bool _isNoData(dynamic responseData) =>
      responseData is Map &&
      responseData['message']?.toString() == AppString.pagenationNoData;

  int _int(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

import 'package:dio/dio.dart';
import 'package:el_csadmin/core/constants/app_string.dart';
import 'package:el_csadmin/core/constants/endpoint.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/data/remote/dio_exception.dart';

import '../../domain/entities/approval_query.dart';
import '../models/approval_screen_model.dart';
import '../models/approval_suggestion_model.dart';
import '../models/link_account_model.dart';

abstract class ApprovalRemoteDataSource {
  Future<PaginatedResult<ApprovalScreenModel>> fetchApprovals(
    ApprovalQuery query,
  );
  Future<List<ApprovalSuggestionModel>> fetchSuggestions();
  Future<void> updateApprovalStatus(Map<String, dynamic> payload);
  Future<List<LinkAccountInfoModel>> fetchLinkedAccounts(String loginId);
  Future<List<NewLinkAccountInfoModel>> fetchNewLinkedAccounts(int approvalId);
}

class ApprovalRemoteDataSourceImpl implements ApprovalRemoteDataSource {
  const ApprovalRemoteDataSourceImpl(this._client);
  final DioClient _client;

  @override
  Future<PaginatedResult<ApprovalScreenModel>> fetchApprovals(
    ApprovalQuery query,
  ) async {
    final Response<dynamic> response;
    try {
      response = await _client.get(
        Endpoint.getApprovalList,
        queryParameters: {
          'page': query.page,
          'size': query.size,
          'actionType': query.actionType,
          'status': query.status,
          'loginId': query.loginId,
          'createdBy': query.createdBy,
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
    final items = _items(body, ApprovalScreenModel.fromMap);
    final pagination = body is Map ? body['pagination'] : null;
    if (pagination is! Map) {
      return PaginatedResult(
        items: items,
        currentPage: query.page,
        perPage: query.size,
        totalItems: items.length,
        totalPages: items.isEmpty ? 0 : 1,
      );
    }
    return PaginatedResult(
      items: items,
      currentPage: _int(pagination['current_page'], query.page),
      perPage: _int(pagination['per_page'], query.size),
      totalItems: _int(pagination['total_items'], items.length),
      totalPages: _int(pagination['total_pages'], 0),
    );
  }

  @override
  Future<List<ApprovalSuggestionModel>> fetchSuggestions() => _fetchList(
    Endpoint.getApprovalListSuggestion,
    const {'loginId': '', 'createdBy': ''},
    ApprovalSuggestionModel.fromMap,
  );

  @override
  Future<void> updateApprovalStatus(Map<String, dynamic> payload) async {
    final response = await _client.post(
      Endpoint.updateStatusApprovalUser,
      data: payload,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(response.data['message'] ?? 'Failed to process approval');
    }
  }

  @override
  Future<List<LinkAccountInfoModel>> fetchLinkedAccounts(String loginId) =>
      _fetchList(Endpoint.getLinkedInfoAccount, {
        'loginId': loginId,
      }, LinkAccountInfoModel.fromMap);

  @override
  Future<List<NewLinkAccountInfoModel>> fetchNewLinkedAccounts(
    int approvalId,
  ) => _fetchList(Endpoint.getLinkedInfoAccountApproval, {
    'approvalId': approvalId,
  }, NewLinkAccountInfoModel.fromMap);

  Future<List<T>> _fetchList<T>(
    String endpoint,
    Map<String, dynamic> queryParameters,
    T Function(Map<String, dynamic>) fromMap,
  ) async {
    try {
      final response = await _client.get<dynamic>(
        endpoint,
        queryParameters: queryParameters,
      );
      return _items(response.data, fromMap);
    } on DioExceptions catch (error) {
      if (_isNoData(error.responseData)) return const [];
      rethrow;
    }
  }

  List<T> _items<T>(dynamic body, T Function(Map<String, dynamic>) fromMap) {
    final data = body is Map ? body['data'] : null;
    return (data is List ? data : const <dynamic>[])
        .whereType<Map>()
        .map((item) => fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  bool _isNoData(dynamic responseData) =>
      responseData is Map &&
      responseData['message']?.toString() == AppString.pagenationNoData;

  int _int(dynamic value, int fallback) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}

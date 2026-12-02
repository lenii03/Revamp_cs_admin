import 'package:dio/dio.dart';
import 'package:el_csadmin/core/constants/app_string.dart';
import 'package:el_csadmin/core/constants/endpoint.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/data/remote/dio_exception.dart';

import '../../domain/entities/opening_account_query.dart';
import '../models/approve_opening_account_model.dart';
import '../models/opening_account_suggestion_model.dart';

abstract class ApproveOpeningRemoteDataSource {
  Future<PaginatedResult<ApproveOpeningAccountModel>> fetchAccounts(
    OpeningAccountQuery query,
  );
  Future<List<OpeningAccountSuggestionModel>> fetchSuggestions();
  Future<void> sendEmail(Map<String, dynamic> payload);
}

class ApproveOpeningRemoteDataSourceImpl
    implements ApproveOpeningRemoteDataSource {
  const ApproveOpeningRemoteDataSourceImpl(this._client);
  final DioClient _client;

  @override
  Future<PaginatedResult<ApproveOpeningAccountModel>> fetchAccounts(
    OpeningAccountQuery query,
  ) async {
    final Response<dynamic> response;
    try {
      response = await _client.get(
        Endpoint.getListOpeningAccount,
        queryParameters: {
          'page': query.page,
          'size': query.size,
          'custId': query.custId,
          'loginId': query.loginId,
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
    final items = _items(body, ApproveOpeningAccountModel.fromMap);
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
  Future<List<OpeningAccountSuggestionModel>> fetchSuggestions() async {
    try {
      final response = await _client.get<dynamic>(
        Endpoint.getListOpeningAccountSuggestion,
        queryParameters: const {'custId': '', 'loginId': ''},
      );
      return _items(response.data, OpeningAccountSuggestionModel.fromMap);
    } on DioExceptions catch (error) {
      if (_isNoData(error.responseData)) return const [];
      rethrow;
    }
  }

  @override
  Future<void> sendEmail(Map<String, dynamic> payload) async {
    await _client.post(
      Endpoint.sendEmailOpeningAccountWithRekening,
      data: payload,
    );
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

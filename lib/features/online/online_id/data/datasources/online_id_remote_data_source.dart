import 'package:dio/dio.dart';
import 'package:el_csadmin/core/constants/app_string.dart';
import 'package:el_csadmin/core/constants/endpoint.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/data/remote/dio_exception.dart';
import '../../domain/entities/online_user_query.dart';
import '../models/account_link_model.dart';
import '../models/online_id_model.dart';
import '../models/online_user_suggestion_model.dart';

abstract class OnlineIdRemoteDataSource {
  Future<PaginatedResult<OnlineIdModel>> fetchOnlineIds(OnlineUserQuery query);
  Future<List<OnlineUserSuggestionModel>> fetchSuggestions();
  Future<String> saveOnlineId(Map<String, dynamic> payload);
  Future<List<AccountLinkModel>> fetchAccountLinks();
  Future<List<AccountLinkModel>> fetchLinkedAccounts(String loginId);
  Future<String> resetPasswordOrPin(Map<String, dynamic> payload);
  Future<void> updateUserStatus(Map<String, dynamic> payload);
  Future<void> sendOpeningAccountEmail(Map<String, dynamic> payload);
}

class OnlineIdRemoteDataSourceImpl implements OnlineIdRemoteDataSource {
  const OnlineIdRemoteDataSourceImpl(this._client);
  final DioClient _client;

  @override
  Future<PaginatedResult<OnlineIdModel>> fetchOnlineIds(
    OnlineUserQuery query,
  ) async {
    final Response<dynamic> response;
    try {
      response = await _client.get(
        Endpoint.getOnlineUser,
        queryParameters: {
          'page': query.page,
          'size': query.size,
          'loginId': query.loginId,
          'email': query.email,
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
        .map((item) => OnlineIdModel.fromMap(Map<String, dynamic>.from(item)))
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
  Future<List<OnlineUserSuggestionModel>> fetchSuggestions() async {
    final Response<dynamic> response;
    try {
      response = await _client.get(
        Endpoint.getOnlineUserSuggest,
        queryParameters: const {'loginId': '', 'email': ''},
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
              OnlineUserSuggestionModel.fromMap(Map<String, dynamic>.from(item)),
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

  @override
  Future<String> saveOnlineId(Map<String, dynamic> payload) async {
    final response = await _client.post(Endpoint.postAddOnUser, data: payload);
    if (response.statusCode == 200 || response.statusCode == 201) {
      return response.data['message'] ?? 'Data processed successfully';
    }
    throw Exception(response.data['message'] ?? 'Failed to process data');
  }

  @override
  Future<List<AccountLinkModel>> fetchAccountLinks() async {
    final response = await _client.get(Endpoint.getAccountLink);
    final rawData = response.data is Map ? response.data['data'] : null;
    if (rawData is! List) return const [];
    return rawData
        .whereType<Map>()
        .map(
          (item) => AccountLinkModel.fromMap(Map<String, dynamic>.from(item)),
        )
        .where((item) => item.custId.isNotEmpty)
        .toList();
  }

  @override
  Future<List<AccountLinkModel>> fetchLinkedAccounts(String loginId) async {
    final response = await _client.get(
      Endpoint.getLinkedInfoAccount,
      queryParameters: {'loginId': loginId},
    );
    final rawData = response.data is Map ? response.data['data'] : null;
    if (rawData is! List) return const [];
    return rawData
        .whereType<Map>()
        .map(
          (item) => AccountLinkModel.fromMap(Map<String, dynamic>.from(item)),
        )
        .where((item) => item.custId.isNotEmpty)
        .toList();
  }

  @override
  Future<String> resetPasswordOrPin(Map<String, dynamic> payload) async {
    final response = await _client.post(Endpoint.resetPWDOrPIN, data: payload);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = response.data;
      return data is Map
          ? data['message']?.toString() ?? 'Password/PIN reset successfully'
          : 'Password/PIN reset successfully';
    }
    final data = response.data;
    throw Exception(
      data is Map
          ? data['message'] ?? 'Failed to reset Password/PIN'
          : 'Failed to reset Password/PIN',
    );
  }

  @override
  Future<void> updateUserStatus(Map<String, dynamic> payload) async {
    await _client.put(Endpoint.updateStatusUser, data: payload);
  }

  @override
  Future<void> sendOpeningAccountEmail(Map<String, dynamic> payload) async {
    await _client.post(Endpoint.sendEmailOpeningAccount, data: payload);
  }
}

import 'package:dartz/dartz.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/core/utils/app_date_formatter.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_params.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_query.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_suggestion.dart';
import 'package:el_csadmin/features/online/online_id/data/models/account_link_model.dart';
import 'package:el_csadmin/features/online/online_id/domain/repositories/online_id_repository.dart';
import 'package:el_csadmin/features/online/online_id/data/datasources/online_id_local_data_source.dart';
import 'package:el_csadmin/features/online/online_id/data/datasources/online_id_remote_data_source.dart';

class OnlineIdRepositoryImpl implements OnlineIdRepository {
  static const _missingSessionMessage =
      'The active CS Login ID was not found. Please log in again.';

  final OnlineIdRemoteDataSource _remoteDataSource;
  final OnlineIdLocalDataSource _localDataSource;
  List<AccountLinkModel>? _accountLinksCache;

  OnlineIdRepositoryImpl(this._remoteDataSource, this._localDataSource);

  @override
  Future<Either<String, PaginatedResult<OnlineUser>>> fetchOnlineIds(
    OnlineUserQuery query,
  ) async {
    try {
      final result = await _remoteDataSource.fetchOnlineIds(query);
      return Right(
        PaginatedResult(
          items: result.items.map((user) => user.toEntity()).toList(),
          currentPage: result.currentPage,
          perPage: result.perPage,
          totalItems: result.totalItems,
          totalPages: result.totalPages,
        ),
      );
    } catch (e) {
      return Left(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<Either<String, List<OnlineUserSuggestion>>> fetchSuggestions() async {
    try {
      final suggestions = await _remoteDataSource.fetchSuggestions();
      return Right(suggestions.map((item) => item.toEntity()).toList());
    } catch (e) {
      return Left(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<Either<String, String>> addOnlineUser1(
    Map<String, dynamic> payload,
  ) async {
    try {
      final result = await _remoteDataSource.saveOnlineId(payload);
      return Right(result);
    } catch (e) {
      return Left(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<Either<String, List<AccountLinkModel>>> fetchAccountLinks() async {
    try {
      final cached = _accountLinksCache;
      if (cached != null) return Right(List.unmodifiable(cached));

      final data = await _remoteDataSource.fetchAccountLinks();
      _accountLinksCache = List.of(data);
      return Right(List.unmodifiable(data));
    } catch (e) {
      return Left(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<Either<String, List<AccountLinkModel>>> fetchLinkedAccounts(
    String loginId,
  ) async {
    try {
      return Right(await _remoteDataSource.fetchLinkedAccounts(loginId));
    } catch (e) {
      return Left(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<Either<String, String>> saveOnlineUser(SaveOnlineUserParams params) {
    final expired = params.accountExpired;
    final birthDate = params.birthDate;
    return _sendApproval(
      (createdBy) => {
        'LoginId': params.loginId,
        'LoginType': params.loginType,
        'ActionType': params.actionType,
        'Permissions': params.permissions,
        'SalesId': params.salesId,
        'Email': params.email,
        'HandphoneNo': params.handphoneNo,
        'BirthDate': birthDate == null
            ? ''
            : AppDateFormatter.toApiDate(birthDate),
        'LoginStatus': params.loginStatus,
        // Only a Demo account can expire, like the old app.
        'AccountExpired': params.loginType == 0 && expired != null
            ? AppDateFormatter.toApiDateTime(expired)
            : '',
        'ArrayAccountUnLink': params.unlinkAccountIds,
        'ArrayAccountLink': params.linkAccountIds,
        'CreatedBy': createdBy,
      },
    );
  }

  @override
  Future<Either<String, String>> deleteOnlineUser(
    DeleteOnlineUserParams params,
  ) {
    final user = params.user;
    return _sendApproval(
      (createdBy) => {
        'LoginId': user.loginId,
        'LoginType': user.loginType,
        'ActionType': 3,
        'Permissions': params.permissions,
        'SalesId': user.salesId,
        'Email': user.email,
        'CreatedBy': createdBy,
        'LoginStatus': user.status,
        'AccountExpired': user.accountExpired,
        'ArrayAccountLink': const <String>[],
        'ArrayAccountUnLink': params.unlinkAccountIds,
      },
    );
  }

  Future<Either<String, String>> _sendApproval(
    Map<String, dynamic> Function(String createdBy) payload,
  ) async {
    final createdBy = _localDataSource.activeLoginId;
    if (createdBy.isEmpty) return const Left(_missingSessionMessage);
    try {
      return Right(await _remoteDataSource.saveOnlineId(payload(createdBy)));
    } catch (e) {
      return Left(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<Either<String, Unit>> updateUserStatus(String loginId, int status) =>
      _sendAsActiveCs(
        (activeLoginId) => _remoteDataSource.updateUserStatus({
          'LoginId': loginId,
          'ModifiedBy': activeLoginId,
          'Status': status,
        }),
      );

  @override
  Future<Either<String, Unit>> sendOpeningAccountEmail(String loginId) =>
      _sendAsActiveCs(
        (activeLoginId) => _remoteDataSource.sendOpeningAccountEmail({
          'LoginId': loginId,
          'CSLoginId': activeLoginId,
        }),
      );

  Future<Either<String, Unit>> _sendAsActiveCs(
    Future<void> Function(String activeLoginId) request,
  ) async {
    final activeLoginId = _localDataSource.activeLoginId;
    if (activeLoginId.isEmpty) return const Left(_missingSessionMessage);
    try {
      await request(activeLoginId);
      return const Right(unit);
    } catch (e) {
      return Left(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  @override
  Future<Either<String, String>> resetPasswordOrPin(
    Map<String, dynamic> payload,
  ) async {
    try {
      final result = await _remoteDataSource.resetPasswordOrPin(payload);
      return Right(result);
    } catch (e) {
      return Left(e.toString());
    }
  }
}

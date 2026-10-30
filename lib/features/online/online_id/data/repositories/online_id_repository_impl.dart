import 'package:dartz/dartz.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_query.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_suggestion.dart';
import 'package:el_csadmin/features/online/online_id/data/models/account_link_model.dart';
import 'package:el_csadmin/features/online/online_id/domain/repositories/online_id_repository.dart';
import 'package:el_csadmin/features/online/online_id/data/datasources/online_id_remote_data_source.dart';

class OnlineIdRepositoryImpl implements OnlineIdRepository {
  final OnlineIdRemoteDataSource _remoteDataSource;
  List<AccountLinkModel>? _accountLinksCache;

  OnlineIdRepositoryImpl(this._remoteDataSource);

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
      return Left(e.toString());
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
  Future<Either<String, String>> deleteOnlineId(
    Map<String, dynamic> payload,
  ) async {
    try {
      payload['ActionType'] = 3;
      final result = await _remoteDataSource.saveOnlineId(payload);
      return Right(result);
    } catch (e) {
      return Left(e.toString());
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

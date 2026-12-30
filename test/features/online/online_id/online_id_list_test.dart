import 'package:dartz/dartz.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/core/utils/app_date_formatter.dart';
import 'package:el_csadmin/data/local/app_preferences_store.dart';
import 'package:el_csadmin/data/local/auth_session_store.dart';
import 'package:el_csadmin/features/online/online_id/data/models/online_id_model.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_query.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_suggestion.dart';
import 'package:el_csadmin/features/online/online_id/domain/repositories/online_id_repository.dart';
import 'package:el_csadmin/features/online/online_id/domain/usecases/online_id_usecases.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_bloc.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_event.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_state.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/repositories/send_email_queue_repository.dart';
import 'package:el_csadmin/features/online/online_id/presentation/widgets/online_id_commands.dart';
import 'package:flutter_test/flutter_test.dart';

OnlineUser _user(String loginId) => OnlineIdModel.fromMap({
  'LoginId': loginId,
  'Email': '$loginId@mail.com',
  'Status': 1,
  'LoginType': '1',
}).toEntity();

class _FakeRepository implements OnlineIdRepository {
  final queries = <OnlineUserQuery>[];
  int totalItems = 70;
  bool fail = false;

  @override
  Future<Either<String, PaginatedResult<OnlineUser>>> fetchOnlineIds(
    OnlineUserQuery query,
  ) async {
    queries.add(query);
    if (fail) return const Left('server error');
    final start = (query.page - 1) * query.size;
    final count = (totalItems - start).clamp(0, query.size);
    return Right(
      PaginatedResult(
        items: List.generate(count, (i) => _user('u${start + i}')),
        currentPage: query.page,
        perPage: query.size,
        totalItems: totalItems,
        totalPages: (totalItems / query.size).ceil(),
      ),
    );
  }

  @override
  Future<Either<String, List<OnlineUserSuggestion>>> fetchSuggestions() async =>
      const Right([OnlineUserSuggestion(loginId: 'u1', email: 'u1@mail.com')]);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

OnlineIdBloc _bloc(_FakeRepository repository) => OnlineIdBloc(
  getOnlineIds: GetOnlineIdsUseCase(repository),
  getSuggestions: GetOnlineUserSuggestionsUseCase(repository),
  saveOnlineId: SaveOnlineIdUseCase(repository),
  saveOnlineUser: SaveOnlineUserUseCase(repository),
  deleteOnlineUser: DeleteOnlineUserUseCase(repository),
  resetOnlineId: ResetOnlineIdUseCase(repository),
  updateStatus: UpdateOnlineUserStatusUseCase(repository),
  sendOpeningEmail: SendOnlineUserOpeningEmailUseCase(repository),
  authSessionStore: AuthSessionStore(),
  queueRepository: SendEmailQueueRepository(
    AppPreferencesStore(),
    AuthSessionStore(),
  ),
);

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  group('onlineIdCommandTarget', () {
    test('the selected row wins, otherwise the first row like the old app', () {
      final first = _user('first');
      final second = _user('second');
      expect(
        onlineIdCommandTarget(OnlineIdState(users: [first, second])),
        first,
      );
      expect(
        onlineIdCommandTarget(
          OnlineIdState(users: [first, second], selectedUser: second),
        ),
        second,
      );
      expect(onlineIdCommandTarget(const OnlineIdState()), isNull);
    });
  });

  group('OnlineIdModel.fromMap (old app columns)', () {
    test('parses API types like the documentation sample', () {
      final user = OnlineIdModel.fromMap({
        'LoginId': 'R1534',
        'Email': 'a@mail.com',
        'Status': 2,
        'LoginType': '4',
        'Permissions': 0,
        'ErrorPwdRetry': 3,
        'ErrorPinRetry': '1',
        'IsEmailApproved': true,
        'IsPhoneNumberApproved': 0,
        'PhoneNumber': '0812',
        'AccountExpired': null,
      }).toEntity();
      expect(user.statusLabel, 'Suspend Trading');
      expect(user.loginTypeLabel, 'CS View All Account');
      expect(user.errorPwdRetry, 3);
      expect(user.errorPinRetry, 1);
      expect(user.isEmailApproved, isTrue);
      expect(user.isPhoneNumberApproved, isFalse);
      expect(user.accountExpired, '');
    });

    test('flags use their own fields, falling back to Permissions bits', () {
      final fromFields = OnlineIdModel.fromMap({
        'Permissions': 0,
        'ViewOnly': 1,
        'Vip': true,
        'Announcement': 0,
      }).toEntity();
      expect(fromFields.viewOnly, isTrue);
      expect(fromFields.vip, isTrue);
      expect(fromFields.announcement, isFalse);

      final fromBits = OnlineIdModel.fromMap({
        'Permissions': (1 << 1) | (1 << 5),
      }).toEntity();
      expect(fromBits.viewOnly, isFalse);
      expect(fromBits.syariah, isTrue);
      expect(fromBits.announcement, isTrue);
    });

    test('status and login type labels', () {
      String status(int value) =>
          OnlineIdModel.fromMap({'Status': value}).toEntity().statusLabel;
      expect(status(0), 'Inactive');
      expect(status(1), 'Active');
      expect(status(3), 'Suspend Login');
      expect(
        OnlineIdModel.fromMap({'LoginType': 9}).toEntity().loginTypeLabel,
        '-',
      );
    });
  });

  group('OnlineUserQuery.fromSearch', () {
    test('suggestion label, email and login id', () {
      final label = OnlineUserQuery.fromSearch(
        'R-15 - a-b@mail.com',
        page: 1,
        size: 30,
      );
      expect(label.loginId, 'R-15');
      expect(label.email, 'a-b@mail.com');

      final email = OnlineUserQuery.fromSearch('a@mail.com', page: 1, size: 30);
      expect(email.loginId, '');
      expect(email.email, 'a@mail.com');

      final loginId = OnlineUserQuery.fromSearch('R1534', page: 1, size: 30);
      expect(loginId.loginId, 'R1534');
      expect(loginId.email, '');
    });
  });

  test('toDayMonthYear', () {
    expect(
      AppDateFormatter.toDayMonthYear('2026-12-31 23:59:59'),
      '31-12-2026',
    );
    expect(AppDateFormatter.toDayMonthYear(''), '-');
  });

  group('OnlineIdBloc list', () {
    test('server-side pages with totals', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchOnlineIds());
      await _settle();
      expect(repository.queries.last.page, 1);
      expect(repository.queries.last.size, 30);
      expect(bloc.state.users, hasLength(30));
      expect(bloc.state.totalPages, 3);

      bloc.add(const ChangeOnlineIdPage(3));
      await _settle();
      expect(repository.queries.last.page, 3);
      expect(bloc.state.users, hasLength(10));
      await bloc.close();
    });

    test('reloading clears the selected user', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchOnlineIds());
      await _settle();

      bloc.add(SelectOnlineId(bloc.state.users[5]));
      await _settle();
      expect(bloc.state.selectedUser?.loginId, 'u5');

      bloc.add(const ChangeOnlineIdPage(2));
      await _settle();
      expect(bloc.state.selectedUser, isNull);
      await bloc.close();
    });

    test('search restarts at page 1 with parsed filters', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchOnlineIds(page: 2));
      await _settle();

      bloc.add(const SearchOnlineIds('u1 - u1@mail.com'));
      await _settle();
      expect(repository.queries.last.page, 1);
      expect(repository.queries.last.loginId, 'u1');
      expect(repository.queries.last.email, 'u1@mail.com');
      await bloc.close();
    });

    test('load failure exposes the error', () async {
      final repository = _FakeRepository()..fail = true;
      final bloc = _bloc(repository)..add(const FetchOnlineIds());
      await _settle();
      expect(bloc.state.status, OnlineIdStatus.failure);
      expect(bloc.state.errorMessage, 'server error');
      await bloc.close();
    });

    test('loads suggestions', () async {
      final bloc = _bloc(_FakeRepository())
        ..add(const LoadOnlineUserSuggestions());
      await _settle();
      expect(bloc.state.suggestions.single.loginId, 'u1');
      await bloc.close();
    });
  });
}

import 'package:dartz/dartz.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/core/utils/app_validators.dart';
import 'package:el_csadmin/features/cs/manage_cs/data/models/cs_user_model.dart';
import 'package:el_csadmin/features/cs/manage_cs/domain/entities/cs_user_suggestion.dart';
import 'package:el_csadmin/features/cs/manage_cs/domain/entities/manage_cs_params.dart';
import 'package:el_csadmin/features/cs/manage_cs/domain/entities/manage_cs_user.dart';
import 'package:el_csadmin/features/cs/manage_cs/domain/repositories/manage_cs_repository.dart';
import 'package:el_csadmin/features/cs/manage_cs/domain/usecases/manage_cs_usecases.dart';
import 'package:el_csadmin/features/cs/manage_cs/presentation/bloc/manage_cs_bloc.dart';
import 'package:el_csadmin/features/cs/manage_cs/presentation/bloc/manage_cs_event.dart';
import 'package:el_csadmin/features/cs/manage_cs/presentation/bloc/manage_cs_state.dart';
import 'package:flutter_test/flutter_test.dart';

ManageCsUser _user(String loginId, {int status = 1, int permissions = 0}) =>
    ManageCsUser(
      loginId: loginId,
      employeeId: 'EMP-$loginId',
      email: '$loginId@mail.com',
      status: status,
      permissions: permissions,
      created: '',
      lastModified: '',
      lastLogin: '',
      createdBy: 'admin',
      modifiedBy: '',
    );

class _FakeRepository implements ManageCsRepository {
  final queries = <CsUserQuery>[];
  int totalItems = 75;
  String? failAction;

  @override
  Future<Either<String, PaginatedResult<ManageCsUser>>> fetchUsers(
    CsUserQuery query,
  ) async {
    queries.add(query);
    final totalPages = (totalItems / query.size).ceil();
    final start = (query.page - 1) * query.size;
    final count = (totalItems - start).clamp(0, query.size);
    return Right(
      PaginatedResult(
        items: List.generate(count, (i) => _user('cs${start + i}')),
        currentPage: query.page,
        perPage: query.size,
        totalItems: totalItems,
        totalPages: totalPages,
      ),
    );
  }

  @override
  Future<Either<String, List<CsUserSuggestion>>> fetchSuggestions() async =>
      const Right([CsUserSuggestion(loginId: 'cs1', employeeId: 'EMP1')]);

  Future<Either<String, void>> _result(String action) async =>
      failAction == action ? const Left('server error') : const Right(null);

  @override
  Future<Either<String, void>> addUser(CreateCsUserParams params) =>
      _result('add');

  @override
  Future<Either<String, void>> editUser(UpdateCsUserParams params) =>
      _result('edit');

  @override
  Future<Either<String, void>> deleteUser(String loginId) => _result('delete');

  @override
  Future<Either<String, void>> resetPassword(ResetCsPasswordParams params) =>
      _result('reset');
}

ManageCsBloc _bloc(_FakeRepository repository) => ManageCsBloc(
  getUsers: GetManageCsUsersUseCase(repository),
  getSuggestions: GetCsUserSuggestionsUseCase(repository),
  addUser: AddManageCsUserUseCase(repository),
  editUser: EditManageCsUserUseCase(repository),
  deleteUser: DeleteManageCsUserUseCase(repository),
  resetPassword: ResetManageCsPasswordUseCase(repository),
);

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  group('ManageCsUser permission bits (same as old app)', () {
    test('each bit maps to its own column', () {
      final createCsOnly = _user('a', permissions: 1);
      expect(createCsOnly.hasPermissionBit(0), isTrue);
      expect(createCsOnly.hasPermissionBit(2), isFalse);

      final viewCsLogsOnly = _user('b', permissions: 1 << 4);
      expect(viewCsLogsOnly.hasPermissionBit(4), isTrue);
      expect(viewCsLogsOnly.hasPermissionBit(6), isFalse);

      final all = _user('c', permissions: 511);
      expect(List.generate(9, all.hasPermissionBit), everyElement(isTrue));
    });

    test('suspended only for status 0', () {
      expect(_user('a', status: 0).isSuspended, isTrue);
      expect(_user('a', status: 1).isSuspended, isFalse);
      expect(_user('a', status: 1).isActive, isTrue);
    });
  });

  group('ManageCsUsersModel.fromMap', () {
    test('parses numbers sent as strings and nulls safely', () {
      final model = ManageCsUsersModel.fromMap({
        'LoginId': 'cs1',
        'EmployeeId': 123,
        'Status': '1',
        'Permissions': '17',
        'Created': null,
      });
      expect(model.employeeId, '123');
      expect(model.status, 1);
      expect(model.permissions, 17);
      expect(model.created, '');
      expect(model.email, '');
    });
  });

  group('CsUserQuery.fromSearch', () {
    test('suggestion label is split into loginId and employeeId', () {
      final query = CsUserQuery.fromSearch('cs1 - EMP-01', page: 1, size: 30);
      expect(query.loginId, 'cs1');
      expect(query.employeeId, 'EMP-01');
    });

    test('plain text is sent as loginId', () {
      final query = CsUserQuery.fromSearch(' cs-1 ', page: 2, size: 50);
      expect(query.loginId, 'cs-1');
      expect(query.employeeId, '');
      expect(query.page, 2);
      expect(query.size, 50);
    });
  });

  group('CsUserSuggestion.matches', () {
    const suggestion = CsUserSuggestion(loginId: 'CSAdmin', employeeId: 'E01');
    test('matches loginId or employeeId, case-insensitive', () {
      expect(suggestion.matches('csad'), isTrue);
      expect(suggestion.matches('e0'), isTrue);
      expect(suggestion.matches('zzz'), isFalse);
      expect(suggestion.matches(''), isFalse);
    });
    test('"login - employee" must match both parts', () {
      expect(suggestion.matches('csadmin - e01'), isTrue);
      expect(suggestion.matches('csadmin - x'), isFalse);
    });
  });

  group('AppValidators (old app rules)', () {
    test('reset password: 6-20 chars, upper and lower case, no digit needed', () {
      expect(AppValidators.newPassword('Abcdefg'), isNull);
      expect(AppValidators.newPassword('abcdef12'), isNotNull);
      expect(AppValidators.newPassword('Ab1'), isNotNull);
      expect(AppValidators.newPassword('Abcdefghijklmnopqrstu'), isNotNull);
      expect(AppValidators.newPassword('Abc def'), isNotNull);
    });

    test('retype email is case-insensitive and trims', () {
      expect(AppValidators.retypeEmail('A@Mail.com ', 'a@mail.com'), isNull);
      expect(AppValidators.retypeEmail('b@mail.com', 'a@mail.com'), isNotNull);
    });

    test('login id rejects illegal characters', () {
      expect(AppValidators.regularText('cs.admin_1', 'Login Id'), isNull);
      expect(AppValidators.regularText('a=b', 'Login Id'), isNotNull);
      expect(AppValidators.regularText('', 'Login Id'), isNotNull);
    });
  });

  group('ManageCsBloc', () {
    test('sends page and size to the server and exposes totals', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchCsList());
      await _settle();

      expect(repository.queries.last.page, 1);
      expect(repository.queries.last.size, 30);
      expect(bloc.state.csUsers, hasLength(30));
      expect(bloc.state.totalItems, 75);
      expect(bloc.state.totalPages, 3);
      expect(bloc.state.canGoNext, isTrue);

      bloc.add(const ChangeCsPage(3));
      await _settle();
      expect(repository.queries.last.page, 3);
      expect(bloc.state.csUsers, hasLength(15));
      expect(bloc.state.canGoNext, isFalse);
      expect(bloc.state.firstEntry, 61);
      expect(bloc.state.lastEntry, 75);
      await bloc.close();
    });

    test('page size change clamps the page like the old app', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchCsList(page: 3));
      await _settle();

      bloc.add(const ChangeCsPageSize(100));
      await _settle();
      expect(repository.queries.last.page, 1);
      expect(repository.queries.last.size, 100);
      await bloc.close();
    });

    test('search goes to the server and restarts at page 1', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchCsList(page: 2));
      await _settle();

      bloc.add(const SearchCsUser('cs1 - EMP1'));
      await _settle();
      expect(repository.queries.last.page, 1);
      expect(repository.queries.last.loginId, 'cs1');
      expect(repository.queries.last.employeeId, 'EMP1');
      await bloc.close();
    });

    test('successful action reports success and refetches', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchCsList());
      await _settle();
      final fetchesBefore = repository.queries.length;

      bloc.add(const DeleteCsUser('cs1'));
      await _settle();
      expect(bloc.state.action, ManageCsAction.delete);
      expect(bloc.state.actionStatus, ManageCsActionStatus.success);
      expect(bloc.state.actionTarget, 'cs1');
      expect(repository.queries.length, fetchesBefore + 1);
      await bloc.close();
    });

    test('failed action keeps the list and reports the error', () async {
      final repository = _FakeRepository()..failAction = 'edit';
      final bloc = _bloc(repository)..add(const FetchCsList());
      await _settle();

      bloc.add(
        const EditCsUser(
          UpdateCsUserParams(
            loginId: 'cs1',
            employeeId: 'E1',
            email: 'a@mail.com',
            permissions: 0,
            isSuspended: false,
          ),
        ),
      );
      await _settle();
      expect(bloc.state.actionStatus, ManageCsActionStatus.failure);
      expect(bloc.state.actionError, 'server error');
      expect(bloc.state.csUsers, hasLength(30));
      await bloc.close();
    });

    test('loads suggestions', () async {
      final bloc = _bloc(_FakeRepository())..add(const LoadCsSuggestions());
      await _settle();
      expect(bloc.state.suggestions, hasLength(1));
      await bloc.close();
    });
  });
}

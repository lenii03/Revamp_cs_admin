import 'package:dartz/dartz.dart';
import 'package:el_csadmin/core/utils/app_validators.dart';
import 'package:el_csadmin/data/local/app_preferences_store.dart';
import 'package:el_csadmin/data/local/auth_session_store.dart';
import 'package:el_csadmin/features/online/online_id/data/datasources/online_id_local_data_source.dart';
import 'package:el_csadmin/features/online/online_id/data/datasources/online_id_remote_data_source.dart';
import 'package:el_csadmin/features/online/online_id/data/models/account_link_model.dart';
import 'package:el_csadmin/features/online/online_id/data/models/online_id_model.dart';
import 'package:el_csadmin/features/online/online_id/data/repositories/online_id_repository_impl.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_params.dart';
import 'package:el_csadmin/features/online/online_id/domain/usecases/online_id_usecases.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_bloc.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_event.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_state.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/repositories/send_email_queue_repository.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:flutter_test/flutter_test.dart';

AccountLinkModel _account(String id) =>
    AccountLinkModel(custId: id, name: 'N $id', staffId: '', branch: '');

class _FakeRemote implements OnlineIdRemoteDataSource {
  final payloads = <Map<String, dynamic>>[];
  List<AccountLinkModel> linked = const [];
  bool failLinked = false;
  bool failSave = false;
  int fetches = 0;

  @override
  Future<String> saveOnlineId(Map<String, dynamic> payload) async {
    payloads.add(payload);
    if (failSave) throw Exception('rejected');
    return 'ok';
  }

  @override
  Future<void> updateUserStatus(Map<String, dynamic> payload) async {
    payloads.add(payload);
    if (failSave) throw Exception('rejected');
  }

  @override
  Future<void> sendOpeningAccountEmail(Map<String, dynamic> payload) async {
    payloads.add(payload);
    if (failSave) throw Exception('rejected');
  }

  @override
  Future<List<AccountLinkModel>> fetchLinkedAccounts(String loginId) async {
    if (failLinked) throw Exception('linked down');
    return linked;
  }

  @override
  Future<PaginatedResult<OnlineIdModel>> fetchOnlineIds(query) async {
    fetches++;
    return PaginatedResult.empty(currentPage: 1, perPage: query.size);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLocal implements OnlineIdLocalDataSource {
  _FakeLocal(this.activeLoginId);
  @override
  final String activeLoginId;
}

OnlineUser _user({int loginType = 0, String expired = ''}) =>
    OnlineIdModel.fromMap({
      'LoginId': 'demo1',
      'Email': 'demo1@mail.com',
      'LoginType': loginType,
      'Status': 2,
      'SalesId': 'S01',
      'AccountExpired': expired,
      'Permissions': 0,
      'ViewOnly': 1,
      'Vip': 1,
    }).toEntity();

SaveOnlineUserParams _params({
  bool isEdit = false,
  int loginType = 0,
  DateTime? expired,
  String salesId = '',
}) => SaveOnlineUserParams(
  isEdit: isEdit,
  loginId: 'demo1',
  loginType: loginType,
  email: 'demo1@mail.com',
  handphoneNo: '+6281234567',
  permissions: 9,
  loginStatus: isEdit ? 2 : 1,
  salesId: salesId,
  birthDate: DateTime(1990, 2, 3),
  accountExpired: expired,
  linkAccountIds: const ['C1'],
  unlinkAccountIds: const ['C2'],
);

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  group('OnlineIdRepositoryImpl payloads (old app 1:1)', () {
    late _FakeRemote remote;
    late OnlineIdRepositoryImpl repository;

    setUp(() {
      remote = _FakeRemote();
      repository = OnlineIdRepositoryImpl(remote, _FakeLocal('cs01'));
    });

    test('add Demo with expiry', () async {
      await repository.saveOnlineUser(_params(expired: DateTime(2027, 5, 1)));
      expect(remote.payloads.single, {
        'LoginId': 'demo1',
        'LoginType': 0,
        'ActionType': 1,
        'Permissions': 9,
        'SalesId': '',
        'Email': 'demo1@mail.com',
        'HandphoneNo': '+6281234567',
        'BirthDate': '1990-02-03',
        'LoginStatus': 1,
        'AccountExpired': '2027-05-01 00:00:00',
        'ArrayAccountUnLink': ['C2'],
        'ArrayAccountLink': ['C1'],
        'CreatedBy': 'cs01',
      });
    });

    test('edit Sales sends ActionType 2 and never expires', () async {
      await repository.saveOnlineUser(
        _params(
          isEdit: true,
          loginType: 2,
          salesId: 'S01',
          expired: DateTime(2027, 5, 1),
        ),
      );
      final payload = remote.payloads.single;
      expect(payload['ActionType'], 2);
      expect(payload['LoginStatus'], 2);
      expect(payload['SalesId'], 'S01');
      expect(payload['AccountExpired'], '');
    });

    test('delete sends the full old payload', () async {
      await repository.deleteOnlineUser(
        DeleteOnlineUserParams(
          user: _user(expired: '2027-05-01T00:00:00'),
          unlinkAccountIds: const ['C1', 'C2'],
        ),
      );
      expect(remote.payloads.single, {
        'LoginId': 'demo1',
        'LoginType': 0,
        'ActionType': 3,
        'Permissions': 9,
        'SalesId': 'S01',
        'Email': 'demo1@mail.com',
        'CreatedBy': 'cs01',
        'LoginStatus': 2,
        'AccountExpired': '2027-05-01T00:00:00',
        'ArrayAccountLink': <String>[],
        'ArrayAccountUnLink': ['C1', 'C2'],
      });
    });

    test('no active CS login id: nothing is sent', () async {
      final result = await OnlineIdRepositoryImpl(
        remote,
        _FakeLocal(''),
      ).saveOnlineUser(_params());
      expect(result.isLeft(), isTrue);
      expect(remote.payloads, isEmpty);
    });

    test('update status sends LoginId, ModifiedBy and Status', () async {
      await repository.updateUserStatus('demo1', 3);
      expect(remote.payloads.single, {
        'LoginId': 'demo1',
        'ModifiedBy': 'cs01',
        'Status': 3,
      });
    });

    test('send opening email sends LoginId and CSLoginId', () async {
      await repository.sendOpeningAccountEmail('demo1');
      expect(remote.payloads.single, {'LoginId': 'demo1', 'CSLoginId': 'cs01'});
    });

    test('server error is returned without the Exception prefix', () async {
      remote.failSave = true;
      final result = await repository.saveOnlineUser(_params());
      expect(result, const Left<String, String>('rejected'));
    });
  });

  group('DeleteOnlineUserUseCase', () {
    test('unlinks every linked account', () async {
      final remote = _FakeRemote()..linked = [_account('C1'), _account('C2')];
      final useCase = DeleteOnlineUserUseCase(
        OnlineIdRepositoryImpl(remote, _FakeLocal('cs01')),
      );
      await useCase(_user());
      expect(remote.payloads.single['ArrayAccountUnLink'], ['C1', 'C2']);
    });

    test('does not delete when linked accounts cannot be loaded', () async {
      final remote = _FakeRemote()..failLinked = true;
      final useCase = DeleteOnlineUserUseCase(
        OnlineIdRepositoryImpl(remote, _FakeLocal('cs01')),
      );
      final result = await useCase(_user());
      expect(result.isLeft(), isTrue);
      expect(remote.payloads, isEmpty);
    });
  });

  group('OnlineIdBloc add/edit/delete', () {
    late _FakeRemote remote;
    late OnlineIdBloc bloc;

    setUp(() {
      remote = _FakeRemote();
      final repository = OnlineIdRepositoryImpl(remote, _FakeLocal('cs01'));
      bloc = OnlineIdBloc(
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
    });

    tearDown(() => bloc.close());

    test('success reports the action and reloads the list', () async {
      bloc.add(AddOnlineId(_params()));
      await _settle();
      expect(bloc.state.action, OnlineIdAction.add);
      expect(bloc.state.actionStatus, OnlineIdActionStatus.success);
      expect(bloc.state.actionTarget, 'demo1');
      expect(remote.fetches, 1);
    });

    test('failure keeps the message and does not reload', () async {
      remote.failSave = true;
      bloc.add(EditOnlineId(_params(isEdit: true)));
      await _settle();
      expect(bloc.state.action, OnlineIdAction.edit);
      expect(bloc.state.actionStatus, OnlineIdActionStatus.failure);
      expect(bloc.state.actionMessage, 'rejected');
      expect(remote.fetches, 0);
    });

    test('update status reloads the list', () async {
      bloc.add(const UpdateOnlineIdStatus(loginId: 'demo1', status: 0));
      await _settle();
      expect(bloc.state.action, OnlineIdAction.updateStatus);
      expect(bloc.state.actionStatus, OnlineIdActionStatus.success);
      expect(remote.fetches, 1);
    });

    test('send email and link do not reload the list', () async {
      bloc.add(const SendOpeningAccountEmail('demo1'));
      await _settle();
      expect(bloc.state.action, OnlineIdAction.sendEmail);
      expect(bloc.state.actionStatus, OnlineIdActionStatus.success);

      bloc.add(const LinkOnlineIdAccounts({'LoginId': 'demo1'}));
      await _settle();
      expect(bloc.state.action, OnlineIdAction.link);
      expect(bloc.state.actionStatus, OnlineIdActionStatus.success);
      expect(remote.fetches, 0);
    });

    test('link failure keeps the server message', () async {
      remote.failSave = true;
      bloc.add(const LinkOnlineIdAccounts({'LoginId': 'demo1'}));
      await _settle();
      expect(bloc.state.actionStatus, OnlineIdActionStatus.failure);
      expect(bloc.state.actionMessage, 'rejected');
    });

    test('delete reports its own action', () async {
      bloc.add(DeleteOnlineId(_user()));
      await _settle();
      expect(bloc.state.action, OnlineIdAction.delete);
      expect(bloc.state.actionStatus, OnlineIdActionStatus.success);
      expect(remote.payloads.single['ActionType'], 3);
    });
  });

  group('AppValidators.handphoneNo (old ConstantsUtils)', () {
    test('accepts 7-20 digits with an optional +', () {
      expect(AppValidators.handphoneNo('+6281234567'), isNull);
      expect(AppValidators.handphoneNo('0812345'), isNull);
    });

    test('rejects empty, short, spaced or dashed numbers', () {
      expect(AppValidators.handphoneNo(''), 'Handphone No is required');
      expect(AppValidators.handphoneNo('081234'), isNotNull);
      expect(AppValidators.handphoneNo('0812 3456 789'), isNotNull);
      expect(AppValidators.handphoneNo('0812-3456-789'), isNotNull);
    });
  });
}

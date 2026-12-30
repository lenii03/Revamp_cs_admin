import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartz/dartz.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/core/utils/app_date_formatter.dart';
import 'package:el_csadmin/data/local/app_preferences_store.dart';
import 'package:el_csadmin/data/local/auth_session_store.dart';
import 'package:el_csadmin/data/local/legacy_storage_migrator.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user.dart';
import 'package:el_csadmin/features/online/online_id/domain/entities/online_user_query.dart';
import 'package:el_csadmin/features/online/online_id/domain/repositories/online_id_repository.dart';
import 'package:el_csadmin/features/online/online_id/domain/usecases/online_id_usecases.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_bloc.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_event.dart';
import 'package:el_csadmin/features/online/online_id/presentation/bloc/online_id_state.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/datasources/send_email_remote_data_source.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/models/send_email_forgot_model.dart';
import 'package:el_csadmin/features/user_communication/send_email/data/repositories/send_email_queue_repository.dart';
import 'package:el_csadmin/features/user_communication/send_email/domain/entities/forgot_email_request.dart';
import 'package:el_csadmin/features/user_communication/send_email/domain/repositories/send_email_repository.dart';
import 'package:el_csadmin/features/user_communication/send_email/domain/usecases/send_email_usecases.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_bloc.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_event.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/bloc/send_email_state.dart';
import 'package:el_csadmin/features/user_communication/send_email/presentation/widgets/send_email_forgot_table_widget.dart';
import 'package:encrypt/encrypt.dart';
import 'package:flutter/material.dart' hide Key;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSession {
  _FakeSession({String loginId = 'cs1'}) {
    authStore.setLoginId(loginId);
  }

  final AppPreferencesStore preferencesStore = AppPreferencesStore();
  final AuthSessionStore authStore = AuthSessionStore();
}

class _FakeRemote implements SendEmailRemoteDataSource {
  final calls = <(String, int, String)>[];
  Object? error;

  @override
  Future<void> sendForgotEmail({
    required String loginId,
    required int actionType,
    required String csLoginId,
  }) async {
    calls.add((loginId, actionType, csLoginId));
    if (error != null) throw error!;
  }
}

class _FakeRepository implements SendEmailRepository {
  List<ForgotEmailRequest> items = const [];
  final sends = <String>[];
  final queued = <ForgotEmailRequest>[];
  final submitted = <String>[];
  String? sendError;
  Completer<void>? gate;

  @override
  Future<Either<String, List<ForgotEmailRequest>>> fetchRequests() async =>
      Right(items);

  @override
  Future<Either<String, List<ForgotEmailRequest>>> clearPending() async {
    items = items.where((item) => item.status != 1).toList();
    return Right(items);
  }

  @override
  Future<Either<String, List<ForgotEmailRequest>>> sendEmail(
    ForgotEmailRequest request,
  ) async {
    sends.add(request.key);
    await gate?.future;
    if (sendError != null) return Left(sendError!);
    return Right(items);
  }

  @override
  Future<Either<String, Unit>> enqueue(ForgotEmailRequest request) async {
    queued.add(request);
    return const Right(unit);
  }

  @override
  Future<Either<String, Unit>> markEmailSent(String requestKey) async {
    submitted.add(requestKey);
    return const Right(unit);
  }
}

class _FakeOnlineRepository implements OnlineIdRepository {
  final resets = <Map<String, dynamic>>[];
  String? resetError;

  @override
  Future<Either<String, String>> resetPasswordOrPin(
    Map<String, dynamic> payload,
  ) async {
    resets.add(payload);
    if (resetError != null) return Left(resetError!);
    return const Right('ok');
  }

  @override
  Future<Either<String, PaginatedResult<OnlineUser>>> fetchOnlineIds(
    OnlineUserQuery query,
  ) async => Right(
    PaginatedResult.empty(currentPage: query.page, perPage: query.size),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ForgotEmailRequest _pending(
  String loginId, {
  int actionType = 1,
  int at = 1000,
}) => ForgotEmailRequest(
  id: at,
  actionType: actionType,
  loginId: loginId,
  email: '$loginId@mail.com',
  loginType: 1,
  status: 1,
  createDate: at,
  requestId: 'req-$loginId-$at',
);

SendEmailForgotBloc _bloc(_FakeRepository repository) => SendEmailForgotBloc(
  getRequests: GetForgotEmailRequestsUseCase(repository),
  clearPending: ClearPendingForgotEmailsUseCase(repository),
  sendEmail: SendForgotEmailUseCase(repository),
);

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  late Directory profile;

  setUp(() {
    // The queue also reads the old app's file: never point it at the real one.
    profile = Directory.systemTemp.createTempSync('send_email_test');
  });

  tearDown(() => profile.deleteSync(recursive: true));

  SendEmailQueueRepository queue(_FakeSession session, [_FakeRemote? remote]) =>
      SendEmailQueueRepository(
        session.preferencesStore,
        session.authStore,
        remoteDataSource: remote,
        userProfile: profile.path,
      );

  Future<List<ForgotEmailRequest>> requests(SendEmailRepository repository) =>
      repository.fetchRequests().then(
        (result) => result.getOrElse(() => throw StateError('load failed')),
      );

  group('ForgotEmailRequest', () {
    test('labels follow the old app', () {
      expect(_pending('A', actionType: 0).actionLabel, 'Password');
      expect(_pending('A').actionLabel, 'PIN');
      expect(_pending('A', actionType: 9).actionLabel, 'none');
      expect(_pending('A').statusLabel, 'Pending');
    });

    test('status 2 is Email Send, also for rows without a Send Date', () {
      const item = ForgotEmailRequest(
        id: 1,
        actionType: 1,
        loginId: 'A',
        email: '',
        loginType: 1,
        status: 2,
        createDate: 1,
      );
      expect(item.statusLabel, 'Email Send');
    });

    test('dates use the old format', () {
      expect(AppDateFormatter.millisToDayMonthYear(0), 'N/A');
      expect(
        AppDateFormatter.millisToDayMonthYear(
          DateTime(2026, 1, 2).millisecondsSinceEpoch,
        ),
        '02-01-2026',
      );
    });
  });

  group('SendEmailForgotModel', () {
    test('reads the old app JSON and keeps its dates', () {
      final item = SendEmailForgotModel.fromJson({
        'id': 7,
        'createDate': 100,
        'sendDate': 200,
        'actionType': 0,
        'loginId': 'A',
        'email': 'a@mail.com',
        'loginType': 2,
        'status': 2,
      });
      expect(item.toEntity().statusLabel, 'Email Send');
      expect(item.toEntity().key, '7:A:0');
      expect(item.toJson()['createDate'], 100);
      expect(item.toJson()['sendDate'], 200);
    });

    test('reads queues saved before createDate existed', () {
      final at = DateTime(2026, 3, 4);
      final item = SendEmailForgotModel.fromJson({
        'createdAt': at.toIso8601String(),
        'actionType': 1,
        'loginId': 'A',
        'status': 1,
        'requestId': 'r1',
        'source': 'new',
      });
      expect(item.createDate, at.millisecondsSinceEpoch);
      expect(item.key, 'r1');
    });
  });

  group('SendEmailQueueRepository', () {
    test('lists the newest request first', () async {
      final repository = queue(_FakeSession());
      await repository.enqueue(_pending('old', at: 100));
      await repository.enqueue(_pending('new', at: 200));
      expect((await requests(repository)).map((e) => e.loginId), [
        'new',
        'old',
      ]);
    });

    test('an accepted reset shows Email Send with a Send Date', () async {
      final repository = queue(_FakeSession());
      final request = _pending('A');
      await repository.enqueue(request);
      await repository.markEmailSent(request.key);

      final item = (await requests(repository)).single;
      expect(item.statusLabel, 'Email Send');
      expect(item.sendDate, greaterThan(0));
    });

    test('sending posts the old payload and marks the row sent', () async {
      final remote = _FakeRemote();
      final repository = queue(_FakeSession(), remote);
      final request = _pending('A', actionType: 0);
      await repository.enqueue(request);

      final result = await repository.sendEmail(request);

      expect(remote.calls, [('A', 0, 'cs1')]);
      final item = result.getOrElse(() => const []).single;
      expect(item.statusLabel, 'Email Send');
      expect(item.sendDate, greaterThan(0));
    });

    test('a failed send leaves the row Pending', () async {
      final remote = _FakeRemote()..error = Exception('server down');
      final repository = queue(_FakeSession(), remote);
      final request = _pending('A');
      await repository.enqueue(request);

      final result = await repository.sendEmail(request);

      expect(
        result,
        const Left<String, List<ForgotEmailRequest>>('server down'),
      );
      expect((await requests(repository)).single.status, 1);
    });

    test('does not call the server when the session is gone', () async {
      final remote = _FakeRemote();
      final repository = queue(_FakeSession(loginId: ''), remote);
      final result = await repository.sendEmail(_pending('A'));
      expect(result.isLeft(), isTrue);
      expect(remote.calls, isEmpty);
    });

    test('clear pending keeps finished rows', () async {
      final repository = queue(_FakeSession());
      final done = _pending('done', at: 100);
      await repository.enqueue(done);
      await repository.markEmailSent(done.key);
      await repository.enqueue(_pending('waiting', at: 200));

      final result = await repository.clearPending();
      expect(result.getOrElse(() => const []).single.loginId, 'done');
    });
  });

  group('old app queue file', () {
    const storage = 'CS_ADMIN';
    final encrypter = Encrypter(
      AES(
        Key.fromUtf8(
          'R4PxiU3h8YoIRqVowBXm36ZcCeNeZ4s1${storage}qVowBXm36ZcCe'.substring(
            0,
            32,
          ),
        ),
      ),
    );
    final iv = IV.fromUtf8('1234567890123456');

    File legacyFile() => File('${profile.path}\\Documents\\$storage.gs');

    void writeLegacy(List<Map<String, dynamic>> rows) {
      legacyFile()
        ..createSync(recursive: true)
        ..writeAsStringSync(
          jsonEncode({
            encrypter
            .encrypt(LegacyStorageMigrator.legacyForgotEmailQueueKey, iv: iv)
            .base64: encrypter
                .encrypt(
                  jsonEncode({'ListEmailForgotPINAndPassword': rows}),
                  iv: iv,
                )
                .base64,
          }),
        );
    }

    List<dynamic> readLegacy() {
      final raw = jsonDecode(legacyFile().readAsStringSync()) as Map;
      final decoded = jsonDecode(
        encrypter.decrypt(
          Encrypted.fromBase64(raw.values.single as String),
          iv: iv,
        ),
      );
      return decoded['ListEmailForgotPINAndPassword'] as List<dynamic>;
    }

    Map<String, dynamic> row(int id, {int status = 1, int sendDate = 0}) => {
      'id': id,
      'createDate': id,
      'sendDate': sendDate,
      'actionType': 1,
      'loginId': 'A',
      'email': 'a@mail.com',
      'loginType': 1,
      'status': status,
    };

    test('two requests of one user keep their own status and dates', () async {
      writeLegacy([row(100, status: 2, sendDate: 150), row(200)]);
      final repository = queue(_FakeSession());
      final first = await requests(repository);
      final second = await requests(repository);

      for (final items in [first, second]) {
        expect(items.map((e) => e.id), [200, 100]);
        expect(items[0].status, 1);
        expect(items[1].statusLabel, 'Email Send');
        expect(items[1].sendDate, 150);
      }
    });

    test('sending updates the same row, without a duplicate', () async {
      writeLegacy([row(100), row(200)]);
      final remote = _FakeRemote();
      final repository = queue(_FakeSession(), remote);
      final target = (await requests(
        repository,
      )).firstWhere((item) => item.id == 100);

      await repository.sendEmail(target);

      final rows = readLegacy();
      expect(rows, hasLength(2));
      final updated = rows.firstWhere((value) => value['id'] == 100) as Map;
      expect(updated['status'], 2);
      expect(updated['sendDate'], greaterThan(0));
      expect(
        (rows.firstWhere((value) => value['id'] == 200) as Map)['status'],
        1,
      );
    });
  });

  group('SendEmailForgotBloc', () {
    test('loads requests', () async {
      final repository = _FakeRepository()..items = [_pending('A')];
      final bloc = _bloc(repository)..add(const FetchSendEmailData());
      await _settle();
      expect(bloc.state.status, SendEmailForgotStatus.success);
      expect(bloc.state.pendingCount, 1);
      await bloc.close();
    });

    test('a failed send keeps the list and exposes the message', () async {
      final repository = _FakeRepository()
        ..items = [_pending('A')]
        ..sendError = 'denied';
      final bloc = _bloc(repository)..add(const FetchSendEmailData());
      await _settle();

      bloc.add(SendForgotEmail(_pending('A')));
      await _settle();

      expect(bloc.state.actionStatus, SendEmailForgotActionStatus.failure);
      expect(bloc.state.actionMessage, 'denied');
      expect(bloc.state.dataList, hasLength(1));
      await bloc.close();
    });

    test('a double click sends once, a sent row never sends', () async {
      final repository = _FakeRepository()..gate = Completer<void>();
      final bloc = _bloc(repository)
        ..add(SendForgotEmail(_pending('A')))
        ..add(SendForgotEmail(_pending('A')));
      await _settle();
      repository.gate!.complete();
      await _settle();
      expect(repository.sends, hasLength(1));

      bloc.add(
        const SendForgotEmail(
          ForgotEmailRequest(
            id: 1,
            actionType: 1,
            loginId: 'B',
            email: '',
            loginType: 1,
            status: 2,
            createDate: 1,
          ),
        ),
      );
      await _settle();
      expect(repository.sends, hasLength(1));
      await bloc.close();
    });
  });

  group('Online Id reset', () {
    OnlineIdBloc onlineBloc(
      _FakeOnlineRepository online,
      _FakeRepository repository,
    ) => OnlineIdBloc(
      getOnlineIds: GetOnlineIdsUseCase(online),
      getSuggestions: GetOnlineUserSuggestionsUseCase(online),
      saveOnlineId: SaveOnlineIdUseCase(online),
      saveOnlineUser: SaveOnlineUserUseCase(online),
      deleteOnlineUser: DeleteOnlineUserUseCase(online),
      resetOnlineId: ResetOnlineIdUseCase(online),
      updateStatus: UpdateOnlineUserStatusUseCase(online),
      sendOpeningEmail: SendOnlineUserOpeningEmailUseCase(online),
      authSessionStore: _FakeSession().authStore,
      queueRepository: repository,
    );

    test('queues the request, then marks it submitted', () async {
      final online = _FakeOnlineRepository();
      final repository = _FakeRepository();
      final bloc = onlineBloc(online, repository)
        ..add(const ResetOnlineId(loginId: 'A', resetType: 'pin'));
      await _settle();

      expect(repository.queued.single.actionType, 1);
      expect(online.resets.single['ModifiedBy'], 'cs1');
      expect(repository.submitted.single, repository.queued.single.key);
      // The page shows Success from this (the old app showed a popup).
      expect(bloc.state.action, OnlineIdAction.resetPin);
      expect(bloc.state.actionStatus, OnlineIdActionStatus.success);
      expect(bloc.state.actionTarget, 'A');
      await bloc.close();
    });

    test('a failed reset stays Pending so it can be sent later', () async {
      final online = _FakeOnlineRepository()..resetError = 'denied';
      final repository = _FakeRepository();
      final bloc = onlineBloc(online, repository)
        ..add(const ResetOnlineId(loginId: 'A', resetType: 'password'));
      await _settle();

      expect(repository.queued.single.actionType, 0);
      expect(repository.submitted, isEmpty);
      expect(bloc.state.action, OnlineIdAction.resetPassword);
      expect(bloc.state.actionStatus, OnlineIdActionStatus.failure);
      expect(bloc.state.actionMessage, contains('denied'));
      await bloc.close();
    });
  });

  group('SendEmailForgotTableWidget', () {
    late _FakeRepository repository;
    late SendEmailForgotBloc bloc;

    Future<void> pump(
      WidgetTester tester,
      List<ForgotEmailRequest> data,
    ) async {
      repository = _FakeRepository();
      bloc = _bloc(repository);
      addTearDown(bloc.close);
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider.value(
              value: bloc,
              child: SendEmailForgotTableWidget(dataList: data),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Future<void> doubleTap(WidgetTester tester, String text) async {
      await tester.tap(find.text(text));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    testWidgets('double clicking a Pending row asks, then sends', (
      tester,
    ) async {
      await pump(tester, [_pending('A')]);
      await doubleTap(tester, 'A');

      expect(find.text('Send Email Forgot PIN'), findsOneWidget);
      await tester.tap(find.text('Send'));
      await tester.pumpAndSettle();
      expect(repository.sends, ['req-A-1000']);
    });

    testWidgets('double clicking a sent row does nothing', (tester) async {
      await pump(tester, const [
        ForgotEmailRequest(
          id: 1,
          actionType: 1,
          loginId: 'B',
          email: 'b@mail.com',
          loginType: 1,
          status: 2,
          createDate: 1,
        ),
      ]);
      await doubleTap(tester, 'B');

      expect(find.text('Send Email Forgot PIN'), findsNothing);
      expect(find.text('Email Send'), findsOneWidget);
    });
  });
}

import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/data/local/session_service.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/data/remote/dio_exception.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/data/datasources/approve_opening_remote_data_source.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/data/models/approve_opening_account_model.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/data/repositories/approve_opening_repository_impl.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/domain/entities/opening_account.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/domain/entities/opening_account_query.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/domain/entities/opening_account_suggestion.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/domain/repositories/approve_opening_repository.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/domain/usecases/approve_opening_usecases.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/presentation/bloc/approve_opening_bloc.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/presentation/bloc/approve_opening_event.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/presentation/bloc/opening_account_picker_cubit.dart';
import 'package:el_csadmin/features/user_communication/approve_opening/presentation/widgets/approve_opening_account_dialog.dart';
import 'package:el_csadmin/injector.dart';
import 'package:el_csadmin/shared/widgets/app_data_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

OpeningAccount _account(int i) => OpeningAccount(
  loginId: 'L$i',
  custId: 'C$i',
  name: 'Name $i',
  email: 'u$i@mail.com',
);

class _FakeRepository implements ApproveOpeningRepository {
  final queries = <OpeningAccountQuery>[];
  final sent = <OpeningAccount>[];
  final failFor = <String, String>{};
  int totalItems = 70;
  String? fetchError;
  String? suggestionsError;
  Completer<void>? gate;

  @override
  Future<Either<String, PaginatedResult<OpeningAccount>>> fetchAccounts(
    OpeningAccountQuery query,
  ) async {
    queries.add(query);
    if (fetchError != null) return Left(fetchError!);
    final start = (query.page - 1) * query.size;
    final count = (totalItems - start).clamp(0, query.size);
    return Right(
      PaginatedResult(
        items: List.generate(count, (i) => _account(start + i)),
        currentPage: query.page,
        perPage: query.size,
        totalItems: totalItems,
        totalPages: (totalItems / query.size).ceil(),
      ),
    );
  }

  @override
  Future<Either<String, List<OpeningAccountSuggestion>>>
  fetchSuggestions() async => suggestionsError != null
      ? Left(suggestionsError!)
      : const Right([OpeningAccountSuggestion(custId: 'C1', loginId: 'L1')]);

  @override
  Future<Either<String, Unit>> sendEmail(OpeningAccount account) async {
    await gate?.future;
    final error = failFor[account.custId];
    if (error != null) return Left(error);
    sent.add(account);
    return const Right(unit);
  }
}

class _FakeClient implements DioClient {
  final gets = <(String, Map<String, dynamic>?)>[];
  final posts = <(String, Object?)>[];
  dynamic body = const <String, dynamic>{};
  Object? error;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    final path = invocation.positionalArguments.first as String;
    if (error != null) return Future<Response<dynamic>>.error(error!);
    if (invocation.memberName == #post) {
      posts.add((path, invocation.namedArguments[#data]));
    } else {
      gets.add((
        path,
        invocation.namedArguments[#queryParameters] as Map<String, dynamic>?,
      ));
    }
    return Future<Response<dynamic>>.value(
      Response<dynamic>(
        requestOptions: RequestOptions(path: path),
        statusCode: 200,
        data: body,
      ),
    );
  }
}

class _FakeDataSource implements ApproveOpeningRemoteDataSource {
  Map<String, dynamic>? payload;

  @override
  Future<void> sendEmail(Map<String, dynamic> payload) async {
    this.payload = payload;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSession implements SessionService {
  _FakeSession(this.loginId);
  final String loginId;

  @override
  String read(String key) => loginId;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

DioExceptions _serverError(int statusCode, String message) =>
    DioExceptions.fromDioError(
      DioException(
        requestOptions: RequestOptions(path: ''),
        type: DioExceptionType.badResponse,
        response: Response(
          requestOptions: RequestOptions(path: ''),
          statusCode: statusCode,
          data: {'message': message},
        ),
      ),
    );

ApproveOpeningBloc _bloc(_FakeRepository repository) =>
    ApproveOpeningBloc(sendEmail: SendOpeningAccountEmailUseCase(repository));

OpeningAccountPickerCubit _cubit(_FakeRepository repository) =>
    OpeningAccountPickerCubit(
      getAccounts: GetOpeningAccountsUseCase(repository),
      getSuggestions: GetOpeningAccountSuggestionsUseCase(repository),
    );

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  group('search parsing', () {
    test('a suggestion fills account id and login id', () {
      final query = OpeningAccountQuery.fromSearch(
        'C-1 - L - 2',
        page: 1,
        size: 30,
      );
      expect(query.custId, 'C-1');
      expect(query.loginId, 'L - 2');
    });

    test('plain text is an account id', () {
      final query = OpeningAccountQuery.fromSearch(' C1 ', page: 1, size: 30);
      expect(query.custId, 'C1');
      expect(query.loginId, '');
    });

    test('suggestions match on either field', () {
      const suggestion = OpeningAccountSuggestion(custId: 'C1', loginId: 'Ab');
      expect(suggestion.label, 'C1 - Ab');
      expect(suggestion.matches('c1'), isTrue);
      expect(suggestion.matches('ab'), isTrue);
      expect(suggestion.matches('c1 - a'), isTrue);
      expect(suggestion.matches('c1 - x'), isFalse);
      expect(suggestion.matches(''), isFalse);
    });
  });

  test('model reads the API fields', () {
    final account = ApproveOpeningAccountModel.fromMap({
      'LoginId': 'L1',
      'CustId': 'C1',
      'KSEIID': 'K1',
      'RDNAccount': 'R1',
      'RDNBank': 'B1',
      'Email': null,
    }).toEntity();
    expect(account.kseiId, 'K1');
    expect(account.rdnAccount, 'R1');
    expect(account.rdnBank, 'B1');
    expect(account.email, '');
  });

  group('ApproveOpeningRemoteDataSourceImpl', () {
    test('sends the old list parameters and reads the pagination', () async {
      final client = _FakeClient()
        ..body = {
          'data': [
            {'LoginId': 'L1', 'CustId': 'C1'},
          ],
          'pagination': {
            'current_page': 2,
            'per_page': 30,
            'total_items': 31,
            'total_pages': 2,
          },
        };
      final result = await ApproveOpeningRemoteDataSourceImpl(
        client,
      ).fetchAccounts(const OpeningAccountQuery(page: 2, size: 30));

      expect(client.gets.single.$2, {
        'page': 2,
        'size': 30,
        'custId': '',
        'loginId': '',
      });
      expect(result.items.single.custId, 'C1');
      expect(result.totalPages, 2);
    });

    test('"No data available" is an empty result', () async {
      final client = _FakeClient()
        ..error = _serverError(404, 'No data available');
      final source = ApproveOpeningRemoteDataSourceImpl(client);
      final result = await source.fetchAccounts(
        const OpeningAccountQuery(page: 1, size: 30),
      );
      expect(result.items, isEmpty);
      expect(await source.fetchSuggestions(), isEmpty);
    });

    test('other server errors are not hidden', () {
      final client = _FakeClient()..error = _serverError(500, 'boom');
      expect(
        ApproveOpeningRemoteDataSourceImpl(
          client,
        ).fetchAccounts(const OpeningAccountQuery(page: 1, size: 30)),
        throwsA(isA<DioExceptions>()),
      );
    });
  });

  group('ApproveOpeningRepositoryImpl.sendEmail', () {
    test('sends the old payload', () async {
      final source = _FakeDataSource();
      await ApproveOpeningRepositoryImpl(
        source,
        _FakeSession('cs1'),
      ).sendEmail(_account(1));
      expect(source.payload, {
        'LoginId': 'L1',
        'CustId': 'C1',
        'CSLoginId': 'cs1',
      });
    });

    test('does not call the server when the session is gone', () async {
      final source = _FakeDataSource();
      final result = await ApproveOpeningRepositoryImpl(
        source,
        _FakeSession(''),
      ).sendEmail(_account(1));
      expect(result.isLeft(), isTrue);
      expect(source.payload, isNull);
    });
  });

  group('ApproveOpeningBloc', () {
    Future<ApproveOpeningBloc> staged(
      _FakeRepository repository,
      int count,
    ) async {
      final bloc = _bloc(repository);
      for (var i = 0; i < count; i++) {
        bloc.add(AddToStaging(_account(i)));
      }
      await _settle();
      return bloc;
    }

    test('the same login and account can only be added once', () async {
      final bloc = await staged(_FakeRepository(), 2);
      bloc.add(AddToStaging(_account(1)));
      await _settle();
      expect(bloc.state.staged, hasLength(2));
      expect(bloc.state.isStaged(_account(1)), isTrue);
      await bloc.close();
    });

    test('remove and clear', () async {
      final bloc = await staged(_FakeRepository(), 3);
      bloc
        ..add(SelectStagedAccount(_account(1)))
        ..add(const RemoveSelectedAccount());
      await _settle();
      expect(bloc.state.staged.map((e) => e.custId), ['C0', 'C2']);
      expect(bloc.state.selected, isNull);

      bloc.add(const ClearStaging());
      await _settle();
      expect(bloc.state.staged, isEmpty);
      await bloc.close();
    });

    test('a sent email leaves the list with the old text', () async {
      final repository = _FakeRepository();
      final bloc = await staged(repository, 2);
      bloc
        ..add(SelectStagedAccount(_account(0)))
        ..add(const SendEmailToSelected());
      await _settle();

      expect(repository.sent, [_account(0)]);
      expect(bloc.state.staged, [_account(1)]);
      expect(bloc.state.selected, isNull);
      expect(bloc.state.notice, 'Sending email success');
      expect(bloc.state.noticeIsError, isFalse);
      expect(bloc.state.isSending, isFalse);
      await bloc.close();
    });

    test('a failed email stays selected with the server message', () async {
      final repository = _FakeRepository()..failFor['C0'] = 'denied';
      final bloc = await staged(repository, 1);
      bloc
        ..add(SelectStagedAccount(_account(0)))
        ..add(const SendEmailToSelected());
      await _settle();

      expect(bloc.state.staged, hasLength(1));
      expect(bloc.state.selected, _account(0));
      expect(bloc.state.notice, 'Sending email Failed \n denied');
      expect(bloc.state.noticeIsError, isTrue);
      await bloc.close();
    });

    test('send all sends at most 10 and keeps the rest', () async {
      final repository = _FakeRepository();
      final bloc = await staged(repository, 12);
      final notices = <int>[];
      final subscription = bloc.stream.listen((s) => notices.add(s.noticeId));

      bloc.add(const SendEmailToAll());
      await _settle();

      expect(repository.sent, hasLength(10));
      expect(bloc.state.staged.map((e) => e.custId), ['C10', 'C11']);
      expect(
        bloc.state.notice,
        'If an email has been deleted from the table, then the email was successfully sent',
      );
      expect(notices.last, 1);
      await subscription.cancel();
      await bloc.close();
    });

    test('send all keeps failures and names them', () async {
      final repository = _FakeRepository()..failFor['C1'] = 'denied';
      final bloc = await staged(repository, 2);

      bloc.add(const SendEmailToAll());
      await _settle();

      expect(bloc.state.staged, [_account(1)]);
      expect(bloc.state.noticeIsError, isTrue);
      expect(
        bloc.state.notice,
        contains('AccountId : C1 - LoginId : L1 Failed \n denied'),
      );
      expect(bloc.state.isSending, isFalse);
      await bloc.close();
    });

    test('nothing can change or send while sending', () async {
      final repository = _FakeRepository()..gate = Completer<void>();
      final bloc = await staged(repository, 2);
      bloc
        ..add(const SendEmailToAll())
        ..add(const SendEmailToAll())
        ..add(const ClearStaging());
      await _settle();
      expect(bloc.state.isSending, isTrue);
      expect(bloc.state.staged, hasLength(2));

      repository.gate!.complete();
      await _settle();
      expect(repository.sent, hasLength(2));
      await bloc.close();
    });
  });

  group('OpeningAccountPickerCubit', () {
    test('loads from the server and selects the first row', () async {
      final repository = _FakeRepository();
      final cubit = _cubit(repository);
      await cubit.load();

      expect(cubit.state.items, hasLength(30));
      expect(cubit.state.totalPages, 3);
      expect(cubit.state.selected, _account(0));

      await cubit.changePage(3);
      expect(cubit.state.page, 3);
      expect(cubit.state.items, hasLength(10));
      expect(cubit.state.selected, _account(60));
      await cubit.close();
    });

    test('search restarts at page 1 with the parsed filters', () async {
      final repository = _FakeRepository();
      final cubit = _cubit(repository);
      await cubit.load(page: 2);
      await cubit.search('C1 - L1');
      expect(
        repository.queries.last,
        const OpeningAccountQuery(
          page: 1,
          size: 30,
          custId: 'C1',
          loginId: 'L1',
        ),
      );
      await cubit.close();
    });

    test('an old response never replaces a newer one', () async {
      final repository = _FakeRepository();
      final cubit = _cubit(repository);
      final first = cubit.load(page: 3);
      final second = cubit.load();
      await Future.wait([first, second]);
      expect(cubit.state.page, 1);
      await cubit.close();
    });

    test('a failed load exposes the error and clears the selection', () async {
      final repository = _FakeRepository();
      final cubit = _cubit(repository);
      await cubit.load();

      repository.fetchError = 'server error';
      await cubit.load();
      expect(cubit.state.errorMessage, 'server error');
      expect(cubit.state.selected, isNull);
      await cubit.close();
    });

    test('loads suggestions', () async {
      final cubit = _cubit(_FakeRepository());
      await cubit.loadSuggestions();
      expect(cubit.state.suggestions.single.label, 'C1 - L1');
      await cubit.close();
    });

    test('reload retries the accounts and the failed suggestions', () async {
      final repository = _FakeRepository()
        ..fetchError = 'timeout'
        ..suggestionsError = 'timeout';
      final cubit = _cubit(repository);
      await cubit.load();
      await cubit.loadSuggestions();
      expect(cubit.state.errorMessage, 'timeout');
      expect(cubit.state.suggestions, isEmpty);

      repository
        ..fetchError = null
        ..suggestionsError = null;
      await cubit.reload();

      expect(cubit.state.errorMessage, isEmpty);
      expect(cubit.state.items, isNotEmpty);
      expect(cubit.state.suggestions.single.label, 'C1 - L1');
      await cubit.close();
    });
  });

  group('AddOpeningAccountDialog', () {
    late _FakeRepository repository;
    late ApproveOpeningBloc bloc;

    setUp(() {
      repository = _FakeRepository()..totalItems = 3;
      locator.registerFactory<OpeningAccountPickerCubit>(
        () => _cubit(repository),
      );
    });

    tearDown(() => locator.unregister<OpeningAccountPickerCubit>());

    Future<void> open(WidgetTester tester) async {
      bloc = _bloc(repository);
      addTearDown(bloc.close);
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: bloc,
            child: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => showAddOpeningAccountDialog(context),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    Finder addButton() => find.widgetWithText(ElevatedButton, 'Add');

    testWidgets('Add takes the first row and the dialog stays open', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('L0'), findsOneWidget);

      await tester.tap(addButton());
      await tester.pump();
      await tester.pump();

      expect(bloc.state.staged, [_account(0)]);
      expect(find.text('Add Opening Account'), findsOneWidget);
    });

    testWidgets('adding the same account twice shows the old warning', (
      tester,
    ) async {
      await open(tester);

      await tester.tap(addButton());
      await tester.pump();
      await tester.pump();
      await tester.tap(addButton());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Selected Login Id and Account Id exist!'),
        findsOneWidget,
      );
      expect(bloc.state.staged, hasLength(1));
    });

    testWidgets('only the Add dialog highlights its first row', (tester) async {
      await open(tester);
      expect(
        tester.widget<AppDataGrid>(find.byType(AppDataGrid)).autoSelectFirstRow,
        isTrue,
      );
    });

    testWidgets('a tapped row is the one that gets added', (tester) async {
      await open(tester);

      await tester.tap(find.text('L2'));
      await tester.pump();
      await tester.tap(addButton());
      await tester.pump();
      await tester.pump();

      expect(bloc.state.staged, [_account(2)]);
    });
  });
}

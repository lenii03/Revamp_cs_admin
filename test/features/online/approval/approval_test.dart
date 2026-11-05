import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/core/utils/app_date_formatter.dart';
import 'package:el_csadmin/data/local/session_service.dart';
import 'package:el_csadmin/data/remote/dio_client.dart';
import 'package:el_csadmin/data/remote/dio_exception.dart';
import 'package:el_csadmin/features/online/approval/data/datasources/approval_remote_data_source.dart';
import 'package:el_csadmin/features/online/approval/data/models/approval_screen_model.dart';
import 'package:el_csadmin/features/online/approval/data/models/link_account_model.dart';
import 'package:el_csadmin/features/online/approval/data/repositories/approval_repository_impl.dart';
import 'package:el_csadmin/features/online/approval/domain/entities/approval_linked_account.dart';
import 'package:el_csadmin/features/online/approval/domain/entities/approval_query.dart';
import 'package:el_csadmin/features/online/approval/domain/entities/approval_request.dart';
import 'package:el_csadmin/features/online/approval/domain/entities/approval_suggestion.dart';
import 'package:el_csadmin/features/online/approval/domain/repositories/approval_repository.dart';
import 'package:el_csadmin/features/online/approval/domain/usecases/approval_usecases.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_bloc.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_event.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_linked_accounts_cubit.dart';
import 'package:el_csadmin/features/online/approval/presentation/bloc/approval_state.dart';
import 'package:el_csadmin/features/online/approval/presentation/widgets/approval_action_feedback.dart';
import 'package:el_csadmin/features/online/approval/presentation/widgets/approval_detail_dialog.dart';
import 'package:el_csadmin/features/online/approval/presentation/widgets/aproval_table_widgets.dart';
import 'package:el_csadmin/injector.dart';
import 'package:el_csadmin/shared/widgets/app_data_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trina_grid/trina_grid.dart';

ApprovalRequest _request(int id, {int status = 1, int actionType = 1}) =>
    ApprovalRequest(
      approvalId: id,
      actionType: actionType,
      status: status,
      loginId: 'U$id',
      email: 'u$id@mail.com',
      loginType: 1,
      permissions: 0,
    );

class _FakeRepository implements ApprovalRepository {
  final queries = <ApprovalQuery>[];
  final decisions = <(int, bool)>[];
  int totalItems = 70;
  String? fetchError;
  String? decisionError;
  String? linkedError;
  Completer<void>? decisionGate;

  /// Status the server reports from now on, as after a failed Approve.
  final statusById = <int, int>{};

  @override
  Future<Either<String, PaginatedResult<ApprovalRequest>>> fetchApprovals(
    ApprovalQuery query,
  ) async {
    queries.add(query);
    if (fetchError != null) return Left(fetchError!);
    final start = (query.page - 1) * query.size;
    final count = (totalItems - start).clamp(0, query.size);
    return Right(
      PaginatedResult(
        items: List.generate(
          count,
          (i) => _request(start + i, status: statusById[start + i] ?? 1),
        ),
        currentPage: query.page,
        perPage: query.size,
        totalItems: totalItems,
        totalPages: (totalItems / query.size).ceil(),
      ),
    );
  }

  @override
  Future<Either<String, List<ApprovalSuggestion>>> fetchSuggestions() async =>
      const Right([ApprovalSuggestion(loginId: 'U1', createdBy: 'cs1')]);

  @override
  Future<Either<String, String>> updateApprovalStatus(
    ApprovalRequest request, {
    required bool approve,
  }) async {
    decisions.add((request.approvalId, approve));
    await decisionGate?.future;
    if (decisionError != null) return Left(decisionError!);
    return const Right('ok');
  }

  @override
  Future<Either<String, List<ApprovalLinkedAccount>>> fetchLinkedAccounts(
    String loginId,
  ) async {
    if (linkedError != null) return Left(linkedError!);
    return const Right([]);
  }

  @override
  Future<Either<String, List<ApprovalNewLinkedAccount>>> fetchNewLinkedAccounts(
    int approvalId,
  ) async => const Right([
    ApprovalNewLinkedAccount(
      actionType: 2,
      accountId: 'A1',
      accountName: 'Name',
      createdDate: '',
      createdBy: 'cs1',
    ),
  ]);
}

class _FakeClient implements DioClient {
  final gets = <(String, Map<String, dynamic>?)>[];
  dynamic body = const <String, dynamic>{};
  Object? error;

  @override
  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    gets.add((path, queryParameters));
    if (error != null) throw error!;
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: body as T,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDataSource implements ApprovalRemoteDataSource {
  Map<String, dynamic>? payload;

  @override
  Future<void> updateApprovalStatus(Map<String, dynamic> payload) async {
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

ApprovalScreenBloc _bloc(_FakeRepository repository) => ApprovalScreenBloc(
  getApprovals: GetApprovalsUseCase(repository),
  getSuggestions: GetApprovalSuggestionsUseCase(repository),
  updateApprovalStatus: UpdateApprovalStatusUseCase(repository),
);

ApprovalLinkedAccountsCubit _cubit(_FakeRepository repository) =>
    ApprovalLinkedAccountsCubit(
      getLinkedAccounts: GetApprovalLinkedAccountsUseCase(repository),
      getNewLinkedAccounts: GetApprovalNewLinkedAccountsUseCase(repository),
    );

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  group('ApprovalScreenModel', () {
    test('parses numbers sent as text and keeps the original values', () {
      final request = ApprovalScreenModel.fromMap({
        'ApprovalId': '10500',
        'ActionType': 9,
        'Status': '1',
        'LoginId': 'R1534',
        'Email': null,
        'LoginType': '5',
        'Permissions': 33,
        'PhoneNumber': '0812',
        'SalesId': 'S1',
      }).toEntity();

      expect(request.approvalId, 10500);
      expect(request.actionType, 9);
      expect(request.actionLabel, 'Unknown');
      expect(request.isPending, isTrue);
      expect(request.email, '');
      expect(request.loginTypeLabel, 'CS Branch');
      expect(request.handphoneNo, '0812');
      expect(request.salesId, 'S1');
      expect(request.viewOnly, isTrue);
      expect(request.announcement, isTrue);
      expect(request.syariah, isFalse);
      expect(request.isNeverExpired, isTrue);
    });

    test('status labels follow the old app, 3 is not Rejected', () {
      String label(int status) => _request(1, status: status).statusLabel;
      expect(label(0), 'Rejected');
      expect(label(1), 'Pending');
      expect(label(2), 'Approved');
      expect(label(3), 'Unknown');
    });

    test('new linked accounts keep the action type and created by', () {
      final account = NewLinkAccountInfoModel.fromMap({
        'AccountId': 'A1',
        'AccountName': 'Name',
        'ActionType': 2,
        'Created': '2026-01-02T03:04:05',
        'CreatedBy': 'cs1',
      }).toEntity();

      expect(account.actionLabel, 'Unlink');
      expect(account.createdBy, 'cs1');
      expect(
        AppDateFormatter.toDayMonthShortYearMinute(account.createdDate),
        '02-01-26 03:04',
      );
    });
  });

  group('search parsing', () {
    test('a suggestion fills login id and created by', () {
      final query = ApprovalQuery.fromSearch('A-1 - cs - 2', page: 1, size: 30);
      expect(query.loginId, 'A-1');
      expect(query.createdBy, 'cs - 2');
    });

    test('plain text is a login id', () {
      final query = ApprovalQuery.fromSearch(' AB-1 ', page: 1, size: 30);
      expect(query.loginId, 'AB-1');
      expect(query.createdBy, '');
    });

    test('suggestions match on either field', () {
      const suggestion = ApprovalSuggestion(loginId: 'R15', createdBy: 'Dimas');
      expect(suggestion.matches('r1'), isTrue);
      expect(suggestion.matches('dim'), isTrue);
      expect(suggestion.matches('r15 - dim'), isTrue);
      expect(suggestion.matches('r15 - x'), isFalse);
      expect(suggestion.matches(''), isFalse);
    });
  });

  group('ApprovalRemoteDataSourceImpl', () {
    test('always sends every list parameter, -1 for Show All', () async {
      final client = _FakeClient();
      await ApprovalRemoteDataSourceImpl(
        client,
      ).fetchApprovals(const ApprovalQuery(page: 2, size: 50));

      expect(client.gets.single.$2, {
        'page': 2,
        'size': 50,
        'actionType': -1,
        'status': -1,
        'loginId': '',
        'createdBy': '',
      });
    });

    test('reads the server pagination', () async {
      final client = _FakeClient()
        ..body = {
          'data': [
            {'ApprovalId': 1, 'Status': 1},
          ],
          'pagination': {
            'current_page': 2,
            'per_page': 30,
            'total_items': 31,
            'total_pages': 2,
          },
        };
      final result = await ApprovalRemoteDataSourceImpl(
        client,
      ).fetchApprovals(const ApprovalQuery(page: 2, size: 30));

      expect(result.items.single.approvalId, 1);
      expect(result.totalItems, 31);
      expect(result.totalPages, 2);
    });

    test('"No data available" is an empty result, not an error', () async {
      final client = _FakeClient()
        ..error = _serverError(404, 'No data available');
      final source = ApprovalRemoteDataSourceImpl(client);

      final result = await source.fetchApprovals(
        const ApprovalQuery(page: 1, size: 30),
      );
      expect(result.items, isEmpty);
      expect(result.totalPages, 0);
      expect(await source.fetchLinkedAccounts('U1'), isEmpty);
      expect(await source.fetchNewLinkedAccounts(1), isEmpty);
    });

    test('other server errors are not hidden', () async {
      final client = _FakeClient()..error = _serverError(500, 'boom');
      final source = ApprovalRemoteDataSourceImpl(client);

      expect(source.fetchLinkedAccounts('U1'), throwsA(isA<DioExceptions>()));
      expect(source.fetchNewLinkedAccounts(1), throwsA(isA<DioExceptions>()));
    });
  });

  group('ApprovalRepositoryImpl.updateApprovalStatus', () {
    test('sends the old payload with the original action type', () async {
      final source = _FakeDataSource();
      final repository = ApprovalRepositoryImpl(source, _FakeSession('cs1'));

      await repository.updateApprovalStatus(
        _request(7, actionType: 9),
        approve: true,
      );
      expect(source.payload, {
        'ApprovalId': 7,
        'ApprovedBy': 'cs1',
        'Status': 2,
        'LoginId': 'U7',
        'Email': 'u7@mail.com',
        'ActionType': 9,
      });

      await repository.updateApprovalStatus(_request(7), approve: false);
      expect(source.payload!['Status'], 0);
    });

    test('fails without calling the server when the session is gone', () async {
      final source = _FakeDataSource();
      final result = await ApprovalRepositoryImpl(
        source,
        _FakeSession(''),
      ).updateApprovalStatus(_request(7), approve: true);

      expect(result.isLeft(), isTrue);
      expect(source.payload, isNull);
    });
  });

  group('ApprovalScreenBloc list', () {
    test('loads server pages with totals', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchApprovals());
      await _settle();

      expect(bloc.state.items, hasLength(30));
      expect(bloc.state.totalItems, 70);
      expect(bloc.state.totalPages, 3);

      bloc.add(const ChangeApprovalPage(3));
      await _settle();
      expect(bloc.state.page, 3);
      expect(bloc.state.items, hasLength(10));
      await bloc.close();
    });

    test('filters restart at page 1 and keep the other filters', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)
        ..add(const FetchApprovals(page: 2))
        ..add(const ApplyApprovalFilters(status: 1));
      await _settle();
      bloc.add(const ApplyApprovalFilters(query: 'U1 - cs1', actionType: 2));
      await _settle();

      expect(
        repository.queries.last,
        const ApprovalQuery(
          page: 1,
          size: 30,
          actionType: 2,
          status: 1,
          loginId: 'U1',
          createdBy: 'cs1',
        ),
      );
      await bloc.close();
    });

    test('a failed load exposes the error and Reload recovers', () async {
      final repository = _FakeRepository()..fetchError = 'server error';
      final bloc = _bloc(repository)..add(const FetchApprovals());
      await _settle();
      expect(bloc.state.hasError, isTrue);
      expect(bloc.state.errorMessage, 'server error');

      repository.fetchError = null;
      bloc.add(const FetchApprovals());
      await _settle();
      expect(bloc.state.hasError, isFalse);
      expect(bloc.state.items, isNotEmpty);
      await bloc.close();
    });

    test('a failed silent reload keeps the list', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchApprovals());
      await _settle();

      repository.fetchError = 'server error';
      bloc.add(const FetchApprovals(silent: true));
      await _settle();
      expect(bloc.state.hasError, isFalse);
      expect(bloc.state.items, hasLength(30));
      await bloc.close();
    });

    test('moves back when the page no longer exists', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchApprovals(page: 3));
      await _settle();

      repository.totalItems = 31;
      bloc.add(const FetchApprovals());
      await _settle();
      expect(bloc.state.page, 2);
      expect(bloc.state.items, hasLength(1));
      await bloc.close();
    });

    test('loads suggestions', () async {
      final bloc = _bloc(_FakeRepository())
        ..add(const LoadApprovalSuggestions());
      await _settle();
      expect(bloc.state.suggestions.single.label, 'U1 - cs1');
      await bloc.close();
    });
  });

  group('ApprovalScreenBloc decisions', () {
    test('approve reports success after the list is reloaded', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchApprovals(page: 2));
      await _settle();
      repository.totalItems = 69;

      bloc.add(ApproveApproval(_request(1)));
      await _settle();

      expect(repository.decisions, [(1, true)]);
      expect(bloc.state.actionStatus, ApprovalActionStatus.success);
      expect(bloc.state.action, ApprovalAction.approve);
      expect(bloc.state.actionTarget, 'U1');
      expect(bloc.state.page, 2);
      expect(bloc.state.totalItems, 69);
      expect(bloc.state.status, ApprovalStatus.success);
      await bloc.close();
    });

    test('failure keeps the list and exposes the server message', () async {
      final repository = _FakeRepository()..decisionError = 'denied';
      final bloc = _bloc(repository)..add(const FetchApprovals());
      await _settle();
      final fetches = repository.queries.length;

      bloc.add(RejectApproval(_request(1)));
      await _settle();

      expect(repository.decisions, [(1, false)]);
      expect(bloc.state.actionStatus, ApprovalActionStatus.failure);
      expect(bloc.state.actionMessage, 'denied');
      expect(bloc.state.items, hasLength(30));
      expect(repository.queries, hasLength(fetches + 1));
      await bloc.close();
    });

    test(
      'a failed decision shows what the server did to the request',
      () async {
        final repository = _FakeRepository()..decisionError = 'conflict';
        final bloc = _bloc(repository)..add(const FetchApprovals());
        await _settle();
        expect(bloc.state.items[1].statusLabel, 'Pending');

        repository.statusById[1] = 0;
        bloc.add(ApproveApproval(_request(1)));
        await _settle();

        expect(bloc.state.actionStatus, ApprovalActionStatus.failure);
        expect(bloc.state.actionMessage, 'conflict');
        expect(bloc.state.items[1].statusLabel, 'Rejected');
        await bloc.close();
      },
    );

    test('a saved decision with a failed reload is still a success', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchApprovals());
      await _settle();

      repository.fetchError = 'server error';
      bloc.add(ApproveApproval(_request(1)));
      await _settle();

      expect(bloc.state.actionStatus, ApprovalActionStatus.success);
      expect(bloc.state.refreshFailed, isTrue);
      expect(bloc.state.items, hasLength(30));
      await bloc.close();
    });

    test('a double click sends one decision', () async {
      final repository = _FakeRepository()..decisionGate = Completer<void>();
      final bloc = _bloc(repository)
        ..add(ApproveApproval(_request(1)))
        ..add(ApproveApproval(_request(1)))
        ..add(RejectApproval(_request(1)));
      await _settle();
      repository.decisionGate!.complete();
      await _settle();

      expect(repository.decisions, [(1, true)]);
      await bloc.close();
    });
  });

  group('ApprovalLinkedAccountsCubit', () {
    test('a failed table shows its error, the other one still loads', () async {
      final repository = _FakeRepository()..linkedError = 'linked failed';
      final cubit = _cubit(repository)
        ..loadLinked('U1')
        ..loadNewLinked(1);
      await _settle();

      expect(cubit.state.isLinkedLoading, isFalse);
      expect(cubit.state.linkedError, 'linked failed');
      expect(cubit.state.isNewLinkedLoading, isFalse);
      expect(cubit.state.newLinked.single.actionLabel, 'Unlink');

      repository.linkedError = null;
      await cubit.loadLinked('U1');
      expect(cubit.state.linkedError, '');
      await cubit.close();
    });
  });

  group('ApprovalDetailDialog', () {
    late _FakeRepository repository;
    late ApprovalScreenBloc bloc;

    setUp(() {
      repository = _FakeRepository();
      locator.registerFactory<ApprovalLinkedAccountsCubit>(
        () => _cubit(repository),
      );
    });

    tearDown(() async {
      await locator.unregister<ApprovalLinkedAccountsCubit>();
    });

    Future<void> pumpAndOpen(WidgetTester tester, ApprovalRequest item) async {
      bloc = _bloc(repository);
      tester.view.physicalSize = const Size(1400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider.value(
            value: bloc,
            child: BlocListener<ApprovalScreenBloc, ApprovalScreenState>(
              listenWhen: (previous, current) =>
                  previous.isActionInProgress && !current.isActionInProgress,
              listener: showApprovalActionResult,
              child: Builder(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showApprovalDetailDialog(context, item),
                    child: const Text('open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('finished requests have no Approve or Reject', (tester) async {
      await pumpAndOpen(tester, _request(1, status: 2));

      expect(find.text('Approved'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Approve'), findsNothing);
      expect(find.text('Reject'), findsNothing);
    });

    testWidgets('success closes the dialog and shows the old text', (
      tester,
    ) async {
      await pumpAndOpen(tester, _request(1));

      await tester.tap(find.text('Approve'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(repository.decisions, [(1, true)]);
      expect(find.text('Approve item success'), findsOneWidget);
      expect(find.text('Approval'), findsNothing);

      await tester.tap(find.text('OK'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Approve item success'), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('failure keeps the dialog open behind the popup', (
      tester,
    ) async {
      repository.decisionError = 'denied';
      await pumpAndOpen(tester, _request(1));

      await tester.tap(find.text('Reject'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Reject item failed denied'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Approval'), findsOneWidget);
      expect(find.text('Reject'), findsOneWidget);
    });

    testWidgets('closes when the failed request is no longer open', (
      tester,
    ) async {
      repository
        ..decisionError = 'conflict'
        ..statusById[1] = 0;
      await pumpAndOpen(tester, _request(1));

      await tester.tap(find.text('Approve'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.textContaining('Approve item failed'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Approval'), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });

    testWidgets('cannot be closed while the decision is running', (
      tester,
    ) async {
      repository.decisionGate = Completer<void>();
      await pumpAndOpen(tester, _request(1));

      await tester.tap(find.text('Approve'));
      await tester.pump();
      await tester.tap(find.text('Cancel'), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Approval'), findsOneWidget);

      repository.decisionGate!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Approval'), findsNothing);
    });
  });

  testWidgets('approval table fills a wide window and scrolls in a small one', (
    tester,
  ) async {
    Future<void> resize(double width) async {
      tester.view.physicalSize = Size(width, 900);
      await tester.pump();
      await tester.pump();
    }

    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _FakeRepository();
    final bloc = _bloc(repository)..add(const FetchApprovals());
    addTearDown(bloc.close);

    await resize(1920);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider.value(
            value: bloc,
            child: const ApprovalTableWidget(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    final grid = find.byType(TrinaGrid);
    double columnsWidth() => tester
        .widget<TrinaGrid>(grid)
        .columns
        .fold<double>(0, (sum, column) => sum + column.width);

    // 30 rows need the vertical scrollbar, which keeps its own 12px + borders.
    expect(columnsWidth(), closeTo(tester.getSize(grid).width, 20));

    await resize(900);
    expect(columnsWidth(), closeTo(1216, 1));

    await resize(1920);
    expect(columnsWidth(), closeTo(tester.getSize(grid).width, 20));

    repository.totalItems = 3;
    bloc.add(const FetchApprovals());
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(columnsWidth(), closeTo(tester.getSize(grid).width, 6));
  });

  testWidgets('AppDataGrid double tap reports the tapped row', (tester) async {
    TrinaRow? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AppDataGrid(
            columns: [
              TrinaColumn(
                title: 'Id',
                field: 'id',
                type: TrinaColumnType.text(),
                readOnly: true,
              ),
            ],
            rows: [
              TrinaRow(cells: {'id': TrinaCell(value: 'first')}),
              TrinaRow(cells: {'id': TrinaCell(value: 'second')}),
            ],
            onRowDoubleTap: (row) => tapped = row,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('second'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text('second'));
    await tester.pumpAndSettle();

    expect(tapped?.cells['id']?.value, 'second');
  });
}

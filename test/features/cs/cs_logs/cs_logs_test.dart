import 'package:dartz/dartz.dart';
import 'package:el_csadmin/core/entities/paginated_result.dart';
import 'package:el_csadmin/core/utils/app_date_formatter.dart';
import 'package:el_csadmin/features/cs/cs_logs/data/models/cs_log_model.dart';
import 'package:el_csadmin/features/cs/cs_logs/domain/entities/cs_log.dart';
import 'package:el_csadmin/features/cs/cs_logs/domain/entities/cs_log_query.dart';
import 'package:el_csadmin/features/cs/cs_logs/domain/entities/cs_log_type.dart';
import 'package:el_csadmin/features/cs/cs_logs/domain/entities/cs_login_suggestion.dart';
import 'package:el_csadmin/features/cs/cs_logs/domain/repositories/cs_logs_repository.dart';
import 'package:el_csadmin/features/cs/cs_logs/domain/usecases/get_cs_logs_usecase.dart';
import 'package:el_csadmin/features/cs/cs_logs/presentation/bloc/cs_logs_bloc.dart';
import 'package:el_csadmin/features/cs/cs_logs/presentation/bloc/cs_logs_event.dart';
import 'package:el_csadmin/features/cs/cs_logs/presentation/bloc/cs_logs_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeRepository implements CsLogsRepository {
  final queries = <CsLogQuery>[];
  int totalItems = 95;
  bool fail = false;

  @override
  Future<Either<String, PaginatedResult<CsLog>>> fetchLogs(
    CsLogQuery query,
  ) async {
    queries.add(query);
    if (fail) return const Left('server error');
    final start = (query.page - 1) * query.size;
    final count = (totalItems - start).clamp(0, query.size);
    return Right(
      PaginatedResult(
        items: List.generate(
          count,
          (i) => CsLog(
            csLoginId: 'cs',
            onlineLoginId: 'u${start + i}',
            logTime: '',
            approvalId: '0',
            logType: 1,
          ),
        ),
        currentPage: query.page,
        perPage: query.size,
        totalItems: totalItems,
        totalPages: (totalItems / query.size).ceil(),
      ),
    );
  }

  @override
  Future<Either<String, List<CsLoginSuggestion>>>
  fetchCsLoginSuggestions() async =>
      const Right([CsLoginSuggestion(loginId: 'cs1', employeeId: 'E1')]);
}

CsLogsBloc _bloc(_FakeRepository repository) => CsLogsBloc(
  getLogs: GetCsLogsUseCase(repository),
  getSuggestions: GetCsLoginSuggestionsUseCase(repository),
);

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 20));

void main() {
  group('CsLogType (old app text)', () {
    test('uses the old descriptions', () {
      expect(CsLogType.description(0), 'CS Login Failed');
      expect(CsLogType.description(13), 'Reset PIN dan Password');
      expect(
        CsLogType.description(14),
        'Sent Email Persetujuan Pembukaan Rekening',
      );
      expect(CsLogType.description(22), 'Send Email Forget PIN and Password');
    });

    test('unknown type', () {
      expect(CsLogType.description(-1), 'x-Unknown Action');
      expect(CsLogType.description(23), 'x-Unknown Action');
    });
  });

  group('CsLogModel.fromMap', () {
    test('reads the API fields and tolerates string numbers', () {
      final log = CsLogModel.fromMap({
        'CSLoginId': 'admin',
        'LoginId': 'R1534',
        'LogTime': '2026-10-29 08:15:00',
        'ApprovalId': 10500,
        'LogType': '6',
        'LogDesc': 'ignored',
      }).toEntity();
      expect(log.csLoginId, 'admin');
      expect(log.onlineLoginId, 'R1534');
      expect(log.approvalId, '10500');
      expect(log.logType, 6);
      expect(log.description, 'Create New Online Id');
    });
  });

  group('AppDateFormatter.toDayMonthYearTime', () {
    test('formats like the old table (dd-MM-yyyy HH:mm:ss)', () {
      expect(
        AppDateFormatter.toDayMonthYearTime('2026-03-16 13:57:16'),
        '16-03-2026 13:57:16',
      );
      expect(
        AppDateFormatter.toDayMonthYearTime('2026-03-16T09:05:01'),
        '16-03-2026 09:05:01',
      );
    });

    test('empty and unparseable values', () {
      expect(AppDateFormatter.toDayMonthYearTime(''), '-');
      expect(AppDateFormatter.toDayMonthYearTime('abc'), 'abc');
    });
  });

  group('CsLogsBloc', () {
    test('first load sends Show All (-1) and parses totals', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchCsLogsEvent());
      await _settle();

      final query = repository.queries.last;
      expect(query.filter.logType, -1);
      expect(query.filter.csLoginId, '');
      expect(query.page, 1);
      expect(query.size, 30);
      expect(bloc.state.logs, hasLength(30));
      expect(bloc.state.totalItems, 95);
      expect(bloc.state.totalPages, 4);
      await bloc.close();
    });

    test('search restarts at page 1 and keeps filters for paging', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchCsLogsEvent(page: 3));
      await _settle();

      bloc.add(
        const SearchCsLogs(
          CsLogFilter(csLoginId: 'cs1', targetId: 'R1', logType: 12),
        ),
      );
      await _settle();
      expect(repository.queries.last.page, 1);
      expect(repository.queries.last.filter.logType, 12);

      bloc.add(const ChangeCsLogsPage(2));
      await _settle();
      expect(repository.queries.last.page, 2);
      expect(repository.queries.last.filter.csLoginId, 'cs1');
      expect(repository.queries.last.filter.targetId, 'R1');
      await bloc.close();
    });

    test('does not page past the last page', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchCsLogsEvent());
      await _settle();
      final before = repository.queries.length;

      bloc.add(const ChangeCsLogsPage(5));
      await _settle();
      expect(repository.queries.length, before);
      await bloc.close();
    });

    test('failure clears the table and exposes the error', () async {
      final repository = _FakeRepository();
      final bloc = _bloc(repository)..add(const FetchCsLogsEvent());
      await _settle();

      repository.fail = true;
      bloc.add(const FetchCsLogsEvent());
      await _settle();
      expect(bloc.state.status, CsLogsStatus.failure);
      expect(bloc.state.errorMessage, 'server error');
      expect(bloc.state.logs, isEmpty);
      await bloc.close();
    });

    test('loads CS login suggestions', () async {
      final bloc = _bloc(_FakeRepository())..add(const LoadCsLoginSuggestions());
      await _settle();
      expect(bloc.state.suggestions.single.loginId, 'cs1');
      await bloc.close();
    });
  });
}

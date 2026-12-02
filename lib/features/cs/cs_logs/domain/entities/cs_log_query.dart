import 'package:equatable/equatable.dart';

import 'cs_log_type.dart';

class CsLogFilter extends Equatable {
  const CsLogFilter({
    this.csLoginId = '',
    this.targetId = '',
    this.logType = CsLogType.showAll,
  });

  final String csLoginId;
  final String targetId;
  final int logType;

  @override
  List<Object> get props => [csLoginId, targetId, logType];
}

class CsLogQuery extends Equatable {
  const CsLogQuery({
    required this.filter,
    required this.page,
    required this.size,
  });

  final CsLogFilter filter;
  final int page;
  final int size;

  @override
  List<Object> get props => [filter, page, size];
}

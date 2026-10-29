import 'package:equatable/equatable.dart';

import 'cs_log_type.dart';

class CsLog extends Equatable {
  const CsLog({
    required this.csLoginId,
    required this.onlineLoginId,
    required this.logTime,
    required this.approvalId,
    required this.logType,
  });

  final String csLoginId;
  final String onlineLoginId;
  final String logTime;
  final String approvalId;
  final int logType;

  String get description => CsLogType.description(logType);

  @override
  List<Object> get props => [
    csLoginId,
    onlineLoginId,
    logTime,
    approvalId,
    logType,
  ];
}

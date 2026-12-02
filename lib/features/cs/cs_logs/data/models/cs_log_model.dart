import '../../domain/entities/cs_log.dart';

class CsLogModel {
  final String csLoginId;
  final String onlineLoginId;
  final String logTime;
  final String approvalId;
  final int logType;

  CsLogModel({
    required this.csLoginId,
    required this.onlineLoginId,
    required this.logTime,
    required this.approvalId,
    required this.logType,
  });

  factory CsLogModel.fromMap(Map<String, dynamic> map) {
    return CsLogModel(
      csLoginId: map['CSLoginId']?.toString() ?? '',
      onlineLoginId: map['LoginId']?.toString() ?? '',
      logTime: map['LogTime']?.toString() ?? '',
      approvalId: map['ApprovalId']?.toString() ?? '',
      logType: int.tryParse(map['LogType']?.toString() ?? '') ?? -1,
    );
  }

  CsLog toEntity() => CsLog(
    csLoginId: csLoginId,
    onlineLoginId: onlineLoginId,
    logTime: logTime,
    approvalId: approvalId,
    logType: logType,
  );
}

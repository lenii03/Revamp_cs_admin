import 'package:equatable/equatable.dart';

class ApprovalRequest extends Equatable {
  const ApprovalRequest({
    required this.approvalId,
    required this.actionType,
    required this.status,
    required this.loginId,
    required this.email,
    required this.loginType,
    required this.permissions,
    this.accountExpired = '',
    this.salesId = '',
    this.createdBy = '',
    this.handphoneNo = '',
    this.birthDate = '',
  });

  final int approvalId;
  final int actionType;
  final int status;
  final String loginId;
  final String email;
  final int loginType;
  final int permissions;

  /// Empty means "Never Expired".
  final String accountExpired;
  final String salesId;
  final String createdBy;
  final String handphoneNo;
  final String birthDate;

  bool get isPending => status == 1;
  bool get isNeverExpired => accountExpired.trim().isEmpty;

  String get actionLabel => switch (actionType) {
    1 => 'Add',
    2 => 'Edit',
    3 => 'Delete',
    _ => 'Unknown',
  };

  String get statusLabel => switch (status) {
    0 => 'Rejected',
    1 => 'Pending',
    2 => 'Approved',
    _ => 'Unknown',
  };

  String get loginTypeLabel => switch (loginType) {
    0 => 'Demo Account',
    1 => 'Client',
    2 => 'Sales',
    3 => 'Branch',
    4 => 'CS View All Account',
    5 => 'CS Branch',
    _ => 'none',
  };

  bool get viewOnly => permissions & 1 != 0;
  bool get syariah => permissions & 2 != 0;
  bool get delayed => permissions & 4 != 0;
  bool get vip => permissions & 8 != 0;
  bool get research => permissions & 16 != 0;
  bool get announcement => permissions & 32 != 0;

  @override
  List<Object> get props => [
    approvalId,
    actionType,
    status,
    loginId,
    email,
    loginType,
    permissions,
    accountExpired,
    salesId,
    createdBy,
    handphoneNo,
    birthDate,
  ];
}

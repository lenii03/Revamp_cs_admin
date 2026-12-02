import 'package:equatable/equatable.dart';

class OnlineUser extends Equatable {
  const OnlineUser({
    required this.loginId,
    required this.email,
    required this.isEmailApproved,
    required this.emailApprovedAt,
    required this.phoneNumber,
    required this.isPhoneNumberApproved,
    required this.phoneNumberApprovedAt,
    required this.birthDate,
    required this.loginType,
    required this.status,
    required this.errorPwdRetry,
    required this.errorPinRetry,
    required this.accountExpired,
    required this.created,
    required this.salesId,
    required this.permissions,
    required this.viewOnly,
    required this.syariah,
    required this.delayed,
    required this.vip,
    required this.research,
    required this.announcement,
  });

  final String loginId;
  final String email;

  /// Null when the server does not say (the old app then shows no colour).
  final bool? isEmailApproved;
  final String emailApprovedAt;
  final String phoneNumber;
  final bool? isPhoneNumberApproved;
  final String phoneNumberApprovedAt;
  final String birthDate;
  final int loginType;

  /// 0 Inactive, 1 Active, 2 Suspend Trading, 3 Suspend Login.
  final int status;
  final int errorPwdRetry;
  final int errorPinRetry;

  /// Empty means "Never Expired".
  final String accountExpired;
  final String created;
  final String salesId;
  final int permissions;
  final bool viewOnly;
  final bool syariah;
  final bool delayed;
  final bool vip;
  final bool research;
  final bool announcement;

  bool get isDemoAccount => loginType == 0;
  bool get isClient => loginType == 1;

  String get statusLabel => switch (status) {
    0 => 'Inactive',
    1 => 'Active',
    2 => 'Suspend Trading',
    3 => 'Suspend Login',
    _ => '',
  };

  String get loginTypeLabel => switch (loginType) {
    0 => 'Demo Account',
    1 => 'Client',
    2 => 'Sales',
    3 => 'Branch',
    4 => 'CS View All Account',
    5 => 'CS Branch',
    _ => '-',
  };

  @override
  List<Object?> get props => [
    loginId,
    email,
    isEmailApproved,
    emailApprovedAt,
    phoneNumber,
    isPhoneNumberApproved,
    phoneNumberApprovedAt,
    birthDate,
    loginType,
    status,
    errorPwdRetry,
    errorPinRetry,
    accountExpired,
    created,
    salesId,
    permissions,
    viewOnly,
    syariah,
    delayed,
    vip,
    research,
    announcement,
  ];
}

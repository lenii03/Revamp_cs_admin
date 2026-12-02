import '../../domain/entities/online_user.dart';

class OnlineIdModel {
  final String loginId;
  final String email;
  final bool? isEmailApproved;
  final String emailApprovedAt;
  final String phoneNumber;
  final bool? isPhoneNumberApproved;
  final String phoneNumberApprovedAt;
  final String birthDate;
  final int loginType;
  final int status;
  final int errorPwdRetry;
  final int errorPinRetry;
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

  OnlineIdModel({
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

  factory OnlineIdModel.fromMap(Map<String, dynamic> map) {
    final permissions = _int(map['Permissions']);

    // The old app reads these flags from their own fields; fall back to the
    // Permissions bits (same order as the add/edit checkboxes) when absent.
    bool flag(String key, int bit) =>
        _bool(map[key]) ?? (permissions & (1 << bit)) != 0;

    return OnlineIdModel(
      loginId: _string(map['LoginId']),
      email: _string(map['Email']),
      isEmailApproved: _bool(map['IsEmailApproved']),
      emailApprovedAt: _string(map['EmailApprovedAt']),
      phoneNumber: _string(map['PhoneNumber']),
      isPhoneNumberApproved: _bool(map['IsPhoneNumberApproved']),
      phoneNumberApprovedAt: _string(map['PhoneNumberApprovedAt']),
      birthDate: _string(map['BirthDate']),
      loginType: _int(map['LoginType']),
      status: _int(map['Status']),
      errorPwdRetry: _int(map['ErrorPwdRetry']),
      errorPinRetry: _int(map['ErrorPinRetry']),
      accountExpired: _string(map['AccountExpired']),
      created: _string(map['Created']),
      salesId: _string(map['SalesId']),
      permissions: permissions,
      viewOnly: flag('ViewOnly', 0),
      syariah: flag('Syariah', 1),
      delayed: flag('Delayed', 2),
      vip: flag('Vip', 3),
      research: flag('Research', 4),
      announcement: flag('Announcement', 5),
    );
  }

  static String _string(dynamic value) => value?.toString().trim() ?? '';

  static int _int(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static bool? _bool(dynamic value) {
    if (value is bool) return value;
    if (value is num) return value == 0 ? false : (value == 1 ? true : null);
    return switch (value?.toString().trim().toLowerCase()) {
      '1' || 'true' || 'y' => true,
      '0' || 'false' || 'n' => false,
      _ => null,
    };
  }

  OnlineUser toEntity() => OnlineUser(
    loginId: loginId,
    email: email,
    isEmailApproved: isEmailApproved,
    emailApprovedAt: emailApprovedAt,
    phoneNumber: phoneNumber,
    isPhoneNumberApproved: isPhoneNumberApproved,
    phoneNumberApprovedAt: phoneNumberApprovedAt,
    birthDate: birthDate,
    loginType: loginType,
    status: status,
    errorPwdRetry: errorPwdRetry,
    errorPinRetry: errorPinRetry,
    accountExpired: accountExpired,
    created: created,
    salesId: salesId,
    permissions: permissions,
    viewOnly: viewOnly,
    syariah: syariah,
    delayed: delayed,
    vip: vip,
    research: research,
    announcement: announcement,
  );
}

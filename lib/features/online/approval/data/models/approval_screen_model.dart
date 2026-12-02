import '../../domain/entities/approval_request.dart';

class ApprovalScreenModel {
  const ApprovalScreenModel({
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
  final String accountExpired;
  final String salesId;
  final String createdBy;
  final String handphoneNo;
  final String birthDate;

  factory ApprovalScreenModel.fromMap(Map<String, dynamic> map) {
    final lowerMap = map.map(
      (key, value) => MapEntry(key.toLowerCase(), value),
    );

    String text(String key) => lowerMap[key]?.toString().trim() ?? '';
    int number(String key, {int fallback = 0}) {
      final value = lowerMap[key];
      if (value is num) return value.toInt();
      return int.tryParse(value?.toString() ?? '') ?? fallback;
    }

    return ApprovalScreenModel(
      approvalId: number('approvalid'),
      actionType: number('actiontype'),
      status: number('status', fallback: -1),
      loginId: text('loginid'),
      email: text('email'),
      loginType: number('logintype', fallback: -1),
      permissions: number('permissions'),
      accountExpired: text('accountexpired'),
      salesId: text('salesid'),
      createdBy: text('createdby'),
      handphoneNo: text('phonenumber'),
      birthDate: text('birthdate'),
    );
  }

  ApprovalRequest toEntity() => ApprovalRequest(
    approvalId: approvalId,
    actionType: actionType,
    status: status,
    loginId: loginId,
    email: email,
    loginType: loginType,
    permissions: permissions,
    accountExpired: accountExpired,
    salesId: salesId,
    createdBy: createdBy,
    handphoneNo: handphoneNo,
    birthDate: birthDate,
  );
}

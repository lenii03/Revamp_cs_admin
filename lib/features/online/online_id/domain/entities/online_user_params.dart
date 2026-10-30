import 'package:equatable/equatable.dart';

import 'online_user.dart';

/// Add or edit request, sent to online/create-approval-login like the old app.
class SaveOnlineUserParams extends Equatable {
  const SaveOnlineUserParams({
    required this.isEdit,
    required this.loginId,
    required this.loginType,
    required this.email,
    required this.handphoneNo,
    required this.permissions,
    required this.loginStatus,
    this.salesId = '',
    this.birthDate,
    this.accountExpired,
    this.linkAccountIds = const [],
    this.unlinkAccountIds = const [],
  });

  final bool isEdit;
  final String loginId;
  final int loginType;
  final String email;
  final String handphoneNo;
  final int permissions;
  final int loginStatus;

  /// Staff id for Sales, branch code for Branch / CS Branch, else empty.
  final String salesId;
  final DateTime? birthDate;

  /// Null means "Never Expired".
  final DateTime? accountExpired;
  final List<String> linkAccountIds;
  final List<String> unlinkAccountIds;

  int get actionType => isEdit ? 2 : 1;

  @override
  List<Object?> get props => [
    isEdit,
    loginId,
    loginType,
    email,
    handphoneNo,
    permissions,
    loginStatus,
    salesId,
    birthDate,
    accountExpired,
    linkAccountIds,
    unlinkAccountIds,
  ];
}

/// Delete request: the selected row plus every account linked to it.
class DeleteOnlineUserParams extends Equatable {
  const DeleteOnlineUserParams({
    required this.user,
    required this.unlinkAccountIds,
  });

  final OnlineUser user;
  final List<String> unlinkAccountIds;

  /// Same bits as the old permissionsTotal(): 1/2/4/8/16/32.
  int get permissions =>
      (user.viewOnly ? 1 : 0) +
      (user.syariah ? 2 : 0) +
      (user.delayed ? 4 : 0) +
      (user.vip ? 8 : 0) +
      (user.research ? 16 : 0) +
      (user.announcement ? 32 : 0);

  @override
  List<Object?> get props => [user, unlinkAccountIds];
}

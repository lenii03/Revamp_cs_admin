import 'package:equatable/equatable.dart';

class ManageCsUser extends Equatable {
  const ManageCsUser({
    required this.loginId,
    required this.employeeId,
    required this.email,
    required this.status,
    required this.permissions,
    required this.created,
    required this.lastModified,
    required this.lastLogin,
    required this.createdBy,
    required this.modifiedBy,
  });

  final String loginId;
  final String employeeId;
  final String email;

  /// 0 = Inactive (suspended), 1 = Active.
  final int status;

  /// Bitmask, see `AppPermission` for the bit of each permission.
  final int permissions;
  final String created;
  final String lastModified;
  final String lastLogin;
  final String createdBy;
  final String modifiedBy;

  bool get isActive => status == 1;

  /// Matches the old app: the "Suspended" checkbox is ticked only for status 0.
  bool get isSuspended => status == 0;

  bool hasPermissionBit(int bit) => (permissions & (1 << bit)) != 0;

  @override
  List<Object> get props => [
    loginId,
    employeeId,
    email,
    status,
    permissions,
    created,
    lastModified,
    lastLogin,
    createdBy,
    modifiedBy,
  ];
}

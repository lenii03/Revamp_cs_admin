import '../../domain/entities/manage_cs_user.dart';

class ManageCsUsersModel {
  final String loginId;
  final String employeeId;
  final String email;
  final int status;
  final int permissions;
  final String created;
  final String lastModified;
  final String lastLogin;
  final String createdBy;
  final String modifiedBy;

  ManageCsUsersModel({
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

  factory ManageCsUsersModel.fromMap(Map<String, dynamic> map) {
    return ManageCsUsersModel(
      loginId: _string(map['LoginId']),
      employeeId: _string(map['EmployeeId']),
      email: _string(map['Email']),
      status: _int(map['Status']),
      permissions: _int(map['Permissions']),
      created: _string(map['Created']),
      lastModified: _string(map['LastModified']),
      lastLogin: _string(map['LastLogin']),
      createdBy: _string(map['CreatedBy']),
      modifiedBy: _string(map['ModifiedBy']),
    );
  }

  static String _string(dynamic value) => value?.toString() ?? '';

  static int _int(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  ManageCsUser toEntity() => ManageCsUser(
    loginId: loginId,
    employeeId: employeeId,
    email: email,
    status: status,
    permissions: permissions,
    created: created,
    lastModified: lastModified,
    lastLogin: lastLogin,
    createdBy: createdBy,
    modifiedBy: modifiedBy,
  );
}

import 'package:equatable/equatable.dart';

class CsUserQuery extends Equatable {
  const CsUserQuery({
    required this.page,
    required this.size,
    this.loginId = '',
    this.employeeId = '',
  });

  /// Builds the query from the search box text. A suggestion is shown as
  /// "LoginId - EmployeeId", so the text is split on the first " - ".
  factory CsUserQuery.fromSearch(
    String search, {
    required int page,
    required int size,
  }) {
    final text = search.trim();
    final separator = text.indexOf(' - ');
    if (separator == -1) {
      return CsUserQuery(page: page, size: size, loginId: text);
    }
    return CsUserQuery(
      page: page,
      size: size,
      loginId: text.substring(0, separator).trim(),
      employeeId: text.substring(separator + 3).trim(),
    );
  }

  final int page;
  final int size;
  final String loginId;
  final String employeeId;

  @override
  List<Object> get props => [page, size, loginId, employeeId];
}

class CreateCsUserParams extends Equatable {
  const CreateCsUserParams({
    required this.loginId,
    required this.employeeId,
    required this.email,
    required this.permissions,
    required this.isSuspended,
  });

  final String loginId;
  final String employeeId;
  final String email;
  final int permissions;
  final bool isSuspended;

  @override
  List<Object> get props => [
    loginId,
    employeeId,
    email,
    permissions,
    isSuspended,
  ];
}

class UpdateCsUserParams extends Equatable {
  const UpdateCsUserParams({
    required this.loginId,
    required this.employeeId,
    required this.email,
    required this.permissions,
    required this.isSuspended,
  });

  final String loginId;
  final String employeeId;
  final String email;
  final int permissions;
  final bool isSuspended;

  @override
  List<Object> get props => [
    loginId,
    employeeId,
    email,
    permissions,
    isSuspended,
  ];
}

class ResetCsPasswordParams extends Equatable {
  const ResetCsPasswordParams({required this.loginId, required this.password});

  final String loginId;
  final String password;

  @override
  List<Object> get props => [loginId, password];
}

import '../../domain/entities/cs_login_suggestion.dart';

class CsLoginSuggestionModel {
  const CsLoginSuggestionModel({
    required this.loginId,
    required this.employeeId,
  });

  final String loginId;
  final String employeeId;

  factory CsLoginSuggestionModel.fromMap(Map<String, dynamic> map) {
    return CsLoginSuggestionModel(
      loginId: map['LoginId']?.toString() ?? '',
      employeeId: map['EmployeeId']?.toString() ?? '',
    );
  }

  CsLoginSuggestion toEntity() =>
      CsLoginSuggestion(loginId: loginId, employeeId: employeeId);
}

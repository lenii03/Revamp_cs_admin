import '../../domain/entities/cs_user_suggestion.dart';

class CsUserSuggestionModel {
  const CsUserSuggestionModel({
    required this.loginId,
    required this.employeeId,
  });

  final String loginId;
  final String employeeId;

  factory CsUserSuggestionModel.fromMap(Map<String, dynamic> map) {
    return CsUserSuggestionModel(
      loginId: map['LoginId']?.toString() ?? '',
      employeeId: map['EmployeeId']?.toString() ?? '',
    );
  }

  CsUserSuggestion toEntity() =>
      CsUserSuggestion(loginId: loginId, employeeId: employeeId);
}

import '../../domain/entities/approval_suggestion.dart';

class ApprovalSuggestionModel {
  const ApprovalSuggestionModel({
    required this.loginId,
    required this.createdBy,
  });

  final String loginId;
  final String createdBy;

  factory ApprovalSuggestionModel.fromMap(Map<String, dynamic> map) {
    return ApprovalSuggestionModel(
      loginId: map['LoginId']?.toString() ?? '',
      createdBy: map['CreatedBy']?.toString() ?? '',
    );
  }

  ApprovalSuggestion toEntity() =>
      ApprovalSuggestion(loginId: loginId, createdBy: createdBy);
}

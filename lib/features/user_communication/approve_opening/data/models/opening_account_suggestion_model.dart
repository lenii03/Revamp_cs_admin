import '../../domain/entities/opening_account_suggestion.dart';

class OpeningAccountSuggestionModel {
  const OpeningAccountSuggestionModel({
    required this.custId,
    required this.loginId,
  });

  final String custId;
  final String loginId;

  factory OpeningAccountSuggestionModel.fromMap(Map<String, dynamic> map) {
    return OpeningAccountSuggestionModel(
      custId: map['CustId']?.toString() ?? '',
      loginId: map['LoginId']?.toString() ?? '',
    );
  }

  OpeningAccountSuggestion toEntity() =>
      OpeningAccountSuggestion(custId: custId, loginId: loginId);
}

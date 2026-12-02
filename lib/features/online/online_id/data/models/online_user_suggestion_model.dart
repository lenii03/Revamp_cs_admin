import '../../domain/entities/online_user_suggestion.dart';

class OnlineUserSuggestionModel {
  const OnlineUserSuggestionModel({required this.loginId, required this.email});

  final String loginId;
  final String email;

  factory OnlineUserSuggestionModel.fromMap(Map<String, dynamic> map) {
    return OnlineUserSuggestionModel(
      loginId: map['LoginId']?.toString() ?? '',
      email: map['Email']?.toString() ?? '',
    );
  }

  OnlineUserSuggestion toEntity() =>
      OnlineUserSuggestion(loginId: loginId, email: email);
}

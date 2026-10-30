import 'package:equatable/equatable.dart';

class OnlineUserSuggestion extends Equatable {
  const OnlineUserSuggestion({required this.loginId, required this.email});

  final String loginId;
  final String email;

  String get label => '$loginId - $email';

  /// Same matching rule as the old app's `generateSuggestion`.
  bool matches(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return false;

    if (normalized.contains(' - ')) {
      final separator = normalized.indexOf(' - ');
      return loginId.toLowerCase().contains(
            normalized.substring(0, separator).trim(),
          ) &&
          email.toLowerCase().contains(normalized.substring(separator + 3).trim());
    }
    return loginId.toLowerCase().contains(normalized) ||
        email.toLowerCase().contains(normalized);
  }

  @override
  List<Object> get props => [loginId, email];
}

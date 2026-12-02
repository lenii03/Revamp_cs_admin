import 'package:equatable/equatable.dart';

class OpeningAccountSuggestion extends Equatable {
  const OpeningAccountSuggestion({required this.custId, required this.loginId});

  final String custId;
  final String loginId;

  String get label => '$custId - $loginId';

  bool matches(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return false;

    final separator = normalized.indexOf(' - ');
    if (separator >= 0) {
      return custId.toLowerCase().contains(
            normalized.substring(0, separator).trim(),
          ) &&
          loginId.toLowerCase().contains(
            normalized.substring(separator + 3).trim(),
          );
    }
    return custId.toLowerCase().contains(normalized) ||
        loginId.toLowerCase().contains(normalized);
  }

  @override
  List<Object> get props => [custId, loginId];
}

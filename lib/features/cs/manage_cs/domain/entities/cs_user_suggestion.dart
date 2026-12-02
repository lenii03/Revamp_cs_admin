import 'package:equatable/equatable.dart';

class CsUserSuggestion extends Equatable {
  const CsUserSuggestion({required this.loginId, required this.employeeId});

  final String loginId;
  final String employeeId;

  String get label => '$loginId - $employeeId';

  /// Same matching rule as the old app's `generateSuggestion`.
  bool matches(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return false;

    if (normalized.contains('-')) {
      final parts = normalized.split('-').map((part) => part.trim()).toList();
      return loginId.toLowerCase().contains(parts[0]) &&
          employeeId.toLowerCase().contains(parts[1]);
    }
    return loginId.toLowerCase().contains(normalized) ||
        employeeId.toLowerCase().contains(normalized);
  }

  @override
  List<Object> get props => [loginId, employeeId];
}

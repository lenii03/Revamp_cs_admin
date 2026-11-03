import 'package:equatable/equatable.dart';

class ApprovalSuggestion extends Equatable {
  const ApprovalSuggestion({required this.loginId, required this.createdBy});

  final String loginId;
  final String createdBy;

  String get label => '$loginId - $createdBy';

  bool matches(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return false;

    final separator = normalized.indexOf(' - ');
    if (separator >= 0) {
      return loginId.toLowerCase().contains(
            normalized.substring(0, separator).trim(),
          ) &&
          createdBy.toLowerCase().contains(
            normalized.substring(separator + 3).trim(),
          );
    }
    return loginId.toLowerCase().contains(normalized) ||
        createdBy.toLowerCase().contains(normalized);
  }

  @override
  List<Object> get props => [loginId, createdBy];
}

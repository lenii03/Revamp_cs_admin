import 'package:equatable/equatable.dart';

class OpeningAccountQuery extends Equatable {
  const OpeningAccountQuery({
    required this.page,
    required this.size,
    this.custId = '',
    this.loginId = '',
  });

  /// Search box text: "AccountId - LoginId" (a suggestion) or an account id.
  factory OpeningAccountQuery.fromSearch(
    String search, {
    required int page,
    required int size,
  }) {
    final text = search.trim();
    final separator = text.indexOf(' - ');
    return OpeningAccountQuery(
      page: page,
      size: size,
      custId: separator >= 0 ? text.substring(0, separator).trim() : text,
      loginId: separator >= 0 ? text.substring(separator + 3).trim() : '',
    );
  }

  final int page;
  final int size;
  final String custId;
  final String loginId;

  @override
  List<Object> get props => [page, size, custId, loginId];
}

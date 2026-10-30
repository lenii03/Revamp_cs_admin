import 'package:equatable/equatable.dart';

class OnlineUserQuery extends Equatable {
  const OnlineUserQuery({
    required this.page,
    required this.size,
    this.loginId = '',
    this.email = '',
  });

  /// Search box text: "LoginId - Email" (a suggestion), an email, or a login id.
  factory OnlineUserQuery.fromSearch(
    String search, {
    required int page,
    required int size,
  }) {
    final text = search.trim();
    final separator = text.indexOf(' - ');
    if (separator >= 0) {
      return OnlineUserQuery(
        page: page,
        size: size,
        loginId: text.substring(0, separator).trim(),
        email: text.substring(separator + 3).trim(),
      );
    }
    if (_email.hasMatch(text)) {
      return OnlineUserQuery(page: page, size: size, email: text);
    }
    return OnlineUserQuery(page: page, size: size, loginId: text);
  }

  static final _email = RegExp(
    r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$",
  );

  final int page;
  final int size;
  final String loginId;
  final String email;

  @override
  List<Object> get props => [page, size, loginId, email];
}

import 'package:equatable/equatable.dart';

class ApprovalQuery extends Equatable {
  const ApprovalQuery({
    required this.page,
    required this.size,
    this.actionType = showAll,
    this.status = showAll,
    this.loginId = '',
    this.createdBy = '',
  });

  /// Search box text: "LoginId - CreatedBy" (a suggestion) or a login id.
  factory ApprovalQuery.fromSearch(
    String search, {
    required int page,
    required int size,
    int actionType = showAll,
    int status = showAll,
  }) {
    final text = search.trim();
    final separator = text.indexOf(' - ');
    return ApprovalQuery(
      page: page,
      size: size,
      actionType: actionType,
      status: status,
      loginId: separator >= 0 ? text.substring(0, separator).trim() : text,
      createdBy: separator >= 0 ? text.substring(separator + 3).trim() : '',
    );
  }

  /// The value the API expects for the "Show All" filters.
  static const showAll = -1;

  final int page;
  final int size;
  final int actionType;
  final int status;
  final String loginId;
  final String createdBy;

  @override
  List<Object> get props => [
    page,
    size,
    actionType,
    status,
    loginId,
    createdBy,
  ];
}

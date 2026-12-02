import 'package:equatable/equatable.dart';

class ApprovalLinkedAccount extends Equatable {
  const ApprovalLinkedAccount({
    required this.accountId,
    required this.accountName,
    required this.createdDate,
    required this.createdBy,
  });

  final String accountId;
  final String accountName;
  final String createdDate;
  final String createdBy;

  @override
  List<Object> get props => [accountId, accountName, createdDate, createdBy];
}

class ApprovalNewLinkedAccount extends ApprovalLinkedAccount {
  const ApprovalNewLinkedAccount({
    required this.actionType,
    required super.accountId,
    required super.accountName,
    required super.createdDate,
    required super.createdBy,
  });

  final int actionType;

  String get actionLabel => switch (actionType) {
    1 => 'New Link',
    2 => 'Unlink',
    _ => 'Unknown',
  };

  @override
  List<Object> get props => [actionType, ...super.props];
}

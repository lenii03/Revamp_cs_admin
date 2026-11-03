import '../../domain/entities/approval_linked_account.dart';

class LinkAccountInfoModel {
  const LinkAccountInfoModel({
    required this.accountId,
    required this.accountName,
    required this.createdDate,
    required this.createdBy,
  });

  final String accountId;
  final String accountName;
  final String createdDate;
  final String createdBy;

  factory LinkAccountInfoModel.fromMap(Map<String, dynamic> map) {
    return LinkAccountInfoModel(
      accountId: map['AccountId']?.toString() ?? '',
      accountName: map['AccountName']?.toString() ?? '',
      createdDate: map['Created']?.toString() ?? '',
      createdBy: map['CreatedBy']?.toString() ?? '',
    );
  }

  ApprovalLinkedAccount toEntity() => ApprovalLinkedAccount(
    accountId: accountId,
    accountName: accountName,
    createdDate: createdDate,
    createdBy: createdBy,
  );
}

class NewLinkAccountInfoModel extends LinkAccountInfoModel {
  const NewLinkAccountInfoModel({
    required this.actionType,
    required super.accountId,
    required super.accountName,
    required super.createdDate,
    required super.createdBy,
  });

  final int actionType;

  factory NewLinkAccountInfoModel.fromMap(Map<String, dynamic> map) {
    final info = LinkAccountInfoModel.fromMap(map);
    final type = map['ActionType'];
    return NewLinkAccountInfoModel(
      actionType: type is num
          ? type.toInt()
          : int.tryParse(type?.toString() ?? '') ?? 0,
      accountId: info.accountId,
      accountName: info.accountName,
      createdDate: info.createdDate,
      createdBy: info.createdBy,
    );
  }

  @override
  ApprovalNewLinkedAccount toEntity() => ApprovalNewLinkedAccount(
    actionType: actionType,
    accountId: accountId,
    accountName: accountName,
    createdDate: createdDate,
    createdBy: createdBy,
  );
}

import '../../domain/entities/forgot_email_request.dart';

/// JSON shape shared with the old CS Admin queue.
class SendEmailForgotModel {
  SendEmailForgotModel({
    required this.id,
    required this.actionType,
    required this.loginId,
    required this.email,
    required this.loginType,
    required this.status,
    required this.createDate,
    this.sendDate = 0,
    this.requestId = '',
    this.source = 'legacy',
  });

  final int id;
  final int actionType;
  final String loginId;
  final String email;
  final int loginType;
  final int createDate;
  final String requestId;
  final String source;
  int status;
  int sendDate;

  String get key => toEntity().key;

  factory SendEmailForgotModel.fromJson(Map<String, dynamic> json) {
    int number(String key, int fallback) =>
        int.tryParse(json[key]?.toString() ?? '') ?? fallback;

    // Queues saved before this field existed only have an ISO "createdAt".
    final createdAt = DateTime.tryParse(json['createdAt']?.toString() ?? '');
    final createDate = number(
      'createDate',
      createdAt?.millisecondsSinceEpoch ?? 0,
    );

    return SendEmailForgotModel(
      id: number('id', createDate),
      actionType: number('actionType', 9),
      loginId: json['loginId']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      loginType: number('loginType', 9),
      status: number('status', 9),
      createDate: createDate,
      sendDate: number('sendDate', 0),
      requestId: json['requestId']?.toString() ?? '',
      source: json['source']?.toString() ?? 'legacy',
    );
  }

  factory SendEmailForgotModel.fromEntity(ForgotEmailRequest request) {
    return SendEmailForgotModel(
      id: request.id,
      actionType: request.actionType,
      loginId: request.loginId,
      email: request.email,
      loginType: request.loginType,
      status: request.status,
      createDate: request.createDate,
      sendDate: request.sendDate,
      requestId: request.requestId,
      source: 'new',
    );
  }

  ForgotEmailRequest toEntity() => ForgotEmailRequest(
    id: id,
    actionType: actionType,
    loginId: loginId,
    email: email,
    loginType: loginType,
    status: status,
    createDate: createDate,
    sendDate: sendDate,
    requestId: requestId,
  );

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'createDate': createDate,
      'sendDate': sendDate,
      'actionType': actionType,
      'loginId': loginId,
      'email': email,
      'loginType': loginType,
      'status': status,
      'requestId': requestId,
      'source': source,
    };
  }
}

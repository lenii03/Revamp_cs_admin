import 'package:equatable/equatable.dart';

class ForgotEmailRequest extends Equatable {
  const ForgotEmailRequest({
    required this.id,
    required this.actionType,
    required this.loginId,
    required this.email,
    required this.loginType,
    required this.status,
    required this.createDate,
    this.sendDate = 0,
    this.requestId = '',
  });

  /// A new Pending request for a Reset Password (0) or Reset PIN (1).
  factory ForgotEmailRequest.pending({
    required String loginId,
    required String email,
    required int loginType,
    required int actionType,
    DateTime? now,
  }) {
    final time = now ?? DateTime.now();
    return ForgotEmailRequest(
      id: time.millisecondsSinceEpoch,
      actionType: actionType,
      loginId: loginId,
      email: email,
      loginType: loginType,
      status: 1,
      createDate: time.millisecondsSinceEpoch,
      requestId: '${time.microsecondsSinceEpoch}-$loginId-$actionType',
    );
  }

  final int id;
  final int actionType;
  final String loginId;
  final String email;
  final int loginType;
  final int status;

  /// Milliseconds since epoch; 0 means no date.
  final int createDate;

  /// Rows sent before this date was kept have 0.
  final int sendDate;
  final String requestId;

  /// Requests made by the old app have no [requestId].
  String get key =>
      requestId.isNotEmpty ? requestId : '$id:$loginId:$actionType';

  bool get isSent => status == 2;

  String get actionLabel => switch (actionType) {
    0 => 'Password',
    1 => 'PIN',
    _ => 'none',
  };

  String get statusLabel => switch (status) {
    0 => 'Rejected',
    1 => 'Pending',
    2 => 'Email Send',
    _ => 'Unknown',
  };

  String get loginTypeLabel => switch (loginType) {
    0 => 'Demo Account',
    1 => 'Client',
    2 => 'Sales',
    3 => 'Branch',
    4 => 'CS View All Account',
    5 => 'CS Branch',
    _ => 'none',
  };

  @override
  List<Object> get props => [
    id,
    actionType,
    loginId,
    email,
    loginType,
    status,
    createDate,
    sendDate,
    requestId,
  ];
}

import 'package:equatable/equatable.dart';

class OpeningAccount extends Equatable {
  const OpeningAccount({
    required this.loginId,
    required this.custId,
    this.investorNo = '',
    this.kseiId = '',
    this.name = '',
    this.rdnAccount = '',
    this.rdnBank = '',
    this.email = '',
  });

  final String loginId;
  final String custId;
  final String investorNo;
  final String kseiId;
  final String name;
  final String rdnAccount;
  final String rdnBank;
  final String email;

  bool isSameAccount(OpeningAccount other) =>
      loginId == other.loginId && custId == other.custId;

  @override
  List<Object> get props => [
    loginId,
    custId,
    investorNo,
    kseiId,
    name,
    rdnAccount,
    rdnBank,
    email,
  ];
}

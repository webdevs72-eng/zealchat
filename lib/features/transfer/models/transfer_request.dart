/// Transfer Request Model
/// 
/// Represents a bank transfer request with all necessary details

class TransferRequest {
  final double amount;
  final String accountNumber;
  final String accountName;
  final String bankCode;
  final String bankName;
  final String? narration;
  final String pin;
  final bool saveBeneficiary;
  final String? beneficiaryNickname;

  TransferRequest({
    required this.amount,
    required this.accountNumber,
    required this.accountName,
    required this.bankCode,
    required this.bankName,
    this.narration,
    required this.pin,
    this.saveBeneficiary = false,
    this.beneficiaryNickname,
  });

  Map<String, dynamic> toJson() {
    return {
      'amount': amount,
      'accountNumber': accountNumber,
      'accountName': accountName,
      'bankCode': bankCode,
      'bankName': bankName,
      if (narration != null && narration!.isNotEmpty) 'narration': narration,
      'pin': pin,
      'saveBeneficiary': saveBeneficiary,
      if (beneficiaryNickname != null && beneficiaryNickname!.isNotEmpty) 
        'beneficiaryNickname': beneficiaryNickname,
    };
  }

  TransferRequest copyWith({
    double? amount,
    String? accountNumber,
    String? accountName,
    String? bankCode,
    String? bankName,
    String? narration,
    String? pin,
    bool? saveBeneficiary,
    String? beneficiaryNickname,
  }) {
    return TransferRequest(
      amount: amount ?? this.amount,
      accountNumber: accountNumber ?? this.accountNumber,
      accountName: accountName ?? this.accountName,
      bankCode: bankCode ?? this.bankCode,
      bankName: bankName ?? this.bankName,
      narration: narration ?? this.narration,
      pin: pin ?? this.pin,
      saveBeneficiary: saveBeneficiary ?? this.saveBeneficiary,
      beneficiaryNickname: beneficiaryNickname ?? this.beneficiaryNickname,
    );
  }
}

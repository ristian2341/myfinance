class TransferModel {
  final int? id;
  final String uuid;
  final String transferNumber;
  final String transferDate;
  final int sourceCashBankId;
  final String? sourceBankName;
  final int destCashBankId;
  final String? destBankName;
  final int amount;
  final int feeAmount;
  final String referenceNumber;
  final String description;
  final String status; // DRAFT, POSTED
  final int? journalId;
  final String? journalNumber;
  final String createdBy;
  final String createdAt;
  final String? postedBy;
  final String? postedAt;

  TransferModel({
    this.id,
    required this.uuid,
    required this.transferNumber,
    required this.transferDate,
    required this.sourceCashBankId,
    this.sourceBankName,
    required this.destCashBankId,
    this.destBankName,
    required this.amount,
    this.feeAmount = 0,
    required this.referenceNumber,
    required this.description,
    required this.status,
    this.journalId,
    this.journalNumber,
    required this.createdBy,
    required this.createdAt,
    this.postedBy,
    this.postedAt,
  });

  factory TransferModel.fromMap(Map<String, dynamic> map) {
    return TransferModel(
      id: map['id'],
      uuid: map['uuid'] ?? '',
      transferNumber: map['transfer_number'] ?? '',
      transferDate: map['transfer_date'] ?? '',
      sourceCashBankId: map['source_cash_bank_id'] ?? 0,
      sourceBankName: map['source_bank_name'],
      destCashBankId: map['dest_cash_bank_id'] ?? 0,
      destBankName: map['dest_bank_name'],
      amount: map['amount'] ?? 0,
      feeAmount: map['fee_amount'] ?? 0,
      referenceNumber: map['reference_number'] ?? '',
      description: map['description'] ?? '',
      status: map['status'] ?? 'DRAFT',
      journalId: map['journal_id'],
      journalNumber: map['journal_number'],
      createdBy: map['created_by'] ?? '',
      createdAt: map['created_at'] ?? '',
      postedBy: map['posted_by'],
      postedAt: map['posted_at'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'uuid': uuid,
      'transfer_number': transferNumber,
      'transfer_date': transferDate,
      'source_cash_bank_id': sourceCashBankId,
      'dest_cash_bank_id': destCashBankId,
      'amount': amount,
      'fee_amount': feeAmount,
      'reference_number': referenceNumber,
      'description': description,
      'status': status,
      'journal_id': journalId,
      'created_by': createdBy,
      'created_at': createdAt,
      'posted_by': postedBy,
      'posted_at': postedAt,
    };
  }
}

class PurchasePaymentModel {
  final int? id;
  final String uuid;
  final String paymentNumber;
  final String paymentDate;
  final int poReceiptId;
  final String receiptNumber;
  final String? supplierName;
  final int cashBankId;
  final String? cashBankName;
  final String paymentMethod;
  final int amount;
  final String? referenceNumber;
  final String? description;
  final String status;
  final int? journalId;
  final String? journalNumber;
  final String? createdBy;
  final String? createdAt;
  final String? postedBy;
  final String? postedAt;

  PurchasePaymentModel({
    this.id,
    required this.uuid,
    required this.paymentNumber,
    required this.paymentDate,
    required this.poReceiptId,
    required this.receiptNumber,
    this.supplierName,
    required this.cashBankId,
    this.cashBankName,
    this.paymentMethod = 'TRANSFER',
    this.amount = 0,
    this.referenceNumber,
    this.description,
    this.status = 'POSTED',
    this.journalId,
    this.journalNumber,
    this.createdBy,
    this.createdAt,
    this.postedBy,
    this.postedAt,
  });

  factory PurchasePaymentModel.fromMap(Map<String, dynamic> map) {
    return PurchasePaymentModel(
      id: map['id'] as int?,
      uuid: (map['uuid'] ?? '').toString(),
      paymentNumber: (map['payment_number'] ?? '').toString(),
      paymentDate: (map['payment_date'] ?? '').toString(),
      poReceiptId: map['po_receipt_id'] as int? ?? 0,
      receiptNumber: (map['receipt_number'] ?? '').toString(),
      supplierName: map['supplier_name'] as String?,
      cashBankId: map['cash_bank_id'] as int? ?? 0,
      cashBankName: map['cash_bank_name'] as String?,
      paymentMethod: (map['payment_method'] ?? 'TRANSFER').toString(),
      amount: (map['amount'] as num? ?? 0).toInt(),
      referenceNumber: map['reference_number'] as String?,
      description: map['description'] as String?,
      status: (map['status'] ?? 'POSTED').toString(),
      journalId: map['journal_id'] as int?,
      journalNumber: map['journal_number'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: map['created_at'] as String?,
      postedBy: map['posted_by'] as String?,
      postedAt: map['posted_at'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'uuid': uuid,
      'payment_number': paymentNumber,
      'payment_date': paymentDate,
      'po_receipt_id': poReceiptId,
      'receipt_number': receiptNumber,
      'supplier_name': supplierName,
      'cash_bank_id': cashBankId,
      'payment_method': paymentMethod,
      'amount': amount,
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

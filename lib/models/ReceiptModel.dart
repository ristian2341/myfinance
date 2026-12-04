class ReceiptDetailModel {
  final int? id;
  final int? receiptId;
  final String? invoiceRef;
  final int coaId;
  final String? accountCode;
  final String? accountName;
  final String description;
  final int amount;
  final int taxAmount;
  final int? cashFlowId;

  ReceiptDetailModel({
    this.id,
    this.receiptId,
    this.invoiceRef,
    required this.coaId,
    this.accountCode,
    this.accountName,
    required this.description,
    required this.amount,
    this.taxAmount = 0,
    this.cashFlowId,
  });

  factory ReceiptDetailModel.fromMap(Map<String, dynamic> map) {
    return ReceiptDetailModel(
      id: map['id'],
      receiptId: map['receipt_id'],
      invoiceRef: map['invoice_ref'],
      coaId: map['coa_id'],
      accountCode: map['account_code'],
      accountName: map['account_name'],
      description: map['description'] ?? '',
      amount: map['amount'] ?? 0,
      taxAmount: map['tax_amount'] ?? 0,
      cashFlowId: map['cash_flow_id'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (receiptId != null) 'receipt_id': receiptId,
      'invoice_ref': invoiceRef,
      'coa_id': coaId,
      'description': description,
      'amount': amount,
      'tax_amount': taxAmount,
      'cash_flow_id': cashFlowId,
    };
  }
}

class ReceiptModel {
  final int? id;
  final String uuid;
  final String receiptNumber;
  final String receiptDate;
  final String customerName;
  final String receiptType; // INVOICE, OTHER, CAPITAL
  final int cashBankId;
  final String? cashBankName;
  final String paymentMethod; // CASH, BANK, QRIS
  final String referenceNumber;
  final String description;
  final int totalAmount;
  final String status; // DRAFT, POSTED
  final int? journalId;
  final String? journalNumber;
  final String? attachment;
  final String createdBy;
  final String createdAt;
  final String? postedBy;
  final String? postedAt;
  final List<ReceiptDetailModel> details;

  ReceiptModel({
    this.id,
    required this.uuid,
    required this.receiptNumber,
    required this.receiptDate,
    required this.customerName,
    required this.receiptType,
    required this.cashBankId,
    this.cashBankName,
    required this.paymentMethod,
    required this.referenceNumber,
    required this.description,
    required this.totalAmount,
    required this.status,
    this.journalId,
    this.journalNumber,
    this.attachment,
    required this.createdBy,
    required this.createdAt,
    this.postedBy,
    this.postedAt,
    this.details = const [],
  });

  factory ReceiptModel.fromMap(Map<String, dynamic> map, {List<ReceiptDetailModel> details = const []}) {
    return ReceiptModel(
      id: map['id'],
      uuid: map['uuid'] ?? '',
      receiptNumber: map['receipt_number'] ?? '',
      receiptDate: map['receipt_date'] ?? '',
      customerName: map['customer_name'] ?? '',
      receiptType: map['receipt_type'] ?? 'INVOICE',
      cashBankId: map['cash_bank_id'] ?? 0,
      cashBankName: map['cash_bank_name'],
      paymentMethod: map['payment_method'] ?? 'CASH',
      referenceNumber: map['reference_number'] ?? '',
      description: map['description'] ?? '',
      totalAmount: map['total_amount'] ?? 0,
      status: map['status'] ?? 'DRAFT',
      journalId: map['journal_id'],
      journalNumber: map['journal_number'],
      attachment: map['attachment'],
      createdBy: map['created_by'] ?? '',
      createdAt: map['created_at'] ?? '',
      postedBy: map['posted_by'],
      postedAt: map['posted_at'],
      details: details,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'uuid': uuid,
      'receipt_number': receiptNumber,
      'receipt_date': receiptDate,
      'customer_name': customerName,
      'receipt_type': receiptType,
      'cash_bank_id': cashBankId,
      'payment_method': paymentMethod,
      'reference_number': referenceNumber,
      'description': description,
      'total_amount': totalAmount,
      'status': status,
      'journal_id': journalId,
      'attachment': attachment,
      'created_by': createdBy,
      'created_at': createdAt,
      'posted_by': postedBy,
      'posted_at': postedAt,
    };
  }
}

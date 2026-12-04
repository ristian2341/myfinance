class PaymentDetailModel {
  final int? id;
  final int? paymentId;
  final String? invoiceRef;
  final int coaId;
  final String? accountCode;
  final String? accountName;
  final String description;
  final int amount;
  final int taxAmount;
  final int? cashFlowId;

  PaymentDetailModel({
    this.id,
    this.paymentId,
    this.invoiceRef,
    required this.coaId,
    this.accountCode,
    this.accountName,
    required this.description,
    required this.amount,
    this.taxAmount = 0,
    this.cashFlowId,
  });

  factory PaymentDetailModel.fromMap(Map<String, dynamic> map) {
    return PaymentDetailModel(
      id: map['id'],
      paymentId: map['payment_id'],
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
      if (paymentId != null) 'payment_id': paymentId,
      'invoice_ref': invoiceRef,
      'coa_id': coaId,
      'description': description,
      'amount': amount,
      'tax_amount': taxAmount,
      'cash_flow_id': cashFlowId,
    };
  }
}

class PaymentModel {
  final int? id;
  final String uuid;
  final String paymentNumber;
  final String paymentDate;
  final String payeeName;
  final String paymentType; // EXPENSE, SUPPLIER, ASSET, WITHDRAWAL
  final int cashBankId;
  final String? cashBankName;
  final String paymentMethod; // TRANSFER, CASH, GIRO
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
  final List<PaymentDetailModel> details;

  PaymentModel({
    this.id,
    required this.uuid,
    required this.paymentNumber,
    required this.paymentDate,
    required this.payeeName,
    required this.paymentType,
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

  factory PaymentModel.fromMap(Map<String, dynamic> map, {List<PaymentDetailModel> details = const []}) {
    return PaymentModel(
      id: map['id'],
      uuid: map['uuid'] ?? '',
      paymentNumber: map['payment_number'] ?? '',
      paymentDate: map['payment_date'] ?? '',
      payeeName: map['payee_name'] ?? '',
      paymentType: map['payment_type'] ?? 'EXPENSE',
      cashBankId: map['cash_bank_id'] ?? 0,
      cashBankName: map['cash_bank_name'],
      paymentMethod: map['payment_method'] ?? 'TRANSFER',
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
      'payment_number': paymentNumber,
      'payment_date': paymentDate,
      'payee_name': payeeName,
      'payment_type': paymentType,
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

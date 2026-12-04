class PoReceiptDetailModel {
  final int? id;
  final int? receiptId;
  final int? itemId;
  final String? itemCode;
  final String itemName;
  final String? itemTypeName;
  final int? coaId;
  final String? accountCode;
  final String? accountName;
  final String unit;
  final double qty;
  final int unitPrice;
  final int subtotal;
  final String? notes;

  PoReceiptDetailModel({
    this.id,
    this.receiptId,
    this.itemId,
    this.itemCode,
    required this.itemName,
    this.itemTypeName,
    this.coaId,
    this.accountCode,
    this.accountName,
    this.unit = 'PCS',
    this.qty = 1,
    this.unitPrice = 0,
    this.subtotal = 0,
    this.notes,
  });

  factory PoReceiptDetailModel.fromMap(Map<String, dynamic> map) {
    return PoReceiptDetailModel(
      id: map['id'] as int?,
      receiptId: map['receipt_id'] as int?,
      itemId: map['item_id'] as int?,
      itemCode: map['item_code'] as String?,
      itemName: (map['item_name'] ?? '').toString(),
      itemTypeName: map['item_type_name'] as String?,
      coaId: map['coa_id'] as int?,
      accountCode: map['account_code'] as String?,
      accountName: map['account_name'] as String?,
      unit: (map['unit'] ?? 'PCS').toString(),
      qty: (map['qty'] as num? ?? 1).toDouble(),
      unitPrice: (map['unit_price'] as num? ?? 0).toInt(),
      subtotal: (map['subtotal'] as num? ?? 0).toInt(),
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (receiptId != null) 'receipt_id': receiptId,
      'item_id': itemId,
      'item_code': itemCode,
      'item_name': itemName,
      'item_type_name': itemTypeName,
      'coa_id': coaId,
      'unit': unit,
      'qty': qty,
      'unit_price': unitPrice,
      'subtotal': subtotal,
      'notes': notes,
    };
  }
}

class PoReceiptModel {
  final int? id;
  final String uuid;
  final String receiptNumber;
  final String receiptDate;
  final int? poId;
  final String? poNumber;
  final int? prId;
  final String? prNumber;
  final String supplierName;
  final int? apCoaId;
  final String? apAccountCode;
  final String? apAccountName;
  final String? description;
  final int totalAmount;
  final int paidAmount;
  final String paymentStatus;
  final String status;
  final int? journalId;
  final String? journalNumber;
  final String? createdBy;
  final String? createdAt;
  final String? postedBy;
  final String? postedAt;
  final List<PoReceiptDetailModel> details;

  PoReceiptModel({
    this.id,
    required this.uuid,
    required this.receiptNumber,
    required this.receiptDate,
    this.poId,
    this.poNumber,
    this.prId,
    this.prNumber,
    required this.supplierName,
    this.apCoaId,
    this.apAccountCode,
    this.apAccountName,
    this.description,
    this.totalAmount = 0,
    this.paidAmount = 0,
    this.paymentStatus = 'UNPAID',
    this.status = 'DRAFT',
    this.journalId,
    this.journalNumber,
    this.createdBy,
    this.createdAt,
    this.postedBy,
    this.postedAt,
    this.details = const [],
  });

  int get remainingAmount => (totalAmount - paidAmount).clamp(0, totalAmount);

  factory PoReceiptModel.fromMap(
    Map<String, dynamic> map, {
    List<PoReceiptDetailModel> details = const [],
  }) {
    return PoReceiptModel(
      id: map['id'] as int?,
      uuid: (map['uuid'] ?? '').toString(),
      receiptNumber: (map['receipt_number'] ?? '').toString(),
      receiptDate: (map['receipt_date'] ?? '').toString(),
      poId: map['po_id'] as int?,
      poNumber: map['po_number'] as String?,
      prId: map['pr_id'] as int?,
      prNumber: map['pr_number'] as String?,
      supplierName: (map['supplier_name'] ?? '').toString(),
      apCoaId: map['ap_coa_id'] as int?,
      apAccountCode: map['ap_account_code'] as String?,
      apAccountName: map['ap_account_name'] as String?,
      description: map['description'] as String?,
      totalAmount: (map['total_amount'] as num? ?? 0).toInt(),
      paidAmount: (map['paid_amount'] as num? ?? 0).toInt(),
      paymentStatus: (map['payment_status'] ?? 'UNPAID').toString(),
      status: (map['status'] ?? 'DRAFT').toString(),
      journalId: map['journal_id'] as int?,
      journalNumber: map['journal_number'] as String?,
      createdBy: map['created_by'] as String?,
      createdAt: map['created_at'] as String?,
      postedBy: map['posted_by'] as String?,
      postedAt: map['posted_at'] as String?,
      details: details,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'uuid': uuid,
      'receipt_number': receiptNumber,
      'receipt_date': receiptDate,
      'po_id': poId,
      'po_number': poNumber,
      'pr_id': prId,
      'pr_number': prNumber,
      'supplier_name': supplierName,
      'ap_coa_id': apCoaId,
      'description': description,
      'total_amount': totalAmount,
      'paid_amount': paidAmount,
      'payment_status': paymentStatus,
      'status': status,
      'journal_id': journalId,
      'created_by': createdBy,
      'created_at': createdAt,
      'posted_by': postedBy,
      'posted_at': postedAt,
    };
  }
}

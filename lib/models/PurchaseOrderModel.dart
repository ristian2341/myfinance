class PurchaseOrderDetailModel {
  final int? id;
  final int? poId;
  final int? itemId;
  final String? itemCode;
  final String itemName;
  final String unit;
  final double qty;
  final int unitPrice;
  final int subtotal;
  final double receivedQty;
  final String? notes;

  PurchaseOrderDetailModel({
    this.id,
    this.poId,
    this.itemId,
    this.itemCode,
    required this.itemName,
    this.unit = 'PCS',
    this.qty = 1,
    this.unitPrice = 0,
    this.subtotal = 0,
    this.receivedQty = 0,
    this.notes,
  });

  factory PurchaseOrderDetailModel.fromMap(Map<String, dynamic> map) {
    return PurchaseOrderDetailModel(
      id: map['id'] as int?,
      poId: map['po_id'] as int?,
      itemId: map['item_id'] as int?,
      itemCode: map['item_code'] as String?,
      itemName: (map['item_name'] ?? '').toString(),
      unit: (map['unit'] ?? 'PCS').toString(),
      qty: (map['qty'] as num? ?? 1).toDouble(),
      unitPrice: (map['unit_price'] as num? ?? 0).toInt(),
      subtotal: (map['subtotal'] as num? ?? 0).toInt(),
      receivedQty: (map['received_qty'] as num? ?? 0).toDouble(),
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (poId != null) 'po_id': poId,
      'item_id': itemId,
      'item_code': itemCode,
      'item_name': itemName,
      'unit': unit,
      'qty': qty,
      'unit_price': unitPrice,
      'subtotal': subtotal,
      'received_qty': receivedQty,
      'notes': notes,
    };
  }
}

class PurchaseOrderModel {
  final int? id;
  final String uuid;
  final String poNumber;
  final String poDate;
  final int? prId;
  final String? prNumber;
  final String supplierName;
  final String? expectedDate;
  final String? description;
  final int totalAmount;
  final String status;
  final String? createdBy;
  final String? createdAt;
  final String? updatedAt;
  final List<PurchaseOrderDetailModel> details;

  PurchaseOrderModel({
    this.id,
    required this.uuid,
    required this.poNumber,
    required this.poDate,
    this.prId,
    this.prNumber,
    required this.supplierName,
    this.expectedDate,
    this.description,
    this.totalAmount = 0,
    this.status = 'DRAFT',
    this.createdBy,
    this.createdAt,
    this.updatedAt,
    this.details = const [],
  });

  factory PurchaseOrderModel.fromMap(
    Map<String, dynamic> map, {
    List<PurchaseOrderDetailModel> details = const [],
  }) {
    return PurchaseOrderModel(
      id: map['id'] as int?,
      uuid: (map['uuid'] ?? '').toString(),
      poNumber: (map['po_number'] ?? '').toString(),
      poDate: (map['po_date'] ?? '').toString(),
      prId: map['pr_id'] as int?,
      prNumber: map['pr_number'] as String?,
      supplierName: (map['supplier_name'] ?? '').toString(),
      expectedDate: map['expected_date'] as String?,
      description: map['description'] as String?,
      totalAmount: (map['total_amount'] as num? ?? 0).toInt(),
      status: (map['status'] ?? 'DRAFT').toString(),
      createdBy: map['created_by'] as String?,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
      details: details,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'uuid': uuid,
      'po_number': poNumber,
      'po_date': poDate,
      'pr_id': prId,
      'pr_number': prNumber,
      'supplier_name': supplierName,
      'expected_date': expectedDate,
      'description': description,
      'total_amount': totalAmount,
      'status': status,
      'created_by': createdBy,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

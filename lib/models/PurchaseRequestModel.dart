class PurchaseRequestDetailModel {
  final int? id;
  final int? prId;
  final int? itemId;
  final String? itemCode;
  final String itemName;
  final String unit;
  final double qty;
  final int estimatedPrice;
  final int subtotal;
  final String? notes;

  PurchaseRequestDetailModel({
    this.id,
    this.prId,
    this.itemId,
    this.itemCode,
    required this.itemName,
    this.unit = 'PCS',
    this.qty = 1,
    this.estimatedPrice = 0,
    this.subtotal = 0,
    this.notes,
  });

  factory PurchaseRequestDetailModel.fromMap(Map<String, dynamic> map) {
    return PurchaseRequestDetailModel(
      id: map['id'] as int?,
      prId: map['pr_id'] as int?,
      itemId: map['item_id'] as int?,
      itemCode: map['item_code'] as String?,
      itemName: (map['item_name'] ?? '').toString(),
      unit: (map['unit'] ?? 'PCS').toString(),
      qty: (map['qty'] as num? ?? 1).toDouble(),
      estimatedPrice: (map['estimated_price'] as num? ?? 0).toInt(),
      subtotal: (map['subtotal'] as num? ?? 0).toInt(),
      notes: map['notes'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      if (prId != null) 'pr_id': prId,
      'item_id': itemId,
      'item_code': itemCode,
      'item_name': itemName,
      'unit': unit,
      'qty': qty,
      'estimated_price': estimatedPrice,
      'subtotal': subtotal,
      'notes': notes,
    };
  }
}

class PurchaseRequestModel {
  final int? id;
  final String uuid;
  final String prNumber;
  final String prDate;
  final String requesterUserCode;
  final String requesterName;
  final String? department;
  final String? neededDate;
  final String? description;
  final int totalEstimatedAmount;
  final String status;
  final String? createdBy;
  final String? createdAt;
  final String? updatedAt;
  final List<PurchaseRequestDetailModel> details;

  PurchaseRequestModel({
    this.id,
    required this.uuid,
    required this.prNumber,
    required this.prDate,
    required this.requesterUserCode,
    required this.requesterName,
    this.department,
    this.neededDate,
    this.description,
    this.totalEstimatedAmount = 0,
    this.status = 'DRAFT',
    this.createdBy,
    this.createdAt,
    this.updatedAt,
    this.details = const [],
  });

  factory PurchaseRequestModel.fromMap(
    Map<String, dynamic> map, {
    List<PurchaseRequestDetailModel> details = const [],
  }) {
    return PurchaseRequestModel(
      id: map['id'] as int?,
      uuid: (map['uuid'] ?? '').toString(),
      prNumber: (map['pr_number'] ?? '').toString(),
      prDate: (map['pr_date'] ?? '').toString(),
      requesterUserCode: (map['requester_user_code'] ?? '').toString(),
      requesterName: (map['requester_name'] ?? '').toString(),
      department: map['department'] as String?,
      neededDate: map['needed_date'] as String?,
      description: map['description'] as String?,
      totalEstimatedAmount: (map['total_estimated_amount'] as num? ?? 0).toInt(),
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
      'pr_number': prNumber,
      'pr_date': prDate,
      'requester_user_code': requesterUserCode,
      'requester_name': requesterName,
      'department': department,
      'needed_date': neededDate,
      'description': description,
      'total_estimated_amount': totalEstimatedAmount,
      'status': status,
      'created_by': createdBy,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

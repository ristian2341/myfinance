class ItemModel {
  final int? id;
  final String code;
  final String? barcode;
  final String name;
  final int itemTypeId;
  final String? itemTypeCode;
  final String? itemTypeName;
  final int? coaId;
  final String? accountCode;
  final String? accountName;
  final String unit;
  final int defaultPrice;
  final double currentStock;
  final String? description;
  final bool isActive;
  final String? createdAt;
  final String? updatedAt;

  ItemModel({
    this.id,
    required this.code,
    this.barcode,
    required this.name,
    required this.itemTypeId,
    this.itemTypeCode,
    this.itemTypeName,
    this.coaId,
    this.accountCode,
    this.accountName,
    this.unit = 'PCS',
    this.defaultPrice = 0,
    this.currentStock = 0,
    this.description,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory ItemModel.fromMap(Map<String, dynamic> map) {
    return ItemModel(
      id: map['id'] as int?,
      code: (map['code'] ?? '').toString(),
      barcode: map['barcode'] != null ? map['barcode'].toString() : null,
      name: (map['name'] ?? '').toString(),
      itemTypeId: map['item_type_id'] as int? ?? 0,
      itemTypeCode: map['item_type_code'] as String?,
      itemTypeName: map['item_type_name'] as String?,
      coaId: map['coa_id'] as int?,
      accountCode: map['account_code'] as String?,
      accountName: map['account_name'] as String?,
      unit: (map['unit'] ?? 'PCS').toString(),
      defaultPrice: (map['default_price'] as num? ?? 0).toInt(),
      currentStock: (map['current_stock'] as num? ?? 0).toDouble(),
      description: map['description'] as String?,
      isActive: (map['is_active'] as int? ?? 1) == 1,
      createdAt: map['created_at'] as String?,
      updatedAt: map['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'code': code,
      'barcode': barcode,
      'name': name,
      'item_type_id': itemTypeId,
      'coa_id': coaId,
      'unit': unit,
      'default_price': defaultPrice,
      'current_stock': currentStock,
      'description': description,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

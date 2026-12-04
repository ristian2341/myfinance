class ItemTypeModel {
  final int? id;
  final String code;
  final String name;
  final int? coaId;
  final String? accountCode;
  final String? accountName;
  final String? description;
  final bool isActive;
  final String? createdAt;
  final String? updatedAt;

  ItemTypeModel({
    this.id,
    required this.code,
    required this.name,
    this.coaId,
    this.accountCode,
    this.accountName,
    this.description,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory ItemTypeModel.fromMap(Map<String, dynamic> map) {
    return ItemTypeModel(
      id: map['id'] as int?,
      code: (map['code'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
      coaId: map['coa_id'] as int?,
      accountCode: map['account_code'] as String?,
      accountName: map['account_name'] as String?,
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
      'name': name,
      'coa_id': coaId,
      'description': description,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

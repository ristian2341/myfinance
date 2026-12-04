class UnitModel {
  final int? id;
  final String code;
  final String name;
  final String? description;
  final bool isActive;
  final String? createdAt;
  final String? updatedAt;

  UnitModel({
    this.id,
    required this.code,
    required this.name,
    this.description,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  factory UnitModel.fromMap(Map<String, dynamic> map) {
    bool parseBool(dynamic val) =>
        val == true || val == 1 || val == '1' || val.toString().toLowerCase() == 'true';

    return UnitModel(
      id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? ''),
      code: (map['code'] ?? '').toString().trim(),
      name: (map['name'] ?? '').toString().trim(),
      description: map['description']?.toString(),
      isActive: parseBool(map['is_active'] ?? 1),
      createdAt: map['created_at']?.toString(),
      updatedAt: map['updated_at']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'code': code.toUpperCase(),
      'name': name,
      'description': description,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

class MasterCashFlowModel {
  final String code;
  final String? parentCode;
  final String nama;
  final double debet;
  final double kredit;
  final String? createdAt;
  final String? createdBy;
  final String? updatedBy;
  final String? updatedAt;
  final String? parentNama;

  MasterCashFlowModel({
    required this.code,
    this.parentCode,
    required this.nama,
    this.debet = 0.0,
    this.kredit = 0.0,
    this.createdAt,
    this.createdBy,
    this.updatedBy,
    this.updatedAt,
    this.parentNama,
  });

  factory MasterCashFlowModel.fromMap(Map<String, dynamic> map) {
    return MasterCashFlowModel(
      code: map['code']?.toString() ?? '',
      parentCode: (map['parent_code'] != null && map['parent_code'].toString().isNotEmpty)
          ? map['parent_code'].toString()
          : null,
      nama: map['nama']?.toString() ?? '',
      debet: (map['debet'] is num)
          ? (map['debet'] as num).toDouble()
          : (double.tryParse(map['debet']?.toString() ?? '0') ?? 0.0),
      kredit: (map['kredit'] is num)
          ? (map['kredit'] as num).toDouble()
          : (double.tryParse(map['kredit']?.toString() ?? '0') ?? 0.0),
      createdAt: map['created_at']?.toString(),
      createdBy: map['created_by']?.toString(),
      updatedBy: map['updated_by']?.toString(),
      updatedAt: map['updated_at']?.toString(),
      parentNama: map['parent_nama']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'parent_code': (parentCode != null && parentCode!.trim().isNotEmpty) ? parentCode : null,
      'nama': nama,
      'debet': debet,
      'kredit': kredit,
      'created_at': createdAt,
      'created_by': createdBy,
      'updated_by': updatedBy,
      'updated_at': updatedAt,
    };
  }
}


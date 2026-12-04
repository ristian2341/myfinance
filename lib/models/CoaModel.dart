class CoaModel {
  final int? id;
  final String uuid;
  final String accountCode;
  final String accountName;
  final int? parentId;
  final String accountType; // ASSET, LIABILITY, EQUITY, REVENUE, EXPENSE, CONTRA_ASSET, CONTRA_REVENUE
  final String accountCategory;
  final String normalBalance; // DEBIT / KREDIT
  final bool isHeader;
  final bool isPostable;
  final bool isCashAccount;
  final bool isActive;
  final String? description;
  final String? createdAt;
  final String? updatedAt;
  final String? createdBy;
  final String? parentName;

  CoaModel({
    this.id,
    required this.uuid,
    required this.accountCode,
    required this.accountName,
    this.parentId,
    required this.accountType,
    required this.accountCategory,
    required this.normalBalance,
    this.isHeader = false,
    this.isPostable = true,
    this.isCashAccount = false,
    this.isActive = true,
    this.description,
    this.createdAt,
    this.updatedAt,
    this.createdBy,
    this.parentName,
  });

  factory CoaModel.fromMap(Map<String, dynamic> map) {
    bool parseBool(dynamic val) =>
        val == true || val == 1 || val == '1' || val.toString().toLowerCase() == 'true';

    return CoaModel(
      id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? ''),
      uuid: map['uuid']?.toString() ?? '',
      accountCode: map['account_code']?.toString() ?? '',
      accountName: map['account_name']?.toString() ?? '',
      parentId: map['parent_id'] is int
          ? map['parent_id']
          : int.tryParse(map['parent_id']?.toString() ?? ''),
      accountType: map['account_type']?.toString() ?? 'ASSET',
      accountCategory: map['account_category']?.toString() ?? 'Aset Lancar',
      normalBalance: map['normal_balance']?.toString() ?? 'DEBIT',
      isHeader: parseBool(map['is_header']),
      isPostable: parseBool(map['is_postable']),
      isCashAccount: parseBool(map['is_cash_account']),
      isActive: parseBool(map['is_active'] ?? 1),
      description: map['description']?.toString(),
      createdAt: map['created_at']?.toString(),
      updatedAt: map['updated_at']?.toString(),
      createdBy: map['created_by']?.toString(),
      parentName: map['parent_name']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'uuid': uuid,
      'account_code': accountCode,
      'account_name': accountName,
      'parent_id': parentId,
      'account_type': accountType,
      'account_category': accountCategory,
      'normal_balance': normalBalance,
      'is_header': isHeader ? 1 : 0,
      'is_postable': isPostable ? 1 : 0,
      'is_cash_account': isCashAccount ? 1 : 0,
      'is_active': isActive ? 1 : 0,
      'description': description,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'created_by': createdBy,
    };
  }
}

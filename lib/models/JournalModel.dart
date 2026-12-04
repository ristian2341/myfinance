class JournalModel {
  final int? id;
  final String uuid;
  final String journalNumber;
  final String journalDate;
  final String? referenceNumber;
  final String journalType; // JU, JKM, JKK, JP, JPEN
  final String description;
  final int? periodId;
  final int totalDebit;
  final int totalCredit;
  final String status; // DRAFT, POSTED, REVERSED, CANCELLED
  final String? sourceModule;
  final String? sourceId;
  final String? sourceDocument;
  final String? createdBy;
  final String? createdAt;
  final String? postedBy;
  final String? postedAt;
  final String? reversedBy;
  final String? reversedAt;
  final List<JournalDetailModel> details;

  JournalModel({
    this.id,
    required this.uuid,
    required this.journalNumber,
    required this.journalDate,
    this.referenceNumber,
    this.journalType = 'JU',
    required this.description,
    this.periodId,
    required this.totalDebit,
    required this.totalCredit,
    this.status = 'DRAFT',
    this.sourceModule,
    this.sourceId,
    this.sourceDocument,
    this.createdBy,
    this.createdAt,
    this.postedBy,
    this.postedAt,
    this.reversedBy,
    this.reversedAt,
    this.details = const [],
  });

  bool get isBalanced => totalDebit == totalCredit && totalDebit > 0;
  bool get isPosted => status == 'POSTED';
  bool get isDraft => status == 'DRAFT';
  bool get isReversed => status == 'REVERSED';

  factory JournalModel.fromMap(Map<String, dynamic> map, {List<JournalDetailModel> details = const []}) {
    return JournalModel(
      id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? ''),
      uuid: map['uuid']?.toString() ?? '',
      journalNumber: map['journal_number']?.toString() ?? '',
      journalDate: map['journal_date']?.toString() ?? '',
      referenceNumber: map['reference_number']?.toString(),
      journalType: map['journal_type']?.toString() ?? 'JU',
      description: map['description']?.toString() ?? '',
      periodId: map['period_id'] is int ? map['period_id'] : int.tryParse(map['period_id']?.toString() ?? ''),
      totalDebit: (map['total_debit'] is num) ? (map['total_debit'] as num).toInt() : (int.tryParse(map['total_debit']?.toString() ?? '0') ?? 0),
      totalCredit: (map['total_credit'] is num) ? (map['total_credit'] as num).toInt() : (int.tryParse(map['total_credit']?.toString() ?? '0') ?? 0),
      status: map['status']?.toString() ?? 'DRAFT',
      sourceModule: map['source_module']?.toString(),
      sourceId: map['source_id']?.toString(),
      sourceDocument: map['source_document']?.toString(),
      createdBy: map['created_by']?.toString(),
      createdAt: map['created_at']?.toString(),
      postedBy: map['posted_by']?.toString(),
      postedAt: map['posted_at']?.toString(),
      reversedBy: map['reversed_by']?.toString(),
      reversedAt: map['reversed_at']?.toString(),
      details: details,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'uuid': uuid,
      'journal_number': journalNumber,
      'journal_date': journalDate,
      'reference_number': referenceNumber,
      'journal_type': journalType,
      'description': description,
      'period_id': periodId,
      'total_debit': totalDebit,
      'total_credit': totalCredit,
      'status': status,
      'source_module': sourceModule,
      'source_id': sourceId,
      'source_document': sourceDocument,
      'created_by': createdBy,
      'created_at': createdAt,
      'posted_by': postedBy,
      'posted_at': postedAt,
      'reversed_by': reversedBy,
      'reversed_at': reversedAt,
    };
  }
}

class JournalDetailModel {
  final int? id;
  final int? journalId;
  final int coaId;
  final String accountCode;
  final String accountName;
  final String? description;
  final int debit;
  final int credit;
  final String? reference;
  final int? cashFlowId;

  JournalDetailModel({
    this.id,
    this.journalId,
    required this.coaId,
    required this.accountCode,
    required this.accountName,
    this.description,
    this.debit = 0,
    this.credit = 0,
    this.reference,
    this.cashFlowId,
  });

  factory JournalDetailModel.fromMap(Map<String, dynamic> map) {
    return JournalDetailModel(
      id: map['id'] is int ? map['id'] : int.tryParse(map['id']?.toString() ?? ''),
      journalId: map['journal_id'] is int ? map['journal_id'] : int.tryParse(map['journal_id']?.toString() ?? ''),
      coaId: map['coa_id'] is int ? map['coa_id'] : (int.tryParse(map['coa_id']?.toString() ?? '0') ?? 0),
      accountCode: map['account_code']?.toString() ?? '',
      accountName: map['account_name']?.toString() ?? '',
      description: map['description']?.toString(),
      debit: (map['debit'] is num) ? (map['debit'] as num).toInt() : (int.tryParse(map['debit']?.toString() ?? '0') ?? 0),
      credit: (map['credit'] is num) ? (map['credit'] as num).toInt() : (int.tryParse(map['credit']?.toString() ?? '0') ?? 0),
      reference: map['reference']?.toString(),
      cashFlowId: map['cash_flow_id'] is int ? map['cash_flow_id'] : int.tryParse(map['cash_flow_id']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toMap({int? parentJournalId}) {
    return {
      if (id != null) 'id': id,
      'journal_id': parentJournalId ?? journalId,
      'coa_id': coaId,
      'account_code': accountCode,
      'account_name': accountName,
      'description': description,
      'debit': debit,
      'credit': credit,
      'reference': reference,
      'cash_flow_id': cashFlowId,
    };
  }
}

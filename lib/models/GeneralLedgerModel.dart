class LedgerItemModel {
  final String date;
  final String journalNumber;
  final String? referenceNumber;
  final String description;
  final int debit;
  final int credit;
  final int runningBalance;

  LedgerItemModel({
    required this.date,
    required this.journalNumber,
    this.referenceNumber,
    required this.description,
    required this.debit,
    required this.credit,
    required this.runningBalance,
  });
}

class GeneralLedgerModel {
  final int coaId;
  final String accountCode;
  final String accountName;
  final String normalBalance; // DEBIT / KREDIT
  final int openingBalance;
  final int totalDebit;
  final int totalCredit;
  final int endingBalance;
  final List<LedgerItemModel> items;

  GeneralLedgerModel({
    required this.coaId,
    required this.accountCode,
    required this.accountName,
    required this.normalBalance,
    required this.openingBalance,
    required this.totalDebit,
    required this.totalCredit,
    required this.endingBalance,
    required this.items,
  });
}

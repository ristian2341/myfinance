class TrialBalanceItemModel {
  final int coaId;
  final String accountCode;
  final String accountName;
  final String accountCategory;
  final String normalBalance;
  final int openingDebit;
  final int openingCredit;
  final int movementDebit;
  final int movementCredit;
  final int endingDebit;
  final int endingCredit;

  TrialBalanceItemModel({
    required this.coaId,
    required this.accountCode,
    required this.accountName,
    required this.accountCategory,
    required this.normalBalance,
    required this.openingDebit,
    required this.openingCredit,
    required this.movementDebit,
    required this.movementCredit,
    required this.endingDebit,
    required this.endingCredit,
  });
}

class TrialBalanceModel {
  final List<TrialBalanceItemModel> items;
  final int totalOpeningDebit;
  final int totalOpeningCredit;
  final int totalMovementDebit;
  final int totalMovementCredit;
  final int totalEndingDebit;
  final int totalEndingCredit;

  TrialBalanceModel({
    required this.items,
    required this.totalOpeningDebit,
    required this.totalOpeningCredit,
    required this.totalMovementDebit,
    required this.totalMovementCredit,
    required this.totalEndingDebit,
    required this.totalEndingCredit,
  });

  bool get isBalanced => totalEndingDebit == totalEndingCredit;
}

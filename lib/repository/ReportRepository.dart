import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class ReportLineItem {
  final String code;
  final String name;
  final int amount;

  ReportLineItem({
    required this.code,
    required this.name,
    required this.amount,
  });
}

class IncomeStatementData {
  final String startDate;
  final String endDate;
  final List<ReportLineItem> revenues;
  final int totalRevenue;
  final List<ReportLineItem> cogs;
  final int totalCogs;
  final int grossProfit;
  final List<ReportLineItem> operationalExpenses;
  final int totalOperationalExpenses;
  final int operatingProfit;
  final List<ReportLineItem> otherExpenses;
  final int totalOtherExpenses;
  final int netProfit;

  IncomeStatementData({
    required this.startDate,
    required this.endDate,
    required this.revenues,
    required this.totalRevenue,
    required this.cogs,
    required this.totalCogs,
    required this.grossProfit,
    required this.operationalExpenses,
    required this.totalOperationalExpenses,
    required this.operatingProfit,
    required this.otherExpenses,
    required this.totalOtherExpenses,
    required this.netProfit,
  });
}

class BalanceSheetSection {
  final String title;
  final List<ReportLineItem> items;
  final int total;

  BalanceSheetSection({
    required this.title,
    required this.items,
    required this.total,
  });
}

class BalanceSheetData {
  final String asOfDate;
  final BalanceSheetSection currentAssets;
  final BalanceSheetSection fixedAssets;
  final int totalAssets;
  final BalanceSheetSection shortTermLiabilities;
  final BalanceSheetSection longTermLiabilities;
  final int totalLiabilities;
  final BalanceSheetSection equity;
  final int totalEquity;
  final int totalLiabilitiesAndEquity;
  final bool isBalanced;

  BalanceSheetData({
    required this.asOfDate,
    required this.currentAssets,
    required this.fixedAssets,
    required this.totalAssets,
    required this.shortTermLiabilities,
    required this.longTermLiabilities,
    required this.totalLiabilities,
    required this.equity,
    required this.totalEquity,
    required this.totalLiabilitiesAndEquity,
    required this.isBalanced,
  });
}

class CashFlowActivity {
  final String title;
  final List<ReportLineItem> items;
  final int netAmount;

  CashFlowActivity({
    required this.title,
    required this.items,
    required this.netAmount,
  });
}

class CashFlowData {
  final String startDate;
  final String endDate;
  final CashFlowActivity operatingActivity;
  final CashFlowActivity investingActivity;
  final CashFlowActivity financingActivity;
  final int netCashChange;
  final int openingCashBalance;
  final int endingCashBalance;

  CashFlowData({
    required this.startDate,
    required this.endDate,
    required this.operatingActivity,
    required this.investingActivity,
    required this.financingActivity,
    required this.netCashChange,
    required this.openingCashBalance,
    required this.endingCashBalance,
  });
}

class ReportRepository {
  final Database db;

  ReportRepository(this.db);

  /// 1. LAPORAN LABA RUGI (INCOME STATEMENT)
  Future<IncomeStatementData> getIncomeStatement({
    required String startDate,
    required String endDate,
  }) async {
    final sql = '''
      SELECT 
        c.account_code,
        c.account_name,
        c.account_type,
        c.account_category,
        c.normal_balance,
        COALESCE(SUM(jd.debit), 0) as total_debit,
        COALESCE(SUM(jd.credit), 0) as total_credit
      FROM m_coa c
      LEFT JOIN t_journal_detail jd ON c.id = jd.coa_id
      LEFT JOIN t_journal j ON jd.journal_id = j.id 
        AND j.status = 'POSTED' 
        AND j.journal_date >= ? 
        AND j.journal_date <= ?
      WHERE c.account_type IN ('REVENUE', 'CONTRA_REVENUE', 'EXPENSE')
      GROUP BY c.id
      HAVING total_debit > 0 OR total_credit > 0 OR c.is_postable = 1
      ORDER BY c.account_code ASC
    ''';

    final rows = await db.rawQuery(sql, [startDate, endDate]);

    final List<ReportLineItem> revenues = [];
    final List<ReportLineItem> cogs = [];
    final List<ReportLineItem> operationalExpenses = [];
    final List<ReportLineItem> otherExpenses = [];

    int totRev = 0;
    int totCogs = 0;
    int totOpExp = 0;
    int totOthExp = 0;

    for (var r in rows) {
      final code = r['account_code'] as String;
      final name = r['account_name'] as String;
      final type = r['account_type'] as String;
      final cat = r['account_category'] as String? ?? '';
      final bal = r['normal_balance'] as String;
      final debit = r['total_debit'] as int? ?? 0;
      final credit = r['total_credit'] as int? ?? 0;

      // Net movement calculation based on normal balance
      final net = (bal == 'DEBIT') ? (debit - credit) : (credit - debit);
      if (net == 0 && (debit == 0 && credit == 0)) continue;

      if (type == 'REVENUE') {
        revenues.add(ReportLineItem(code: code, name: name, amount: net));
        totRev += net;
      } else if (type == 'CONTRA_REVENUE') {
        revenues.add(ReportLineItem(code: code, name: name, amount: -net));
        totRev -= net;
      } else if (cat.toLowerCase().contains('hpp')) {
        cogs.add(ReportLineItem(code: code, name: name, amount: net));
        totCogs += net;
      } else if (cat.toLowerCase().contains('beban lainnya') || code.startsWith('62')) {
        otherExpenses.add(ReportLineItem(code: code, name: name, amount: net));
        totOthExp += net;
      } else {
        operationalExpenses.add(ReportLineItem(code: code, name: name, amount: net));
        totOpExp += net;
      }
    }

    final grossProfit = totRev - totCogs;
    final operatingProfit = grossProfit - totOpExp;
    final netProfit = operatingProfit - totOthExp;

    return IncomeStatementData(
      startDate: startDate,
      endDate: endDate,
      revenues: revenues,
      totalRevenue: totRev,
      cogs: cogs,
      totalCogs: totCogs,
      grossProfit: grossProfit,
      operationalExpenses: operationalExpenses,
      totalOperationalExpenses: totOpExp,
      operatingProfit: operatingProfit,
      otherExpenses: otherExpenses,
      totalOtherExpenses: totOthExp,
      netProfit: netProfit,
    );
  }

  /// 2. LAPORAN POSISI KEUANGAN / NERACA (BALANCE SHEET)
  Future<BalanceSheetData> getBalanceSheet({
    required String asOfDate,
  }) async {
    // 1. Get all Assets, Liabilities, and Equity accounts with their cumulative balance up to asOfDate
    final sql = '''
      SELECT 
        c.account_code,
        c.account_name,
        c.account_type,
        c.account_category,
        c.normal_balance,
        COALESCE(SUM(jd.debit), 0) as total_debit,
        COALESCE(SUM(jd.credit), 0) as total_credit
      FROM m_coa c
      LEFT JOIN t_journal_detail jd ON c.id = jd.coa_id
      LEFT JOIN t_journal j ON jd.journal_id = j.id 
        AND j.status = 'POSTED' 
        AND j.journal_date <= ?
      WHERE c.account_type IN ('ASSET', 'CONTRA_ASSET', 'LIABILITY', 'EQUITY')
      GROUP BY c.id
      ORDER BY c.account_code ASC
    ''';

    final rows = await db.rawQuery(sql, [asOfDate]);

    final List<ReportLineItem> curAssets = [];
    final List<ReportLineItem> fixAssets = [];
    final List<ReportLineItem> shortLiab = [];
    final List<ReportLineItem> longLiab = [];
    final List<ReportLineItem> eqItems = [];

    int totCurAssets = 0;
    int totFixAssets = 0;
    int totShortLiab = 0;
    int totLongLiab = 0;
    int totEq = 0;

    for (var r in rows) {
      final code = r['account_code'] as String;
      final name = r['account_name'] as String;
      final type = r['account_type'] as String;
      final cat = (r['account_category'] as String? ?? '').toLowerCase();
      final bal = r['normal_balance'] as String;
      final debit = r['total_debit'] as int? ?? 0;
      final credit = r['total_credit'] as int? ?? 0;

      final net = (bal == 'DEBIT') ? (debit - credit) : (credit - debit);

      if (type == 'ASSET' || type == 'CONTRA_ASSET') {
        final amount = (type == 'CONTRA_ASSET') ? -net : net;
        if (cat.contains('tidak lancar') || cat.contains('tetap') || code.startsWith('12')) {
          fixAssets.add(ReportLineItem(code: code, name: name, amount: amount));
          totFixAssets += amount;
        } else {
          curAssets.add(ReportLineItem(code: code, name: name, amount: amount));
          totCurAssets += amount;
        }
      } else if (type == 'LIABILITY') {
        if (cat.contains('panjang') || code.startsWith('22')) {
          longLiab.add(ReportLineItem(code: code, name: name, amount: net));
          totLongLiab += net;
        } else {
          shortLiab.add(ReportLineItem(code: code, name: name, amount: net));
          totShortLiab += net;
        }
      } else if (type == 'EQUITY') {
        // Skip Laba Tahun Berjalan di m_coa jika ada, karena akan dihitung dinamis
        if (code == '3104') continue;
        eqItems.add(ReportLineItem(code: code, name: name, amount: net));
        totEq += net;
      }
    }

    // 2. Hitung Laba Tahun Berjalan sampai asOfDate
    final dateObj = DateTime.tryParse(asOfDate) ?? DateTime.now();
    final startOfYear = '${dateObj.year}-01-01';
    final incomeData = await getIncomeStatement(startDate: startOfYear, endDate: asOfDate);
    final labaTahunBerjalan = incomeData.netProfit;

    eqItems.add(ReportLineItem(
      code: '3104',
      name: 'Laba Tahun Berjalan',
      amount: labaTahunBerjalan,
    ));
    totEq += labaTahunBerjalan;

    final totalAssets = totCurAssets + totFixAssets;
    final totalLiabilities = totShortLiab + totLongLiab;
    final totalLiabilitiesAndEquity = totalLiabilities + totEq;
    final isBalanced = totalAssets == totalLiabilitiesAndEquity;

    return BalanceSheetData(
      asOfDate: asOfDate,
      currentAssets: BalanceSheetSection(title: 'Aset Lancar', items: curAssets, total: totCurAssets),
      fixedAssets: BalanceSheetSection(title: 'Aset Tidak Lancar', items: fixAssets, total: totFixAssets),
      totalAssets: totalAssets,
      shortTermLiabilities: BalanceSheetSection(title: 'Liabilitas Jangka Pendek', items: shortLiab, total: totShortLiab),
      longTermLiabilities: BalanceSheetSection(title: 'Liabilitas Jangka Panjang', items: longLiab, total: totLongLiab),
      totalLiabilities: totalLiabilities,
      equity: BalanceSheetSection(title: 'Ekuitas', items: eqItems, total: totEq),
      totalEquity: totEq,
      totalLiabilitiesAndEquity: totalLiabilitiesAndEquity,
      isBalanced: isBalanced,
    );
  }

  /// 3. LAPORAN ARUS KAS (CASH FLOW STATEMENT)
  Future<CashFlowData> getCashFlowStatement({
    required String startDate,
    required String endDate,
  }) async {
    // 1. Saldo Awal Kas & Setara Kas (sebelum startDate)
    final openCashRes = await db.rawQuery('''
      SELECT 
        COALESCE(SUM(jd.debit), 0) as total_debit,
        COALESCE(SUM(jd.credit), 0) as total_credit
      FROM t_journal_detail jd
      JOIN t_journal j ON jd.journal_id = j.id
      JOIN m_coa c ON jd.coa_id = c.id
      WHERE c.is_cash_account = 1 
        AND j.status = 'POSTED' 
        AND j.journal_date < ?
    ''', [startDate]);

    final opDebit = openCashRes.first['total_debit'] as int? ?? 0;
    final opCredit = openCashRes.first['total_credit'] as int? ?? 0;
    final openingCashBalance = opDebit - opCredit;

    // 2. Ambil mutasi dari master_cash_flow
    final cfQuery = '''
      SELECT 
        cf.code,
        cf.nama,
        cf.parent_code,
        cf.debet,
        cf.kredit,
        COALESCE(SUM(jd.debit), 0) as total_debit,
        COALESCE(SUM(jd.credit), 0) as total_credit
      FROM master_cash_flow cf
      LEFT JOIN t_journal_detail jd ON cf.id = jd.cash_flow_id
      LEFT JOIN t_journal j ON jd.journal_id = j.id 
        AND j.status = 'POSTED' 
        AND j.journal_date >= ? 
        AND j.journal_date <= ?
      GROUP BY cf.id
      ORDER BY cf.code ASC
    ''';

    final cfRows = await db.rawQuery(cfQuery, [startDate, endDate]);

    final List<ReportLineItem> opItems = [];
    final List<ReportLineItem> invItems = [];
    final List<ReportLineItem> finItems = [];

    int netOp = 0;
    int netInv = 0;
    int netFin = 0;

    for (var r in cfRows) {
      final code = r['code'] as String;
      final name = r['nama'] as String;
      final isDebet = (r['debet'] as int? ?? 0) == 1;
      final d = r['total_debit'] as int? ?? 0;
      final c = r['total_credit'] as int? ?? 0;

      final net = isDebet ? (d - c) : (c - d);
      if (net == 0 && (d == 0 && c == 0)) continue;

      if (code.startsWith('1') || code.toUpperCase().contains('OP')) {
        opItems.add(ReportLineItem(code: code, name: name, amount: isDebet ? net : -net));
        netOp += (isDebet ? net : -net);
      } else if (code.startsWith('2') || code.toUpperCase().contains('INV')) {
        invItems.add(ReportLineItem(code: code, name: name, amount: isDebet ? net : -net));
        netInv += (isDebet ? net : -net);
      } else {
        finItems.add(ReportLineItem(code: code, name: name, amount: isDebet ? net : -net));
        netFin += (isDebet ? net : -net);
      }
    }

    // Jika belum ada mapping spesifik di detail, hitung net operating dari Laba Bersih
    if (opItems.isEmpty && invItems.isEmpty && finItems.isEmpty) {
      final income = await getIncomeStatement(startDate: startDate, endDate: endDate);
      opItems.add(ReportLineItem(code: 'OP-01', name: 'Laba / Rugi Bersih Usaha', amount: income.netProfit));
      netOp = income.netProfit;
    }

    final netCashChange = netOp + netInv + netFin;
    final endingCashBalance = openingCashBalance + netCashChange;

    return CashFlowData(
      startDate: startDate,
      endDate: endDate,
      operatingActivity: CashFlowActivity(title: 'Arus Kas dari Aktivitas Operasi', items: opItems, netAmount: netOp),
      investingActivity: CashFlowActivity(title: 'Arus Kas dari Aktivitas Investasi', items: invItems, netAmount: netInv),
      financingActivity: CashFlowActivity(title: 'Arus Kas dari Aktivitas Pendanaan', items: finItems, netAmount: netFin),
      netCashChange: netCashChange,
      openingCashBalance: openingCashBalance,
      endingCashBalance: endingCashBalance,
    );
  }
}

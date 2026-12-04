import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/utils/database_service.dart';

class CashBankBookItem {
  final String date;
  final String docNumber;
  final String? refNumber;
  final String description;
  final int inflow;
  final int outflow;
  final int runningBalance;

  CashBankBookItem({
    required this.date,
    required this.docNumber,
    this.refNumber,
    required this.description,
    required this.inflow,
    required this.outflow,
    required this.runningBalance,
  });
}

class CashBankBookModel {
  final int cashBankId;
  final String code;
  final String name;
  final String bankName;
  final String accountNumber;
  final int openingBalance;
  final int totalInflow;
  final int totalOutflow;
  final int endingBalance;
  final List<CashBankBookItem> items;

  CashBankBookModel({
    required this.cashBankId,
    required this.code,
    required this.name,
    required this.bankName,
    required this.accountNumber,
    required this.openingBalance,
    required this.totalInflow,
    required this.totalOutflow,
    required this.endingBalance,
    required this.items,
  });
}

class CashBankBookController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;

  final startDateController = TextEditingController();
  final endDateController = TextEditingController();

  var selectedCashBankId = RxnInt();
  var cashBankList = <Map<String, dynamic>>[].obs;
  var cashBankDropdownMap = <String, String>{}.obs;

  var bookData = Rxn<CashBankBookModel>();
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, 1);
    final lastDay = DateTime(now.year, now.month + 1, 0);

    startDateController.text = DateFormat('yyyy-MM-dd').format(firstDay);
    endDateController.text = DateFormat('yyyy-MM-dd').format(lastDay);

    loadCashBankAccounts();
  }

  Future<void> loadCashBankAccounts() async {
    try {
      final rows = await db.rawQuery(
        'SELECT * FROM m_cash_bank_account WHERE is_active = 1 ORDER BY code ASC',
      );
      cashBankList.assignAll(rows);

      final Map<String, String> map = {};
      for (var r in rows) {
        map[r['id'].toString()] = '${r['code']} - ${r['name']} (${r['bank_name']})';
      }
      cashBankDropdownMap.assignAll(map);

      if (rows.isNotEmpty) {
        selectedCashBankId.value = rows.first['id'] as int;
        await loadBookData();
      }
    } catch (e) {
      // Ignored
    }
  }

  Future<void> loadBookData() async {
    if (selectedCashBankId.value == null) return;
    try {
      isLoading.value = true;
      final cbId = selectedCashBankId.value!;
      final sDate = startDateController.text.trim();
      final eDate = endDateController.text.trim();

      final cbRows = await db.rawQuery(
        'SELECT * FROM m_cash_bank_account WHERE id = ?',
        [cbId],
      );
      if (cbRows.isEmpty) return;
      final cb = cbRows.first;
      final coaId = cb['coa_id'] as int?;

      if (coaId == null) {
        isLoading.value = false;
        return;
      }

      // 1. Saldo Awal (Initial balance + mutasi sebelum start_date)
      final initBal = cb['initial_balance'] as int? ?? 0;
      final priorJrn = await db.rawQuery('''
        SELECT 
          COALESCE(SUM(jd.debit), 0) as total_prior_debit,
          COALESCE(SUM(jd.credit), 0) as total_prior_credit
        FROM t_journal_detail jd
        JOIN t_journal j ON jd.journal_id = j.id
        WHERE jd.coa_id = ? AND j.status = 'POSTED' AND j.journal_date < ?
      ''', [coaId, sDate]);

      final priorDebit = priorJrn.first['total_prior_debit'] as int? ?? 0;
      final priorCredit = priorJrn.first['total_prior_credit'] as int? ?? 0;
      final openingBalance = initBal + (priorDebit - priorCredit);

      // 2. Mutasi Periode Ini
      final mutRows = await db.rawQuery('''
        SELECT 
          j.journal_date,
          j.journal_number,
          j.reference_number,
          j.description,
          jd.debit,
          jd.credit
        FROM t_journal_detail jd
        JOIN t_journal j ON jd.journal_id = j.id
        WHERE jd.coa_id = ? 
          AND j.status = 'POSTED' 
          AND j.journal_date >= ? 
          AND j.journal_date <= ?
        ORDER BY j.journal_date ASC, j.id ASC
      ''', [coaId, sDate, eDate]);

      int currentBal = openingBalance;
      int totIn = 0;
      int totOut = 0;
      final List<CashBankBookItem> items = [];

      for (var r in mutRows) {
        final d = r['debit'] as int? ?? 0;
        final c = r['credit'] as int? ?? 0;
        currentBal += (d - c);
        totIn += d;
        totOut += c;

        items.add(CashBankBookItem(
          date: r['journal_date'] as String,
          docNumber: r['journal_number'] as String,
          refNumber: r['reference_number'] as String?,
          description: r['description'] as String? ?? '',
          inflow: d,
          outflow: c,
          runningBalance: currentBal,
        ));
      }

      bookData.value = CashBankBookModel(
        cashBankId: cbId,
        code: cb['code'] as String,
        name: cb['name'] as String,
        bankName: cb['bank_name'] as String,
        accountNumber: cb['account_number'] as String? ?? '-',
        openingBalance: openingBalance,
        totalInflow: totIn,
        totalOutflow: totOut,
        endingBalance: currentBal,
        items: items,
      );
    } catch (e) {
      // Ignored
    } finally {
      isLoading.value = false;
    }
  }

  String formatRupiah(int val) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(val);
  }

  @override
  void onClose() {
    startDateController.dispose();
    endDateController.dispose();
    super.onClose();
  }
}

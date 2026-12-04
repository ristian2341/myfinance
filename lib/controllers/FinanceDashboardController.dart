import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/utils/database_service.dart';

class FinanceDashboardController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;

  var isLoading = false.obs;
  var totalCashBalance = 0.obs;
  var monthlyReceipts = 0.obs;
  var monthlyPayments = 0.obs;
  var netMonthlyFlow = 0.obs;

  var accountBalances = <Map<String, dynamic>>[].obs;
  var recentTransactions = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    try {
      isLoading.value = true;
      final now = DateTime.now();
      final firstDay = DateFormat('yyyy-MM-dd').format(DateTime(now.year, now.month, 1));
      final lastDay = DateFormat('yyyy-MM-dd').format(DateTime(now.year, now.month + 1, 0));

      // 1. Total Saldo & Akun
      final accounts = await db.rawQuery(
        'SELECT id, code, name, bank_name, account_number, current_balance FROM m_cash_bank_account WHERE is_active = 1 ORDER BY code ASC',
      );
      accountBalances.assignAll(accounts);

      int totalBal = 0;
      for (var a in accounts) {
        totalBal += (a['current_balance'] as int? ?? 0);
      }
      totalCashBalance.value = totalBal;

      // 2. Penerimaan Bulan Ini
      final recRes = await db.rawQuery('''
        SELECT COALESCE(SUM(total_amount), 0) as total
        FROM t_cash_receipt
        WHERE status = 'POSTED' AND receipt_date >= ? AND receipt_date <= ?
      ''', [firstDay, lastDay]);
      monthlyReceipts.value = (recRes.first['total'] as int?) ?? 0;

      // 3. Pengeluaran Bulan Ini
      final payRes = await db.rawQuery('''
        SELECT COALESCE(SUM(total_amount), 0) as total
        FROM t_cash_payment
        WHERE status = 'POSTED' AND payment_date >= ? AND payment_date <= ?
      ''', [firstDay, lastDay]);
      monthlyPayments.value = (payRes.first['total'] as int?) ?? 0;

      netMonthlyFlow.value = monthlyReceipts.value - monthlyPayments.value;

      // 4. Transaksi Gabungan Terbaru (Kas Masuk & Keluar)
      final recent = await db.rawQuery('''
        SELECT * FROM (
          SELECT receipt_number as doc_no, receipt_date as doc_date, 'MASUK' as direction, customer_name as party, total_amount, status
          FROM t_cash_receipt
          UNION ALL
          SELECT payment_number as doc_no, payment_date as doc_date, 'KELUAR' as direction, payee_name as party, total_amount, status
          FROM t_cash_payment
        ) ORDER BY doc_date DESC, doc_no DESC
        LIMIT 8
      ''');
      recentTransactions.assignAll(recent);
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
}

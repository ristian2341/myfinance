import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/repository/ReportRepository.dart';

class AccountingDashboardController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late ReportRepository reportRepo;

  var isLoading = false.obs;
  var totalRevenue = 0.obs;
  var totalExpense = 0.obs;
  var netProfit = 0.obs;
  var totalAssets = 0.obs;
  var totalJournalsCount = 0.obs;
  var draftJournalsCount = 0.obs;

  var recentJournals = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    reportRepo = ReportRepository(db);
    loadDashboard();
  }

  Future<void> loadDashboard() async {
    try {
      isLoading.value = true;
      final now = DateTime.now();
      final startOfYear = '${now.year}-01-01';
      final today = DateFormat('yyyy-MM-dd').format(now);

      // Income statement
      final income = await reportRepo.getIncomeStatement(startDate: startOfYear, endDate: today);
      totalRevenue.value = income.totalRevenue;
      totalExpense.value = income.totalOperationalExpenses + income.totalCogs + income.totalOtherExpenses;
      netProfit.value = income.netProfit;

      // Balance Sheet
      final balance = await reportRepo.getBalanceSheet(asOfDate: today);
      totalAssets.value = balance.totalAssets;

      // Journal counts
      final totalJrn = await db.rawQuery("SELECT COUNT(*) FROM t_journal WHERE status = 'POSTED'");
      totalJournalsCount.value = (totalJrn.first.values.first as int?) ?? 0;

      final draftJrn = await db.rawQuery("SELECT COUNT(*) FROM t_journal WHERE status = 'DRAFT'");
      draftJournalsCount.value = (draftJrn.first.values.first as int?) ?? 0;

      // Recent 10 journals
      final recent = await db.rawQuery('''
        SELECT journal_number, journal_date, description, total_debit, status
        FROM t_journal
        ORDER BY id DESC
        LIMIT 8
      ''');
      recentJournals.assignAll(recent);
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

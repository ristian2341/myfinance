import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/repository/ReportRepository.dart';
import 'package:myfinance/utils/database_service.dart';

class IncomeStatementController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late ReportRepository repo;

  final startDateController = TextEditingController();
  final endDateController = TextEditingController();

  var reportData = Rxn<IncomeStatementData>();
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    repo = ReportRepository(db);

    final now = DateTime.now();
    final firstDay = DateTime(now.year, 1, 1);
    final lastDay = DateTime(now.year, 12, 31);

    startDateController.text = DateFormat('yyyy-MM-dd').format(firstDay);
    endDateController.text = DateFormat('yyyy-MM-dd').format(lastDay);

    loadReport();
  }

  Future<void> loadReport() async {
    try {
      isLoading.value = true;
      final data = await repo.getIncomeStatement(
        startDate: startDateController.text.trim(),
        endDate: endDateController.text.trim(),
      );
      reportData.value = data;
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

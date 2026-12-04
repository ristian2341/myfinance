import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/repository/ReportRepository.dart';
import 'package:myfinance/utils/database_service.dart';

class BalanceSheetController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late ReportRepository repo;

  final asOfDateController = TextEditingController();

  var reportData = Rxn<BalanceSheetData>();
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    repo = ReportRepository(db);

    final now = DateTime.now();
    asOfDateController.text = DateFormat('yyyy-MM-dd').format(now);

    loadReport();
  }

  Future<void> loadReport() async {
    try {
      isLoading.value = true;
      final data = await repo.getBalanceSheet(
        asOfDate: asOfDateController.text.trim(),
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
    asOfDateController.dispose();
    super.onClose();
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/TrialBalanceModel.dart';
import 'package:myfinance/repository/LedgerRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:intl/intl.dart';

class TrialBalanceController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late LedgerRepository repo;

  final startDateController = TextEditingController();
  final endDateController = TextEditingController();

  var tbData = Rxn<TrialBalanceModel>();
  var isLoading = false.obs;
  var searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    repo = LedgerRepository(db);

    final now = DateTime.now();
    final firstDay = DateTime(now.year, 1, 1);
    final lastDay = DateTime(now.year, 12, 31);

    startDateController.text = DateFormat('yyyy-MM-dd').format(firstDay);
    endDateController.text = DateFormat('yyyy-MM-dd').format(lastDay);

    loadTrialBalance();
  }

  Future<void> loadTrialBalance() async {
    try {
      isLoading.value = true;
      final data = await repo.getTrialBalance(
        startDate: startDateController.text.trim(),
        endDate: endDateController.text.trim(),
      );
      tbData.value = data;
    } catch (e) {
      print('❌ Error loadTrialBalance: $e');
    } finally {
      isLoading.value = false;
    }
  }

  List<TrialBalanceItemModel> get filteredItems {
    final current = tbData.value;
    if (current == null) return [];
    if (searchQuery.isEmpty) return current.items;

    final q = searchQuery.value.toLowerCase();
    return current.items.where((it) {
      return it.accountCode.toLowerCase().contains(q) ||
          it.accountName.toLowerCase().contains(q) ||
          it.accountCategory.toLowerCase().contains(q);
    }).toList();
  }

  String formatRupiah(int val) {
    if (val == 0) return '-';
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0);
    return formatter.format(val).trim();
  }

  @override
  void onClose() {
    startDateController.dispose();
    endDateController.dispose();
    super.onClose();
  }
}

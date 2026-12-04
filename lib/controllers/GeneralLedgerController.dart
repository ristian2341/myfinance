import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/GeneralLedgerModel.dart';
import 'package:myfinance/models/CoaModel.dart';
import 'package:myfinance/repository/LedgerRepository.dart';
import 'package:myfinance/repository/CoaRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:intl/intl.dart';

class GeneralLedgerController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;

  late LedgerRepository ledgerRepo;
  late CoaRepository coaRepo;

  final startDateController = TextEditingController();
  final endDateController = TextEditingController();

  var selectedCoaId = RxnInt();
  var postableCoas = <CoaModel>[].obs;
  var coaDropdownMap = <String, String>{}.obs;

  var ledgerData = Rxn<GeneralLedgerModel>();
  var isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    ledgerRepo = LedgerRepository(db);
    coaRepo = CoaRepository(db);

    final now = DateTime.now();
    final firstDay = DateTime(now.year, now.month, 1);
    final lastDay = DateTime(now.year, now.month + 1, 0);

    startDateController.text = DateFormat('yyyy-MM-dd').format(firstDay);
    endDateController.text = DateFormat('yyyy-MM-dd').format(lastDay);

    loadCoaAccounts();
  }

  Future<void> loadCoaAccounts() async {
    try {
      final coas = await coaRepo.getAllCoa();
      postableCoas.assignAll(coas.where((c) => c.isPostable));

      final Map<String, String> map = {};
      for (var c in postableCoas) {
        map[c.id.toString()] = '${c.accountCode} - ${c.accountName}';
      }
      coaDropdownMap.assignAll(map);

      // Default pilih akun kas pertama
      final defaultKas = postableCoas.firstWhereOrNull((c) => c.isCashAccount) ?? postableCoas.firstOrNull;
      if (defaultKas != null && defaultKas.id != null) {
        selectedCoaId.value = defaultKas.id;
        await loadLedger();
      }
    } catch (e) {
      print('❌ Error loadCoaAccounts: $e');
    }
  }

  Future<void> loadLedger() async {
    if (selectedCoaId.value == null) return;
    try {
      isLoading.value = true;
      final data = await ledgerRepo.getGeneralLedger(
        coaId: selectedCoaId.value!,
        startDate: startDateController.text.trim(),
        endDate: endDateController.text.trim(),
      );
      ledgerData.value = data;
    } catch (e) {
      print('❌ Error loadLedger: $e');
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

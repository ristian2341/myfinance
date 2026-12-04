import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/models/TransferModel.dart';
import 'package:myfinance/repository/TransferRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class BankTransferController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late TransferRepository transferRepo;

  var transferList = <TransferModel>[].obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;

  var selectedStatusFilter = 'SEMUA'.obs;
  var searchQuery = ''.obs;

  // Master Options
  var bankAccountsMap = <String, String>{}.obs;

  // Form Fields
  final transferNumberController = TextEditingController();
  final transferDateController = TextEditingController();
  var selectedSourceBankId = RxnInt();
  var selectedDestBankId = RxnInt();
  final amountController = TextEditingController();
  final feeAmountController = TextEditingController();
  final refNumberController = TextEditingController();
  final descriptionController = TextEditingController();

  final Map<String, bool> columnVisibility = {
    'No. Transfer': true,
    'Tanggal': true,
    'Dari Rekening': true,
    'Ke Rekening': true,
    'Nominal (Rp)': true,
    'Biaya Admin (Rp)': true,
    'Status': true,
    'Aksi': true,
  }.obs;

  @override
  void onInit() {
    super.onInit();
    transferRepo = TransferRepository(db);

    loadMasterData();
    loadTransfers();
  }

  Future<void> loadMasterData() async {
    try {
      final bankRows = await db.rawQuery(
        'SELECT id, code, name, bank_name FROM m_cash_bank_account WHERE is_active = 1 ORDER BY code ASC',
      );
      final Map<String, String> bMap = {};
      for (var b in bankRows) {
        bMap[b['id'].toString()] = '${b['code']} - ${b['name']} (${b['bank_name']})';
      }
      bankAccountsMap.assignAll(bMap);
    } catch (e) {
      // Ignored
    }
  }

  Future<void> loadTransfers() async {
    try {
      isLoading.value = true;
      final data = await transferRepo.getAllTransfers(
        status: selectedStatusFilter.value,
        searchQuery: searchQuery.value.trim(),
      );
      transferList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat transfer kas/bank: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> bukaFormTambah() async {
    final newNumber = await transferRepo.generateTransferNumber();
    transferNumberController.text = newNumber;
    transferDateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    selectedSourceBankId.value = null;
    selectedDestBankId.value = null;
    amountController.clear();
    feeAmountController.text = '0';
    refNumberController.clear();
    descriptionController.clear();

    isFormMode.value = true;
  }

  Future<void> simpanTransfer() async {
    if (selectedSourceBankId.value == null) {
      SnackbarHelper.danger('Pilih rekening asal!');
      return;
    }
    if (selectedDestBankId.value == null) {
      SnackbarHelper.danger('Pilih rekening tujuan!');
      return;
    }
    if (selectedSourceBankId.value == selectedDestBankId.value) {
      SnackbarHelper.danger('Rekening asal dan tujuan tidak boleh sama!');
      return;
    }

    final amount = int.tryParse(amountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
    final feeAmount = int.tryParse(feeAmountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;

    if (amount <= 0) {
      SnackbarHelper.danger('Nominal transfer harus lebih dari Rp 0!');
      return;
    }

    try {
      isLoading.value = true;
      final now = DateTime.now().toIso8601String();

      final model = TransferModel(
        uuid: 'TRF-${DateTime.now().millisecondsSinceEpoch}',
        transferNumber: transferNumberController.text.trim(),
        transferDate: transferDateController.text.trim(),
        sourceCashBankId: selectedSourceBankId.value!,
        destCashBankId: selectedDestBankId.value!,
        amount: amount,
        feeAmount: feeAmount,
        referenceNumber: refNumberController.text.trim(),
        description: descriptionController.text.trim(),
        status: 'DRAFT',
        createdBy: 'OPERATOR',
        createdAt: now,
      );

      await transferRepo.insertTransfer(model);
      SnackbarHelper.success('Transfer kas/bank berhasil disimpan sebagai DRAFT');

      isFormMode.value = false;
      await loadTransfers();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan transfer: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> postTransfer(TransferModel item) async {
    try {
      isLoading.value = true;
      await transferRepo.postTransfer(item.id!, 'OPERATOR');
      SnackbarHelper.success('Transfer ${item.transferNumber} berhasil di-POSTING ke Jurnal!');
      await loadTransfers();
    } catch (e) {
      SnackbarHelper.danger('Gagal posting transfer: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> hapusTransfer(TransferModel item) async {
    try {
      isLoading.value = true;
      await transferRepo.deleteDraftTransfer(item.id!);
      SnackbarHelper.success('Draft transfer ${item.transferNumber} berhasil dihapus');
      await loadTransfers();
    } catch (e) {
      SnackbarHelper.danger('Gagal menghapus transfer: $e');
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
    transferNumberController.dispose();
    transferDateController.dispose();
    amountController.dispose();
    feeAmountController.dispose();
    refNumberController.dispose();
    descriptionController.dispose();
    super.onClose();
  }
}

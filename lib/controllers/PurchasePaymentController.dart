import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/PoReceiptModel.dart';
import 'package:myfinance/models/PurchasePaymentModel.dart';
import 'package:myfinance/repository/PoReceiptRepository.dart';
import 'package:myfinance/repository/PurchasePaymentRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class PurchasePaymentController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  final box = GetStorage();
  late PurchasePaymentRepository paymentRepo;
  late PoReceiptRepository receiptRepo;

  var paymentList = <PurchasePaymentModel>[].obs;
  var unpaidReceipts = <PoReceiptModel>[].obs;
  var bankAccountsMap = <String, String>{}.obs;

  var isLoading = false.obs;
  var isFormMode = false.obs;
  var searchQuery = ''.obs;

  String get currentUserName =>
      (box.read('namauser') ?? box.read('username') ?? 'User').toString();

  final paymentNumberController = TextEditingController();
  final paymentDateController = TextEditingController();
  final amountController = TextEditingController();
  final refNumberController = TextEditingController();
  final descController = TextEditingController();

  var selectedReceiptId = RxnInt();
  var selectedReceipt = Rxn<PoReceiptModel>();
  var selectedCashBankId = RxnInt();
  var selectedPaymentMethod = 'TRANSFER'.obs;

  @override
  void onInit() {
    super.onInit();
    paymentRepo = PurchasePaymentRepository(db);
    receiptRepo = PoReceiptRepository(db);
    loadOptions();
    loadData();
  }

  Future<void> loadOptions() async {
    try {
      // Bank & Kas
      final bankRows = await db.rawQuery(
        'SELECT id, code, name, bank_name, current_balance FROM m_cash_bank_account WHERE is_active = 1 ORDER BY code ASC',
      );
      final Map<String, String> bMap = {};
      for (var b in bankRows) {
        final bal = NumberFormat('#,###', 'id_ID').format(b['current_balance'] ?? 0);
        bMap[b['id'].toString()] =
            '${b['code']} - ${b['name']} (${b['bank_name']}) [Saldo: Rp $bal]';
      }
      bankAccountsMap.assignAll(bMap);

      // PO Receipt yang POSTED & belum lunas (UNPAID / PARTIAL)
      final allReceipts = await receiptRepo.getAll(status: 'POSTED');
      unpaidReceipts.assignAll(
        allReceipts.where((r) => r.paymentStatus != 'PAID' && r.remainingAmount > 0).toList(),
      );
    } catch (_) {}
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await paymentRepo.getAll(search: searchQuery.value);
      paymentList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat Pembayaran Pembelian: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> bukaFormTambah() async {
    await loadOptions();
    clearForm();
    paymentNumberController.text = await paymentRepo.generatePaymentNumber();
    paymentDateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    isFormMode.value = true;
  }

  void onSelectReceipt(int? receiptId) {
    selectedReceiptId.value = receiptId;
    if (receiptId == null) {
      selectedReceipt.value = null;
      amountController.clear();
      return;
    }
    final found = unpaidReceipts.firstWhereOrNull((r) => r.id == receiptId);
    selectedReceipt.value = found;
    if (found != null) {
      amountController.text = found.remainingAmount.toString();
      if (descController.text.trim().isEmpty) {
        descController.text =
            'Pembayaran PO Receipt ${found.receiptNumber} (${found.supplierName})';
      }
    }
  }

  void clearForm() {
    paymentNumberController.clear();
    paymentDateController.clear();
    amountController.clear();
    refNumberController.clear();
    descController.clear();
    selectedReceiptId.value = null;
    selectedReceipt.value = null;
    selectedCashBankId.value = null;
    selectedPaymentMethod.value = 'TRANSFER';
  }

  Future<void> simpanDanPosting() async {
    if (selectedReceiptId.value == null || selectedReceipt.value == null) {
      SnackbarHelper.warning('Pilih nomor PO Receipt yang akan dibayar!');
      return;
    }
    if (selectedCashBankId.value == null) {
      SnackbarHelper.warning('Pilih Akun Kas atau Bank sumber pembayaran!');
      return;
    }
    final amount = int.tryParse(amountController.text.trim()) ?? 0;
    if (amount <= 0) {
      SnackbarHelper.warning('Jumlah pembayaran harus lebih dari 0!');
      return;
    }

    final rec = selectedReceipt.value!;
    final now = DateTime.now().toIso8601String();
    final model = PurchasePaymentModel(
      uuid: 'PP-${DateTime.now().millisecondsSinceEpoch}',
      paymentNumber: paymentNumberController.text.trim(),
      paymentDate: paymentDateController.text.trim(),
      poReceiptId: rec.id!,
      receiptNumber: rec.receiptNumber,
      supplierName: rec.supplierName,
      cashBankId: selectedCashBankId.value!,
      paymentMethod: selectedPaymentMethod.value,
      amount: amount,
      referenceNumber: refNumberController.text.trim(),
      description: descController.text.trim(),
      status: 'POSTED',
      createdBy: currentUserName,
      createdAt: now,
    );

    try {
      await paymentRepo.createAndPostPayment(model, currentUserName);
      SnackbarHelper.success(
        'Pembayaran pembelian berhasil & langsung tercatat di Jurnal Accounting!',
      );
      isFormMode.value = false;
      await loadOptions();
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal memproses pembayaran: $e');
    }
  }

  @override
  void onClose() {
    clearForm();
    paymentNumberController.dispose();
    paymentDateController.dispose();
    amountController.dispose();
    refNumberController.dispose();
    descController.dispose();
    super.onClose();
  }
}

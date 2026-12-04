import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/models/ReceiptModel.dart';
import 'package:myfinance/repository/ReceiptRepository.dart';
import 'package:myfinance/repository/CoaRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class ReceiptDetailRowItem {
  int? coaId;
  final descController = TextEditingController();
  final amountController = TextEditingController();
  int? cashFlowId;

  ReceiptDetailRowItem({this.coaId, String desc = '', int amount = 0, this.cashFlowId}) {
    descController.text = desc;
    if (amount > 0) amountController.text = amount.toString();
  }

  void dispose() {
    descController.dispose();
    amountController.dispose();
  }
}

class CashReceiptController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late ReceiptRepository receiptRepo;
  late CoaRepository coaRepo;

  var receiptList = <ReceiptModel>[].obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;

  var selectedStatusFilter = 'SEMUA'.obs;
  var searchQuery = ''.obs;

  // Master Options
  var bankAccountsMap = <String, String>{}.obs;
  var coaDropdownItems = <String, String>{}.obs;
  var cashFlowDropdownItems = <String, String>{}.obs;

  // Form Fields
  int? editingId;
  final receiptNumberController = TextEditingController();
  final receiptDateController = TextEditingController();
  final customerNameController = TextEditingController();
  var selectedReceiptType = 'INVOICE'.obs;
  var selectedCashBankId = RxnInt();
  var selectedPaymentMethod = 'CASH'.obs;
  final refNumberController = TextEditingController();
  final descriptionController = TextEditingController();

  var detailRows = <ReceiptDetailRowItem>[].obs;
  var totalAmount = 0.obs;

  var selectedReceipt = Rxn<ReceiptModel>();

  final Map<String, bool> columnVisibility = {
    'No. Kwitansi': true,
    'Tanggal': true,
    'Tipe': true,
    'Pelanggan / Dari': true,
    'Rekening Masuk': true,
    'Metode': true,
    'Total (Rp)': true,
    'Status': true,
    'Aksi': true,
  }.obs;

  @override
  void onInit() {
    super.onInit();
    receiptRepo = ReceiptRepository(db);
    coaRepo = CoaRepository(db);

    loadMasterData();
    loadReceipts();
  }

  Future<void> loadMasterData() async {
    try {
      // 1. Bank Accounts
      final bankRows = await db.rawQuery(
        'SELECT id, code, name, bank_name FROM m_cash_bank_account WHERE is_active = 1 ORDER BY code ASC',
      );
      final Map<String, String> bMap = {};
      for (var b in bankRows) {
        bMap[b['id'].toString()] = '${b['code']} - ${b['name']} (${b['bank_name']})';
      }
      bankAccountsMap.assignAll(bMap);

      // 2. Postable COA (Biasanya Pendapatan, Piutang, Modal)
      final coas = await coaRepo.getAllCoa();
      final Map<String, String> cMap = {};
      for (var c in coas.where((item) => item.isPostable)) {
        cMap[c.id.toString()] = '${c.accountCode} - ${c.accountName} (${c.normalBalance})';
      }
      coaDropdownItems.assignAll(cMap);

      // 3. Cash Flow items
      final cfRows = await db.rawQuery(
        'SELECT id, code, nama FROM master_cash_flow WHERE debet = 1 ORDER BY code ASC',
      );
      final Map<String, String> cfMap = {};
      for (var cf in cfRows) {
        cfMap[cf['id'].toString()] = '${cf['code']} - ${cf['nama']}';
      }
      cashFlowDropdownItems.assignAll(cfMap);
    } catch (e) {
      // Ignored
    }
  }

  Future<void> loadReceipts() async {
    try {
      isLoading.value = true;
      final data = await receiptRepo.getAllReceipts(
        status: selectedStatusFilter.value,
        searchQuery: searchQuery.value.trim(),
      );
      receiptList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat penerimaan kas: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> bukaFormTambah() async {
    isEditMode.value = false;
    editingId = null;

    final newNumber = await receiptRepo.generateReceiptNumber();
    receiptNumberController.text = newNumber;
    receiptDateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    customerNameController.clear();
    selectedReceiptType.value = 'INVOICE';
    selectedCashBankId.value = bankAccountsMap.isNotEmpty ? int.tryParse(bankAccountsMap.keys.first) : null;
    selectedPaymentMethod.value = 'CASH';
    refNumberController.clear();
    descriptionController.clear();

    _clearDetailRows();
    _tambahBarisDetail();

    isFormMode.value = true;
  }

  void _clearDetailRows() {
    for (var r in detailRows) {
      r.dispose();
    }
    detailRows.clear();
    totalAmount.value = 0;
  }

  void _tambahBarisDetail({int? coaId, String desc = '', int amount = 0, int? cfId}) {
    final row = ReceiptDetailRowItem(
      coaId: coaId,
      desc: desc,
      amount: amount,
      cashFlowId: cfId,
    );
    row.amountController.addListener(_hitungTotal);
    detailRows.add(row);
  }

  void tambahBarisDetail() => _tambahBarisDetail();

  void hapusBarisDetail(int index) {
    if (detailRows.length <= 1) {
      SnackbarHelper.warning('Transaksi minimal memiliki satu baris rincian!');
      return;
    }
    final r = detailRows.removeAt(index);
    r.dispose();
    _hitungTotal();
  }

  void _hitungTotal() {
    int total = 0;
    for (var r in detailRows) {
      final val = int.tryParse(r.amountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
      total += val;
    }
    totalAmount.value = total;
  }

  Future<void> simpanReceipt() async {
    if (selectedCashBankId.value == null) {
      SnackbarHelper.danger('Pilih rekening kas/bank tujuan!');
      return;
    }

    if (totalAmount.value <= 0) {
      SnackbarHelper.danger('Total penerimaan harus lebih dari Rp 0!');
      return;
    }

    for (var i = 0; i < detailRows.length; i++) {
      final row = detailRows[i];
      if (row.coaId == null) {
        SnackbarHelper.danger('Akun COA pada baris #${i + 1} belum dipilih!');
        return;
      }
      final amt = int.tryParse(row.amountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
      if (amt <= 0) {
        SnackbarHelper.danger('Nominal baris #${i + 1} harus lebih besar dari 0!');
        return;
      }
    }

    try {
      isLoading.value = true;
      final now = DateTime.now().toIso8601String();

      final model = ReceiptModel(
        id: editingId,
        uuid: 'REC-${DateTime.now().millisecondsSinceEpoch}',
        receiptNumber: receiptNumberController.text.trim(),
        receiptDate: receiptDateController.text.trim(),
        customerName: customerNameController.text.trim(),
        receiptType: selectedReceiptType.value,
        cashBankId: selectedCashBankId.value!,
        paymentMethod: selectedPaymentMethod.value,
        referenceNumber: refNumberController.text.trim(),
        description: descriptionController.text.trim(),
        totalAmount: totalAmount.value,
        status: 'DRAFT',
        createdBy: 'OPERATOR',
        createdAt: now,
      );

      final List<ReceiptDetailModel> details = [];
      for (var row in detailRows) {
        final amt = int.tryParse(row.amountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
        details.add(ReceiptDetailModel(
          coaId: row.coaId!,
          description: row.descController.text.trim(),
          amount: amt,
          cashFlowId: row.cashFlowId,
        ));
      }

      if (isEditMode.value) {
        await receiptRepo.updateDraftReceipt(model, details);
        SnackbarHelper.success('Draft penerimaan kas berhasil diperbarui');
      } else {
        await receiptRepo.insertReceipt(model, details);
        SnackbarHelper.success('Penerimaan kas berhasil disimpan sebagai DRAFT');
      }

      isFormMode.value = false;
      await loadReceipts();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan penerimaan: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> postReceipt(ReceiptModel item) async {
    try {
      isLoading.value = true;
      await receiptRepo.postReceipt(item.id!, 'OPERATOR');
      SnackbarHelper.success('Penerimaan ${item.receiptNumber} berhasil di-POSTING ke Jurnal!');
      await loadReceipts();
    } catch (e) {
      SnackbarHelper.danger('Gagal posting transaksi: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> hapusReceipt(ReceiptModel item) async {
    try {
      isLoading.value = true;
      await receiptRepo.deleteDraftReceipt(item.id!);
      SnackbarHelper.success('Draft ${item.receiptNumber} berhasil dihapus');
      await loadReceipts();
    } catch (e) {
      SnackbarHelper.danger('Gagal menghapus transaksi: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> lihatDetail(ReceiptModel item) async {
    try {
      final fullData = await receiptRepo.getReceiptById(item.id!);
      selectedReceipt.value = fullData;
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat detail transaksi: $e');
    }
  }

  String formatRupiah(int val) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(val);
  }

  @override
  void onClose() {
    receiptNumberController.dispose();
    receiptDateController.dispose();
    customerNameController.dispose();
    refNumberController.dispose();
    descriptionController.dispose();
    _clearDetailRows();
    super.onClose();
  }
}

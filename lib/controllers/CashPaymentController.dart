import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/models/PaymentModel.dart';
import 'package:myfinance/repository/PaymentRepository.dart';
import 'package:myfinance/repository/CoaRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class PaymentDetailRowItem {
  int? coaId;
  final descController = TextEditingController();
  final amountController = TextEditingController();
  int? cashFlowId;

  PaymentDetailRowItem({this.coaId, String desc = '', int amount = 0, this.cashFlowId}) {
    descController.text = desc;
    if (amount > 0) amountController.text = amount.toString();
  }

  void dispose() {
    descController.dispose();
    amountController.dispose();
  }
}

class CashPaymentController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late PaymentRepository paymentRepo;
  late CoaRepository coaRepo;

  var paymentList = <PaymentModel>[].obs;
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
  final paymentNumberController = TextEditingController();
  final paymentDateController = TextEditingController();
  final payeeNameController = TextEditingController();
  var selectedPaymentType = 'EXPENSE'.obs;
  var selectedCashBankId = RxnInt();
  var selectedPaymentMethod = 'TRANSFER'.obs;
  final refNumberController = TextEditingController();
  final descriptionController = TextEditingController();

  var detailRows = <PaymentDetailRowItem>[].obs;
  var totalAmount = 0.obs;

  var selectedPayment = Rxn<PaymentModel>();

  final Map<String, bool> columnVisibility = {
    'No. Pengeluaran': true,
    'Tanggal': true,
    'Tipe': true,
    'Dibayarkan Kepada': true,
    'Rekening Asal': true,
    'Metode': true,
    'Total (Rp)': true,
    'Status': true,
    'Aksi': true,
  }.obs;

  @override
  void onInit() {
    super.onInit();
    paymentRepo = PaymentRepository(db);
    coaRepo = CoaRepository(db);

    loadMasterData();
    loadPayments();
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

      // 2. Postable COA (Beban, Hutang, Aset, dll)
      final coas = await coaRepo.getAllCoa();
      final Map<String, String> cMap = {};
      for (var c in coas.where((item) => item.isPostable)) {
        cMap[c.id.toString()] = '${c.accountCode} - ${c.accountName} (${c.normalBalance})';
      }
      coaDropdownItems.assignAll(cMap);

      // 3. Cash Flow items
      final cfRows = await db.rawQuery(
        'SELECT id, code, nama FROM master_cash_flow WHERE kredit = 1 ORDER BY code ASC',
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

  Future<void> loadPayments() async {
    try {
      isLoading.value = true;
      final data = await paymentRepo.getAllPayments(
        status: selectedStatusFilter.value,
        searchQuery: searchQuery.value.trim(),
      );
      paymentList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat pengeluaran kas: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> bukaFormTambah() async {
    isEditMode.value = false;
    editingId = null;

    final newNumber = await paymentRepo.generatePaymentNumber();
    paymentNumberController.text = newNumber;
    paymentDateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    payeeNameController.clear();
    selectedPaymentType.value = 'EXPENSE';
    selectedCashBankId.value = bankAccountsMap.isNotEmpty ? int.tryParse(bankAccountsMap.keys.first) : null;
    selectedPaymentMethod.value = 'TRANSFER';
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
    final row = PaymentDetailRowItem(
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

  Future<void> simpanPayment() async {
    if (selectedCashBankId.value == null) {
      SnackbarHelper.danger('Pilih rekening kas/bank sumber!');
      return;
    }

    if (totalAmount.value <= 0) {
      SnackbarHelper.danger('Total pengeluaran harus lebih dari Rp 0!');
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

      final model = PaymentModel(
        id: editingId,
        uuid: 'PAY-${DateTime.now().millisecondsSinceEpoch}',
        paymentNumber: paymentNumberController.text.trim(),
        paymentDate: paymentDateController.text.trim(),
        payeeName: payeeNameController.text.trim(),
        paymentType: selectedPaymentType.value,
        cashBankId: selectedCashBankId.value!,
        paymentMethod: selectedPaymentMethod.value,
        referenceNumber: refNumberController.text.trim(),
        description: descriptionController.text.trim(),
        totalAmount: totalAmount.value,
        status: 'DRAFT',
        createdBy: 'OPERATOR',
        createdAt: now,
      );

      final List<PaymentDetailModel> details = [];
      for (var row in detailRows) {
        final amt = int.tryParse(row.amountController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
        details.add(PaymentDetailModel(
          coaId: row.coaId!,
          description: row.descController.text.trim(),
          amount: amt,
          cashFlowId: row.cashFlowId,
        ));
      }

      if (isEditMode.value) {
        await paymentRepo.updateDraftPayment(model, details);
        SnackbarHelper.success('Draft pengeluaran kas berhasil diperbarui');
      } else {
        await paymentRepo.insertPayment(model, details);
        SnackbarHelper.success('Pengeluaran kas berhasil disimpan sebagai DRAFT');
      }

      isFormMode.value = false;
      await loadPayments();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan pengeluaran: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> postPayment(PaymentModel item) async {
    try {
      isLoading.value = true;
      await paymentRepo.postPayment(item.id!, 'OPERATOR');
      SnackbarHelper.success('Pengeluaran ${item.paymentNumber} berhasil di-POSTING ke Jurnal!');
      await loadPayments();
    } catch (e) {
      SnackbarHelper.danger('Gagal posting transaksi: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> hapusPayment(PaymentModel item) async {
    try {
      isLoading.value = true;
      await paymentRepo.deleteDraftPayment(item.id!);
      SnackbarHelper.success('Draft ${item.paymentNumber} berhasil dihapus');
      await loadPayments();
    } catch (e) {
      SnackbarHelper.danger('Gagal menghapus transaksi: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> lihatDetail(PaymentModel item) async {
    try {
      final fullData = await paymentRepo.getPaymentById(item.id!);
      selectedPayment.value = fullData;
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
    paymentNumberController.dispose();
    paymentDateController.dispose();
    payeeNameController.dispose();
    refNumberController.dispose();
    descriptionController.dispose();
    _clearDetailRows();
    super.onClose();
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/ItemModel.dart';
import 'package:myfinance/models/PoReceiptModel.dart';
import 'package:myfinance/models/PurchaseOrderModel.dart';
import 'package:myfinance/repository/ItemRepository.dart';
import 'package:myfinance/repository/PoReceiptRepository.dart';
import 'package:myfinance/repository/PurchaseOrderRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class ReceiptDetailRowItem {
  int? itemId;
  String? itemCode;
  String? itemTypeName;
  int? coaId;
  final itemNameController = TextEditingController();
  final unitController = TextEditingController(text: 'PCS');
  final qtyController = TextEditingController(text: '1');
  final priceController = TextEditingController(text: '0');
  final notesController = TextEditingController();

  ReceiptDetailRowItem({
    this.itemId,
    this.itemCode,
    this.itemTypeName,
    this.coaId,
    String itemName = '',
    String unit = 'PCS',
    double qty = 1,
    int price = 0,
    String notes = '',
  }) {
    itemNameController.text = itemName;
    unitController.text = unit;
    qtyController.text = qty.toString();
    priceController.text = price.toString();
    notesController.text = notes;
  }

  int get subtotal {
    final q = double.tryParse(qtyController.text.trim()) ?? 0;
    final p = int.tryParse(priceController.text.trim()) ?? 0;
    return (q * p).round();
  }

  void dispose() {
    itemNameController.dispose();
    unitController.dispose();
    qtyController.dispose();
    priceController.dispose();
    notesController.dispose();
  }
}

class PoReceiptController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  final box = GetStorage();
  late PoReceiptRepository receiptRepo;
  late PurchaseOrderRepository poRepo;
  late ItemRepository itemRepo;

  var receiptList = <PoReceiptModel>[].obs;
  var availablePoList = <PurchaseOrderModel>[].obs;
  var itemOptions = <ItemModel>[].obs;
  var coaDropdownMap = <String, String>{}.obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;

  var selectedStatusFilter = 'SEMUA'.obs;
  var searchQuery = ''.obs;

  String get currentUserName =>
      (box.read('namauser') ?? box.read('username') ?? 'User').toString();

  int? editingId;
  final receiptNumberController = TextEditingController();
  final receiptDateController = TextEditingController();
  final supplierController = TextEditingController();
  final descController = TextEditingController();

  var selectedPoId = RxnInt();
  var selectedPoNumber = RxnString();
  var selectedPrId = RxnInt();
  var selectedPrNumber = RxnString();
  var selectedApCoaId = RxnString();

  var detailRows = <ReceiptDetailRowItem>[].obs;
  var totalAmount = 0.obs;
  var selectedReceipt = Rxn<PoReceiptModel>();

  @override
  void onInit() {
    super.onInit();
    receiptRepo = PoReceiptRepository(db);
    poRepo = PurchaseOrderRepository(db);
    itemRepo = ItemRepository(db);
    loadOptions();
    loadData();
  }

  Future<void> loadOptions() async {
    itemOptions.assignAll(await itemRepo.getAll(onlyActive: true));
    final allPo = await poRepo.getAll();
    availablePoList.assignAll(
      allPo.where((p) => p.status == 'APPROVED' || p.status == 'DRAFT').toList(),
    );

    final coaRows = await db.query(
      'm_coa',
      where: 'is_postable = 1 AND is_active = 1',
      orderBy: 'account_code ASC',
    );
    final Map<String, String> map = {};
    for (var c in coaRows) {
      map[c['id'].toString()] = '${c['account_code']} - ${c['account_name']}';
      if (selectedApCoaId.value == null && c['account_code'] == '2101') {
        selectedApCoaId.value = c['id'].toString();
      }
    }
    coaDropdownMap.assignAll(map);
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await receiptRepo.getAll(
        status: selectedStatusFilter.value,
        search: searchQuery.value,
      );
      receiptList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat PO Receipt: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> bukaFormTambah() async {
    await loadOptions();
    clearForm();
    isEditMode.value = false;
    editingId = null;
    receiptNumberController.text = await receiptRepo.generateReceiptNumber();
    receiptDateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    tambahBarisDetail();
    isFormMode.value = true;
  }

  Future<void> bukaFormEdit(PoReceiptModel rec) async {
    if (rec.id == null) return;
    await loadOptions();
    final full = await receiptRepo.getById(rec.id!);
    if (full == null) return;

    clearForm();
    isEditMode.value = true;
    editingId = full.id;
    receiptNumberController.text = full.receiptNumber;
    receiptDateController.text = full.receiptDate;
    supplierController.text = full.supplierName;
    descController.text = full.description ?? '';
    selectedPoId.value = full.poId;
    selectedPoNumber.value = full.poNumber;
    selectedPrId.value = full.prId;
    selectedPrNumber.value = full.prNumber;
    if (full.apCoaId != null) {
      selectedApCoaId.value = full.apCoaId.toString();
    }

    for (var d in full.details) {
      detailRows.add(
        ReceiptDetailRowItem(
          itemId: d.itemId,
          itemCode: d.itemCode,
          itemTypeName: d.itemTypeName,
          coaId: d.coaId,
          itemName: d.itemName,
          unit: d.unit,
          qty: d.qty,
          price: d.unitPrice,
          notes: d.notes ?? '',
        ),
      );
    }
    hitungTotal();
    isFormMode.value = true;
  }

  Future<void> onSelectPo(int? poId) async {
    selectedPoId.value = poId;
    if (poId == null) {
      selectedPoNumber.value = null;
      selectedPrId.value = null;
      selectedPrNumber.value = null;
      return;
    }
    final po = await poRepo.getById(poId);
    if (po == null) return;

    selectedPoNumber.value = po.poNumber;
    selectedPrId.value = po.prId;
    selectedPrNumber.value = po.prNumber;
    supplierController.text = po.supplierName;
    if (descController.text.trim().isEmpty) {
      descController.text = 'Penerimaan dari ${po.poNumber}';
    }

    for (var r in detailRows) {
      r.dispose();
    }
    detailRows.clear();

    for (var d in po.details) {
      final matchedItem = itemOptions.firstWhereOrNull((i) => i.id == d.itemId);
      detailRows.add(
        ReceiptDetailRowItem(
          itemId: d.itemId,
          itemCode: d.itemCode,
          itemTypeName: matchedItem?.itemTypeName,
          coaId: matchedItem?.coaId,
          itemName: d.itemName,
          unit: d.unit,
          qty: d.qty,
          price: d.unitPrice,
          notes: d.notes ?? '',
        ),
      );
    }
    if (detailRows.isEmpty) tambahBarisDetail();
    hitungTotal();
    detailRows.refresh();
  }

  void tambahBarisDetail() {
    detailRows.add(ReceiptDetailRowItem());
    hitungTotal();
  }

  void hapusBarisDetail(int index) {
    if (detailRows.length <= 1) {
      SnackbarHelper.warning('Minimal harus ada 1 baris barang');
      return;
    }
    detailRows[index].dispose();
    detailRows.removeAt(index);
    hitungTotal();
  }

  void onSelectItem(int index, int? itemId) {
    if (itemId == null) return;
    final found = itemOptions.firstWhereOrNull((e) => e.id == itemId);
    if (found == null) return;
    final row = detailRows[index];
    row.itemId = found.id;
    row.itemCode = found.code;
    row.itemTypeName = found.itemTypeName;
    row.coaId = found.coaId;
    row.itemNameController.text = found.name;
    row.unitController.text = found.unit;
    row.priceController.text = found.defaultPrice.toString();
    hitungTotal();
    detailRows.refresh();
  }

  void hitungTotal() {
    int sum = 0;
    for (var r in detailRows) {
      sum += r.subtotal;
    }
    totalAmount.value = sum;
  }

  void clearForm() {
    receiptNumberController.clear();
    receiptDateController.clear();
    supplierController.clear();
    descController.clear();
    selectedPoId.value = null;
    selectedPoNumber.value = null;
    selectedPrId.value = null;
    selectedPrNumber.value = null;
    for (var r in detailRows) {
      r.dispose();
    }
    detailRows.clear();
    totalAmount.value = 0;
  }

  /// Simpan PO Receipt; jika postNow = true, langsung posting ke Jurnal Accounting!
  Future<void> simpan({bool postNow = true}) async {
    if (receiptNumberController.text.trim().isEmpty ||
        receiptDateController.text.trim().isEmpty ||
        supplierController.text.trim().isEmpty) {
      SnackbarHelper.warning('Nomor Receipt, Tanggal, dan Nama Supplier wajib diisi!');
      return;
    }

    final List<PoReceiptDetailModel> details = [];
    for (var r in detailRows) {
      final name = r.itemNameController.text.trim();
      final qty = double.tryParse(r.qtyController.text.trim()) ?? 0;
      if (name.isEmpty || qty <= 0) {
        SnackbarHelper.warning('Setiap baris harus memiliki nama barang dan qty > 0');
        return;
      }
      if (r.coaId == null) {
        SnackbarHelper.warning(
          'Akun COA untuk "$name" wajib dipilih (otomatis dari Master Barang/Type Barang)',
        );
        return;
      }
      final price = int.tryParse(r.priceController.text.trim()) ?? 0;
      details.add(
        PoReceiptDetailModel(
          itemId: r.itemId,
          itemCode: r.itemCode,
          itemName: name,
          itemTypeName: r.itemTypeName,
          coaId: r.coaId,
          unit: r.unitController.text.trim().isEmpty ? 'PCS' : r.unitController.text.trim(),
          qty: qty,
          unitPrice: price,
          subtotal: (qty * price).round(),
          notes: r.notesController.text.trim(),
        ),
      );
    }

    hitungTotal();
    if (totalAmount.value <= 0) {
      SnackbarHelper.warning('Total nilai PO Receipt harus lebih dari 0');
      return;
    }

    final now = DateTime.now().toIso8601String();
    final model = PoReceiptModel(
      id: editingId,
      uuid: 'GR-${DateTime.now().millisecondsSinceEpoch}',
      receiptNumber: receiptNumberController.text.trim(),
      receiptDate: receiptDateController.text.trim(),
      poId: selectedPoId.value,
      poNumber: selectedPoNumber.value,
      prId: selectedPrId.value,
      prNumber: selectedPrNumber.value,
      supplierName: supplierController.text.trim(),
      apCoaId: selectedApCoaId.value != null ? int.tryParse(selectedApCoaId.value!) : null,
      description: descController.text.trim(),
      totalAmount: totalAmount.value,
      status: 'DRAFT',
      createdBy: currentUserName,
      createdAt: now,
    );

    try {
      int receiptId;
      if (isEditMode.value && editingId != null) {
        await receiptRepo.updateDraft(model, details);
        receiptId = editingId!;
      } else {
        receiptId = await receiptRepo.insert(model, details);
      }

      if (postNow) {
        await receiptRepo.postReceipt(receiptId, currentUserName);
        SnackbarHelper.success('PO Receipt berhasil disimpan & langsung tercatat di Jurnal!');
      } else {
        SnackbarHelper.success('PO Receipt disimpan sebagai DRAFT');
      }
      isFormMode.value = false;
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal memproses PO Receipt: $e');
    }
  }

  Future<void> postingDraft(int id) async {
    try {
      await receiptRepo.postReceipt(id, currentUserName);
      SnackbarHelper.success('PO Receipt berhasil diposting ke Jurnal Accounting!');
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal posting PO Receipt: $e');
    }
  }

  Future<void> hapusDraft(int id) async {
    try {
      await receiptRepo.deleteDraft(id);
      SnackbarHelper.success('Draft PO Receipt berhasil dihapus');
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('$e');
    }
  }

  Future<void> lihatDetail(int id) async {
    selectedReceipt.value = await receiptRepo.getById(id);
  }

  @override
  void onClose() {
    clearForm();
    receiptNumberController.dispose();
    receiptDateController.dispose();
    supplierController.dispose();
    descController.dispose();
    super.onClose();
  }
}

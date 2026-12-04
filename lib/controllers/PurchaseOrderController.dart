import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/ItemModel.dart';
import 'package:myfinance/models/PurchaseOrderModel.dart';
import 'package:myfinance/models/PurchaseRequestModel.dart';
import 'package:myfinance/repository/ItemRepository.dart';
import 'package:myfinance/repository/PurchaseOrderRepository.dart';
import 'package:myfinance/repository/PurchaseRequestRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class PoDetailRowItem {
  int? itemId;
  String? itemCode;
  final itemNameController = TextEditingController();
  final unitController = TextEditingController(text: 'PCS');
  final qtyController = TextEditingController(text: '1');
  final priceController = TextEditingController(text: '0');
  final notesController = TextEditingController();

  PoDetailRowItem({
    this.itemId,
    this.itemCode,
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

class PurchaseOrderController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  final box = GetStorage();
  late PurchaseOrderRepository poRepo;
  late PurchaseRequestRepository prRepo;
  late ItemRepository itemRepo;

  var poList = <PurchaseOrderModel>[].obs;
  var availablePrList = <PurchaseRequestModel>[].obs;
  var itemOptions = <ItemModel>[].obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;

  var selectedStatusFilter = 'SEMUA'.obs;
  var searchQuery = ''.obs;

  String get currentUserName =>
      (box.read('namauser') ?? box.read('username') ?? 'User').toString();

  int? editingId;
  final poNumberController = TextEditingController();
  final poDateController = TextEditingController();
  final expectedDateController = TextEditingController();
  final supplierController = TextEditingController();
  final descController = TextEditingController();

  var selectedPrId = RxnInt();
  var selectedPrNumber = RxnString();

  var detailRows = <PoDetailRowItem>[].obs;
  var totalAmount = 0.obs;
  var selectedPo = Rxn<PurchaseOrderModel>();

  @override
  void onInit() {
    super.onInit();
    poRepo = PurchaseOrderRepository(db);
    prRepo = PurchaseRequestRepository(db);
    itemRepo = ItemRepository(db);
    loadOptions();
    loadData();
  }

  Future<void> loadOptions() async {
    itemOptions.assignAll(await itemRepo.getAll(onlyActive: true));
    final allPr = await prRepo.getAll();
    availablePrList.assignAll(
      allPr.where((p) => p.status == 'APPROVED' || p.status == 'SUBMITTED').toList(),
    );
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await poRepo.getAll(
        status: selectedStatusFilter.value,
        search: searchQuery.value,
      );
      poList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat Purchase Order: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> bukaFormTambah() async {
    await loadOptions();
    clearForm();
    isEditMode.value = false;
    editingId = null;
    poNumberController.text = await poRepo.generatePoNumber();
    poDateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    expectedDateController.text = DateFormat('yyyy-MM-dd').format(
      DateTime.now().add(const Duration(days: 7)),
    );
    tambahBarisDetail();
    isFormMode.value = true;
  }

  Future<void> bukaFormEdit(PurchaseOrderModel po) async {
    if (po.id == null) return;
    await loadOptions();
    final full = await poRepo.getById(po.id!);
    if (full == null) return;

    clearForm();
    isEditMode.value = true;
    editingId = full.id;
    poNumberController.text = full.poNumber;
    poDateController.text = full.poDate;
    expectedDateController.text = full.expectedDate ?? '';
    supplierController.text = full.supplierName;
    descController.text = full.description ?? '';
    selectedPrId.value = full.prId;
    selectedPrNumber.value = full.prNumber;

    for (var d in full.details) {
      detailRows.add(
        PoDetailRowItem(
          itemId: d.itemId,
          itemCode: d.itemCode,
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

  Future<void> onSelectPr(int? prId) async {
    selectedPrId.value = prId;
    if (prId == null) {
      selectedPrNumber.value = null;
      return;
    }
    final pr = await prRepo.getById(prId);
    if (pr == null) return;
    selectedPrNumber.value = pr.prNumber;
    if (descController.text.trim().isEmpty) {
      descController.text = 'PO dari ${pr.prNumber} (${pr.requesterName})';
    }

    for (var r in detailRows) {
      r.dispose();
    }
    detailRows.clear();

    for (var d in pr.details) {
      detailRows.add(
        PoDetailRowItem(
          itemId: d.itemId,
          itemCode: d.itemCode,
          itemName: d.itemName,
          unit: d.unit,
          qty: d.qty,
          price: d.estimatedPrice,
          notes: d.notes ?? '',
        ),
      );
    }
    if (detailRows.isEmpty) tambahBarisDetail();
    hitungTotal();
    detailRows.refresh();
  }

  void tambahBarisDetail() {
    detailRows.add(PoDetailRowItem());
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
    poNumberController.clear();
    poDateController.clear();
    expectedDateController.clear();
    supplierController.clear();
    descController.clear();
    selectedPrId.value = null;
    selectedPrNumber.value = null;
    for (var r in detailRows) {
      r.dispose();
    }
    detailRows.clear();
    totalAmount.value = 0;
  }

  Future<void> simpan({String status = 'APPROVED'}) async {
    if (poNumberController.text.trim().isEmpty ||
        poDateController.text.trim().isEmpty ||
        supplierController.text.trim().isEmpty) {
      SnackbarHelper.warning('Nomor PO, Tanggal, dan Nama Supplier wajib diisi!');
      return;
    }

    final List<PurchaseOrderDetailModel> details = [];
    for (var r in detailRows) {
      final name = r.itemNameController.text.trim();
      final qty = double.tryParse(r.qtyController.text.trim()) ?? 0;
      if (name.isEmpty || qty <= 0) {
        SnackbarHelper.warning('Setiap baris harus memiliki nama barang dan qty > 0');
        return;
      }
      final price = int.tryParse(r.priceController.text.trim()) ?? 0;
      details.add(
        PurchaseOrderDetailModel(
          itemId: r.itemId,
          itemCode: r.itemCode,
          itemName: name,
          unit: r.unitController.text.trim().isEmpty ? 'PCS' : r.unitController.text.trim(),
          qty: qty,
          unitPrice: price,
          subtotal: (qty * price).round(),
          notes: r.notesController.text.trim(),
        ),
      );
    }

    hitungTotal();
    final now = DateTime.now().toIso8601String();
    final model = PurchaseOrderModel(
      id: editingId,
      uuid: 'PO-${DateTime.now().millisecondsSinceEpoch}',
      poNumber: poNumberController.text.trim(),
      poDate: poDateController.text.trim(),
      prId: selectedPrId.value,
      prNumber: selectedPrNumber.value,
      supplierName: supplierController.text.trim(),
      expectedDate: expectedDateController.text.trim(),
      description: descController.text.trim(),
      totalAmount: totalAmount.value,
      status: status,
      createdBy: currentUserName,
      createdAt: now,
      updatedAt: now,
    );

    try {
      if (isEditMode.value) {
        await poRepo.update(model, details);
        SnackbarHelper.success('Purchase Order berhasil diperbarui');
      } else {
        await poRepo.insert(model, details);
        SnackbarHelper.success('Purchase Order berhasil disimpan ($status)');
      }
      isFormMode.value = false;
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan PO: $e');
    }
  }

  Future<void> hapusPo(int id) async {
    await poRepo.delete(id);
    SnackbarHelper.success('PO berhasil dihapus');
    await loadData();
  }

  Future<void> lihatDetail(int id) async {
    selectedPo.value = await poRepo.getById(id);
  }

  @override
  void onClose() {
    clearForm();
    poNumberController.dispose();
    poDateController.dispose();
    expectedDateController.dispose();
    supplierController.dispose();
    descController.dispose();
    super.onClose();
  }
}

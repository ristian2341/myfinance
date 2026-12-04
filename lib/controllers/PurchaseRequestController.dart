import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/ItemModel.dart';
import 'package:myfinance/models/PurchaseRequestModel.dart';
import 'package:myfinance/repository/ItemRepository.dart';
import 'package:myfinance/repository/PurchaseRequestRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class PrDetailRowItem {
  int? itemId;
  String? itemCode;
  final itemNameController = TextEditingController();
  final unitController = TextEditingController(text: 'PCS');
  final qtyController = TextEditingController(text: '1');
  final priceController = TextEditingController(text: '0');
  final notesController = TextEditingController();

  PrDetailRowItem({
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

class PurchaseRequestController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  final box = GetStorage();
  late PurchaseRequestRepository prRepo;
  late ItemRepository itemRepo;

  var prList = <PurchaseRequestModel>[].obs;
  var itemOptions = <ItemModel>[].obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;

  var selectedStatusFilter = 'SEMUA'.obs;
  var searchQuery = ''.obs;
  var showAllUsers = false.obs;

  String get currentUserCode => (box.read('userCode') ?? 'USR-UNKNOWN').toString();
  String get currentUserName =>
      (box.read('namauser') ?? box.read('username') ?? 'User').toString();
  bool get isPrivileged =>
      (box.read('developer') ?? 0) == 1 || (box.read('supervisor') ?? 0) == 1;

  int? editingId;
  final prNumberController = TextEditingController();
  final prDateController = TextEditingController();
  final neededDateController = TextEditingController();
  final departmentController = TextEditingController();
  final descController = TextEditingController();

  var detailRows = <PrDetailRowItem>[].obs;
  var totalEstimated = 0.obs;
  var selectedPr = Rxn<PurchaseRequestModel>();

  @override
  void onInit() {
    super.onInit();
    prRepo = PurchaseRequestRepository(db);
    itemRepo = ItemRepository(db);
    loadItems();
    loadData();
  }

  Future<void> loadItems() async {
    final items = await itemRepo.getAll(onlyActive: true);
    itemOptions.assignAll(items);
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final filterUser =
          (isPrivileged && showAllUsers.value) ? null : currentUserCode;
      final data = await prRepo.getAll(
        userCode: filterUser,
        status: selectedStatusFilter.value,
        search: searchQuery.value,
      );
      prList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat daftar PR: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> bukaFormTambah() async {
    await loadItems();
    clearForm();
    isEditMode.value = false;
    editingId = null;
    prNumberController.text = await prRepo.generatePrNumber();
    prDateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
    neededDateController.text = DateFormat('yyyy-MM-dd').format(
      DateTime.now().add(const Duration(days: 3)),
    );
    tambahBarisDetail();
    isFormMode.value = true;
  }

  Future<void> bukaFormEdit(PurchaseRequestModel pr) async {
    if (pr.id == null) return;
    await loadItems();
    final full = await prRepo.getById(pr.id!);
    if (full == null) return;

    clearForm();
    isEditMode.value = true;
    editingId = full.id;
    prNumberController.text = full.prNumber;
    prDateController.text = full.prDate;
    neededDateController.text = full.neededDate ?? '';
    departmentController.text = full.department ?? '';
    descController.text = full.description ?? '';

    for (var d in full.details) {
      detailRows.add(
        PrDetailRowItem(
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
    hitungTotal();
    isFormMode.value = true;
  }

  void tambahBarisDetail() {
    detailRows.add(PrDetailRowItem());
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
    totalEstimated.value = sum;
  }

  void clearForm() {
    prNumberController.clear();
    prDateController.clear();
    neededDateController.clear();
    departmentController.clear();
    descController.clear();
    for (var r in detailRows) {
      r.dispose();
    }
    detailRows.clear();
    totalEstimated.value = 0;
  }

  Future<void> simpan({String status = 'SUBMITTED'}) async {
    if (prNumberController.text.trim().isEmpty ||
        prDateController.text.trim().isEmpty) {
      SnackbarHelper.warning('Nomor dan Tanggal PR wajib diisi!');
      return;
    }

    final List<PurchaseRequestDetailModel> details = [];
    for (var r in detailRows) {
      final name = r.itemNameController.text.trim();
      final qty = double.tryParse(r.qtyController.text.trim()) ?? 0;
      if (name.isEmpty || qty <= 0) {
        SnackbarHelper.warning('Setiap baris barang harus memiliki nama dan qty > 0');
        return;
      }
      final price = int.tryParse(r.priceController.text.trim()) ?? 0;
      details.add(
        PurchaseRequestDetailModel(
          itemId: r.itemId,
          itemCode: r.itemCode,
          itemName: name,
          unit: r.unitController.text.trim().isEmpty ? 'PCS' : r.unitController.text.trim(),
          qty: qty,
          estimatedPrice: price,
          subtotal: (qty * price).round(),
          notes: r.notesController.text.trim(),
        ),
      );
    }

    hitungTotal();
    final now = DateTime.now().toIso8601String();
    final model = PurchaseRequestModel(
      id: editingId,
      uuid: 'PR-${DateTime.now().millisecondsSinceEpoch}',
      prNumber: prNumberController.text.trim(),
      prDate: prDateController.text.trim(),
      requesterUserCode: currentUserCode,
      requesterName: currentUserName,
      department: departmentController.text.trim(),
      neededDate: neededDateController.text.trim(),
      description: descController.text.trim(),
      totalEstimatedAmount: totalEstimated.value,
      status: status,
      createdBy: currentUserName,
      createdAt: now,
      updatedAt: now,
    );

    try {
      if (isEditMode.value) {
        await prRepo.update(model, details);
        SnackbarHelper.success('Purchase Request berhasil diperbarui');
      } else {
        await prRepo.insert(model, details);
        SnackbarHelper.success('Purchase Request berhasil disimpan ($status)');
      }
      isFormMode.value = false;
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan PR: $e');
    }
  }

  Future<void> approvePr(int id) async {
    await prRepo.updateStatus(id, 'APPROVED');
    SnackbarHelper.success('PR disetujui (APPROVED)');
    await loadData();
  }

  Future<void> hapusPr(int id) async {
    await prRepo.delete(id);
    SnackbarHelper.success('PR berhasil dihapus');
    await loadData();
  }

  Future<void> lihatDetail(int id) async {
    selectedPr.value = await prRepo.getById(id);
  }

  @override
  void onClose() {
    clearForm();
    prNumberController.dispose();
    prDateController.dispose();
    neededDateController.dispose();
    departmentController.dispose();
    descController.dispose();
    super.onClose();
  }
}

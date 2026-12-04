import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/ItemModel.dart';
import 'package:myfinance/models/ItemTypeModel.dart';
import 'package:myfinance/models/UnitModel.dart';
import 'package:myfinance/repository/ItemRepository.dart';
import 'package:myfinance/repository/ItemTypeRepository.dart';
import 'package:myfinance/repository/UnitRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class MasterItemController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late ItemRepository itemRepo;
  late ItemTypeRepository typeRepo;
  late UnitRepository unitRepo;

  var itemList = <ItemModel>[].obs;
  var typeList = <ItemTypeModel>[].obs;
  var unitList = <UnitModel>[].obs;

  var typeDropdownMap = <String, String>{}.obs;
  var unitDropdownMap = <String, String>{}.obs;
  var coaDropdownMap = <String, String>{}.obs;

  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;
  var searchQuery = ''.obs;
  int? editingId;

  final codeController = TextEditingController();
  final barcodeController = TextEditingController();
  final nameController = TextEditingController();
  final unitController = TextEditingController(text: 'PCS');
  final priceController = TextEditingController(text: '0');
  final descController = TextEditingController();

  var selectedItemTypeId = RxnInt();
  var selectedCoaId = RxnString();
  var isActive = true.obs;

  @override
  void onInit() {
    super.onInit();
    itemRepo = ItemRepository(db);
    typeRepo = ItemTypeRepository(db);
    unitRepo = UnitRepository(db);
    loadMasterOptions();
    loadData();
  }

  Future<void> loadMasterOptions() async {
    try {
      // 1. Load Type Barang
      final types = await typeRepo.getAll(onlyActive: true);
      typeList.assignAll(types);
      final Map<String, String> typeMap = {};
      for (var t in types) {
        typeMap[t.id.toString()] = '${t.code} - ${t.name}';
      }
      typeDropdownMap.assignAll(typeMap);

      // 2. Load Satuan (Unit)
      final units = await unitRepo.getAll(onlyActive: true);
      unitList.assignAll(units);
      final Map<String, String> unitMap = {};
      for (var u in units) {
        unitMap[u.code] = '${u.code} - ${u.name}';
      }
      // Pastikan PCS ada minimal jika master satuan baru
      if (!unitMap.containsKey('PCS')) {
        unitMap['PCS'] = 'PCS - Pieces';
      }
      unitDropdownMap.assignAll(unitMap);

      // 3. Load Postable COA
      final rows = await db.query(
        'm_coa',
        where: 'is_postable = 1 AND is_active = 1',
        orderBy: 'account_code ASC',
      );
      final Map<String, String> coaMap = {};
      for (var r in rows) {
        coaMap[r['id'].toString()] = '${r['account_code']} - ${r['account_name']}';
      }
      coaDropdownMap.assignAll(coaMap);
    } catch (_) {}
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await itemRepo.getAll(search: searchQuery.value);
      itemList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat Master Barang: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Otomatis set Kode Barang (saat tambah) & Account Code (COA) berdasarkan Type Barang yang dipilih
  Future<void> onTypeChanged(int? typeId) async {
    selectedItemTypeId.value = typeId;
    if (typeId == null) {
      if (!isEditMode.value) {
        codeController.clear();
      }
      return;
    }
    final found = typeList.firstWhereOrNull((t) => t.id == typeId);
    if (found != null) {
      if (found.coaId != null) {
        selectedCoaId.value = found.coaId.toString();
      }
      if (!isEditMode.value) {
        codeController.text = await itemRepo.generateCode(typeCode: found.code);
      }
    }
  }

  Future<void> bukaFormTambah() async {
    clearForm();
    isEditMode.value = false;
    editingId = null;
    await loadMasterOptions();
    if (unitDropdownMap.isNotEmpty) {
      unitController.text = unitDropdownMap.containsKey('PCS') ? 'PCS' : unitDropdownMap.keys.first;
    }
    isFormMode.value = true;
  }

  Future<void> bukaFormEdit(ItemModel item) async {
    await loadMasterOptions();
    editingId = item.id;
    isEditMode.value = true;
    codeController.text = item.code;
    barcodeController.text = item.barcode ?? '';
    nameController.text = item.name;
    unitController.text = item.unit;
    priceController.text = item.defaultPrice.toString();
    descController.text = item.description ?? '';
    selectedItemTypeId.value = item.itemTypeId;
    selectedCoaId.value = item.coaId?.toString();
    isActive.value = item.isActive;
    isFormMode.value = true;
  }

  void clearForm() {
    codeController.clear();
    barcodeController.clear();
    nameController.clear();
    unitController.text = 'PCS';
    priceController.text = '0';
    descController.clear();
    selectedItemTypeId.value = null;
    selectedCoaId.value = null;
    isActive.value = true;
  }

  Future<void> simpan() async {
    if (selectedItemTypeId.value == null) {
      SnackbarHelper.warning('Pilih Type Barang terlebih dahulu!');
      return;
    }
    if (!isEditMode.value && codeController.text.trim().isEmpty) {
      final found = typeList.firstWhereOrNull((t) => t.id == selectedItemTypeId.value);
      if (found != null) {
        codeController.text = await itemRepo.generateCode(typeCode: found.code);
      }
    }
    final code = codeController.text.trim().toUpperCase();
    final barcode = barcodeController.text.trim();
    final name = nameController.text.trim();
    if (code.isEmpty || name.isEmpty) {
      SnackbarHelper.warning('Kode dan Nama Barang wajib diisi!');
      return;
    }
    if (selectedCoaId.value == null) {
      SnackbarHelper.warning('Account Code (COA) untuk jurnal otomatis wajib dipilih!');
      return;
    }

    final now = DateTime.now().toIso8601String();
    final model = ItemModel(
      id: editingId,
      code: code,
      barcode: barcode.isEmpty ? null : barcode,
      name: name,
      itemTypeId: selectedItemTypeId.value!,
      coaId: int.tryParse(selectedCoaId.value!),
      unit: unitController.text.trim().isEmpty ? 'PCS' : unitController.text.trim().toUpperCase(),
      defaultPrice: int.tryParse(priceController.text.trim()) ?? 0,
      description: descController.text.trim(),
      isActive: isActive.value,
      createdAt: isEditMode.value ? null : now,
      updatedAt: now,
    );

    try {
      if (isEditMode.value) {
        await itemRepo.update(model);
        SnackbarHelper.success('Master Barang berhasil diperbarui');
      } else {
        await itemRepo.insert(model);
        SnackbarHelper.success('Master Barang berhasil ditambahkan');
      }
      isFormMode.value = false;
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan Master Barang: $e');
    }
  }

  Future<void> hapus(int id) async {
    try {
      await itemRepo.delete(id);
      SnackbarHelper.success('Master Barang berhasil dihapus');
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menghapus barang: $e');
    }
  }

  @override
  void onClose() {
    codeController.dispose();
    barcodeController.dispose();
    nameController.dispose();
    unitController.dispose();
    priceController.dispose();
    descController.dispose();
    super.onClose();
  }
}

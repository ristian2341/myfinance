import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/ItemTypeModel.dart';
import 'package:myfinance/repository/ItemTypeRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class MasterItemTypeController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late ItemTypeRepository repo;

  var typeList = <ItemTypeModel>[].obs;
  var coaDropdownMap = <String, String>{}.obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;
  int? editingId;

  final codeController = TextEditingController();
  final nameController = TextEditingController();
  final descController = TextEditingController();
  var selectedCoaId = RxnString();
  var isActive = true.obs;

  @override
  void onInit() {
    super.onInit();
    repo = ItemTypeRepository(db);
    loadCoas();
    loadData();
  }

  Future<void> loadCoas() async {
    final rows = await db.query(
      'm_coa',
      where: 'is_postable = 1 AND is_active = 1',
      orderBy: 'account_code ASC',
    );
    final Map<String, String> map = {};
    for (var r in rows) {
      map[r['id'].toString()] = '${r['account_code']} - ${r['account_name']}';
    }
    coaDropdownMap.assignAll(map);
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await repo.getAll();
      typeList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat Master Type Barang: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void bukaFormTambah() {
    clearForm();
    isEditMode.value = false;
    editingId = null;
    isFormMode.value = true;
  }

  void bukaFormEdit(ItemTypeModel item) {
    editingId = item.id;
    isEditMode.value = true;
    codeController.text = item.code;
    nameController.text = item.name;
    descController.text = item.description ?? '';
    selectedCoaId.value = item.coaId?.toString();
    isActive.value = item.isActive;
    isFormMode.value = true;
  }

  void clearForm() {
    codeController.clear();
    nameController.clear();
    descController.clear();
    selectedCoaId.value = null;
    isActive.value = true;
  }

  Future<void> simpan() async {
    final code = codeController.text.trim().toUpperCase();
    final name = nameController.text.trim();
    if (code.isEmpty || name.isEmpty) {
      SnackbarHelper.warning('Kode dan Nama Type Barang wajib diisi!');
      return;
    }

    final now = DateTime.now().toIso8601String();
    final model = ItemTypeModel(
      id: editingId,
      code: code,
      name: name,
      coaId: selectedCoaId.value != null ? int.tryParse(selectedCoaId.value!) : null,
      description: descController.text.trim(),
      isActive: isActive.value,
      createdAt: isEditMode.value ? null : now,
      updatedAt: now,
    );

    try {
      if (isEditMode.value) {
        await repo.update(model);
        SnackbarHelper.success('Type Barang berhasil diperbarui');
      } else {
        await repo.insert(model);
        SnackbarHelper.success('Type Barang berhasil ditambahkan');
      }
      isFormMode.value = false;
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan Type Barang: $e');
    }
  }

  Future<void> hapus(int id) async {
    try {
      await repo.delete(id);
      SnackbarHelper.success('Type Barang berhasil dihapus');
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menghapus (mungkin masih digunakan di Master Barang): $e');
    }
  }

  @override
  void onClose() {
    codeController.dispose();
    nameController.dispose();
    descController.dispose();
    super.onClose();
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/UnitModel.dart';
import 'package:myfinance/repository/UnitRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class MasterUnitController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late UnitRepository unitRepo;

  var unitList = <UnitModel>[].obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;
  var searchQuery = ''.obs;
  int? editingId;

  final codeController = TextEditingController();
  final nameController = TextEditingController();
  final descController = TextEditingController();
  var isActive = true.obs;

  @override
  void onInit() {
    super.onInit();
    unitRepo = UnitRepository(db);
    loadData();
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await unitRepo.getAll(search: searchQuery.value);
      unitList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat Master Satuan: $e');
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

  void bukaFormEdit(UnitModel item) {
    editingId = item.id;
    isEditMode.value = true;
    codeController.text = item.code;
    nameController.text = item.name;
    descController.text = item.description ?? '';
    isActive.value = item.isActive;
    isFormMode.value = true;
  }

  void clearForm() {
    codeController.clear();
    nameController.clear();
    descController.clear();
    isActive.value = true;
  }

  Future<void> simpan() async {
    final code = codeController.text.trim().toUpperCase();
    final name = nameController.text.trim();
    if (code.isEmpty || name.isEmpty) {
      SnackbarHelper.warning('Kode dan Nama Satuan wajib diisi!');
      return;
    }

    final now = DateTime.now().toIso8601String();
    final model = UnitModel(
      id: editingId,
      code: code,
      name: name,
      description: descController.text.trim(),
      isActive: isActive.value,
      createdAt: isEditMode.value ? null : now,
      updatedAt: now,
    );

    try {
      if (isEditMode.value) {
        final existing = await unitRepo.getByCode(code);
        if (existing != null && existing.id != editingId) {
          SnackbarHelper.warning('Kode satuan "$code" sudah terdaftar untuk satuan lain!');
          return;
        }
        await unitRepo.update(model);
        SnackbarHelper.success('Master Satuan berhasil diperbarui');
      } else {
        final existing = await unitRepo.getByCode(code);
        if (existing != null) {
          SnackbarHelper.warning('Kode satuan "$code" sudah terdaftar!');
          return;
        }
        await unitRepo.insert(model);
        SnackbarHelper.success('Master Satuan berhasil ditambahkan');
      }
      isFormMode.value = false;
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan Master Satuan: $e');
    }
  }

  Future<void> hapus(int id) async {
    try {
      await unitRepo.delete(id);
      SnackbarHelper.success('Master Satuan berhasil dihapus');
      await loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menghapus satuan: $e');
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

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/CoaModel.dart';
import 'package:myfinance/repository/CoaRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class CoaController extends GetxController {
  final box = GetStorage();
  final Database db = Get.find<DatabaseService>().db;
  late CoaRepository repo;

  final codeController = TextEditingController();
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();

  final selectedType = 'ASSET'.obs;
  final selectedCategory = 'Aset Lancar'.obs;
  final selectedNormalBalance = 'DEBIT'.obs;
  final selectedParentId = ''.obs;

  final isHeader = false.obs;
  final isPostable = true.obs;
  final isCashAccount = false.obs;
  final isActive = true.obs;

  final fnCode = FocusNode();
  final fnName = FocusNode();
  final fnParent = FocusNode();
  final fnDesc = FocusNode();

  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;
  int? editingId;

  var selectedFilterType = 'SEMUA'.obs;
  var searchQuery = ''.obs;
  var coaListRaw = <CoaModel>[].obs;
  var parentMap = <String, String>{}.obs;

  var columnVisibility = <String, bool>{
    'Kode': true,
    'Nama Akun': true,
    'Kategori': true,
    'Saldo Normal': true,
    'Header': true,
    'Posting': true,
    'Kas/Bank': true,
    'Status': true,
    'Aksi': true,
  }.obs;

  final Map<String, String> accountTypeOptions = {
    'ASSET': 'Asset (Aset)',
    'LIABILITY': 'Liability (Liabilitas)',
    'EQUITY': 'Equity (Ekuitas)',
    'REVENUE': 'Revenue (Pendapatan)',
    'EXPENSE': 'Expense (Beban)',
    'CONTRA_ASSET': 'Contra Asset (Akumulasi Penyusutan)',
    'CONTRA_REVENUE': 'Contra Revenue (Retur/Diskon)',
  };

  final Map<String, String> normalBalanceOptions = {
    'DEBIT': 'Debit',
    'KREDIT': 'Kredit',
  };

  @override
  void onInit() {
    super.onInit();
    repo = CoaRepository(db);
    loadData();
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await repo.getAllCoa();
      coaListRaw.assignAll(data);
      await loadParentOptions();
    } catch (e) {
      print('❌ Error loadData COA: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadParentOptions() async {
    try {
      final candidates = await repo.getParentHeaderCandidates(excludeId: editingId);
      final Map<String, String> items = {
        '': '-- Tidak Ada (Akun Induk/Header Utama) --',
      };
      for (var row in candidates) {
        final id = row['id']?.toString() ?? '';
        final code = row['account_code']?.toString() ?? '';
        final name = row['account_name']?.toString() ?? '';
        if (id.isNotEmpty) {
          items[id] = '$code - $name';
        }
      }
      parentMap.assignAll(items);
    } catch (e) {
      print('❌ Error loadParentOptions: $e');
    }
  }

  List<CoaModel> get coaList {
    return coaListRaw.where((item) {
      final matchType = selectedFilterType.value == 'SEMUA' ||
          item.accountType == selectedFilterType.value;
      if (!matchType) return false;

      if (searchQuery.isEmpty) return true;
      final q = searchQuery.value.toLowerCase();
      final matchCode = item.accountCode.toLowerCase().contains(q);
      final matchName = item.accountName.toLowerCase().contains(q);
      final matchCat = item.accountCategory.toLowerCase().contains(q);
      return matchCode || matchName || matchCat;
    }).toList();
  }

  Future<void> bukaFormTambah() async {
    clearForm();
    isEditMode.value = false;
    editingId = null;
    await loadParentOptions();
    isFormMode.value = true;
  }

  void clearForm() {
    codeController.clear();
    nameController.clear();
    descriptionController.clear();
    selectedType.value = 'ASSET';
    selectedCategory.value = 'Aset Lancar';
    selectedNormalBalance.value = 'DEBIT';
    selectedParentId.value = '';
    isHeader.value = false;
    isPostable.value = true;
    isCashAccount.value = false;
    isActive.value = true;
  }

  Future<void> isiFormUpdate(CoaModel item) async {
    isEditMode.value = true;
    editingId = item.id;
    codeController.text = item.accountCode;
    nameController.text = item.accountName;
    descriptionController.text = item.description ?? '';
    selectedType.value = item.accountType;
    selectedCategory.value = item.accountCategory;
    selectedNormalBalance.value = item.normalBalance;
    selectedParentId.value = item.parentId != null ? item.parentId.toString() : '';
    isHeader.value = item.isHeader;
    isPostable.value = item.isPostable;
    isCashAccount.value = item.isCashAccount;
    isActive.value = item.isActive;

    await loadParentOptions();
    isFormMode.value = true;
  }

  void onTypeChanged(String? newType) {
    if (newType == null) return;
    selectedType.value = newType;
    // Otomatis tentukan saldo normal standar
    if (newType == 'ASSET' || newType == 'EXPENSE') {
      selectedNormalBalance.value = 'DEBIT';
    } else if (newType == 'LIABILITY' || newType == 'EQUITY' || newType == 'REVENUE') {
      selectedNormalBalance.value = 'KREDIT';
    } else if (newType == 'CONTRA_ASSET') {
      selectedNormalBalance.value = 'KREDIT';
    } else if (newType == 'CONTRA_REVENUE') {
      selectedNormalBalance.value = 'DEBIT';
    }
  }

  void onHeaderToggled(bool? val) {
    isHeader.value = val ?? false;
    if (isHeader.value) {
      isPostable.value = false; // Akun header tidak boleh diposting
      isCashAccount.value = false;
    } else {
      isPostable.value = true;
    }
  }

  Future<void> simpanCoa() async {
    final code = codeController.text.trim();
    final name = nameController.text.trim();

    if (code.isEmpty) {
      SnackbarHelper.warning('Kode Akun wajib diisi!');
      fnCode.requestFocus();
      return;
    }

    if (name.isEmpty) {
      SnackbarHelper.warning('Nama Akun wajib diisi!');
      fnName.requestFocus();
      return;
    }

    final int? parentIdVal = selectedParentId.value.trim().isNotEmpty
        ? int.tryParse(selectedParentId.value.trim())
        : null;

    final String currentUser = box.read('username') ?? 'Admin';
    final String nowStr = DateTime.now().toIso8601String();

    final item = CoaModel(
      id: editingId,
      uuid: isEditMode.value ? (coaListRaw.firstWhereOrNull((c) => c.id == editingId)?.uuid ?? 'COA-$code') : 'COA-$code-${DateTime.now().millisecondsSinceEpoch}',
      accountCode: code,
      accountName: name,
      parentId: parentIdVal,
      accountType: selectedType.value,
      accountCategory: selectedCategory.value,
      normalBalance: selectedNormalBalance.value,
      isHeader: isHeader.value,
      isPostable: isPostable.value,
      isCashAccount: isCashAccount.value,
      isActive: isActive.value,
      description: descriptionController.text.trim(),
      createdAt: isEditMode.value ? null : nowStr,
      updatedAt: nowStr,
      createdBy: currentUser,
    );

    isLoading.value = true;
    bool success = false;

    if (isEditMode.value) {
      success = await repo.updateCoa(item);
      if (success) {
        SnackbarHelper.success("Akun '$code - $name' berhasil diperbarui!");
      }
    } else {
      success = await repo.insertCoa(item);
      if (success) {
        SnackbarHelper.success("Akun '$code - $name' berhasil ditambahkan!");
      }
    }

    isLoading.value = false;

    if (success) {
      isFormMode.value = false;
      await loadData();
    }
  }

  Future<void> deleteCoa(BuildContext context, CoaModel item) async {
    final bool? confirm = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text(
          'Konfirmasi Hapus Akun',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          'Apakah Anda yakin ingin menghapus akun:\n[${item.accountCode}] ${item.accountName}?\n\nPeringatan: Akun hanya boleh dihapus jika belum pernah digunakan dalam transaksi.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700]),
            onPressed: () => Get.back(result: true),
            child: const Text('Hapus Akun', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && item.id != null) {
      isLoading.value = true;
      final ok = await repo.deleteCoa(item.id!, item.accountCode);
      isLoading.value = false;
      if (ok) {
        SnackbarHelper.success("Akun '${item.accountCode}' berhasil dihapus!");
        await loadData();
      }
    }
  }

  Future<void> toggleStatus(CoaModel item) async {
    if (item.id == null) return;
    final newStatus = !item.isActive;
    final ok = await repo.toggleActive(item.id!, newStatus);
    if (ok) {
      SnackbarHelper.success("Status akun ${item.accountCode} diubah menjadi ${newStatus ? 'Aktif' : 'Nonaktif'}");
      await loadData();
    }
  }

  @override
  void onClose() {
    codeController.dispose();
    nameController.dispose();
    descriptionController.dispose();
    fnCode.dispose();
    fnName.dispose();
    fnParent.dispose();
    fnDesc.dispose();
    super.onClose();
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/MasterCashFlowModel.dart';
import 'package:myfinance/repository/MasterCashFlowRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';
import 'package:intl/intl.dart';

class MasterCashFlowController extends GetxController {
  final box = GetStorage();
  final Database db = Get.find<DatabaseService>().db;

  late MasterCashFlowRepository repo;

  final codeController = TextEditingController();
  final namaController = TextEditingController();
  final debetController = TextEditingController(text: '1');
  final kreditController = TextEditingController(text: '0');
  final parentCode = ''.obs;

  // 🔹 State opsi Debet vs Kredit (Mutually exclusive: 1 dan 0)
  var isDebet = true.obs;
  var isKredit = false.obs;

  void pilihDebet(bool? val) {
    if (val == true) {
      isDebet.value = true;
      isKredit.value = false;
      debetController.text = '1';
      kreditController.text = '0';
    } else {
      isDebet.value = false;
      isKredit.value = true;
      debetController.text = '0';
      kreditController.text = '1';
    }
  }

  void pilihKredit(bool? val) {
    if (val == true) {
      isKredit.value = true;
      isDebet.value = false;
      debetController.text = '0';
      kreditController.text = '1';
    } else {
      isKredit.value = false;
      isDebet.value = true;
      debetController.text = '1';
      kreditController.text = '0';
    }
  }

  final fnCode = FocusNode();
  final fnParent = FocusNode();
  final fnNama = FocusNode();
  final fnDebet = FocusNode();
  final fnKredit = FocusNode();

  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;
  var searchQuery = ''.obs;

  var cashFlowListRaw = <MasterCashFlowModel>[].obs;
  var parentMap = <String, String>{}.obs;

  var columnVisibility = <String, bool>{
    'Kode': true,
    'Parent': true,
    'Nama Cash Flow': true,
    'Debet': true,
    'Kredit': true,
    'Aksi': true,
  }.obs;

  @override
  void onInit() {
    super.onInit();
    repo = MasterCashFlowRepository(db);
    loadData();
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await repo.getAllCashFlow();
      cashFlowListRaw.assignAll(data);
      await loadParentOptions();
    } catch (e) {
      print('❌ Error loadData Master Cash Flow: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadParentOptions() async {
    try {
      final candidates = await repo.getParentCandidates(
        excludeCode: isEditMode.value ? codeController.text.trim() : null,
      );
      final Map<String, String> items = {
        '': '-- Tidak Ada (Header Utama) --',
      };
      for (var row in candidates) {
        final c = row['code']?.toString() ?? '';
        final n = row['nama']?.toString() ?? '';
        if (c.isNotEmpty) {
          items[c] = '$c - $n';
        }
      }
      parentMap.assignAll(items);
    } catch (e) {
      print('❌ Error loadParentOptions: $e');
    }
  }

  List<MasterCashFlowModel> get cashFlowList {
    if (searchQuery.isEmpty) {
      return cashFlowListRaw;
    }
    final q = searchQuery.value.toLowerCase();
    return cashFlowListRaw.where((item) {
      final matchCode = item.code.toLowerCase().contains(q);
      final matchNama = item.nama.toLowerCase().contains(q);
      final matchParent = (item.parentCode ?? '').toLowerCase().contains(q) ||
          (item.parentNama ?? '').toLowerCase().contains(q);
      return matchCode || matchNama || matchParent;
    }).toList();
  }

  Future<void> bukaFormTambah() async {
    clearForm();
    isEditMode.value = false;
    codeController.text = await repo.generateNextCode();
    await loadParentOptions();
    isFormMode.value = true;
  }

  void clearForm() {
    codeController.clear();
    namaController.clear();
    parentCode.value = '';
    isDebet.value = true;
    isKredit.value = false;
    debetController.text = '1';
    kreditController.text = '0';
  }

  Future<void> isiFormUpdate(MasterCashFlowModel item) async {
    isEditMode.value = true;
    codeController.text = item.code;
    namaController.text = item.nama;
    parentCode.value = item.parentCode ?? '';
    if (item.kredit == 1.0 || (item.kredit > 0 && item.debet == 0)) {
      isDebet.value = false;
      isKredit.value = true;
      debetController.text = '0';
      kreditController.text = '1';
    } else {
      isDebet.value = true;
      isKredit.value = false;
      debetController.text = '1';
      kreditController.text = '0';
    }
    await loadParentOptions();
    isFormMode.value = true;
  }

  Future<void> simpanCashFlow() async {
    final code = codeController.text.trim();
    final nama = namaController.text.trim();

    if (code.isEmpty) {
      SnackbarHelper.warning("Kode Cash Flow wajib diisi!");
      fnCode.requestFocus();
      return;
    }

    if (nama.isEmpty) {
      SnackbarHelper.warning("Nama Cash Flow wajib diisi!");
      fnNama.requestFocus();
      return;
    }

    // 🔹 Nilai debet dan kredit berdasarkan opsi yang dicentang
    final double debetVal = isDebet.value ? 1.0 : 0.0;
    final double kreditVal = isKredit.value ? 1.0 : 0.0;

    final String currentUser = box.read('username') ?? 'Admin';
    final String nowStr = DateTime.now().toIso8601String();

    final item = MasterCashFlowModel(
      code: code,
      parentCode: parentCode.value.trim().isEmpty ? null : parentCode.value.trim(),
      nama: nama,
      debet: debetVal,
      kredit: kreditVal,
      createdAt: isEditMode.value ? null : nowStr,
      createdBy: isEditMode.value ? null : currentUser,
      updatedBy: currentUser,
      updatedAt: nowStr,
    );

    isLoading.value = true;
    bool success = false;

    if (isEditMode.value) {
      success = await repo.updateCashFlow(item);
      if (success) {
        SnackbarHelper.success("Data Cash Flow '$code' berhasil diperbarui!");
      }
    } else {
      success = await repo.insertCashFlow(item);
      if (success) {
        SnackbarHelper.success("Data Cash Flow '$code' berhasil ditambahkan!");
      }
    }

    isLoading.value = false;

    if (success) {
      isFormMode.value = false;
      await loadData();
    }
  }

  Future<void> deleteCashFlow(BuildContext context, String code, String nama) async {
    final bool? confirm = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text(
          "Konfirmasi Hapus",
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        content: Text(
          "Apakah Anda yakin ingin menghapus Cash Flow:\n[$code] $nama?",
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text("Batal", style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[700]),
            onPressed: () => Get.back(result: true),
            child: const Text("Hapus", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      isLoading.value = true;
      final ok = await repo.deleteCashFlow(code);
      isLoading.value = false;
      if (ok) {
        SnackbarHelper.success("Data Cash Flow '$code' berhasil dihapus!");
        await loadData();
      }
    }
  }

  String formatCurrency(double val) {
    final formatter = NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    );
    return formatter.format(val);
  }

  @override
  void onClose() {
    codeController.dispose();
    namaController.dispose();
    debetController.dispose();
    kreditController.dispose();
    fnCode.dispose();
    fnParent.dispose();
    fnNama.dispose();
    fnDebet.dispose();
    fnKredit.dispose();
    super.onClose();
  }
}

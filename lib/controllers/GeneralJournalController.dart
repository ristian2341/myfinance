import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/JournalModel.dart';
import 'package:myfinance/models/CoaModel.dart';
import 'package:myfinance/repository/JournalRepository.dart';
import 'package:myfinance/repository/CoaRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';
import 'package:intl/intl.dart';

class JournalRowItem {
  int? coaId;
  String accountCode;
  String accountName;
  final TextEditingController descController;
  final TextEditingController debitController;
  final TextEditingController creditController;

  JournalRowItem({
    this.coaId,
    this.accountCode = '',
    this.accountName = '',
    String desc = '',
    int debit = 0,
    int credit = 0,
  })  : descController = TextEditingController(text: desc),
        debitController = TextEditingController(text: debit > 0 ? debit.toString() : '0'),
        creditController = TextEditingController(text: credit > 0 ? credit.toString() : '0');

  void dispose() {
    descController.dispose();
    debitController.dispose();
    creditController.dispose();
  }
}

class GeneralJournalController extends GetxController {
  final box = GetStorage();
  final Database db = Get.find<DatabaseService>().db;

  late JournalRepository repo;
  late CoaRepository coaRepo;

  // Form Header Controllers
  final numberController = TextEditingController();
  final dateController = TextEditingController();
  final refController = TextEditingController();
  final descController = TextEditingController();
  final journalType = 'JU'.obs;

  // Multi-line Dynamic Details
  var rowItems = <JournalRowItem>[].obs;

  var totalDebit = 0.obs;
  var totalCredit = 0.obs;
  var isBalanced = false.obs;

  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;
  int? editingJournalId;

  // Selected Journal Detail View
  var selectedJournal = Rxn<JournalModel>();

  // Filter & Search
  var journalListRaw = <JournalModel>[].obs;
  var selectedStatusFilter = 'SEMUA'.obs;
  var selectedTypeFilter = 'SEMUA'.obs;
  var searchQuery = ''.obs;

  // Master COA List for Dropdowns (only postable accounts)
  var postableCoas = <CoaModel>[].obs;
  var coaDropdownItems = <String, String>{}.obs;

  var columnVisibility = <String, bool>{
    'No. Jurnal': true,
    'Tanggal': true,
    'Tipe': true,
    'No. Referensi': true,
    'Keterangan': true,
    'Total Debit': true,
    'Total Kredit': true,
    'Status': true,
    'Aksi': true,
  }.obs;

  final Map<String, String> journalTypeOptions = {
    'JU': 'Jurnal Umum (JU)',
    'JKM': 'Jurnal Kas Masuk (JKM)',
    'JKK': 'Jurnal Kas Keluar (JKK)',
    'JP': 'Jurnal Penyesuaian (JP)',
    'JPEN': 'Jurnal Penutup (JPEN)',
  };

  @override
  void onInit() {
    super.onInit();
    repo = JournalRepository(db);
    coaRepo = CoaRepository(db);
    loadData();
    loadCoaOptions();
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await repo.getAllJournals();
      journalListRaw.assignAll(data);
    } catch (e) {
      print('❌ Error loadData Journals: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadCoaOptions() async {
    try {
      final coas = await coaRepo.getAllCoa();
      postableCoas.assignAll(coas.where((c) => c.isPostable && c.isActive));

      final Map<String, String> map = {};
      for (var c in postableCoas) {
        map[c.id.toString()] = '${c.accountCode} - ${c.accountName}';
      }
      coaDropdownItems.assignAll(map);
    } catch (e) {
      print('❌ Error loadCoaOptions: $e');
    }
  }

  List<JournalModel> get journalList {
    return journalListRaw.where((item) {
      final matchStatus = selectedStatusFilter.value == 'SEMUA' ||
          item.status == selectedStatusFilter.value;
      if (!matchStatus) return false;

      final matchType = selectedTypeFilter.value == 'SEMUA' ||
          item.journalType == selectedTypeFilter.value;
      if (!matchType) return false;

      if (searchQuery.isEmpty) return true;
      final q = searchQuery.value.toLowerCase();
      final matchNo = item.journalNumber.toLowerCase().contains(q);
      final matchRef = (item.referenceNumber ?? '').toLowerCase().contains(q);
      final matchDesc = item.description.toLowerCase().contains(q);
      return matchNo || matchRef || matchDesc;
    }).toList();
  }

  Future<void> bukaFormTambah() async {
    clearForm();
    isEditMode.value = false;
    editingJournalId = null;

    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    dateController.text = today;
    numberController.text = await repo.generateJournalNumber(journalType.value);

    // Minimal 2 baris kosong awal
    tambahBaris();
    tambahBaris();

    calculateTotals();
    isFormMode.value = true;
  }

  void clearForm() {
    for (var r in rowItems) {
      r.dispose();
    }
    rowItems.clear();
    refController.clear();
    descController.clear();
    journalType.value = 'JU';
    totalDebit.value = 0;
    totalCredit.value = 0;
    isBalanced.value = false;
  }

  void tambahBaris() {
    final row = JournalRowItem();
    row.debitController.addListener(calculateTotals);
    row.creditController.addListener(calculateTotals);
    rowItems.add(row);
    calculateTotals();
  }

  void hapusBaris(int index) {
    if (rowItems.length <= 2) {
      SnackbarHelper.warning('Jurnal harus memiliki minimal 2 baris transaksi.');
      return;
    }
    final r = rowItems.removeAt(index);
    r.dispose();
    calculateTotals();
  }

  void calculateTotals() {
    int sumDeb = 0;
    int sumCre = 0;

    for (var r in rowItems) {
      final d = int.tryParse(r.debitController.text.replaceAll(',', '').replaceAll('.', '')) ?? 0;
      final c = int.tryParse(r.creditController.text.replaceAll(',', '').replaceAll('.', '')) ?? 0;
      sumDeb += d;
      sumCre += c;
    }

    totalDebit.value = sumDeb;
    totalCredit.value = sumCre;
    isBalanced.value = sumDeb == sumCre && sumDeb > 0;
  }

  void onCoaSelected(int index, String? coaIdStr) {
    if (coaIdStr == null || coaIdStr.isEmpty) return;
    final coaId = int.tryParse(coaIdStr);
    if (coaId == null) return;

    final found = postableCoas.firstWhereOrNull((c) => c.id == coaId);
    if (found != null) {
      rowItems[index].coaId = found.id;
      rowItems[index].accountCode = found.accountCode;
      rowItems[index].accountName = found.accountName;
      rowItems.refresh();
    }
  }

  Future<void> simpanJurnal() async {
    final desc = descController.text.trim();
    if (desc.isEmpty) {
      SnackbarHelper.warning('Deskripsi / Keterangan jurnal wajib diisi!');
      return;
    }

    if (!isBalanced.value) {
      SnackbarHelper.warning('Jurnal belum seimbang! Debit (Rp ${formatRupiah(totalDebit.value)}) != Kredit (Rp ${formatRupiah(totalCredit.value)})');
      return;
    }

    // Validasi baris
    List<JournalDetailModel> details = [];
    for (int i = 0; i < rowItems.length; i++) {
      final r = rowItems[i];
      if (r.coaId == null || r.accountCode.isEmpty) {
        SnackbarHelper.warning('Pilih akun COA pada baris ke-${i + 1}!');
        return;
      }

      final d = int.tryParse(r.debitController.text.replaceAll(',', '').replaceAll('.', '')) ?? 0;
      final c = int.tryParse(r.creditController.text.replaceAll(',', '').replaceAll('.', '')) ?? 0;

      if (d == 0 && c == 0) {
        SnackbarHelper.warning('Baris ke-${i + 1} harus memiliki nilai Debit atau Kredit!');
        return;
      }

      if (d > 0 && c > 0) {
        SnackbarHelper.warning('Baris ke-${i + 1} tidak boleh memiliki nilai Debit dan Kredit sekaligus!');
        return;
      }

      details.add(JournalDetailModel(
        coaId: r.coaId!,
        accountCode: r.accountCode,
        accountName: r.accountName,
        description: r.descController.text.trim().isNotEmpty ? r.descController.text.trim() : desc,
        debit: d,
        credit: c,
        reference: refController.text.trim(),
      ));
    }

    final currentUser = box.read('username') ?? 'Admin';
    final nowStr = DateTime.now().toIso8601String();

    final journal = JournalModel(
      id: editingJournalId,
      uuid: 'JRN-${numberController.text}-$nowStr',
      journalNumber: numberController.text,
      journalDate: dateController.text,
      referenceNumber: refController.text.trim().isNotEmpty ? refController.text.trim() : null,
      journalType: journalType.value,
      description: desc,
      periodId: 1,
      totalDebit: totalDebit.value,
      totalCredit: totalCredit.value,
      status: 'DRAFT',
      createdBy: currentUser,
      createdAt: nowStr,
    );

    isLoading.value = true;
    bool ok = false;

    if (isEditMode.value) {
      ok = await repo.updateDraftJournal(journal, details);
      if (ok) SnackbarHelper.success('Draft Jurnal berhasil diperbarui!');
    } else {
      ok = await repo.insertJournal(journal, details);
      if (ok) SnackbarHelper.success('Draft Jurnal berhasil disimpan!');
    }

    isLoading.value = false;
    if (ok) {
      isFormMode.value = false;
      await loadData();
    }
  }

  Future<void> postingJurnal(JournalModel item) async {
    if (item.id == null) return;
    final currentUser = box.read('username') ?? 'Admin';

    final bool? confirm = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text('Konfirmasi Posting Jurnal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text(
          'Posting jurnal ${item.journalNumber}?\n\nSetelah diposting, transaksi akan resmi masuk ke Buku Besar dan Laporan Keuangan, serta tidak dapat diubah.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green[800]),
            onPressed: () => Get.back(result: true),
            child: const Text('Posting Sekarang', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      isLoading.value = true;
      final ok = await repo.postJournal(item.id!, currentUser);
      isLoading.value = false;
      if (ok) {
        SnackbarHelper.success('Jurnal ${item.journalNumber} berhasil diposting!');
        await loadData();
      }
    }
  }

  Future<void> reverseJurnal(BuildContext context, JournalModel item) async {
    if (item.id == null) return;
    final reasonController = TextEditingController();

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text('Jurnal Pembalik (Reversal)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Anda akan membalik jurnal ${item.journalNumber} (Rp ${formatRupiah(item.totalDebit)}).', style: const TextStyle(color: Colors.white70)),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              style: const TextStyle(color: Colors.white),
              decoration: const InputDecoration(
                labelText: 'Alasan Reversal',
                labelStyle: TextStyle(color: Colors.white70),
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[800]),
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                SnackbarHelper.warning('Alasan reversal wajib diisi!');
                return;
              }
              Navigator.pop(ctx, true);
            },
            child: const Text('Buat Reversal', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      isLoading.value = true;
      final currentUser = box.read('username') ?? 'Admin';
      final ok = await repo.reverseJournal(item.id!, reasonController.text.trim(), currentUser);
      isLoading.value = false;
      if (ok) {
        SnackbarHelper.success('Jurnal pembalik berhasil dibentuk!');
        await loadData();
      }
    }
  }

  Future<void> hapusDraftJurnal(JournalModel item) async {
    if (item.id == null) return;
    final bool? confirm = await Get.dialog<bool>(
      AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text('Konfirmasi Hapus Draft', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Text('Hapus draft jurnal ${item.journalNumber}?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Get.back(result: false), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red[800]),
            onPressed: () => Get.back(result: true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      isLoading.value = true;
      final ok = await repo.deleteDraftJournal(item.id!);
      isLoading.value = false;
      if (ok) {
        SnackbarHelper.success('Draft jurnal berhasil dihapus!');
        await loadData();
      }
    }
  }

  Future<void> lihatDetail(JournalModel item) async {
    if (item.id == null) return;
    final fullJournal = await repo.getJournalById(item.id!);
    selectedJournal.value = fullJournal;
  }

  String formatRupiah(int val) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: '', decimalDigits: 0);
    return formatter.format(val).trim();
  }

  @override
  void onClose() {
    numberController.dispose();
    dateController.dispose();
    refController.dispose();
    descController.dispose();
    for (var r in rowItems) {
      r.dispose();
    }
    super.onClose();
  }
}

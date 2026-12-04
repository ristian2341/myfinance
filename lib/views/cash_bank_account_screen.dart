import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class CashBankAccountController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  var accountList = <Map<String, dynamic>>[].obs;
  var coaDropdownMap = <String, String>{}.obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;
  int? editingId;

  final codeController = TextEditingController();
  final nameController = TextEditingController();
  final accountType = 'BANK'.obs;
  final bankNameController = TextEditingController();
  final accountNumberController = TextEditingController();
  final selectedCoaId = Rxn<String>();
  final openingBalanceController = TextEditingController(text: '0');
  final isActive = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadData();
    loadCoas();
  }

  Future<void> loadCoas() async {
    try {
      final coas = await db.query('m_coa', where: 'is_postable = 1 AND is_active = 1', orderBy: 'account_code ASC');
      final Map<String, String> map = {};
      for (var c in coas) {
        map[c['id'].toString()] = '${c['account_code']} - ${c['account_name']}';
      }
      coaDropdownMap.assignAll(map);
    } catch (e) {
      print('❌ Error loadCoas: $e');
    }
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await db.rawQuery('''
        SELECT a.*, c.account_code as coa_code, c.account_name as coa_name
        FROM m_cash_bank_account a
        LEFT JOIN m_coa c ON a.coa_id = c.id
        ORDER BY a.id ASC
      ''');
      accountList.assignAll(data);
    } catch (e) {
      print('❌ Error loadData CashBankAccount: $e');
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

  void bukaFormEdit(Map<String, dynamic> item) {
    editingId = item['id'] as int?;
    isEditMode.value = true;
    codeController.text = (item['account_code'] ?? '').toString();
    nameController.text = (item['account_name'] ?? '').toString();
    accountType.value = (item['account_type'] ?? 'BANK').toString();
    bankNameController.text = (item['bank_name'] ?? '').toString();
    accountNumberController.text = (item['account_number'] ?? '').toString();
    selectedCoaId.value = item['coa_id'] != null ? item['coa_id'].toString() : null;
    openingBalanceController.text = (item['opening_balance'] ?? 0).toString();
    isActive.value = (item['is_active'] as int? ?? 1) == 1;
    isFormMode.value = true;
  }

  void clearForm() {
    codeController.clear();
    nameController.clear();
    accountType.value = 'BANK';
    bankNameController.clear();
    accountNumberController.clear();
    selectedCoaId.value = null;
    openingBalanceController.text = '0';
    isActive.value = true;
  }

  Future<void> simpan() async {
    final code = codeController.text.trim();
    final name = nameController.text.trim();
    if (code.isEmpty || name.isEmpty) {
      SnackbarHelper.warning('Kode dan Nama Rekening wajib diisi!');
      return;
    }

    try {
      final int opening = int.tryParse(openingBalanceController.text.replaceAll('.', '').replaceAll(',', '')) ?? 0;
      final values = {
        'account_code': code,
        'account_name': name,
        'account_type': accountType.value,
        'bank_name': bankNameController.text.trim(),
        'account_number': accountNumberController.text.trim(),
        'coa_id': selectedCoaId.value != null ? int.tryParse(selectedCoaId.value!) : null,
        'opening_balance': opening,
        'current_balance': opening,
        'is_active': isActive.value ? 1 : 0,
      };

      if (isEditMode.value && editingId != null) {
        values.remove('current_balance'); // Pertahankan running balance saat edit
        await db.update('m_cash_bank_account', values, where: 'id = ?', whereArgs: [editingId]);
        SnackbarHelper.success('Rekening Kas/Bank berhasil diperbarui');
      } else {
        await db.insert('m_cash_bank_account', values);
        SnackbarHelper.success('Rekening Kas/Bank baru berhasil disimpan');
      }
      isFormMode.value = false;
      loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan rekening: $e');
    }
  }

  Future<void> hapus(int id) async {
    try {
      await db.delete('m_cash_bank_account', where: 'id = ?', whereArgs: [id]);
      SnackbarHelper.success('Rekening berhasil dihapus');
      loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menghapus rekening: $e');
    }
  }

  String formatRupiah(num? amount) {
    if (amount == null) return '0';
    final formatter = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return amount.toInt().toString().replaceAllMapped(formatter, (Match m) => '${m[1]}.');
  }
}

class CashBankAccountScreen extends StatelessWidget {
  const CashBankAccountScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final CashBankAccountController ctrl = Get.put(CashBankAccountController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? (ctrl.isEditMode.value ? 'Edit Rekening Kas/Bank' : 'Tambah Rekening Kas/Bank')
                : 'Master Rekening Kas & Bank',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 71, 71, 73),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Obx(() {
              if (ctrl.isFormMode.value) {
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[700],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => ctrl.isFormMode.value = false,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Batal', style: TextStyle(fontWeight: FontWeight.bold)),
                );
              } else {
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => ctrl.bukaFormTambah(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah Rekening', style: TextStyle(fontWeight: FontWeight.bold)),
                );
              }
            }),
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isFormMode.value) {
          return _buildForm(ctrl);
        } else {
          return _buildTable(context, ctrl);
        }
      }),
    );
  }

  Widget _buildTable(BuildContext context, CashBankAccountController ctrl) {
    if (ctrl.isLoading.value) {
      return const Center(child: CircularProgressIndicator());
    }

    if (ctrl.accountList.isEmpty) {
      return const Center(
        child: Text('Belum ada data rekening kas/bank', style: TextStyle(color: Colors.white54)),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF25252D),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white12),
        ),
        child: DataTable(
          headingRowColor: WidgetStateProperty.all(const Color(0xFF32323D)),
          dataRowColor: WidgetStateProperty.resolveWith(
            (states) => const Color(0xFF282832),
          ),
          columns: const [
            DataColumn(label: Text('Kode', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Nama Rekening', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Tipe', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('No. Rekening', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Akun COA Terkait', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Saldo Berjalan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Aksi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          ],
          rows: ctrl.accountList.map((item) {
            final isBank = item['account_type'] == 'BANK';
            final isActive = item['is_active'] == 1;
            final currentBal = item['current_balance'] as int? ?? 0;

            return DataRow(
              cells: [
                DataCell(Text('${item['account_code'] ?? '-'}', style: const TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold, fontFamily: 'monospace'))),
                DataCell(Text('${item['account_name'] ?? '-'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isBank ? Colors.blue.withValues(alpha: 0.2) : Colors.teal.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item['account_type'] ?? '-',
                      style: TextStyle(color: isBank ? Colors.lightBlueAccent : Colors.tealAccent, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                DataCell(Text('${item['bank_name'] ?? ''} ${item['account_number'] ?? ''}'.trim(), style: const TextStyle(color: Colors.white70))),
                DataCell(Text(item['coa_code'] != null ? '${item['coa_code']} - ${item['coa_name']}' : '-', style: const TextStyle(color: Colors.white70, fontSize: 12))),
                DataCell(Text('Rp ${ctrl.formatRupiah(currentBal)}', style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontFamily: 'monospace'))),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isActive ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      isActive ? 'AKTIF' : 'NONAKTIF',
                      style: TextStyle(color: isActive ? Colors.lightGreenAccent : Colors.redAccent, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, size: 18, color: Colors.indigoAccent),
                        onPressed: () => ctrl.bukaFormEdit(item),
                        tooltip: 'Edit Rekening',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                        onPressed: () => ctrl.hapus(item['id'] as int),
                        tooltip: 'Hapus Rekening',
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildForm(CashBankAccountController ctrl) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF25252D),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.account_balance_rounded, color: Color(0xFFD4AF37), size: 22),
                const SizedBox(width: 10),
                Text(
                  ctrl.isEditMode.value ? 'Form Edit Rekening Kas/Bank' : 'Form Rekening Kas/Bank Baru',
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(color: Colors.white12, height: 24),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: ctrl.codeController,
                    style: const TextStyle(color: Colors.cyanAccent, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      labelText: 'Kode Rekening *',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 4,
                  child: TextField(
                    controller: ctrl.nameController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'Nama Rekening *',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Obx(
                    () => DropdownButtonFormField<String>(
                      value: ctrl.accountType.value,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Tipe Akun',
                        labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                        filled: true,
                        fillColor: Color(0xFF1E1E24),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'CASH', child: Text('KAS / TUNAI')),
                        DropdownMenuItem(value: 'BANK', child: Text('BANK')),
                        DropdownMenuItem(value: 'EWALLET', child: Text('E-WALLET / QRIS')),
                      ],
                      onChanged: (v) {
                        if (v != null) ctrl.accountType.value = v;
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ctrl.bankNameController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'Nama Bank (Opsional, cth: BCA, Mandiri)',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: ctrl.accountNumberController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'Nomor Rekening Bank',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Obx(() {
                    return CoaSelect2Dropdown(
                      items: ctrl.coaDropdownMap,
                      selectedItem: ctrl.selectedCoaId.value,
                      label: 'Tautkan ke Akun COA',
                      hint: 'Pilih akun COA...',
                      onChanged: (val) => ctrl.selectedCoaId.value = val,
                    );
                  }),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: ctrl.openingBalanceController,
                    keyboardType: TextInputType.number,
                    enabled: !ctrl.isEditMode.value,
                    style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'Saldo Awal (Rp)',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Obx(
              () => Row(
                children: [
                  Checkbox(
                    value: ctrl.isActive.value,
                    activeColor: Colors.indigoAccent,
                    onChanged: (v) => ctrl.isActive.value = v ?? true,
                  ),
                  const Text('Status Rekening Aktif', style: TextStyle(color: Colors.white, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[700],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => ctrl.isFormMode.value = false,
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => ctrl.simpan(),
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Simpan Rekening', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

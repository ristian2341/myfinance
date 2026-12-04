import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class TaxController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  var taxList = <Map<String, dynamic>>[].obs;
  var coaDropdownMap = <String, String>{}.obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;
  int? editingId;

  final codeController = TextEditingController();
  final nameController = TextEditingController();
  final rateController = TextEditingController(text: '11');
  final taxType = 'PPN'.obs;
  final selectedCoaBuyId = Rxn<String>();
  final selectedCoaSellId = Rxn<String>();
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
        SELECT t.*, 
               cb.account_code as buy_code, cb.account_name as buy_name,
               cs.account_code as sell_code, cs.account_name as sell_name
        FROM m_tax t
        LEFT JOIN m_coa cb ON t.coa_id_buy = cb.id
        LEFT JOIN m_coa cs ON t.coa_id_sell = cs.id
        ORDER BY t.id ASC
      ''');
      taxList.assignAll(data);
    } catch (e) {
      print('❌ Error loadData Tax: $e');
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
    codeController.text = (item['tax_code'] ?? '').toString();
    nameController.text = (item['tax_name'] ?? '').toString();
    rateController.text = (item['rate'] ?? 0).toString();
    taxType.value = (item['tax_type'] ?? 'PPN').toString();
    selectedCoaBuyId.value = item['coa_id_buy'] != null ? item['coa_id_buy'].toString() : null;
    selectedCoaSellId.value = item['coa_id_sell'] != null ? item['coa_id_sell'].toString() : null;
    isActive.value = (item['is_active'] as int? ?? 1) == 1;
    isFormMode.value = true;
  }

  void clearForm() {
    codeController.clear();
    nameController.clear();
    rateController.text = '11';
    taxType.value = 'PPN';
    selectedCoaBuyId.value = null;
    selectedCoaSellId.value = null;
    isActive.value = true;
  }

  Future<void> simpan() async {
    final code = codeController.text.trim();
    final name = nameController.text.trim();
    if (code.isEmpty || name.isEmpty) {
      SnackbarHelper.warning('Kode dan Nama Pajak wajib diisi!');
      return;
    }

    try {
      final values = {
        'tax_code': code,
        'tax_name': name,
        'rate': double.tryParse(rateController.text) ?? 0.0,
        'tax_type': taxType.value,
        'coa_id_buy': selectedCoaBuyId.value != null ? int.tryParse(selectedCoaBuyId.value!) : null,
        'coa_id_sell': selectedCoaSellId.value != null ? int.tryParse(selectedCoaSellId.value!) : null,
        'is_active': isActive.value ? 1 : 0,
      };

      if (isEditMode.value && editingId != null) {
        await db.update('m_tax', values, where: 'id = ?', whereArgs: [editingId]);
        SnackbarHelper.success('Pajak berhasil diperbarui');
      } else {
        await db.insert('m_tax', values);
        SnackbarHelper.success('Pajak baru berhasil disimpan');
      }
      isFormMode.value = false;
      loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan pajak: $e');
    }
  }

  Future<void> hapus(int id) async {
    try {
      await db.delete('m_tax', where: 'id = ?', whereArgs: [id]);
      SnackbarHelper.success('Pajak berhasil dihapus');
      loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menghapus pajak: $e');
    }
  }
}

class TaxScreen extends StatelessWidget {
  const TaxScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TaxController ctrl = Get.put(TaxController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? (ctrl.isEditMode.value ? 'Edit Master Pajak' : 'Tambah Master Pajak Baru')
                : 'Master Pajak (Tax Master)',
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
                  label: const Text('Tambah Pajak', style: TextStyle(fontWeight: FontWeight.bold)),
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

  Widget _buildTable(BuildContext context, TaxController ctrl) {
    if (ctrl.isLoading.value) {
      return const Center(child: CircularProgressIndicator());
    }

    if (ctrl.taxList.isEmpty) {
      return const Center(
        child: Text('Belum ada data master pajak', style: TextStyle(color: Colors.white54)),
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
            DataColumn(label: Text('Nama Pajak', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Tarif (%)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Tipe', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Akun Masukan (Beli)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Akun Keluaran (Jual)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Aksi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          ],
          rows: ctrl.taxList.map((item) {
            final isActive = item['is_active'] == 1;

            return DataRow(
              cells: [
                DataCell(Text('${item['tax_code'] ?? '-'}', style: const TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold, fontFamily: 'monospace'))),
                DataCell(Text('${item['tax_name'] ?? '-'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                DataCell(Text('${item['rate'] ?? 0}%', style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold))),
                DataCell(Text('${item['tax_type'] ?? '-'}', style: const TextStyle(color: Colors.white70))),
                DataCell(Text(item['buy_code'] != null ? '${item['buy_code']} - ${item['buy_name']}' : '-', style: const TextStyle(color: Colors.white70, fontSize: 12))),
                DataCell(Text(item['sell_code'] != null ? '${item['sell_code']} - ${item['sell_name']}' : '-', style: const TextStyle(color: Colors.white70, fontSize: 12))),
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
                        tooltip: 'Edit Pajak',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                        onPressed: () => ctrl.hapus(item['id'] as int),
                        tooltip: 'Hapus Pajak',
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

  Widget _buildForm(TaxController ctrl) {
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
                const Icon(Icons.percent_rounded, color: Color(0xFFD4AF37), size: 22),
                const SizedBox(width: 10),
                Text(
                  ctrl.isEditMode.value ? 'Form Edit Master Pajak' : 'Form Master Pajak Baru',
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
                      labelText: 'Kode Pajak *',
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
                      labelText: 'Nama Pajak *',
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
                  child: TextField(
                    controller: ctrl.rateController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'Tarif Pajak (%) *',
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
                  child: Obx(
                    () => DropdownButtonFormField<String>(
                      value: ctrl.taxType.value,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Tipe Pajak',
                        labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                        filled: true,
                        fillColor: Color(0xFF1E1E24),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'PPN', child: Text('PPN (Pajak Pertambahan Nilai)')),
                        DropdownMenuItem(value: 'PPH', child: Text('PPH (Pajak Penghasilan)')),
                        DropdownMenuItem(value: 'OTHER', child: Text('Lainnya')),
                      ],
                      onChanged: (v) {
                        if (v != null) ctrl.taxType.value = v;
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
                  child: Obx(() {
                    return CoaSelect2Dropdown(
                      items: ctrl.coaDropdownMap,
                      selectedItem: ctrl.selectedCoaBuyId.value,
                      label: 'Akun Pajak Masukan (Pembelian)',
                      hint: 'Pilih akun COA...',
                      onChanged: (val) => ctrl.selectedCoaBuyId.value = val,
                    );
                  }),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Obx(() {
                    return CoaSelect2Dropdown(
                      items: ctrl.coaDropdownMap,
                      selectedItem: ctrl.selectedCoaSellId.value,
                      label: 'Akun Pajak Keluaran (Penjualan)',
                      hint: 'Pilih akun COA...',
                      onChanged: (val) => ctrl.selectedCoaSellId.value = val,
                    );
                  }),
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
                  const Text('Status Pajak Aktif', style: TextStyle(color: Colors.white, fontSize: 13)),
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
                  label: const Text('Simpan Pajak', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

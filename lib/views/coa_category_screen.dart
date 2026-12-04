import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class CoaCategoryController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  var categoryList = <Map<String, dynamic>>[].obs;
  var isLoading = false.obs;
  var isFormMode = false.obs;
  var isEditMode = false.obs;
  int? editingId;

  final codeController = TextEditingController();
  final nameController = TextEditingController();
  final normalBalance = 'DEBIT'.obs;
  final reportType = 'NERACA'.obs;
  final seqController = TextEditingController(text: '1');
  final isActive = true.obs;

  @override
  void onInit() {
    super.onInit();
    loadData();
  }

  Future<void> loadData() async {
    try {
      isLoading.value = true;
      final data = await db.query('m_coa_category', orderBy: 'sequence ASC, id ASC');
      categoryList.assignAll(data);
    } catch (e) {
      print('❌ Error loadData CoaCategory: $e');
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
    codeController.text = (item['category_code'] ?? '').toString();
    nameController.text = (item['category_name'] ?? '').toString();
    normalBalance.value = (item['normal_balance'] ?? 'DEBIT').toString();
    reportType.value = (item['report_type'] ?? 'NERACA').toString();
    seqController.text = (item['sequence'] ?? 1).toString();
    isActive.value = (item['is_active'] as int? ?? 1) == 1;
    isFormMode.value = true;
  }

  void clearForm() {
    codeController.clear();
    nameController.clear();
    normalBalance.value = 'DEBIT';
    reportType.value = 'NERACA';
    seqController.text = (categoryList.length + 1).toString();
    isActive.value = true;
  }

  Future<void> simpan() async {
    final code = codeController.text.trim();
    final name = nameController.text.trim();
    if (code.isEmpty || name.isEmpty) {
      SnackbarHelper.warning('Kode dan Nama Kategori wajib diisi!');
      return;
    }

    try {
      final values = {
        'category_code': code,
        'category_name': name,
        'normal_balance': normalBalance.value,
        'report_type': reportType.value,
        'sequence': int.tryParse(seqController.text) ?? 1,
        'is_active': isActive.value ? 1 : 0,
      };

      if (isEditMode.value && editingId != null) {
        await db.update('m_coa_category', values, where: 'id = ?', whereArgs: [editingId]);
        SnackbarHelper.success('Kategori COA berhasil diperbarui');
      } else {
        await db.insert('m_coa_category', values);
        SnackbarHelper.success('Kategori COA baru berhasil disimpan');
      }
      isFormMode.value = false;
      loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menyimpan kategori: $e');
    }
  }

  Future<void> hapus(int id) async {
    try {
      await db.delete('m_coa_category', where: 'id = ?', whereArgs: [id]);
      SnackbarHelper.success('Kategori berhasil dihapus');
      loadData();
    } catch (e) {
      SnackbarHelper.danger('Gagal menghapus kategori: $e');
    }
  }
}

class CoaCategoryScreen extends StatelessWidget {
  const CoaCategoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final CoaCategoryController ctrl = Get.put(CoaCategoryController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? (ctrl.isEditMode.value ? 'Edit Kategori COA' : 'Tambah Kategori COA Baru')
                : 'Master Kategori COA',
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
                  label: const Text('Tambah Kategori', style: TextStyle(fontWeight: FontWeight.bold)),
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

  Widget _buildTable(BuildContext context, CoaCategoryController ctrl) {
    if (ctrl.isLoading.value) {
      return const Center(child: CircularProgressIndicator());
    }

    if (ctrl.categoryList.isEmpty) {
      return const Center(
        child: Text('Belum ada data kategori COA', style: TextStyle(color: Colors.white54)),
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
            DataColumn(label: Text('Urutan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Kode', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Nama Kategori', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Saldo Normal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Tipe Laporan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            DataColumn(label: Text('Aksi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          ],
          rows: ctrl.categoryList.map((item) {
            final isDebit = item['normal_balance'] == 'DEBIT';
            final isActive = item['is_active'] == 1;

            return DataRow(
              cells: [
                DataCell(Text('${item['sequence'] ?? '-'}', style: const TextStyle(color: Colors.white70))),
                DataCell(Text('${item['category_code'] ?? '-'}', style: const TextStyle(color: Color(0xFFD4AF37), fontWeight: FontWeight.bold, fontFamily: 'monospace'))),
                DataCell(Text('${item['category_name'] ?? '-'}', style: const TextStyle(color: Colors.white))),
                DataCell(
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isDebit ? Colors.cyan.withValues(alpha: 0.2) : Colors.amber.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      item['normal_balance'] ?? '-',
                      style: TextStyle(color: isDebit ? Colors.cyanAccent : Colors.amberAccent, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
                DataCell(Text('${item['report_type'] ?? '-'}', style: const TextStyle(color: Colors.white70, fontSize: 12))),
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
                        tooltip: 'Edit Kategori',
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete_outline, size: 18, color: Colors.redAccent),
                        onPressed: () => ctrl.hapus(item['id'] as int),
                        tooltip: 'Hapus Kategori',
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

  Widget _buildForm(CoaCategoryController ctrl) {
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
                const Icon(Icons.category_rounded, color: Color(0xFFD4AF37), size: 22),
                const SizedBox(width: 10),
                Text(
                  ctrl.isEditMode.value ? 'Form Edit Kategori COA' : 'Form Kategori COA Baru',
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
                      labelText: 'Kode Kategori *',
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
                      labelText: 'Nama Kategori COA *',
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
                      value: ctrl.normalBalance.value,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Saldo Normal',
                        labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                        filled: true,
                        fillColor: Color(0xFF1E1E24),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'DEBIT', child: Text('DEBIT')),
                        DropdownMenuItem(value: 'KREDIT', child: Text('KREDIT')),
                      ],
                      onChanged: (v) {
                        if (v != null) ctrl.normalBalance.value = v;
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Obx(
                    () => DropdownButtonFormField<String>(
                      value: ctrl.reportType.value,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Tipe Laporan',
                        labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                        filled: true,
                        fillColor: Color(0xFF1E1E24),
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(value: 'NERACA', child: Text('Neraca (Balance Sheet)')),
                        DropdownMenuItem(value: 'LABA_RUGI', child: Text('Laba Rugi (Income Statement)')),
                      ],
                      onChanged: (v) {
                        if (v != null) ctrl.reportType.value = v;
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: ctrl.seqController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'Urutan Tampil',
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
                  const Text('Status Aktif', style: TextStyle(color: Colors.white, fontSize: 13)),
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
                  label: const Text('Simpan Kategori', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

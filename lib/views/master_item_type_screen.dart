import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:myfinance/controllers/MasterItemTypeController.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class MasterItemTypeScreen extends StatelessWidget {
  const MasterItemTypeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(MasterItemTypeController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? (ctrl.isEditMode.value ? 'Edit Type Barang' : 'Tambah Type Barang')
                : 'Master Type Barang',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 71, 71, 73),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Obx(() {
              if (ctrl.isFormMode.value) {
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[700],
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => ctrl.isFormMode.value = false,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Batal'),
                );
              }
              return ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => ctrl.bukaFormTambah(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah Type'),
              );
            }),
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isFormMode.value) {
          return _buildForm(ctrl);
        }
        return _buildList(ctrl);
      }),
    );
  }

  Widget _buildList(MasterItemTypeController ctrl) {
    if (ctrl.isLoading.value) {
      return const Center(child: CircularProgressIndicator());
    }
    if (ctrl.typeList.isEmpty) {
      return const Center(
        child: Text('Belum ada data Type Barang', style: TextStyle(color: Colors.white70)),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFF2B2B36),
          borderRadius: BorderRadius.circular(10),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFF353545)),
            columns: const [
              DataColumn(label: Text('Kode', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Nama Type Barang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Account Code (COA Default)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Keterangan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Aksi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            ],
            rows: ctrl.typeList.map((item) {
              return DataRow(
                cells: [
                  DataCell(Text(item.code, style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w600))),
                  DataCell(Text(item.name, style: const TextStyle(color: Colors.white))),
                  DataCell(
                    Text(
                      item.accountCode != null
                          ? '${item.accountCode} - ${item.accountName ?? ''}'
                          : '-',
                      style: const TextStyle(color: Colors.lightGreenAccent),
                    ),
                  ),
                  DataCell(Text(item.description ?? '-', style: const TextStyle(color: Colors.white70))),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: item.isActive ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        item.isActive ? 'AKTIF' : 'NONAKTIF',
                        style: TextStyle(
                          color: item.isActive ? Colors.greenAccent : Colors.redAccent,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  DataCell(
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                          tooltip: 'Edit',
                          onPressed: () => ctrl.bukaFormEdit(item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                          tooltip: 'Hapus',
                          onPressed: () => ctrl.hapus(item.id!),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(MasterItemTypeController ctrl) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 650),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF2B2B36),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(ctrl.codeController, 'Kode Type Barang *', 'Misal: OPERASIONAL'),
              const SizedBox(height: 14),
              _field(ctrl.nameController, 'Nama Type Barang *', 'Misal: Barang untuk operasional'),
              const SizedBox(height: 14),
              Obx(
                () => CoaSelect2Dropdown(
                  items: ctrl.coaDropdownMap,
                  selectedItem: ctrl.selectedCoaId.value,
                  label: 'Account Code (COA Jurnal Otomatis)',
                  hint: 'Pilih Akun COA...',
                  showClearButton: true,
                  onChanged: (val) => ctrl.selectedCoaId.value = val,
                ),
              ),
              const SizedBox(height: 14),
              _field(ctrl.descController, 'Keterangan', 'Deskripsi penggunaan type barang'),
              const SizedBox(height: 10),
              Obx(
                () => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Status Aktif', style: TextStyle(color: Colors.white)),
                  value: ctrl.isActive.value,
                  onChanged: (v) => ctrl.isActive.value = v,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => ctrl.simpan(),
                  icon: const Icon(Icons.save),
                  label: const Text('Simpan Type Barang', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, String hint) {
    return TextField(
      controller: c,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white30),
        filled: true,
        fillColor: const Color(0xFF1E1E24),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

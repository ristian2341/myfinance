import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:myfinance/controllers/MasterUnitController.dart';

class MasterUnitScreen extends StatelessWidget {
  const MasterUnitScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(MasterUnitController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? (ctrl.isEditMode.value ? 'Edit Master Satuan Barang' : 'Tambah Master Satuan Barang')
                : 'Master Satuan Barang',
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
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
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
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => ctrl.bukaFormTambah(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah Satuan'),
              );
            }),
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isFormMode.value) {
          return _buildForm(context, ctrl);
        }
        return _buildTable(context, ctrl);
      }),
    );
  }

  Widget _buildTable(BuildContext context, MasterUnitController ctrl) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Cari kode atau nama satuan (cth: PCS, BOX, KG)...',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
              filled: true,
              fillColor: const Color(0xFF2B2B36),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            onChanged: (v) {
              ctrl.searchQuery.value = v;
              ctrl.loadData();
            },
          ),
        ),
        Expanded(child: _buildList(ctrl)),
      ],
    );
  }

  Widget _buildList(MasterUnitController ctrl) {
    if (ctrl.isLoading.value) {
      return const Center(child: CircularProgressIndicator());
    }
    if (ctrl.unitList.isEmpty) {
      return const Center(
        child: Text('Belum ada data Master Satuan', style: TextStyle(color: Colors.white70)),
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
              DataColumn(label: Text('Kode Satuan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Nama Satuan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Keterangan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Status', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Aksi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            ],
            rows: ctrl.unitList.map((item) {
              return DataRow(
                cells: [
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E24),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.amberAccent.withValues(alpha: 0.5)),
                      ),
                      child: Text(
                        item.code,
                        style: const TextStyle(
                          color: Colors.amberAccent,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'monospace',
                        ),
                      ),
                    ),
                  ),
                  DataCell(Text(item.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500))),
                  DataCell(Text(item.description ?? '-', style: const TextStyle(color: Colors.white70))),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: item.isActive
                            ? Colors.green.withValues(alpha: 0.2)
                            : Colors.red.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        item.isActive ? 'Aktif' : 'Nonaktif',
                        style: TextStyle(
                          color: item.isActive ? Colors.greenAccent : Colors.redAccent,
                          fontSize: 11,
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
                          tooltip: 'Edit Satuan',
                          onPressed: () => ctrl.bukaFormEdit(item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                          tooltip: 'Hapus Satuan',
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

  Widget _buildForm(BuildContext context, MasterUnitController ctrl) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF2B2B36),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    ctrl.isEditMode.value ? Icons.edit_note_rounded : Icons.scale_rounded,
                    color: Colors.amberAccent,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    ctrl.isEditMode.value ? 'Edit Master Satuan Barang' : 'Tambah Master Satuan Baru',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Divider(color: Colors.white12, height: 24),
              _field(ctrl.codeController, 'Kode Satuan *', 'cth: PCS, BOX, KG, LTR, DUS'),
              const SizedBox(height: 14),
              _field(ctrl.nameController, 'Nama Satuan *', 'cth: Pieces, Box / Dus, Kilogram'),
              const SizedBox(height: 14),
              _field(ctrl.descController, 'Keterangan', 'Catatan satuan...'),
              const SizedBox(height: 10),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Status Aktif', style: TextStyle(color: Colors.white)),
                value: ctrl.isActive.value,
                onChanged: (v) => ctrl.isActive.value = v,
              ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => ctrl.isFormMode.value = false,
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ctrl.isEditMode.value ? Colors.orange[800] : Colors.indigo,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => ctrl.simpan(),
                    icon: Icon(ctrl.isEditMode.value ? Icons.update : Icons.save, size: 18),
                    label: Text(
                      ctrl.isEditMode.value ? 'Perbarui Satuan' : 'Simpan Satuan',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label,
    String hint, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: c,
      keyboardType: keyboardType,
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

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/controllers/HomeController.dart';
import 'package:myfinance/controllers/MasterItemController.dart';
import 'package:myfinance/models/UnitModel.dart';
import 'package:myfinance/utils/snackbar_helper.dart';
import 'package:myfinance/views/master_unit_screen.dart';
import 'package:myfinance/widgets/app_select2_dropdown.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class MasterItemScreen extends StatelessWidget {
  const MasterItemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(MasterItemController());
    final fmt = NumberFormat('#,###', 'id_ID');

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? (ctrl.isEditMode.value ? 'Edit Master Barang' : 'Tambah Master Barang')
                : 'Master Barang',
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
              return Row(
                children: [
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal[700],
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      try {
                        final homeCtrl = Get.find<HomeController>();
                        homeCtrl.openNewTab('Master Satuan', 'master_unit_screen.dart');
                      } catch (_) {
                        Get.to(() => const MasterUnitScreen());
                      }
                    },
                    icon: const Icon(Icons.scale, size: 18),
                    label: const Text('Master Satuan'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () => ctrl.bukaFormTambah(),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Tambah Barang'),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isFormMode.value) {
          return _buildForm(context, ctrl);
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Cari kode, barcode, nama barang, atau type barang...',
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
            Expanded(child: _buildList(ctrl, fmt)),
          ],
        );
      }),
    );
  }

  Widget _buildList(MasterItemController ctrl, NumberFormat fmt) {
    if (ctrl.isLoading.value) {
      return const Center(child: CircularProgressIndicator());
    }
    if (ctrl.itemList.isEmpty) {
      return const Center(
        child: Text('Belum ada data Master Barang', style: TextStyle(color: Colors.white70)),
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
              DataColumn(label: Text('Barcode', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Nama Barang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Type Barang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Account Code (COA)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Satuan', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Harga Default', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Stok', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Aksi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            ],
            rows: ctrl.itemList.map((item) {
              return DataRow(
                cells: [
                  DataCell(Text(item.code, style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w600))),
                  DataCell(
                    item.barcode != null && item.barcode!.isNotEmpty
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E1E24),
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.5)),
                            ),
                            child: Text(
                              item.barcode!,
                              style: const TextStyle(
                                color: Colors.cyanAccent,
                                fontFamily: 'monospace',
                                fontWeight: FontWeight.bold,
                                fontSize: 11.5,
                              ),
                            ),
                          )
                        : const Text('-', style: TextStyle(color: Colors.white38)),
                  ),
                  DataCell(Text(item.name, style: const TextStyle(color: Colors.white))),
                  DataCell(Text(item.itemTypeName ?? '-', style: const TextStyle(color: Colors.cyanAccent))),
                  DataCell(
                    Text(
                      item.accountCode != null
                          ? '${item.accountCode} - ${item.accountName ?? ''}'
                          : '-',
                      style: const TextStyle(color: Colors.lightGreenAccent),
                    ),
                  ),
                  DataCell(
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E24),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.white24),
                      ),
                      child: Text(
                        item.unit,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 11),
                      ),
                    ),
                  ),
                  DataCell(Text('Rp ${fmt.format(item.defaultPrice)}', style: const TextStyle(color: Colors.white))),
                  DataCell(Text(item.currentStock.toString(), style: const TextStyle(color: Colors.white))),
                  DataCell(
                    Row(
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                          tooltip: 'Edit Barang',
                          onPressed: () => ctrl.bukaFormEdit(item),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                          tooltip: 'Hapus Barang',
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

  Widget _buildForm(BuildContext context, MasterItemController ctrl) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 780),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF2B2B36),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Row 1: Type Barang (Select2 Searchable Dropdown - mengisi Kode Barang & Account Code)
              Obx(
                () => AppSelect2Dropdown(
                  items: ctrl.typeDropdownMap,
                  selectedItem: ctrl.selectedItemTypeId.value?.toString(),
                  label: 'Type Barang * (otomatis mengisi Kode Barang & Account Code)',
                  hint: 'Pilih / cari Type Barang...',
                  searchHint: 'Ketik kode / nama type barang...',
                  badgeColor: Colors.cyanAccent,
                  onChanged: (val) {
                    final id = val != null ? int.tryParse(val) : null;
                    ctrl.onTypeChanged(id);
                  },
                ),
              ),
              const SizedBox(height: 14),

              // Row 2: Kode Barang & Barcode
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: Obx(
                      () => _field(
                        ctrl.codeController,
                        ctrl.isEditMode.value
                            ? 'Kode Barang *'
                            : 'Kode Barang (Otomatis dari Type)',
                        ctrl.isEditMode.value
                            ? 'BRG-0001'
                            : 'Pilih Type Barang terlebih dahulu...',
                        readOnly: !ctrl.isEditMode.value,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 1,
                    child: _field(
                      ctrl.barcodeController,
                      'Barcode (Opsional)',
                      'Scan / input barcode...',
                      prefixIcon: Icons.qr_code_2,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Row 3: Nama Barang
              _field(ctrl.nameController, 'Nama Barang *', 'Nama barang lengkap...'),
              const SizedBox(height: 14),

              // Row 4: Account Code (COA) Select2 Dropdown
              Obx(
                () => CoaSelect2Dropdown(
                  items: ctrl.coaDropdownMap,
                  selectedItem: ctrl.selectedCoaId.value,
                  label: 'Account Code (Jurnal Otomatis) *',
                  hint: 'Otomatis dari Type Barang / pilih...',
                  onChanged: (val) => ctrl.selectedCoaId.value = val,
                ),
              ),
              const SizedBox(height: 14),

              // Row 5: Satuan Barang (Select2 Searchable Dropdown) & Harga Beli Default
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 1,
                    child: Obx(() {
                      final currentUnit = ctrl.unitController.text.trim().toUpperCase();
                      final validSelected = ctrl.unitDropdownMap.containsKey(currentUnit) ? currentUnit : null;

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: AppSelect2Dropdown(
                              items: ctrl.unitDropdownMap,
                              selectedItem: validSelected,
                              label: 'Satuan Barang *',
                              hint: 'Pilih / cari satuan...',
                              searchHint: 'Ketik kode / nama satuan (cth: PCS, BOX, KG)...',
                              badgeColor: Colors.amberAccent,
                              onChanged: (val) {
                                if (val != null) {
                                  ctrl.unitController.text = val;
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Tooltip(
                            message: 'Tambah Satuan Baru',
                            child: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: IconButton(
                                style: IconButton.styleFrom(
                                  backgroundColor: const Color(0xFF1E1E24),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    side: const BorderSide(color: Colors.white24),
                                  ),
                                ),
                                icon: const Icon(Icons.add, color: Colors.amberAccent, size: 20),
                                onPressed: () => _dialogTambahSatuan(context, ctrl),
                              ),
                            ),
                          ),
                        ],
                      );
                    }),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    flex: 1,
                    child: _field(
                      ctrl.priceController,
                      'Harga Beli Default (Rp)',
                      '0',
                      keyboardType: TextInputType.number,
                      prefixText: 'Rp ',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Row 6: Keterangan
              _field(ctrl.descController, 'Keterangan', 'Catatan tambahan barang...'),
              const SizedBox(height: 10),

              // Row 7: Status Aktif
              Obx(
                () => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Status Aktif', style: TextStyle(color: Colors.white)),
                  value: ctrl.isActive.value,
                  onChanged: (v) => ctrl.isActive.value = v,
                ),
              ),
              const SizedBox(height: 20),

              // Button Simpan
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
                  label: const Text('Simpan Master Barang', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _dialogTambahSatuan(BuildContext context, MasterItemController ctrl) {
    final codeCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2B2B36),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          title: const Row(
            children: [
              Icon(Icons.scale, color: Colors.amberAccent, size: 22),
              SizedBox(width: 8),
              Text(
                'Tambah Master Satuan',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: SizedBox(
              width: 360,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: codeCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Kode Satuan *',
                      hintText: 'cth: DUS, PACK, LUSIN',
                      labelStyle: const TextStyle(color: Colors.white70),
                      hintStyle: const TextStyle(color: Colors.white30),
                      filled: true,
                      fillColor: const Color(0xFF1E1E24),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Nama Satuan *',
                      hintText: 'cth: Dus Besar, Lusin (12 pcs)',
                      labelStyle: const TextStyle(color: Colors.white70),
                      hintStyle: const TextStyle(color: Colors.white30),
                      filled: true,
                      fillColor: const Color(0xFF1E1E24),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descCtrl,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      labelText: 'Keterangan',
                      hintText: 'Catatan opsional...',
                      labelStyle: const TextStyle(color: Colors.white70),
                      hintStyle: const TextStyle(color: Colors.white30),
                      filled: true,
                      fillColor: const Color(0xFF1E1E24),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Batal', style: TextStyle(color: Colors.white70)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                final code = codeCtrl.text.trim().toUpperCase();
                final name = nameCtrl.text.trim();
                if (code.isEmpty || name.isEmpty) {
                  SnackbarHelper.warning('Kode dan Nama Satuan wajib diisi!');
                  return;
                }
                final unitRepo = ctrl.unitRepo;
                final existing = await unitRepo.getByCode(code);
                if (existing != null) {
                  SnackbarHelper.warning('Kode Satuan "$code" sudah ada!');
                  return;
                }
                final now = DateTime.now().toIso8601String();
                await unitRepo.insert(
                  UnitModel(
                    code: code,
                    name: name,
                    description: descCtrl.text.trim(),
                    isActive: true,
                    createdAt: now,
                    updatedAt: now,
                  ),
                );
                await ctrl.loadMasterOptions();
                ctrl.unitController.text = code;
                if (ctx.mounted) Navigator.of(ctx).pop();
                SnackbarHelper.success('Satuan "$code - $name" berhasil ditambahkan dan dipilih');
              },
              child: const Text('Simpan & Terapkan', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _field(
    TextEditingController c,
    String label,
    String hint, {
    TextInputType keyboardType = TextInputType.text,
    IconData? prefixIcon,
    String? prefixText,
    bool readOnly = false,
  }) {
    return TextField(
      controller: c,
      readOnly: readOnly,
      keyboardType: keyboardType,
      style: TextStyle(color: readOnly ? Colors.white70 : Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white30),
        filled: true,
        fillColor: const Color(0xFF1E1E24),
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, color: Colors.cyanAccent, size: 20) : null,
        prefixText: prefixText,
        prefixStyle: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

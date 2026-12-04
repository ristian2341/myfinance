import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:myfinance/controllers/MasterCashFlowController.dart';
import 'package:myfinance/models/MasterCashFlowModel.dart';
import 'package:myfinance/utils/form_widget.dart';

class MasterCashFlowScreen extends StatelessWidget {
  const MasterCashFlowScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final MasterCashFlowController ctrl = Get.put(MasterCashFlowController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    const double minLebarTabel = 950;

    final double lebarAktif = (lebarLayar - 32) > minLebarTabel
        ? (lebarLayar - 32)
        : minLebarTabel;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? (ctrl.isEditMode.value
                    ? 'Update Master Cash Flow'
                    : 'Input Master Cash Flow Baru')
                : 'Master Cash Flow',
            style: const TextStyle(
              color: Color.fromARGB(248, 243, 239, 239),
              fontWeight: FontWeight.bold,
            ),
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
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => ctrl.isFormMode.value = false,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text(
                    'Batal',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              } else {
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () => ctrl.bukaFormTambah(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text(
                    'Tambah',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                );
              }
            }),
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isFormMode.value) {
          return _buildFormInput(context, ctrl);
        } else {
          return _buildTable(context, ctrl, lebarAktif, lebarLayar);
        }
      }),
    );
  }

  Widget _buildTable(
    BuildContext context,
    MasterCashFlowController ctrl,
    double lebarAktif,
    double lebarLayar,
  ) {
    final Map<String, double> allColumns = {
      'Kode': 0.15,
      'Parent': 0.20,
      'Nama Cash Flow': 0.36,
      'Debet': 0.09,
      'Kredit': 0.09,
      'Aksi': 0.11,
    };

    final List<String> activeColumnNames = allColumns.keys
        .where((key) => ctrl.columnVisibility[key] ?? false)
        .toList();

    double totalActivePercentage = activeColumnNames.fold(
      0.0,
      (sum, key) => sum + (allColumns[key] ?? 0.0),
    );
    if (totalActivePercentage == 0.0) totalActivePercentage = 1.0;

    final int columnCount = activeColumnNames.length;
    final bool isDataEmpty = ctrl.cashFlowList.isEmpty;
    final int rowCount = 1 + (isDataEmpty ? 1 : ctrl.cashFlowList.length);

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter & Search Toolbar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total: ${ctrl.cashFlowList.length} data',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              Row(
                children: [
                  SizedBox(
                    width: (lebarLayar * 0.45).clamp(200.0, 400.0),
                    height: 40,
                    child: TextField(
                      onChanged: (val) => ctrl.searchQuery.value = val,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF2C2C34),
                        hintText: 'Cari Cash Flow...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                        prefixIcon: const Icon(
                          Icons.search,
                          size: 16,
                          color: Colors.white54,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.white24),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.white24),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Colors.indigoAccent),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PopupMenuButton<String>(
                    icon: const Icon(Icons.filter_list, color: Colors.white),
                    color: const Color(0xFF2C2C34),
                    itemBuilder: (context) => ctrl.columnVisibility.keys.map((col) {
                      return PopupMenuItem(
                        value: col,
                        child: StatefulBuilder(
                          builder: (context, menuSetState) {
                            return CheckboxListTile(
                              title: Text(
                                col,
                                style: const TextStyle(color: Colors.white),
                              ),
                              value: ctrl.columnVisibility[col],
                              activeColor: Colors.indigoAccent,
                              dense: true,
                              onChanged: (val) {
                                ctrl.columnVisibility[col] = val ?? false;
                                menuSetState(() {});
                              },
                            );
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),

          // TableView
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF25252D),
                border: Border.all(color: const Color(0xFF3F3F4C)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: TableView.builder(
                verticalDetails: const ScrollableDetails.vertical(),
                horizontalDetails: const ScrollableDetails.horizontal(),
                pinnedRowCount: 1,
                columnCount: columnCount,
                rowCount: rowCount,
                columnBuilder: (int colIndex) {
                  final colName = activeColumnNames[colIndex];
                  final double p = (allColumns[colName] ?? 0.1) / totalActivePercentage;
                  return TableSpan(
                    extent: FixedTableSpanExtent(lebarAktif * p),
                  );
                },
                rowBuilder: (int rowIndex) => TableSpan(
                  extent: FixedTableSpanExtent(rowIndex == 0 ? 42 : 46),
                ),
                cellBuilder: (BuildContext context, TableVicinity vicinity) {
                  final int r = vicinity.row;
                  final int c = vicinity.column;
                  final String colName = activeColumnNames[c];

                  // Header Row
                  if (r == 0) {
                    return TableViewCell(
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFF32323D),
                          border: Border(
                            bottom: BorderSide(color: Color(0xFF4F4F60), width: 1.5),
                            right: BorderSide(color: Color(0xFF3F3F4C), width: 0.5),
                          ),
                        ),
                        alignment: colName == 'Debet' || colName == 'Kredit' || colName == 'Aksi'
                            ? Alignment.center
                            : Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          colName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }

                  // Empty State Row
                  if (isDataEmpty) {
                    if (c == 0) {
                      return TableViewCell(
                        child: Container(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: const Text(
                            'Data Cash Flow belum tersedia',
                            style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic),
                          ),
                        ),
                      );
                    }
                    return TableViewCell(child: const SizedBox());
                  }

                  // Data Row
                  final MasterCashFlowModel item = ctrl.cashFlowList[r - 1];

                  // Action Column
                  if (colName == 'Aksi') {
                    return TableViewCell(
                      child: Container(
                        decoration: BoxDecoration(
                          color: (r % 2 == 0) ? const Color(0xFF282832) : const Color(0xFF23232B),
                          border: const Border(
                            bottom: BorderSide(color: Color(0xFF33333F), width: 0.5),
                            right: BorderSide(color: Color(0xFF33333F), width: 0.5),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Tooltip(
                              message: 'Edit',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: () => ctrl.isiFormUpdate(item),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: Colors.orange[800],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Icon(Icons.edit, size: 14, color: Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Tooltip(
                              message: 'Hapus',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: () => ctrl.deleteCashFlow(context, item.code, item.nama),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: Colors.red[800],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Icon(Icons.delete, size: 14, color: Colors.white),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  // Kolom Debet / Kredit: Tampilkan Centang jika 1, dan '-' jika 0
                  if (colName == 'Debet' || colName == 'Kredit') {
                    final bool isOne = (colName == 'Debet' && item.debet == 1.0) ||
                        (colName == 'Kredit' && item.kredit == 1.0);
                    return TableViewCell(
                      child: Container(
                        decoration: BoxDecoration(
                          color: (r % 2 == 0) ? const Color(0xFF282832) : const Color(0xFF23232B),
                          border: const Border(
                            bottom: BorderSide(color: Color(0xFF33333F), width: 0.5),
                            right: BorderSide(color: Color(0xFF33333F), width: 0.5),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: isOne
                            ? Icon(
                                Icons.check_circle_rounded,
                                size: 18,
                                color: colName == 'Debet' ? Colors.greenAccent : Colors.orangeAccent,
                              )
                            : const Text(
                                '-',
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                    );
                  }

                  String teks = '';
                  Alignment align = Alignment.centerLeft;

                  switch (colName) {
                    case 'Kode':
                      teks = item.code;
                      break;
                    case 'Parent':
                      teks = item.parentCode != null
                          ? '${item.parentCode} ${item.parentNama != null ? "(${item.parentNama})" : ""}'
                          : '-';
                      break;
                    case 'Nama Cash Flow':
                      teks = item.nama;
                      break;
                  }

                  return TableViewCell(
                    child: Container(
                      decoration: BoxDecoration(
                        color: (r % 2 == 0) ? const Color(0xFF282832) : const Color(0xFF23232B),
                        border: const Border(
                          bottom: BorderSide(color: Color(0xFF33333F), width: 0.5),
                          right: BorderSide(color: Color(0xFF33333F), width: 0.5),
                        ),
                      ),
                      alignment: align,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        teks,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colName == 'Kode'
                              ? const Color(0xFFD4AF37)
                              : (colName == 'Debet'
                                  ? Colors.greenAccent
                                  : (colName == 'Kredit' ? Colors.orangeAccent : Colors.white)),
                          fontSize: 12.5,
                          fontWeight: colName == 'Kode' ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormInput(BuildContext context, MasterCashFlowController ctrl) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildCardSection(
            title: ctrl.isEditMode.value
                ? 'Informasi Master Cash Flow [Edit]'
                : 'Informasi Master Cash Flow [Baru]',
            icon: ctrl.isEditMode.value ? Icons.edit_note_rounded : Icons.playlist_add_rounded,
            children: [
              // Row 1: Kode & Parent
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: buildTextField(
                      controller: ctrl.codeController,
                      label: 'Kode Cash Flow',
                      hint: 'Contoh: CF-001',
                      readOnly: ctrl.isEditMode.value,
                      focusNode: ctrl.fnCode,
                      nextFocusNode: ctrl.fnNama,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: buildSearchableDropdown(
                      label: 'Parent Cash Flow (Opsional)',
                      hint: 'Pilih Parent Cash Flow...',
                      items: ctrl.parentMap,
                      value: ctrl.parentCode,
                      focusNode: ctrl.fnParent,
                      nextFocusNode: ctrl.fnNama,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Row 2: Nama Cash Flow
              buildTextField(
                controller: ctrl.namaController,
                label: 'Nama Akun Cash Flow',
                hint: 'Contoh: Penerimaan Kas dari Pelanggan',
                focusNode: ctrl.fnNama,
              ),
              const SizedBox(height: 12),

              // Row 3: Opsi Debet / Kredit (Mutually Exclusive)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Posisi Akun Cash Flow:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Color.fromARGB(255, 68, 67, 67),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Obx(
                    () => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey, width: 1.5),
                      ),
                      child: Row(
                        children: [
                          buildCheckbox(
                            label: 'Debet (Nilai = 1)',
                            value: ctrl.isDebet.value,
                            onChanged: ctrl.pilihDebet,
                          ),
                          const SizedBox(width: 32),
                          buildCheckbox(
                            label: 'Kredit (Nilai = 1)',
                            value: ctrl.isKredit.value,
                            onChanged: ctrl.pilihKredit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Tombol Simpan / Update & Batal
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => ctrl.isFormMode.value = false,
                    child: const Text('Batal'),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: ctrl.isEditMode.value ? Colors.orange[800] : Colors.indigo,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: () => ctrl.simpanCashFlow(),
                    icon: Icon(ctrl.isEditMode.value ? Icons.update : Icons.save, size: 18),
                    label: Text(
                      ctrl.isEditMode.value ? 'Perbarui' : 'Simpan Data',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:myfinance/controllers/CoaController.dart';
import 'package:myfinance/models/CoaModel.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class CoaScreen extends StatelessWidget {
  const CoaScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final CoaController ctrl = Get.put(CoaController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    const double minLebarTabel = 1100;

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
                    ? 'Update Akun COA'
                    : 'Tambah Akun COA Baru')
                : 'Master Chart of Accounts (COA)',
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
                    'Tambah Akun',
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
    CoaController ctrl,
    double lebarAktif,
    double lebarLayar,
  ) {
    final Map<String, double> allColumns = {
      'Kode': 0.10,
      'Nama Akun': 0.28,
      'Kategori': 0.16,
      'Tipe': 0.10,
      'Saldo Normal': 0.10,
      'Header/Detail': 0.09,
      'Status': 0.07,
      'Aksi': 0.10,
    };

    final List<String> activeColumnNames = allColumns.keys
        .where((key) => ctrl.columnVisibility[key] ?? false)
        .toList();

    final double totalActivePercentage = activeColumnNames.fold(
      0.0,
      (sum, item) => sum + (allColumns[item] ?? 0.0),
    );

    final int columnCount = activeColumnNames.length;
    final int rowCount = ctrl.coaList.length + 1;

    return Padding(
      padding: const EdgeInsets.all(12.0),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Toolbar Filter & Search
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      'Total Akun: ${ctrl.coaList.length}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(width: 16),
                    // Dropdown Filter Tipe Akun
                    Obx(
                      () => DropdownButton<String>(
                        value: ctrl.selectedFilterType.value,
                        dropdownColor: const Color(0xFF2C2C34),
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        underline: const SizedBox(),
                        items: const [
                          DropdownMenuItem(value: 'SEMUA', child: Text('Semua Tipe')),
                          DropdownMenuItem(value: 'ASSET', child: Text('1. Asset (Aset)')),
                          DropdownMenuItem(value: 'LIABILITY', child: Text('2. Liability (Liabilitas)')),
                          DropdownMenuItem(value: 'EQUITY', child: Text('3. Equity (Ekuitas)')),
                          DropdownMenuItem(value: 'REVENUE', child: Text('4. Revenue (Pendapatan)')),
                          DropdownMenuItem(value: 'EXPENSE', child: Text('5/6. Expense (Beban)')),
                          DropdownMenuItem(value: 'CONTRA_ASSET', child: Text('Contra Asset')),
                          DropdownMenuItem(value: 'CONTRA_REVENUE', child: Text('Contra Revenue')),
                        ],
                        onChanged: (val) {
                          if (val != null) ctrl.selectedFilterType.value = val;
                        },
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    // Input Search
                    SizedBox(
                      width: (lebarLayar * 0.3).clamp(180.0, 300.0),
                      height: 40,
                      child: TextField(
                        onChanged: (val) => ctrl.searchQuery.value = val,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: const Color(0xFF2C2C34),
                          hintText: 'Cari Kode / Nama Akun...',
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
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),

                    // Tombol Kolom Visibility
                    PopupMenuButton<String>(
                      tooltip: 'Atur Kolom',
                      icon: const Icon(Icons.view_column_rounded, color: Colors.white70),
                      color: const Color(0xFF2C2C34),
                      itemBuilder: (context) => ctrl.columnVisibility.keys.map((col) {
                        return PopupMenuItem(
                          value: col,
                          child: StatefulBuilder(
                            builder: (context, menuSetState) {
                              return CheckboxListTile(
                                title: Text(col, style: const TextStyle(color: Colors.white)),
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
                    return TableSpan(extent: FixedTableSpanExtent(lebarAktif * p));
                  },
                  rowBuilder: (int rowIndex) => TableSpan(
                    extent: FixedTableSpanExtent(rowIndex == 0 ? 42 : 44),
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
                          alignment: (colName == 'Aksi' || colName == 'Status' || colName == 'Header/Detail' || colName == 'Saldo Normal')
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

                    // Empty Row
                    if (ctrl.coaList.isEmpty) {
                      if (c == 0) {
                        return TableViewCell(
                          child: Container(
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: const Text(
                              'Data Chart of Accounts kosong',
                              style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic),
                            ),
                          ),
                        );
                      }
                      return TableViewCell(child: const SizedBox());
                    }

                    // Data Row
                    final CoaModel item = ctrl.coaList[r - 1];

                    // Action Buttons Column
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
                                message: 'Edit Akun',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(4),
                                  onTap: () => ctrl.isiFormUpdate(item),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.blue.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Icon(Icons.edit, size: 15, color: Colors.blueAccent),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Tooltip(
                                message: 'Hapus Akun',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(4),
                                  onTap: () => ctrl.deleteCoa(context, item),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Icon(Icons.delete_outline, size: 15, color: Colors.redAccent),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }

                    // Status Column
                    if (colName == 'Status') {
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
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: item.isActive ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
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
                      );
                    }

                    // Header vs Detail Column
                    if (colName == 'Header/Detail') {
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
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: item.isHeader ? Colors.amber.withValues(alpha: 0.2) : Colors.cyan.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              item.isHeader ? 'Header' : 'Posting',
                              style: TextStyle(
                                color: item.isHeader ? Colors.amberAccent : Colors.cyanAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      );
                    }

                    // Saldo Normal Column
                    if (colName == 'Saldo Normal') {
                      final isDebit = item.normalBalance.toUpperCase() == 'DEBIT';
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
                          child: Text(
                            item.normalBalance,
                            style: TextStyle(
                              color: isDebit ? Colors.cyanAccent : Colors.amberAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    }

                    // General Text Columns (Kode, Nama, Kategori, Tipe)
                    String teks = '';
                    switch (colName) {
                      case 'Kode':
                        teks = item.accountCode;
                        break;
                      case 'Nama Akun':
                        teks = item.accountName;
                        break;
                      case 'Tipe':
                        teks = item.accountType;
                        break;
                      case 'Kategori':
                        teks = item.accountCategory;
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
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: (colName == 'Nama Akun' && item.isHeader)
                            ? Text.rich(
                                TextSpan(
                                  children: [
                                    const WidgetSpan(
                                      alignment: PlaceholderAlignment.middle,
                                      child: Padding(
                                        padding: EdgeInsets.only(right: 6.0),
                                        child: Icon(Icons.folder_open_rounded, size: 14, color: Color(0xFFD4AF37)),
                                      ),
                                    ),
                                    TextSpan(
                                      text: teks,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                overflow: TextOverflow.ellipsis,
                              )
                            : Text(
                                teks,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: colName == 'Kode'
                                      ? const Color(0xFFD4AF37)
                                      : (item.isHeader ? Colors.white : Colors.white70),
                                  fontSize: 12.5,
                                  fontWeight: item.isHeader || colName == 'Kode' ? FontWeight.bold : FontWeight.normal,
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

  Widget _buildFormInput(BuildContext context, CoaController ctrl) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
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
                Icon(
                  ctrl.isEditMode.value ? Icons.edit_note_rounded : Icons.account_balance_wallet_rounded,
                  color: const Color(0xFFD4AF37),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Text(
                  ctrl.isEditMode.value
                      ? 'Informasi Chart of Account [Edit]'
                      : 'Informasi Chart of Account [Baru]',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(color: Colors.white12, height: 24),

            // Row 1: Kode Akun & Nama Akun
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: ctrl.codeController,
                    style: const TextStyle(color: Colors.cyanAccent, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      labelText: 'Kode Akun COA *',
                      hintText: 'Contoh: 1101',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      hintStyle: TextStyle(color: Colors.white24, fontSize: 12),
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
                      labelText: 'Nama Akun COA *',
                      hintText: 'Contoh: Kas Kecil',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      hintStyle: TextStyle(color: Colors.white24, fontSize: 12),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Row 2: Tipe Akun & Saldo Normal
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Obx(
                    () => DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: ctrl.accountTypeOptions.containsKey(ctrl.selectedType.value) ? ctrl.selectedType.value : null,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Tipe Akun (Account Type) *',
                        labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                        filled: true,
                        fillColor: Color(0xFF1E1E24),
                        border: OutlineInputBorder(),
                      ),
                      items: ctrl.accountTypeOptions.entries.map((e) {
                        return DropdownMenuItem(value: e.key, child: Text(e.value));
                      }).toList(),
                      onChanged: ctrl.onTypeChanged,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: Obx(
                    () => DropdownButtonFormField<String>(
                      isExpanded: true,
                      value: ctrl.normalBalanceOptions.containsKey(ctrl.selectedNormalBalance.value) ? ctrl.selectedNormalBalance.value : null,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Saldo Normal *',
                        labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                        filled: true,
                        fillColor: Color(0xFF1E1E24),
                        border: OutlineInputBorder(),
                      ),
                      items: ctrl.normalBalanceOptions.entries.map((e) {
                        return DropdownMenuItem(value: e.key, child: Text(e.value));
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) ctrl.selectedNormalBalance.value = val;
                      },
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Row 3: Akun Induk (Parent COA - Typeable Select2 Search)
            Obx(() {
              final curParent = ctrl.selectedParentId.value;
              return CoaSelect2Dropdown(
                items: ctrl.parentMap,
                selectedItem: curParent,
                label: 'Akun Induk / Header (Parent COA)',
                hint: 'Ketik kode / nama akun induk...',
                onChanged: (val) {
                  ctrl.selectedParentId.value = val ?? '';
                },
              );
            }),
            const SizedBox(height: 14),

            // Row 4: Checkbox Atribut Akun
            const Text(
              'Karakteristik & Hak Posting Akun:',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.white70,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            Obx(
              () => Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E24),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.white12),
                ),
                child: Wrap(
                  spacing: 24,
                  runSpacing: 8,
                  children: [
                    _buildCheckItem(
                      'Akun Header (Hanya sebagai grup, tidak dapat diposting)',
                      ctrl.isHeader.value,
                      ctrl.onHeaderToggled,
                    ),
                    _buildCheckItem(
                      'Akun Posting (Bisa dicatat dalam jurnal)',
                      ctrl.isPostable.value,
                      (val) {
                        if (!ctrl.isHeader.value) {
                          ctrl.isPostable.value = val ?? true;
                        }
                      },
                    ),
                    _buildCheckItem(
                      'Rekening Kas / Bank',
                      ctrl.isCashAccount.value,
                      (val) => ctrl.isCashAccount.value = val ?? false,
                    ),
                    _buildCheckItem(
                      'Status Aktif',
                      ctrl.isActive.value,
                      (val) => ctrl.isActive.value = val ?? true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Row 5: Keterangan / Deskripsi
            TextField(
              controller: ctrl.descriptionController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Keterangan Tambahan',
                hintText: 'Catatan tambahan mengenai penggunaan akun ini...',
                labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                hintStyle: TextStyle(color: Colors.white24, fontSize: 12),
                filled: true,
                fillColor: Color(0xFF1E1E24),
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),

            // Tombol Simpan / Batal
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
                  onPressed: () => ctrl.simpanCoa(),
                  icon: Icon(ctrl.isEditMode.value ? Icons.update : Icons.save, size: 18),
                  label: Text(
                    ctrl.isEditMode.value ? 'Perbarui Akun' : 'Simpan Akun',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckItem(String label, bool value, Function(bool?) onChanged) {
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Checkbox(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.indigoAccent,
            ),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}

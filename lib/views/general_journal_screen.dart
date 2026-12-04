import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:myfinance/controllers/GeneralJournalController.dart';
import 'package:myfinance/models/JournalModel.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class GeneralJournalScreen extends StatelessWidget {
  const GeneralJournalScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final GeneralJournalController ctrl = Get.put(GeneralJournalController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    const double minLebarTabel = 1150;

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
                    ? 'Edit Draft Jurnal'
                    : 'Input Jurnal Umum Baru')
                : 'General Journal (Jurnal Umum)',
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
                  label: const Text('Buat Jurnal', style: TextStyle(fontWeight: FontWeight.bold)),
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
    GeneralJournalController ctrl,
    double lebarAktif,
    double lebarLayar,
  ) {
    final Map<String, double> allColumns = {
      'No. Jurnal': 0.15,
      'Tanggal': 0.10,
      'Tipe': 0.07,
      'No. Referensi': 0.12,
      'Keterangan': 0.22,
      'Total Debit': 0.11,
      'Total Kredit': 0.11,
      'Status': 0.08,
      'Aksi': 0.14,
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
    final bool isDataEmpty = ctrl.journalList.isEmpty;
    final int rowCount = 1 + (isDataEmpty ? 1 : ctrl.journalList.length);

    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Toolbar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Total: ${ctrl.journalList.length} jurnal',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(width: 14),
                  // Filter Status
                  Obx(
                    () => DropdownButton<String>(
                      value: ctrl.selectedStatusFilter.value,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 'SEMUA', child: Text('Semua Status')),
                        DropdownMenuItem(value: 'DRAFT', child: Text('Status DRAFT')),
                        DropdownMenuItem(value: 'POSTED', child: Text('Status POSTED')),
                        DropdownMenuItem(value: 'REVERSED', child: Text('Status REVERSED')),
                      ],
                      onChanged: (val) {
                        if (val != null) ctrl.selectedStatusFilter.value = val;
                      },
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  SizedBox(
                    width: (lebarLayar * 0.35).clamp(200.0, 350.0),
                    height: 40,
                    child: TextField(
                      onChanged: (val) => ctrl.searchQuery.value = val,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF2C2C34),
                        hintText: 'Cari No. Jurnal / Keterangan...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                        prefixIcon: const Icon(Icons.search, size: 16, color: Colors.white54),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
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
                        alignment: (colName == 'Total Debit' || colName == 'Total Kredit')
                            ? Alignment.centerRight
                            : ((colName == 'Status' || colName == 'Aksi' || colName == 'Tipe' || colName == 'Tanggal')
                                ? Alignment.center
                                : Alignment.centerLeft),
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
                            'Belum ada transaksi jurnal',
                            style: TextStyle(color: Colors.white54, fontStyle: FontStyle.italic),
                          ),
                        ),
                      );
                    }
                    return TableViewCell(child: const SizedBox());
                  }

                  // Data Row
                  final JournalModel item = ctrl.journalList[r - 1];

                  // Action Buttons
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
                            // 1. Detail View
                            Tooltip(
                              message: 'Lihat Detail',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(4),
                                onTap: () => _tampilkanDetailModal(context, ctrl, item),
                                child: Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: Colors.blue[800],
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Icon(Icons.visibility, size: 14, color: Colors.white),
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),

                            // 2. Posting Button (Hanya jika DRAFT)
                            if (item.isDraft) ...[
                              Tooltip(
                                message: 'Posting Jurnal',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(4),
                                  onTap: () => ctrl.postingJurnal(item),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.green[800],
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Icon(Icons.check, size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              Tooltip(
                                message: 'Hapus Draft',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(4),
                                  onTap: () => ctrl.hapusDraftJurnal(item),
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

                            // 3. Reversal Button (Hanya jika POSTED)
                            if (item.isPosted) ...[
                              Tooltip(
                                message: 'Buat Jurnal Pembalik (Reversal)',
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(4),
                                  onTap: () => ctrl.reverseJurnal(context, item),
                                  child: Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: Colors.orange[800],
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Icon(Icons.undo, size: 14, color: Colors.white),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }

                  // Status Badge
                  if (colName == 'Status') {
                    Color badgeColor = Colors.grey;
                    Color textColor = Colors.white70;

                    if (item.status == 'POSTED') {
                      badgeColor = Colors.green[900]!.withValues(alpha: 0.4);
                      textColor = Colors.greenAccent;
                    } else if (item.status == 'DRAFT') {
                      badgeColor = Colors.indigo[900]!.withValues(alpha: 0.4);
                      textColor = Colors.indigoAccent;
                    } else if (item.status == 'REVERSED') {
                      badgeColor = Colors.red[900]!.withValues(alpha: 0.4);
                      textColor = Colors.orangeAccent;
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
                        alignment: Alignment.center,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: badgeColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            item.status,
                            style: TextStyle(
                              color: textColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  }

                  String teks = '';
                  Alignment align = Alignment.centerLeft;

                  switch (colName) {
                    case 'No. Jurnal':
                      teks = item.journalNumber;
                      break;
                    case 'Tanggal':
                      teks = item.journalDate;
                      align = Alignment.center;
                      break;
                    case 'Tipe':
                      teks = item.journalType;
                      align = Alignment.center;
                      break;
                    case 'No. Referensi':
                      teks = item.referenceNumber ?? '-';
                      break;
                    case 'Keterangan':
                      teks = item.description;
                      break;
                    case 'Total Debit':
                      teks = ctrl.formatRupiah(item.totalDebit);
                      align = Alignment.centerRight;
                      break;
                    case 'Total Kredit':
                      teks = ctrl.formatRupiah(item.totalCredit);
                      align = Alignment.centerRight;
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
                          color: colName == 'No. Jurnal'
                              ? const Color(0xFFD4AF37)
                              : (colName == 'Total Debit'
                                  ? Colors.greenAccent
                                  : (colName == 'Total Kredit' ? Colors.orangeAccent : Colors.white70)),
                          fontSize: 12.5,
                          fontWeight: colName == 'No. Jurnal' ? FontWeight.bold : FontWeight.normal,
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

  Widget _buildFormInput(BuildContext context, GeneralJournalController ctrl) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Informasi Header Jurnal
          Container(
            padding: const EdgeInsets.all(16),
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
                    const Icon(Icons.receipt_long_rounded, color: Color(0xFFD4AF37), size: 20),
                    const SizedBox(width: 8),
                    Text(
                      ctrl.isEditMode.value ? 'Edit Draft Jurnal Umum' : 'Informasi Jurnal Umum Baru',
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 20),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: ctrl.numberController,
                        readOnly: true,
                        style: const TextStyle(color: Colors.cyanAccent, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                        decoration: const InputDecoration(
                          labelText: 'No. Jurnal',
                          labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                          filled: true,
                          fillColor: Color(0xFF1E1E24),
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: ctrl.dateController,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(
                          labelText: 'Tanggal Jurnal (YYYY-MM-DD)',
                          labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                          filled: true,
                          fillColor: Color(0xFF1E1E24),
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: Obx(
                        () => DropdownButtonFormField<String>(
                          value: ctrl.journalType.value,
                          dropdownColor: const Color(0xFF2C2C34),
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: const InputDecoration(
                            labelText: 'Tipe Jurnal',
                            labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                            filled: true,
                            fillColor: Color(0xFF1E1E24),
                            border: OutlineInputBorder(),
                            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                          ),
                          items: ctrl.journalTypeOptions.entries.map((e) {
                            return DropdownMenuItem(value: e.key, child: Text(e.value));
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) ctrl.journalType.value = val;
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: ctrl.refController,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(
                          labelText: 'No. Referensi (Opsional)',
                          labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                          filled: true,
                          fillColor: Color(0xFF1E1E24),
                          border: OutlineInputBorder(),
                          contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: ctrl.descController,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'Keterangan Jurnal',
                    labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                    filled: true,
                    fillColor: Color(0xFF1E1E24),
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 2. Baris Transaksi Jurnal (Double-Entry Multi Line)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF25252D),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.table_chart_rounded, color: Color(0xFFD4AF37), size: 20),
                        SizedBox(width: 8),
                        Text(
                          'Detail Transaksi (Akun, Debit & Kredit)',
                          style: TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.indigoAccent,
                        side: const BorderSide(color: Colors.indigoAccent),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      onPressed: () => ctrl.tambahBaris(),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah Baris'),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12, height: 20),
                Obx(
                  () => Column(
                    children: [
                      for (int i = 0; i < ctrl.rowItems.length; i++)
                        _buildRowItemLine(context, ctrl, i),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Ringkasan Total & Balance Verification
                Obx(() {
                  final isBal = ctrl.isBalanced.value;
                  final diff = (ctrl.totalDebit.value - ctrl.totalCredit.value).abs();

                  return Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isBal ? Colors.green[900]!.withValues(alpha: 0.2) : Colors.orange[900]!.withValues(alpha: 0.2),
                      border: Border.all(
                        color: isBal ? Colors.greenAccent : Colors.orangeAccent,
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isBal ? Icons.check_circle_rounded : Icons.warning_rounded,
                              color: isBal ? Colors.greenAccent : Colors.orangeAccent,
                              size: 22,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              isBal
                                  ? 'JURNAL SEIMBANG (BALANCED)'
                                  : 'JURNAL BELUM SEIMBANG (Selisih: Rp ${ctrl.formatRupiah(diff)})',
                              style: TextStyle(
                                color: isBal ? Colors.greenAccent : Colors.orangeAccent,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            Text(
                              'Debit: Rp ${ctrl.formatRupiah(ctrl.totalDebit.value)}',
                              style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            const SizedBox(width: 16),
                            Text(
                              'Kredit: Rp ${ctrl.formatRupiah(ctrl.totalCredit.value)}',
                              style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 20),

                // Tombol Simpan Draft & Batal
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
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      onPressed: () => ctrl.simpanJurnal(),
                      icon: const Icon(Icons.save, size: 18),
                      label: const Text('Simpan Draft Jurnal', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRowItemLine(BuildContext context, GeneralJournalController ctrl, int index) {
    final item = ctrl.rowItems[index];
    final selectedCoaStr = item.coaId != null ? item.coaId.toString() : '';

    return Container(
      key: ObjectKey(item),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        border: Border.all(color: Colors.white24),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text('#${index + 1}', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
          const SizedBox(width: 10),

          // 1. Akun COA (Typeable Select2 Search)
          Expanded(
            flex: 4,
            child: CoaSelect2Dropdown(
              items: ctrl.coaDropdownItems,
              selectedItem: selectedCoaStr,
              label: 'Akun COA *',
              hint: 'Ketik kode / nama akun...',
              onChanged: (val) => ctrl.onCoaSelected(index, val),
            ),
          ),
          const SizedBox(width: 8),

          // 2. Keterangan Baris
          Expanded(
            flex: 3,
            child: TextField(
              controller: item.descController,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Keterangan Baris',
                labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                filled: true,
                fillColor: Color(0xFF1E1E24),
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 3. Debit
          Expanded(
            flex: 2,
            child: TextField(
              controller: item.debitController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Debit (Rp)',
                labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                filled: true,
                fillColor: Color(0xFF1E1E24),
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 8),

          // 4. Kredit
          Expanded(
            flex: 2,
            child: TextField(
              controller: item.creditController,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Kredit (Rp)',
                labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                filled: true,
                fillColor: Color(0xFF1E1E24),
                contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                border: OutlineInputBorder(),
              ),
            ),
          ),
          const SizedBox(width: 6),

          // 5. Tombol Hapus Baris
          IconButton(
            onPressed: () => ctrl.hapusBaris(index),
            icon: const Icon(Icons.remove_circle_outline, color: Colors.redAccent, size: 20),
            tooltip: 'Hapus baris',
          ),
        ],
      ),
    );
  }

  void _tampilkanDetailModal(BuildContext context, GeneralJournalController ctrl, JournalModel item) async {
    await ctrl.lihatDetail(item);
    if (!context.mounted) return;
    final detail = ctrl.selectedJournal.value;
    if (detail == null) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Detail Jurnal: ${detail.journalNumber}', style: const TextStyle(color: Colors.white, fontSize: 16)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: detail.status == 'POSTED' ? Colors.green[900] : Colors.indigo[900],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(detail.status, style: const TextStyle(color: Colors.white, fontSize: 11)),
            ),
          ],
        ),
        content: SizedBox(
          width: 700,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tanggal: ${detail.journalDate}  |  Tipe: ${detail.journalType}  |  Ref: ${detail.referenceNumber ?? "-"}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
              const SizedBox(height: 4),
              Text('Deskripsi: ${detail.description}', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
              const Divider(color: Colors.white24, height: 20),
              const Text('Rincian Double-Entry:', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 8),

              Flexible(
                child: SingleChildScrollView(
                  child: Table(
                    columnWidths: const {
                      0: FlexColumnWidth(2),
                      1: FlexColumnWidth(3),
                      2: FlexColumnWidth(2),
                      3: FlexColumnWidth(2),
                    },
                    border: TableBorder.all(color: Colors.white24, width: 0.5),
                    children: [
                      const TableRow(
                        decoration: BoxDecoration(color: Color(0xFF3F3F4C)),
                        children: [
                          Padding(padding: EdgeInsets.all(6), child: Text('Kode', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: EdgeInsets.all(6), child: Text('Nama Akun', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: EdgeInsets.all(6), child: Text('Debit (Rp)', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: EdgeInsets.all(6), child: Text('Kredit (Rp)', textAlign: TextAlign.right, style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                        ],
                      ),
                      for (var d in detail.details)
                        TableRow(
                          children: [
                            Padding(padding: const EdgeInsets.all(6), child: Text(d.accountCode, style: const TextStyle(color: Color(0xFFD4AF37), fontSize: 12))),
                            Padding(padding: const EdgeInsets.all(6), child: Text(d.accountName, style: const TextStyle(color: Colors.white, fontSize: 12))),
                            Padding(padding: const EdgeInsets.all(6), child: Text(d.debit > 0 ? ctrl.formatRupiah(d.debit) : '-', textAlign: TextAlign.right, style: const TextStyle(color: Colors.greenAccent, fontSize: 12))),
                            Padding(padding: const EdgeInsets.all(6), child: Text(d.credit > 0 ? ctrl.formatRupiah(d.credit) : '-', textAlign: TextAlign.right, style: const TextStyle(color: Colors.orangeAccent, fontSize: 12))),
                          ],
                        ),
                      TableRow(
                        decoration: const BoxDecoration(color: Color(0xFF3F3F4C)),
                        children: [
                          const Padding(padding: EdgeInsets.all(6), child: Text('TOTAL', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))),
                          const SizedBox(),
                          Padding(padding: const EdgeInsets.all(6), child: Text(ctrl.formatRupiah(detail.totalDebit), textAlign: TextAlign.right, style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 12))),
                          Padding(padding: const EdgeInsets.all(6), child: Text(ctrl.formatRupiah(detail.totalCredit), textAlign: TextAlign.right, style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 12))),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup', style: TextStyle(color: Colors.white70))),
        ],
      ),
    );
  }
}

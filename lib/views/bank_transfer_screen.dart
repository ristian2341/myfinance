import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:myfinance/controllers/BankTransferController.dart';
import 'package:myfinance/models/TransferModel.dart';

class BankTransferScreen extends StatelessWidget {
  const BankTransferScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final BankTransferController ctrl = Get.put(BankTransferController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    const double minLebarTabel = 1000;

    final double lebarAktif = (lebarLayar - 32) > minLebarTabel
        ? (lebarLayar - 32)
        : minLebarTabel;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? 'Input Transfer Antar Rekening'
                : 'Transfer Kas & Bank (Bank Transfer)',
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
                  label: const Text('Transfer Baru', style: TextStyle(fontWeight: FontWeight.bold)),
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
    BankTransferController ctrl,
    double lebarAktif,
    double lebarLayar,
  ) {
    final Map<String, double> allColumns = {
      'No. Transfer': 0.16,
      'Tanggal': 0.11,
      'Dari Rekening': 0.18,
      'Ke Rekening': 0.18,
      'Nominal (Rp)': 0.13,
      'Biaya Admin (Rp)': 0.10,
      'Status': 0.08,
      'Aksi': 0.14,
    };

    final List<String> activeColumnNames = allColumns.keys
        .where((key) => ctrl.columnVisibility[key] ?? false)
        .toList();

    final double totalActivePercentage = activeColumnNames.fold(
      0.0,
      (sum, item) => sum + (allColumns[item] ?? 0.0),
    );

    final int columnCount = activeColumnNames.length;
    final int rowCount = ctrl.transferList.length + 1;

    return Padding(
      padding: const EdgeInsets.all(16.0),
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
                    'Total: ${ctrl.transferList.length} transfer',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(width: 14),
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
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          ctrl.selectedStatusFilter.value = val;
                          ctrl.loadTransfers();
                        }
                      },
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  SizedBox(
                    width: (lebarLayar * 0.35).clamp(200.0, 320.0),
                    height: 40,
                    child: TextField(
                      onChanged: (val) {
                        ctrl.searchQuery.value = val;
                        ctrl.loadTransfers();
                      },
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF2C2C34),
                        hintText: 'Cari No. Transfer / Keterangan...',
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
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white70),
                    tooltip: 'Segarkan Data',
                    onPressed: () => ctrl.loadTransfers(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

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

                  // Header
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
                        alignment: (colName == 'Nominal (Rp)' || colName == 'Biaya Admin (Rp)')
                            ? Alignment.centerRight
                            : ((colName == 'Status' || colName == 'Aksi' || colName == 'Tanggal')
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

                  // Data
                  final item = ctrl.transferList[r - 1];
                  return TableViewCell(
                    child: Container(
                      decoration: BoxDecoration(
                        color: r % 2 == 0 ? const Color(0xFF2A2A35) : const Color(0xFF25252D),
                        border: const Border(
                          bottom: BorderSide(color: Color(0xFF3F3F4C), width: 0.5),
                          right: BorderSide(color: Color(0xFF3F3F4C), width: 0.5),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: (colName == 'Nominal (Rp)' || colName == 'Biaya Admin (Rp)')
                          ? Alignment.centerRight
                          : ((colName == 'Status' || colName == 'Aksi' || colName == 'Tanggal')
                              ? Alignment.center
                              : Alignment.centerLeft),
                      child: _buildDataCell(context, ctrl, colName, item),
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

  Widget _buildDataCell(
    BuildContext context,
    BankTransferController ctrl,
    String colName,
    TransferModel item,
  ) {
    switch (colName) {
      case 'No. Transfer':
        return Text(
          item.transferNumber,
          style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13),
        );
      case 'Tanggal':
        return Text(item.transferDate, style: const TextStyle(color: Colors.white70, fontSize: 12.5));
      case 'Dari Rekening':
        return Text(
          item.sourceBankName ?? 'ID: ${item.sourceCashBankId}',
          style: const TextStyle(color: Colors.amberAccent, fontSize: 12.5),
          overflow: TextOverflow.ellipsis,
        );
      case 'Ke Rekening':
        return Text(
          item.destBankName ?? 'ID: ${item.destCashBankId}',
          style: const TextStyle(color: Colors.lightGreenAccent, fontSize: 12.5),
          overflow: TextOverflow.ellipsis,
        );
      case 'Nominal (Rp)':
        return Text(
          ctrl.formatRupiah(item.amount),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13),
        );
      case 'Biaya Admin (Rp)':
        return Text(
          item.feeAmount > 0 ? ctrl.formatRupiah(item.feeAmount) : '-',
          style: const TextStyle(color: Colors.white70, fontFamily: 'monospace', fontSize: 12),
        );
      case 'Status':
        final isPosted = item.status == 'POSTED';
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isPosted ? Colors.green.withValues(alpha: 0.2) : Colors.amber.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: isPosted ? Colors.green : Colors.amber, width: 0.8),
          ),
          child: Text(
            item.status,
            style: TextStyle(
              color: isPosted ? Colors.lightGreenAccent : Colors.amberAccent,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      case 'Aksi':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (item.status == 'DRAFT') ...[
              IconButton(
                icon: const Icon(Icons.check_circle_outline, color: Colors.lightGreenAccent, size: 18),
                tooltip: 'Posting ke Jurnal',
                onPressed: () => _konfirmasiPosting(context, ctrl, item),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                tooltip: 'Hapus Draft',
                onPressed: () => _konfirmasiHapus(context, ctrl, item),
              ),
            ] else ...[
              const Text('Terkunci', style: TextStyle(color: Colors.white38, fontSize: 12)),
            ],
          ],
        );
      default:
        return const SizedBox();
    }
  }

  Widget _buildFormInput(BuildContext context, BankTransferController ctrl) {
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
            const Text(
              'Formulir Transfer Antar Rekening Kas / Bank',
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: ctrl.transferNumberController,
                    readOnly: true,
                    style: const TextStyle(color: Colors.cyanAccent, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                    decoration: const InputDecoration(
                      labelText: 'No. Transfer',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                    ),
                  ),
                ),
                SizedBox(
                  width: 180,
                  child: TextField(
                    controller: ctrl.transferDateController,
                    readOnly: true,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'Tanggal Transfer',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                      suffixIcon: Icon(Icons.calendar_month, size: 18, color: Colors.white54),
                    ),
                    onTap: () async {
                      DateTime initial = DateTime.now();
                      try {
                        initial = DateFormat('yyyy-MM-dd').parse(ctrl.transferDateController.text);
                      } catch (_) {}
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: initial,
                        firstDate: DateTime(2000),
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) {
                        ctrl.transferDateController.text = DateFormat('yyyy-MM-dd').format(picked);
                      }
                    },
                  ),
                ),
                SizedBox(
                  width: 320,
                  child: Obx(() {
                    final val = ctrl.selectedSourceBankId.value?.toString();
                    return DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: ctrl.bankAccountsMap.containsKey(val) ? val : null,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Rekening Asal (Sumber Dana) *',
                        labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Color(0xFF1E1E24),
                      ),
                      hint: const Text('Pilih Rekening Asal...', style: TextStyle(color: Colors.white38, fontSize: 12)),
                      items: ctrl.bankAccountsMap.entries.map((e) {
                        return DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis));
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) ctrl.selectedSourceBankId.value = int.tryParse(v);
                      },
                    );
                  }),
                ),
                SizedBox(
                  width: 320,
                  child: Obx(() {
                    final val = ctrl.selectedDestBankId.value?.toString();
                    return DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: ctrl.bankAccountsMap.containsKey(val) ? val : null,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: const InputDecoration(
                        labelText: 'Rekening Tujuan *',
                        labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                        border: OutlineInputBorder(),
                        filled: true,
                        fillColor: Color(0xFF1E1E24),
                      ),
                      hint: const Text('Pilih Rekening Tujuan...', style: TextStyle(color: Colors.white38, fontSize: 12)),
                      items: ctrl.bankAccountsMap.entries.map((e) {
                        return DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis));
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) ctrl.selectedDestBankId.value = int.tryParse(v);
                      },
                    );
                  }),
                ),
                SizedBox(
                  width: 240,
                  child: TextField(
                    controller: ctrl.amountController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 14),
                    decoration: const InputDecoration(
                      labelText: 'Nominal Transfer (Rp) *',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                    ),
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: ctrl.feeAmountController,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Colors.orangeAccent, fontSize: 14),
                    decoration: const InputDecoration(
                      labelText: 'Biaya Administrasi Bank (Rp)',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                    ),
                  ),
                ),
                SizedBox(
                  width: 220,
                  child: TextField(
                    controller: ctrl.refNumberController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'No. Referensi Bank / Bukti',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                    ),
                  ),
                ),
                SizedBox(
                  width: 500,
                  child: TextField(
                    controller: ctrl.descriptionController,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: const InputDecoration(
                      labelText: 'Keterangan Transfer',
                      labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                      border: OutlineInputBorder(),
                      filled: true,
                      fillColor: Color(0xFF1E1E24),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.styleFrom(
                  backgroundColor: Colors.grey[700],
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ).call(
                  onPressed: () => ctrl.isFormMode.value = false,
                  child: const Text('Batal'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.teal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => ctrl.simpanTransfer(),
                  icon: const Icon(Icons.save, size: 18),
                  label: const Text('Simpan Transfer (Draft)', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _konfirmasiPosting(BuildContext context, BankTransferController ctrl, TransferModel item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text('Konfirmasi Posting Transfer', style: TextStyle(color: Colors.white)),
        content: Text(
          'Apakah Anda yakin ingin memposting transfer ${item.transferNumber} sebesar ${ctrl.formatRupiah(item.amount)}?\n\nSaldo rekening asal akan berkurang dan saldo rekening tujuan akan bertambah secara otomatis.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () {
              Navigator.pop(ctx);
              ctrl.postTransfer(item);
            },
            child: const Text('Posting Sekarang', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _konfirmasiHapus(BuildContext context, BankTransferController ctrl, TransferModel item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text('Hapus Draft Transfer', style: TextStyle(color: Colors.white)),
        content: Text('Apakah Anda yakin ingin menghapus draft ${item.transferNumber}?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              ctrl.hapusTransfer(item);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

extension on ButtonStyle {
  Widget call({required VoidCallback onPressed, required Widget child}) {
    return ElevatedButton(style: this, onPressed: onPressed, child: child);
  }
}

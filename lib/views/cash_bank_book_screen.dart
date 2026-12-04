import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:myfinance/controllers/CashBankBookController.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class CashBankBookScreen extends StatelessWidget {
  const CashBankBookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final CashBankBookController ctrl = Get.put(CashBankBookController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    const double minLebarTabel = 1000;

    final double lebarAktif = (lebarLayar - 32) > minLebarTabel
        ? (lebarLayar - 32)
        : minLebarTabel;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Buku Kas & Bank (Cash & Bank Book)',
            style: TextStyle(
              color: Color.fromARGB(248, 243, 239, 239),
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: const Color.fromARGB(255, 71, 71, 73),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              tooltip: 'Segarkan Data',
              onPressed: () => ctrl.loadBookData(),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Filter Bar
              _buildFilterBar(context, ctrl),
              const SizedBox(height: 12),

              // Summary Card
              Obx(() => _buildSummaryCard(ctrl)),
              const SizedBox(height: 12),

              // Table Content
              Expanded(
                child: Obx(() {
                  if (ctrl.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final data = ctrl.bookData.value;
                  if (data == null || data.items.isEmpty) {
                    return Center(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: const Color(0xFF25252D),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.account_balance_wallet_outlined, size: 48, color: Colors.grey[500]),
                            const SizedBox(height: 12),
                            Text(
                              data == null
                                  ? 'Pilih rekening kas/bank untuk melihat mutasi'
                                  : 'Tidak ada mutasi transaksi pada periode ini',
                              style: TextStyle(color: Colors.grey[400], fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return _buildBookTable(context, ctrl, data, lebarAktif);
                }),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildFilterBar(BuildContext context, CashBankBookController ctrl) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF25252D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Dropdown Rekening (Typeable Select2 Search)
          SizedBox(
            width: 340,
            child: Obx(() {
              final selectedStr = ctrl.selectedCashBankId.value?.toString();
              return CoaSelect2Dropdown(
                items: ctrl.cashBankDropdownMap,
                selectedItem: selectedStr,
                label: 'Pilih Rekening Kas / Bank *',
                hint: 'Ketik kode / nama rekening...',
                onChanged: (val) {
                  if (val != null) {
                    ctrl.selectedCashBankId.value = int.tryParse(val);
                    ctrl.loadBookData();
                  }
                },
              );
            }),
          ),

          // Tanggal Mulai
          SizedBox(
            width: 160,
            child: TextField(
              controller: ctrl.startDateController,
              readOnly: true,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Periode Dari',
                labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                filled: true,
                fillColor: Color(0xFF1E1E24),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_month, size: 18, color: Colors.white54),
              ),
              onTap: () async {
                DateTime initial = DateTime.now();
                try {
                  initial = DateFormat('yyyy-MM-dd').parse(ctrl.startDateController.text);
                } catch (_) {}
                final picked = await showDatePicker(
                  context: context,
                  initialDate: initial,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  ctrl.startDateController.text = DateFormat('yyyy-MM-dd').format(picked);
                  ctrl.loadBookData();
                }
              },
            ),
          ),

          // Tanggal Selesai
          SizedBox(
            width: 160,
            child: TextField(
              controller: ctrl.endDateController,
              readOnly: true,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: const InputDecoration(
                labelText: 'Sampai Dengan',
                labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                filled: true,
                fillColor: Color(0xFF1E1E24),
                contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_month, size: 18, color: Colors.white54),
              ),
              onTap: () async {
                DateTime initial = DateTime.now();
                try {
                  initial = DateFormat('yyyy-MM-dd').parse(ctrl.endDateController.text);
                } catch (_) {}
                final picked = await showDatePicker(
                  context: context,
                  initialDate: initial,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );
                if (picked != null) {
                  ctrl.endDateController.text = DateFormat('yyyy-MM-dd').format(picked);
                  ctrl.loadBookData();
                }
              },
            ),
          ),

          // Tombol Tampilkan
          Padding(
            padding: const EdgeInsets.only(top: 2.0),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => ctrl.loadBookData(),
              icon: const Icon(Icons.search, size: 18),
              label: const Text('Tampilkan', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(CashBankBookController ctrl) {
    final data = ctrl.bookData.value;
    if (data == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C34),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.teal.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.teal.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  data.code,
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${data.name} (${data.bankName} - No: ${data.accountNumber})',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white12, height: 20),
          Row(
            children: [
              _buildSummaryItem('Saldo Awal', ctrl.formatRupiah(data.openingBalance), Colors.blueGrey[200]!),
              _buildSummaryItem('Total Kas Masuk', ctrl.formatRupiah(data.totalInflow), Colors.greenAccent),
              _buildSummaryItem('Total Kas Keluar', ctrl.formatRupiah(data.totalOutflow), Colors.orangeAccent),
              _buildSummaryItem('Saldo Akhir', ctrl.formatRupiah(data.endingBalance), Colors.cyanAccent, isHighlight: true),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(String label, String value, Color color, {bool isHighlight = false}) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: Colors.grey[400], fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: isHighlight ? 16 : 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookTable(
    BuildContext context,
    CashBankBookController ctrl,
    dynamic data,
    double lebarAktif,
  ) {
    final List<String> columns = [
      'No',
      'Tanggal',
      'No. Dokumen / Jurnal',
      'No. Referensi',
      'Keterangan',
      'Masuk (Rp)',
      'Keluar (Rp)',
      'Saldo Berjalan',
    ];

    final List<double> columnWeights = [
      0.05, // No
      0.11, // Tanggal
      0.16, // No Dokumen
      0.12, // Ref
      0.26, // Keterangan
      0.10, // Masuk
      0.10, // Keluar
      0.10, // Saldo
    ];

    final items = data.items;
    final rowCount = items.length + 1;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF25252D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      clipBehavior: Clip.antiAlias,
      child: TableView.builder(
        verticalDetails: const ScrollableDetails.vertical(),
        horizontalDetails: const ScrollableDetails.horizontal(),
        rowCount: rowCount,
        columnCount: columns.length,
        pinnedRowCount: 1,
        columnBuilder: (colIndex) {
          final width = lebarAktif * columnWeights[colIndex];
          return TableSpan(
            extent: FixedTableSpanExtent(width < 70 ? 70 : width),
          );
        },
        rowBuilder: (rowIndex) {
          return TableSpan(
            extent: FixedTableSpanExtent(rowIndex == 0 ? 44.0 : 42.0),
            backgroundDecoration: TableSpanDecoration(
              color: rowIndex == 0
                  ? const Color(0xFF2C2C34)
                  : (rowIndex % 2 == 0 ? const Color(0xFF22222A) : const Color(0xFF1E1E24)),
            ),
          );
        },
        cellBuilder: (context, vicinity) {
          final isHeader = vicinity.row == 0;
          final col = vicinity.column;

          if (isHeader) {
            return TableViewCell(
              child: Container(
                alignment: _getAlignment(col),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.white24, width: 1.5),
                    right: BorderSide(color: Colors.white10, width: 0.5),
                  ),
                ),
                child: Text(
                  columns[col],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            );
          }

          final item = items[vicinity.row - 1];
          final text = _getCellText(item, col, vicinity.row);

          return TableViewCell(
            child: Container(
              alignment: _getAlignment(col),
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Colors.white10, width: 0.5),
                  right: BorderSide(color: Colors.white10, width: 0.5),
                ),
              ),
              child: Text(
                text,
                style: TextStyle(
                  color: _getTextColor(col, item),
                  fontSize: 12.5,
                  fontWeight: (col >= 5) ? FontWeight.w600 : FontWeight.normal,
                  fontFamily: (col >= 5 || col == 0 || col == 1 || col == 2) ? 'monospace' : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
      ),
    );
  }

  Alignment _getAlignment(int col) {
    if (col == 0) return Alignment.center;
    if (col >= 5) return Alignment.centerRight;
    return Alignment.centerLeft;
  }

  String _getCellText(dynamic item, int col, int rowNumber) {
    switch (col) {
      case 0:
        return rowNumber.toString();
      case 1:
        return item.date;
      case 2:
        return item.docNumber;
      case 3:
        return (item.refNumber != null && item.refNumber.isNotEmpty) ? item.refNumber : '-';
      case 4:
        return item.description;
      case 5:
        return item.inflow > 0 ? _formatNumber(item.inflow) : '-';
      case 6:
        return item.outflow > 0 ? _formatNumber(item.outflow) : '-';
      case 7:
        return _formatNumber(item.runningBalance);
      default:
        return '';
    }
  }

  Color _getTextColor(int col, dynamic item) {
    if (col == 5 && item.inflow > 0) return Colors.greenAccent;
    if (col == 6 && item.outflow > 0) return Colors.orangeAccent;
    if (col == 7) {
      return item.runningBalance >= 0 ? Colors.cyanAccent : Colors.redAccent;
    }
    return Colors.white70;
  }

  String _formatNumber(int val) {
    final formatter = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return val.toString().replaceAllMapped(formatter, (Match m) => '${m[1]}.');
  }
}

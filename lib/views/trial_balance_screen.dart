import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:myfinance/controllers/TrialBalanceController.dart';
import 'package:myfinance/models/TrialBalanceModel.dart';

class TrialBalanceScreen extends StatelessWidget {
  const TrialBalanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TrialBalanceController ctrl = Get.put(TrialBalanceController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    const double minLebarTabel = 1100;

    final double lebarAktif = (lebarLayar - 32) > minLebarTabel
        ? (lebarLayar - 32)
        : minLebarTabel;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Neraca Saldo (Trial Balance)',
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
              onPressed: () => ctrl.loadTrialBalance(),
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

              // Summary Card & Balance Check
              Obx(() => _buildSummaryCard(ctrl)),
              const SizedBox(height: 12),

              // Table Content
              Expanded(
                child: Obx(() {
                  if (ctrl.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final data = ctrl.tbData.value;
                  final items = ctrl.filteredItems;

                  if (data == null || items.isEmpty) {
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
                            Icon(Icons.balance_outlined, size: 48, color: Colors.grey[500]),
                            const SizedBox(height: 12),
                            Text(
                              data == null
                                  ? 'Silakan tentukan periode dan tekan Tampilkan'
                                  : 'Tidak ada data akun pada periode ini',
                              style: TextStyle(color: Colors.grey[400], fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return _buildTrialBalanceTable(context, ctrl, data, items, lebarAktif);
                }),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildFilterBar(BuildContext context, TrialBalanceController ctrl) {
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
                  ctrl.loadTrialBalance();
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
                  ctrl.loadTrialBalance();
                }
              },
            ),
          ),

          // Search Akun
          SizedBox(
            width: 240,
            child: TextField(
              onChanged: (val) => ctrl.searchQuery.value = val,
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                isDense: true,
                labelText: 'Cari Akun...',
                labelStyle: const TextStyle(color: Colors.white60),
                prefixIcon: const Icon(Icons.search, size: 18, color: Colors.white54),
                filled: true,
                fillColor: const Color(0xFF1E1E24),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white24),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: Colors.white12),
                ),
              ),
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
              onPressed: () => ctrl.loadTrialBalance(),
              icon: const Icon(Icons.search, size: 18),
              label: const Text('Tampilkan', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(TrialBalanceController ctrl) {
    final data = ctrl.tbData.value;
    if (data == null) return const SizedBox.shrink();

    final isBalanced = data.isBalanced;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C34),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isBalanced ? Colors.green.withValues(alpha: 0.5) : Colors.red.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          // Balance Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: isBalanced ? Colors.green.withValues(alpha: 0.2) : Colors.red.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: isBalanced ? Colors.green : Colors.red),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isBalanced ? Icons.check_circle : Icons.warning_amber_rounded,
                  color: isBalanced ? Colors.lightGreenAccent : Colors.redAccent,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  isBalanced ? 'NERACA SEIMBANG (BALANCED)' : 'TIDAK SEIMBANG (UNBALANCED)',
                  style: TextStyle(
                    color: isBalanced ? Colors.lightGreenAccent : Colors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 24),

          // Total Ending Debit
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Akhir Debit', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                const SizedBox(height: 2),
                Text(
                  'Rp ${ctrl.formatRupiah(data.totalEndingDebit)}',
                  style: const TextStyle(
                    color: Colors.cyanAccent,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),

          // Total Ending Credit
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total Akhir Kredit', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                const SizedBox(height: 2),
                Text(
                  'Rp ${ctrl.formatRupiah(data.totalEndingCredit)}',
                  style: const TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),

          // Selisih
          if (!isBalanced)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                const Text('Selisih', style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                const SizedBox(height: 2),
                Text(
                  'Rp ${ctrl.formatRupiah((data.totalEndingDebit - data.totalEndingCredit).abs())}',
                  style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildTrialBalanceTable(
    BuildContext context,
    TrialBalanceController ctrl,
    TrialBalanceModel data,
    List<TrialBalanceItemModel> items,
    double lebarAktif,
  ) {
    final List<String> columns = [
      'Kode Akun',
      'Nama Akun',
      'Kategori',
      'Awal Debit',
      'Awal Kredit',
      'Mutasi Debit',
      'Mutasi Kredit',
      'Akhir Debit',
      'Akhir Kredit',
    ];

    final List<double> columnWeights = [
      0.09, // Kode
      0.21, // Nama
      0.13, // Kategori
      0.095, // Awal Debit
      0.095, // Awal Kredit
      0.095, // Mutasi Debit
      0.095, // Mutasi Kredit
      0.095, // Akhir Debit
      0.095, // Akhir Kredit
    ];

    final totalRows = items.length + 2; // +1 Header, +1 Total Row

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
        rowCount: totalRows,
        columnCount: columns.length,
        pinnedRowCount: 1,
        columnBuilder: (colIndex) {
          final width = lebarAktif * columnWeights[colIndex];
          return TableSpan(
            extent: FixedTableSpanExtent(width < 75 ? 75 : width),
          );
        },
        rowBuilder: (rowIndex) {
          final isHeader = rowIndex == 0;
          final isTotal = rowIndex == totalRows - 1;

          return TableSpan(
            extent: FixedTableSpanExtent(isHeader ? 44.0 : (isTotal ? 44.0 : 40.0)),
            backgroundDecoration: TableSpanDecoration(
              color: isHeader
                  ? const Color(0xFF2C2C34)
                  : isTotal
                      ? const Color(0xFF232838)
                      : (rowIndex % 2 == 0 ? const Color(0xFF22222A) : const Color(0xFF1E1E24)),
            ),
          );
        },
        cellBuilder: (context, vicinity) {
          final isHeader = vicinity.row == 0;
          final isTotal = vicinity.row == totalRows - 1;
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

          if (isTotal) {
            return TableViewCell(
              child: _buildTotalCell(data, col, ctrl),
            );
          }

          final item = items[vicinity.row - 1];
          final text = _getCellText(item, col);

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
                  fontWeight: (col >= 3) ? FontWeight.w600 : FontWeight.normal,
                  fontFamily: (col >= 3 || col == 0) ? 'monospace' : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTotalCell(TrialBalanceModel data, int col, TrialBalanceController ctrl) {
    String text = '';
    Color textColor = Colors.white;

    switch (col) {
      case 0:
      case 1:
        text = (col == 1) ? 'TOTAL' : '';
        textColor = Colors.white;
        break;
      case 3:
        text = ctrl.formatRupiah(data.totalOpeningDebit);
        textColor = Colors.cyanAccent;
        break;
      case 4:
        text = ctrl.formatRupiah(data.totalOpeningCredit);
        textColor = Colors.amberAccent;
        break;
      case 5:
        text = ctrl.formatRupiah(data.totalMovementDebit);
        textColor = Colors.cyanAccent;
        break;
      case 6:
        text = ctrl.formatRupiah(data.totalMovementCredit);
        textColor = Colors.amberAccent;
        break;
      case 7:
        text = ctrl.formatRupiah(data.totalEndingDebit);
        textColor = Colors.cyanAccent;
        break;
      case 8:
        text = ctrl.formatRupiah(data.totalEndingCredit);
        textColor = Colors.amberAccent;
        break;
      default:
        text = '';
    }

    return Container(
      alignment: _getAlignment(col),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.white30, width: 1.5),
          right: BorderSide(color: Colors.white10, width: 0.5),
        ),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: 13,
          fontWeight: FontWeight.bold,
          fontFamily: col >= 3 ? 'monospace' : null,
        ),
      ),
    );
  }

  Alignment _getAlignment(int col) {
    if (col >= 3) return Alignment.centerRight;
    return Alignment.centerLeft;
  }

  String _getCellText(TrialBalanceItemModel item, int col) {
    switch (col) {
      case 0:
        return item.accountCode;
      case 1:
        return item.accountName;
      case 2:
        return item.accountCategory;
      case 3:
        return item.openingDebit > 0 ? _formatNumber(item.openingDebit) : '-';
      case 4:
        return item.openingCredit > 0 ? _formatNumber(item.openingCredit) : '-';
      case 5:
        return item.movementDebit > 0 ? _formatNumber(item.movementDebit) : '-';
      case 6:
        return item.movementCredit > 0 ? _formatNumber(item.movementCredit) : '-';
      case 7:
        return item.endingDebit > 0 ? _formatNumber(item.endingDebit) : '-';
      case 8:
        return item.endingCredit > 0 ? _formatNumber(item.endingCredit) : '-';
      default:
        return '';
    }
  }

  Color _getTextColor(int col, TrialBalanceItemModel item) {
    if (col == 0) return Colors.cyanAccent;
    if ((col == 3 || col == 5 || col == 7) && _getColValue(item, col) > 0) return Colors.cyanAccent;
    if ((col == 4 || col == 6 || col == 8) && _getColValue(item, col) > 0) return Colors.amberAccent;
    return Colors.white70;
  }

  int _getColValue(TrialBalanceItemModel item, int col) {
    switch (col) {
      case 3:
        return item.openingDebit;
      case 4:
        return item.openingCredit;
      case 5:
        return item.movementDebit;
      case 6:
        return item.movementCredit;
      case 7:
        return item.endingDebit;
      case 8:
        return item.endingCredit;
      default:
        return 0;
    }
  }

  String _formatNumber(int val) {
    final formatter = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return val.toString().replaceAllMapped(formatter, (Match m) => '${m[1]}.');
  }
}

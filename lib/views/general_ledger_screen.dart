import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:myfinance/controllers/GeneralLedgerController.dart';
import 'package:myfinance/models/GeneralLedgerModel.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class GeneralLedgerScreen extends StatelessWidget {
  const GeneralLedgerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final GeneralLedgerController ctrl = Get.put(GeneralLedgerController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    const double minLebarTabel = 1000;

    final double lebarAktif = (lebarLayar - 32) > minLebarTabel
        ? (lebarLayar - 32)
        : minLebarTabel;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Buku Besar (General Ledger)',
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
              onPressed: () => ctrl.loadLedger(),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Filter Card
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

                  final data = ctrl.ledgerData.value;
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
                            Icon(Icons.menu_book_outlined, size: 48, color: Colors.grey[500]),
                            const SizedBox(height: 12),
                            Text(
                              data == null
                                  ? 'Silakan pilih akun buku besar'
                                  : 'Tidak ada mutasi transaksi pada periode ini',
                              style: TextStyle(color: Colors.grey[400], fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return _buildLedgerTable(context, ctrl, data, lebarAktif);
                }),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildFilterBar(BuildContext context, GeneralLedgerController ctrl) {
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
          // Dropdown Akun COA (Typeable Select2 Search)
          SizedBox(
            width: 340,
            child: Obx(() {
              final selectedStr = ctrl.selectedCoaId.value?.toString();
              return CoaSelect2Dropdown(
                items: ctrl.coaDropdownMap,
                selectedItem: selectedStr,
                label: 'Pilih Akun Buku Besar *',
                hint: 'Ketik kode / nama akun...',
                onChanged: (val) {
                  if (val != null) {
                    ctrl.selectedCoaId.value = int.tryParse(val);
                    ctrl.loadLedger();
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
                  ctrl.loadLedger();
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
                  ctrl.loadLedger();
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
              onPressed: () => ctrl.loadLedger(),
              icon: const Icon(Icons.search, size: 18),
              label: const Text('Tampilkan', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(GeneralLedgerController ctrl) {
    final data = ctrl.ledgerData.value;
    if (data == null) return const SizedBox.shrink();

    final isNormalDebit = data.normalBalance.toUpperCase() == 'DEBIT';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C34),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.indigo.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.indigo.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  data.accountCode,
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
                  data.accountName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isNormalDebit ? Colors.cyan.withValues(alpha: 0.2) : Colors.amber.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isNormalDebit ? Colors.cyan : Colors.amber,
                    width: 0.8,
                  ),
                ),
                child: Text(
                  'Saldo Normal: ${data.normalBalance}',
                  style: TextStyle(
                    color: isNormalDebit ? Colors.cyanAccent : Colors.amberAccent,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const Divider(color: Colors.white12, height: 20),
          Row(
            children: [
              _buildSummaryItem('Saldo Awal', ctrl.formatRupiah(data.openingBalance), Colors.blueGrey[200]!),
              _buildSummaryItem('Total Debit', ctrl.formatRupiah(data.totalDebit), Colors.cyanAccent),
              _buildSummaryItem('Total Kredit', ctrl.formatRupiah(data.totalCredit), Colors.amberAccent),
              _buildSummaryItem('Saldo Akhir', ctrl.formatRupiah(data.endingBalance), Colors.lightGreenAccent, isHighlight: true),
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

  Widget _buildLedgerTable(
    BuildContext context,
    GeneralLedgerController ctrl,
    GeneralLedgerModel data,
    double lebarAktif,
  ) {
    final List<String> columns = [
      'No',
      'Tanggal',
      'No. Jurnal',
      'No. Referensi',
      'Keterangan',
      'Debit',
      'Kredit',
      'Saldo Berjalan',
    ];

    final List<double> columnWeights = [
      0.05, // No
      0.11, // Tanggal
      0.15, // No Jurnal
      0.12, // Ref
      0.27, // Keterangan
      0.10, // Debit
      0.10, // Kredit
      0.10, // Saldo
    ];

    final items = data.items;
    final rowCount = items.length + 1; // +1 for Header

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

  String _getCellText(LedgerItemModel item, int col, int rowNumber) {
    switch (col) {
      case 0:
        return rowNumber.toString();
      case 1:
        return item.date;
      case 2:
        return item.journalNumber;
      case 3:
        return (item.referenceNumber != null && item.referenceNumber!.isNotEmpty)
            ? item.referenceNumber!
            : '-';
      case 4:
        return item.description;
      case 5:
        return item.debit > 0 ? _formatNumber(item.debit) : '-';
      case 6:
        return item.credit > 0 ? _formatNumber(item.credit) : '-';
      case 7:
        return _formatNumber(item.runningBalance);
      default:
        return '';
    }
  }

  Color _getTextColor(int col, LedgerItemModel item) {
    if (col == 5 && item.debit > 0) return Colors.cyanAccent;
    if (col == 6 && item.credit > 0) return Colors.amberAccent;
    if (col == 7) {
      return item.runningBalance >= 0 ? Colors.white : Colors.redAccent;
    }
    return Colors.white70;
  }

  String _formatNumber(int val) {
    final formatter = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    return val.toString().replaceAllMapped(formatter, (Match m) => '${m[1]}.');
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:myfinance/controllers/AuditLogController.dart';

class AuditAccountingScreen extends StatelessWidget {
  const AuditAccountingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AuditLogController ctrl = Get.put(AuditLogController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    const double minLebarTabel = 1000;

    final double lebarAktif = (lebarLayar - 32) > minLebarTabel
        ? (lebarLayar - 32)
        : minLebarTabel;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Audit Trail Log Keuangan & Akuntansi',
            style: TextStyle(
              color: Color.fromARGB(248, 243, 239, 239),
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: const Color.fromARGB(255, 71, 71, 73),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              tooltip: 'Segarkan Log',
              onPressed: () => ctrl.loadAuditLogs(),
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
              _buildFilterBar(ctrl),
              const SizedBox(height: 12),

              // Table Content
              Expanded(
                child: Obx(() {
                  if (ctrl.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (ctrl.logList.isEmpty) {
                    return const Center(
                      child: Text('Belum ada catatan audit trail', style: TextStyle(color: Colors.white54)),
                    );
                  }

                  return _buildLogTable(ctrl, lebarAktif);
                }),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildFilterBar(AuditLogController ctrl) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF25252D),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Text(
                'Total: ${ctrl.logList.length} aktivitas',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(width: 16),
              Obx(
                () => DropdownButton<String>(
                  value: ctrl.selectedModule.value,
                  dropdownColor: const Color(0xFF2C2C34),
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  underline: const SizedBox(),
                  items: const [
                    DropdownMenuItem(value: 'SEMUA', child: Text('Semua Modul')),
                    DropdownMenuItem(value: 'JOURNAL', child: Text('Jurnal Umum')),
                    DropdownMenuItem(value: 'CASH_RECEIPT', child: Text('Penerimaan Kas')),
                    DropdownMenuItem(value: 'CASH_PAYMENT', child: Text('Pengeluaran Kas')),
                    DropdownMenuItem(value: 'BANK_TRANSFER', child: Text('Transfer Bank')),
                    DropdownMenuItem(value: 'CLOSING_PERIOD', child: Text('Tutup Buku')),
                  ],
                  onChanged: (val) {
                    if (val != null) {
                      ctrl.selectedModule.value = val;
                      ctrl.loadAuditLogs();
                    }
                  },
                ),
              ),
            ],
          ),
          SizedBox(
            width: 300,
            height: 40,
            child: TextField(
              onChanged: (val) {
                ctrl.searchQuery.value = val;
                ctrl.loadAuditLogs();
              },
              style: const TextStyle(color: Colors.white, fontSize: 13),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF1E1E24),
                hintText: 'Cari Dokumen / User / Aktivitas...',
                hintStyle: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.5)),
                prefixIcon: const Icon(Icons.search, size: 16, color: Colors.white54),
                contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogTable(AuditLogController ctrl, double lebarAktif) {
    final List<String> columns = [
      'Waktu & Tanggal',
      'User',
      'Modul',
      'Aktivitas',
      'No. Dokumen',
      'Keterangan / Alasan',
      'Perubahan Data',
    ];

    final List<double> columnWeights = [
      0.15, // Waktu
      0.09, // User
      0.11, // Modul
      0.13, // Aktivitas
      0.14, // No Dokumen
      0.19, // Keterangan
      0.19, // Perubahan
    ];

    final rowCount = ctrl.logList.length + 1;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF25252D),
        borderRadius: BorderRadius.circular(10),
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
          return TableSpan(extent: FixedTableSpanExtent(width < 80 ? 80 : width));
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
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.white24, width: 1.5),
                    right: BorderSide(color: Colors.white10, width: 0.5),
                  ),
                ),
                child: Text(
                  columns[col],
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            );
          }

          final item = ctrl.logList[vicinity.row - 1];
          final text = _getCellText(item, col);

          return TableViewCell(
            child: Container(
              alignment: Alignment.centerLeft,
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
                  color: _getTextColor(col),
                  fontSize: 12.5,
                  fontFamily: (col == 0 || col == 4) ? 'monospace' : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          );
        },
      ),
    );
  }

  String _getCellText(AuditLogItem item, int col) {
    switch (col) {
      case 0:
        return item.timestamp.replaceFirst('T', ' ').split('.').first;
      case 1:
        return item.userId;
      case 2:
        return item.module;
      case 3:
        return item.activity;
      case 4:
        return item.documentNumber ?? '-';
      case 5:
        return item.reason ?? '-';
      case 6:
        return '${item.beforeData ?? '-'} ➜ ${item.afterData ?? '-'}';
      default:
        return '';
    }
  }

  Color _getTextColor(int col) {
    if (col == 0) return Colors.white54;
    if (col == 1) return Colors.amberAccent;
    if (col == 2) return Colors.cyanAccent;
    if (col == 3) return Colors.lightGreenAccent;
    if (col == 4) return Colors.white;
    return Colors.white70;
  }
}

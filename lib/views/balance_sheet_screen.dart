import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/controllers/BalanceSheetController.dart';
import 'package:myfinance/repository/ReportRepository.dart';

class BalanceSheetScreen extends StatelessWidget {
  const BalanceSheetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final BalanceSheetController ctrl = Get.put(BalanceSheetController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    final bool isWide = lebarLayar > 900;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Laporan Posisi Keuangan / Neraca (Balance Sheet)',
            style: TextStyle(
              color: Color.fromARGB(248, 243, 239, 239),
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: const Color.fromARGB(255, 71, 71, 73),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              tooltip: 'Segarkan Laporan',
              onPressed: () => ctrl.loadReport(),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Filter & Balance Badge Bar
              _buildFilterBar(context, ctrl),
              const SizedBox(height: 14),

              // Document Content
              Expanded(
                child: Obx(() {
                  if (ctrl.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final data = ctrl.reportData.value;
                  if (data == null) {
                    return const Center(child: Text('Data tidak tersedia', style: TextStyle(color: Colors.white54)));
                  }

                  return _buildBalanceSheetDocument(ctrl, data, isWide);
                }),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildFilterBar(BuildContext context, BalanceSheetController ctrl) {
    return Container(
      padding: const EdgeInsets.all(14),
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
              SizedBox(
                width: 180,
                child: TextField(
                  controller: ctrl.asOfDateController,
                  readOnly: true,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                    labelText: 'Posisi Per Tanggal',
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
                      initial = DateFormat('yyyy-MM-dd').parse(ctrl.asOfDateController.text);
                    } catch (_) {}
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: initial,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                    );
                    if (picked != null) {
                      ctrl.asOfDateController.text = DateFormat('yyyy-MM-dd').format(picked);
                      ctrl.loadReport();
                    }
                  },
                ),
              ),
              const SizedBox(width: 14),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => ctrl.loadReport(),
                icon: const Icon(Icons.search, size: 18),
                label: const Text('Tampilkan', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          Obx(() {
            final data = ctrl.reportData.value;
            if (data == null) return const SizedBox.shrink();
            final isBalanced = data.isBalanced;

            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: isBalanced ? Colors.green.withValues(alpha: 0.15) : Colors.red.withValues(alpha: 0.15),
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
                    isBalanced ? 'NERACA SEIMBANG' : 'TIDAK SEIMBANG',
                    style: TextStyle(
                      color: isBalanced ? Colors.lightGreenAccent : Colors.redAccent,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildBalanceSheetDocument(BalanceSheetController ctrl, BalanceSheetData data, bool isWide) {
    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // SISI KIRI: ASET
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF25252D),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: ListView(
                children: [
                  _buildSideHeader('A S E T (AKTIVA)'),
                  const SizedBox(height: 12),
                  _buildSection(data.currentAssets, ctrl),
                  const SizedBox(height: 16),
                  _buildSection(data.fixedAssets, ctrl),
                  const SizedBox(height: 24),
                  _buildTotalGrandRow('TOTAL ASET', ctrl.formatRupiah(data.totalAssets), Colors.cyanAccent),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),

          // SISI KANAN: LIABILITAS & EKUITAS
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFF25252D),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white12),
              ),
              child: ListView(
                children: [
                  _buildSideHeader('LIABILITAS & EKUITAS (PASIVA)'),
                  const SizedBox(height: 12),
                  _buildSection(data.shortTermLiabilities, ctrl),
                  const SizedBox(height: 16),
                  _buildSection(data.longTermLiabilities, ctrl),
                  _buildSubtotalRow('Total Liabilitas', ctrl.formatRupiah(data.totalLiabilities), Colors.orangeAccent),
                  const SizedBox(height: 20),
                  _buildSection(data.equity, ctrl),
                  _buildSubtotalRow('Total Ekuitas', ctrl.formatRupiah(data.totalEquity), Colors.amberAccent),
                  const SizedBox(height: 24),
                  _buildTotalGrandRow('TOTAL LIABILITAS & EKUITAS', ctrl.formatRupiah(data.totalLiabilitiesAndEquity), Colors.lightGreenAccent),
                ],
              ),
            ),
          ),
        ],
      );
    } else {
      // Single Column scrollable
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF25252D),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white12),
        ),
        child: ListView(
          children: [
            _buildSideHeader('A S E T'),
            const SizedBox(height: 8),
            _buildSection(data.currentAssets, ctrl),
            const SizedBox(height: 12),
            _buildSection(data.fixedAssets, ctrl),
            _buildTotalGrandRow('TOTAL ASET', ctrl.formatRupiah(data.totalAssets), Colors.cyanAccent),
            const Divider(color: Colors.white24, height: 36),
            _buildSideHeader('LIABILITAS & EKUITAS'),
            const SizedBox(height: 8),
            _buildSection(data.shortTermLiabilities, ctrl),
            const SizedBox(height: 12),
            _buildSection(data.longTermLiabilities, ctrl),
            _buildSubtotalRow('Total Liabilitas', ctrl.formatRupiah(data.totalLiabilities), Colors.orangeAccent),
            const SizedBox(height: 16),
            _buildSection(data.equity, ctrl),
            _buildSubtotalRow('Total Ekuitas', ctrl.formatRupiah(data.totalEquity), Colors.amberAccent),
            const SizedBox(height: 16),
            _buildTotalGrandRow('TOTAL LIABILITAS & EKUITAS', ctrl.formatRupiah(data.totalLiabilitiesAndEquity), Colors.lightGreenAccent),
          ],
        ),
      );
    }
  }

  Widget _buildSideHeader(String title) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C34),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        title,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15, letterSpacing: 1.1),
      ),
    );
  }

  Widget _buildSection(BalanceSheetSection section, BalanceSheetController ctrl) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(section.title, style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontSize: 13.5)),
        const SizedBox(height: 6),
        if (section.items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text('Tidak ada akun', style: TextStyle(color: Colors.white38, fontStyle: FontStyle.italic, fontSize: 12)),
          )
        else
          ...section.items.map((it) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3.5, horizontal: 12),
              child: Row(
                children: [
                  Text(it.code, style: const TextStyle(color: Colors.white38, fontFamily: 'monospace', fontSize: 12)),
                  const SizedBox(width: 10),
                  Expanded(child: Text(it.name, style: const TextStyle(color: Colors.white70, fontSize: 12.5))),
                  Text(ctrl.formatRupiah(it.amount), style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 12.5)),
                ],
              ),
            );
          }),
        _buildSubtotalRow('Subtotal ${section.title}', ctrl.formatRupiah(section.total), Colors.white),
      ],
    );
  }

  Widget _buildSubtotalRow(String title, String amount, Color color) {
    return Container(
      margin: const EdgeInsets.only(top: 4, left: 12),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white24, width: 0.8)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white60, fontWeight: FontWeight.w600, fontSize: 12.5)),
          Text(amount, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildTotalGrandRow(String title, String amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF232838),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          Text(
            amount,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 16),
          ),
        ],
      ),
    );
  }
}

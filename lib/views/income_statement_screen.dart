import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/controllers/IncomeStatementController.dart';
import 'package:myfinance/repository/ReportRepository.dart';

class IncomeStatementScreen extends StatelessWidget {
  const IncomeStatementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final IncomeStatementController ctrl = Get.put(IncomeStatementController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Laporan Laba Rugi (Income Statement)',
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
              // Filter Toolbar
              _buildFilterBar(context, ctrl),
              const SizedBox(height: 14),

              // KPI Summary Banner
              Obx(() => _buildSummaryKpis(ctrl)),
              const SizedBox(height: 14),

              // Report Statement Document Card
              Expanded(
                child: Obx(() {
                  if (ctrl.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final data = ctrl.reportData.value;
                  if (data == null) {
                    return const Center(child: Text('Data tidak tersedia', style: TextStyle(color: Colors.white54)));
                  }

                  return _buildStatementDocument(ctrl, data);
                }),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildFilterBar(BuildContext context, IncomeStatementController ctrl) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF25252D),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white10),
      ),
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Tanggal Mulai
          SizedBox(
            width: 170,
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
                  ctrl.loadReport();
                }
              },
            ),
          ),

          // Tanggal Selesai
          SizedBox(
            width: 170,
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
                  ctrl.loadReport();
                }
              },
            ),
          ),

          Padding(
            padding: const EdgeInsets.only(top: 2.0),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => ctrl.loadReport(),
              icon: const Icon(Icons.search, size: 18),
              label: const Text('Tampilkan Laporan', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryKpis(IncomeStatementController ctrl) {
    final data = ctrl.reportData.value;
    if (data == null) return const SizedBox.shrink();

    final isProfit = data.netProfit >= 0;

    return Row(
      children: [
        _buildKpiCard('Total Pendapatan', ctrl.formatRupiah(data.totalRevenue), Colors.cyanAccent),
        const SizedBox(width: 12),
        _buildKpiCard('Total HPP', ctrl.formatRupiah(data.totalCogs), Colors.amberAccent),
        const SizedBox(width: 12),
        _buildKpiCard('Laba Kotor', ctrl.formatRupiah(data.grossProfit), Colors.lightBlueAccent),
        const SizedBox(width: 12),
        _buildKpiCard('Total Beban Operasi', ctrl.formatRupiah(data.totalOperationalExpenses), Colors.orangeAccent),
        const SizedBox(width: 12),
        _buildKpiCard(
          isProfit ? 'Laba Bersih' : 'Rugi Bersih',
          ctrl.formatRupiah(data.netProfit.abs()),
          isProfit ? Colors.lightGreenAccent : Colors.redAccent,
          isHighlight: true,
        ),
      ],
    );
  }

  Widget _buildKpiCard(String title, String amount, Color color, {bool isHighlight = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF25252D),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isHighlight ? color.withValues(alpha: 0.6) : Colors.white10,
            width: isHighlight ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
            const SizedBox(height: 4),
            Text(
              amount,
              style: TextStyle(
                color: color,
                fontSize: isHighlight ? 16 : 14,
                fontWeight: FontWeight.bold,
                fontFamily: 'monospace',
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatementDocument(IncomeStatementController ctrl, IncomeStatementData data) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF25252D),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white12),
      ),
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          // Header Dokumen
          Center(
            child: Column(
              children: [
                const Text(
                  'LAPORAN LABA RUGI',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                ),
                const SizedBox(height: 4),
                Text(
                  'Periode: ${data.startDate} s/d ${data.endDate}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                const Text(
                  '(Standar: SAK EMKM - Dinyatakan dalam Rupiah)',
                  style: TextStyle(color: Colors.white38, fontSize: 11, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24, height: 32),

          // 1. PENDAPATAN
          _buildSectionHeader('1. PENDAPATAN OPERASIONAL'),
          ...data.revenues.map((item) => _buildRowItem(item.code, item.name, ctrl.formatRupiah(item.amount))),
          _buildSubtotalRow('Total Pendapatan Operasional', ctrl.formatRupiah(data.totalRevenue), Colors.cyanAccent),
          const SizedBox(height: 16),

          // 2. HPP
          _buildSectionHeader('2. HARGA POKOK PENJUALAN (HPP)'),
          if (data.cogs.isEmpty)
            _buildEmptyRow('Tidak ada transaksi HPP')
          else
            ...data.cogs.map((item) => _buildRowItem(item.code, item.name, ctrl.formatRupiah(item.amount))),
          _buildSubtotalRow('Total Harga Pokok Penjualan', ctrl.formatRupiah(data.totalCogs), Colors.amberAccent),
          const SizedBox(height: 16),

          // LABA KOTOR
          _buildSummaryHighlightRow('LABA KOTOR (GROSS PROFIT)', ctrl.formatRupiah(data.grossProfit), Colors.lightBlueAccent),
          const SizedBox(height: 20),

          // 3. BEBAN OPERASIONAL
          _buildSectionHeader('3. BEBAN OPERASIONAL'),
          if (data.operationalExpenses.isEmpty)
            _buildEmptyRow('Tidak ada beban operasional')
          else
            ...data.operationalExpenses.map((item) => _buildRowItem(item.code, item.name, ctrl.formatRupiah(item.amount))),
          _buildSubtotalRow('Total Beban Operasional', ctrl.formatRupiah(data.totalOperationalExpenses), Colors.orangeAccent),
          const SizedBox(height: 16),

          // LABA OPERASIONAL
          _buildSummaryHighlightRow('LABA OPERASIONAL', ctrl.formatRupiah(data.operatingProfit), Colors.cyanAccent),
          const SizedBox(height: 20),

          // 4. BEBAN LAIN-LAIN
          if (data.otherExpenses.isNotEmpty) ...[
            _buildSectionHeader('4. BEBAN LAIN-LAIN & NON-OPERASIONAL'),
            ...data.otherExpenses.map((item) => _buildRowItem(item.code, item.name, ctrl.formatRupiah(item.amount))),
            _buildSubtotalRow('Total Beban Lain-lain', ctrl.formatRupiah(data.totalOtherExpenses), Colors.orangeAccent),
            const SizedBox(height: 20),
          ],

          // LABA BERSIH
          _buildFinalNetProfitRow(
            data.netProfit >= 0 ? 'LABA BERSIH PERIODE BERJALAN' : 'RUGI BERSIH PERIODE BERJALAN',
            ctrl.formatRupiah(data.netProfit),
            data.netProfit >= 0 ? Colors.lightGreenAccent : Colors.redAccent,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 8.0, bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
      ),
    );
  }

  Widget _buildRowItem(String code, String name, String amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 16.0),
      child: Row(
        children: [
          Text(code, style: const TextStyle(color: Colors.white38, fontFamily: 'monospace', fontSize: 12.5)),
          const SizedBox(width: 12),
          Expanded(child: Text(name, style: const TextStyle(color: Colors.white70, fontSize: 13))),
          Text(amount, style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildEmptyRow(String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 16.0),
      child: Text(message, style: const TextStyle(color: Colors.white38, fontStyle: FontStyle.italic, fontSize: 12.5)),
    );
  }

  Widget _buildSubtotalRow(String title, String amount, Color color) {
    return Container(
      margin: const EdgeInsets.only(top: 6, left: 16, right: 0),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white24, width: 0.8)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          Text(amount, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13.5)),
        ],
      ),
    );
  }

  Widget _buildSummaryHighlightRow(String title, String amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C34),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.5)),
          Text(amount, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 15)),
        ],
      ),
    );
  }

  Widget _buildFinalNetProfitRow(String title, String amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF232838),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
          Text(
            amount,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 18),
          ),
        ],
      ),
    );
  }
}

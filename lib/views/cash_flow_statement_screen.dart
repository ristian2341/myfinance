import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/controllers/CashFlowStatementController.dart';
import 'package:myfinance/repository/ReportRepository.dart';

class CashFlowStatementScreen extends StatelessWidget {
  const CashFlowStatementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final CashFlowStatementController ctrl = Get.put(CashFlowStatementController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Laporan Arus Kas (Cash Flow Statement)',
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

  Widget _buildFilterBar(BuildContext context, CashFlowStatementController ctrl) {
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

  Widget _buildSummaryKpis(CashFlowStatementController ctrl) {
    final data = ctrl.reportData.value;
    if (data == null) return const SizedBox.shrink();

    return Row(
      children: [
        _buildKpiCard('Saldo Kas Awal', ctrl.formatRupiah(data.openingCashBalance), Colors.blueGrey[200]!),
        const SizedBox(width: 12),
        _buildKpiCard('Aktivitas Operasi', ctrl.formatRupiah(data.operatingActivity.netAmount), Colors.cyanAccent),
        const SizedBox(width: 12),
        _buildKpiCard('Aktivitas Investasi', ctrl.formatRupiah(data.investingActivity.netAmount), Colors.amberAccent),
        const SizedBox(width: 12),
        _buildKpiCard('Aktivitas Pendanaan', ctrl.formatRupiah(data.financingActivity.netAmount), Colors.lightBlueAccent),
        const SizedBox(width: 12),
        _buildKpiCard(
          'Saldo Kas Akhir',
          ctrl.formatRupiah(data.endingCashBalance),
          Colors.lightGreenAccent,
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

  Widget _buildStatementDocument(CashFlowStatementController ctrl, CashFlowData data) {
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
                  'LAPORAN ARUS KAS',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.1),
                ),
                const SizedBox(height: 4),
                Text(
                  'Periode: ${data.startDate} s/d ${data.endDate}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 6),
                const Text(
                  '(Metode Langsung / Tidak Langsung SAK EMKM - Dalam Rupiah)',
                  style: TextStyle(color: Colors.white38, fontSize: 11, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          const Divider(color: Colors.white24, height: 32),

          // 1. AKTIVITAS OPERASI
          _buildActivitySection(data.operatingActivity, ctrl, Colors.cyanAccent),
          const SizedBox(height: 20),

          // 2. AKTIVITAS INVESTASI
          _buildActivitySection(data.investingActivity, ctrl, Colors.amberAccent),
          const SizedBox(height: 20),

          // 3. AKTIVITAS PENDANAAN
          _buildActivitySection(data.financingActivity, ctrl, Colors.lightBlueAccent),
          const SizedBox(height: 24),

          // REKONSILIASI SALDO KAS
          _buildSummaryHighlightRow('KENAIKAN / (PENURUNAN) BERSIH KAS', ctrl.formatRupiah(data.netCashChange), Colors.white),
          const SizedBox(height: 8),
          _buildSummaryHighlightRow('SALDO KAS & SETARA KAS AWAL PERIODE', ctrl.formatRupiah(data.openingCashBalance), Colors.blueGrey[200]!),
          const SizedBox(height: 12),
          _buildFinalCashRow('SALDO KAS & SETARA KAS AKHIR PERIODE', ctrl.formatRupiah(data.endingCashBalance), Colors.lightGreenAccent),
        ],
      ),
    );
  }

  Widget _buildActivitySection(CashFlowActivity activity, CashFlowStatementController ctrl, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          activity.title.toUpperCase(),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        if (activity.items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Text('Tidak ada aktivitas pada periode ini', style: TextStyle(color: Colors.white38, fontStyle: FontStyle.italic, fontSize: 12.5)),
          )
        else
          ...activity.items.map((it) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 16.0),
              child: Row(
                children: [
                  Text(it.code, style: const TextStyle(color: Colors.white38, fontFamily: 'monospace', fontSize: 12.5)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(it.name, style: const TextStyle(color: Colors.white70, fontSize: 13))),
                  Text(ctrl.formatRupiah(it.amount), style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontSize: 13)),
                ],
              ),
            );
          }),
        Container(
          margin: const EdgeInsets.only(top: 6, left: 16),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Colors.white24, width: 0.8)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Arus Kas Bersih ${activity.title}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
              Text(ctrl.formatRupiah(activity.netAmount), style: TextStyle(color: color, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13.5)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryHighlightRow(String title, String amount, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF2C2C34),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          Text(amount, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 14)),
        ],
      ),
    );
  }

  Widget _buildFinalCashRow(String title, String amount, Color color) {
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
          Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
          Text(
            amount,
            style: TextStyle(color: color, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 18),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:myfinance/controllers/AccountingDashboardController.dart';
import 'package:myfinance/controllers/HomeController.dart';

class AccountingDashboardScreen extends StatelessWidget {
  const AccountingDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final AccountingDashboardController ctrl = Get.put(AccountingDashboardController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Dashboard Accounting',
            style: TextStyle(
              color: Color.fromARGB(248, 243, 239, 239),
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: const Color.fromARGB(255, 71, 71, 73),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Colors.white),
              tooltip: 'Segarkan Dashboard',
              onPressed: () => ctrl.loadDashboard(),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Obx(() {
          if (ctrl.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top KPI Cards
                Row(
                  children: [
                    _buildKpiCard(
                      'Total Aset',
                      ctrl.formatRupiah(ctrl.totalAssets.value),
                      Icons.account_balance,
                      Colors.cyanAccent,
                    ),
                    const SizedBox(width: 14),
                    _buildKpiCard(
                      'Pendapatan Tahun Ini',
                      ctrl.formatRupiah(ctrl.totalRevenue.value),
                      Icons.trending_up,
                      Colors.lightGreenAccent,
                    ),
                    const SizedBox(width: 14),
                    _buildKpiCard(
                      'Beban & HPP Tahun Ini',
                      ctrl.formatRupiah(ctrl.totalExpense.value),
                      Icons.trending_down,
                      Colors.orangeAccent,
                    ),
                    const SizedBox(width: 14),
                    _buildKpiCard(
                      ctrl.netProfit.value >= 0 ? 'Laba Bersih' : 'Rugi Bersih',
                      ctrl.formatRupiah(ctrl.netProfit.value.abs()),
                      Icons.monetization_on,
                      ctrl.netProfit.value >= 0 ? Colors.greenAccent : Colors.redAccent,
                      isHighlight: true,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Quick Navigation Shortcuts
                const Text(
                  'Akses Cepat Modul Akuntansi',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _buildQuickAction(context, 'Jurnal Umum', Icons.edit_note, 'general_journal_screen.dart'),
                    _buildQuickAction(context, 'Buku Besar', Icons.menu_book, 'general_ledger_screen.dart'),
                    _buildQuickAction(context, 'Neraca Saldo', Icons.balance, 'trial_balance_screen.dart'),
                    _buildQuickAction(context, 'Laba Rugi', Icons.pie_chart, 'income_statement_screen.dart'),
                    _buildQuickAction(context, 'Neraca', Icons.assessment, 'balance_sheet_screen.dart'),
                    _buildQuickAction(context, 'Arus Kas', Icons.swap_horiz, 'cash_flow_statement_screen.dart'),
                    _buildQuickAction(context, 'Tutup Buku', Icons.lock_clock, 'closing_period_screen.dart'),
                    _buildQuickAction(context, 'Audit Log', Icons.history, 'audit_accounting_screen.dart'),
                  ],
                ),
                const SizedBox(height: 24),

                // Recent Journals Section
                Container(
                  padding: const EdgeInsets.all(18),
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
                          const Text(
                            'Transaksi Jurnal Terbaru',
                            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            'Total Jurnal Posted: ${ctrl.totalJournalsCount.value} | Draft: ${ctrl.draftJournalsCount.value}',
                            style: const TextStyle(color: Colors.white54, fontSize: 12.5),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (ctrl.recentJournals.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24.0),
                          child: Center(
                            child: Text('Belum ada transaksi jurnal', style: TextStyle(color: Colors.white38)),
                          ),
                        )
                      else
                        ...ctrl.recentJournals.map((j) {
                          final isPosted = (j['status'] as String? ?? '') == 'POSTED';
                          final debit = j['total_debit'] as int? ?? 0;

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              color: const Color(0xFF1E1E24),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.white10),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  j['journal_number'] as String? ?? '-',
                                  style: const TextStyle(color: Colors.cyanAccent, fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                const SizedBox(width: 14),
                                Text(
                                  j['journal_date'] as String? ?? '-',
                                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    j['description'] as String? ?? '-',
                                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  ctrl.formatRupiah(debit),
                                  style: const TextStyle(color: Colors.white, fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                const SizedBox(width: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: isPosted ? Colors.green.withValues(alpha: 0.2) : Colors.amber.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    j['status'] as String? ?? '',
                                    style: TextStyle(
                                      color: isPosted ? Colors.lightGreenAccent : Colors.amberAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
      );
  }

  Widget _buildKpiCard(String title, String amount, IconData icon, Color color, {bool isHighlight = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF25252D),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isHighlight ? color.withValues(alpha: 0.7) : Colors.white10,
            width: isHighlight ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: Colors.grey[400], fontSize: 12.5)),
                  const SizedBox(height: 4),
                  Text(
                    amount,
                    style: TextStyle(
                      color: color,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'monospace',
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(BuildContext context, String label, IconData icon, String url) {
    return InkWell(
      onTap: () {
        final homeCtrl = Get.find<HomeController>();
        homeCtrl.openNewTab(label, url);
      },
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF25252D),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.indigoAccent, size: 20),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

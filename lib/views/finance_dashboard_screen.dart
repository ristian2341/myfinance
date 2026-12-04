import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:myfinance/controllers/FinanceDashboardController.dart';
import 'package:myfinance/controllers/HomeController.dart';

class FinanceDashboardScreen extends StatelessWidget {
  const FinanceDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final FinanceDashboardController ctrl = Get.put(FinanceDashboardController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Dashboard Finance (Keuangan)',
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
                      'Total Saldo Kas & Bank',
                      ctrl.formatRupiah(ctrl.totalCashBalance.value),
                      Icons.account_balance_wallet,
                      Colors.cyanAccent,
                      isHighlight: true,
                    ),
                    const SizedBox(width: 14),
                    _buildKpiCard(
                      'Penerimaan Bulan Ini',
                      ctrl.formatRupiah(ctrl.monthlyReceipts.value),
                      Icons.arrow_downward,
                      Colors.greenAccent,
                    ),
                    const SizedBox(width: 14),
                    _buildKpiCard(
                      'Pengeluaran Bulan Ini',
                      ctrl.formatRupiah(ctrl.monthlyPayments.value),
                      Icons.arrow_upward,
                      Colors.orangeAccent,
                    ),
                    const SizedBox(width: 14),
                    _buildKpiCard(
                      ctrl.netMonthlyFlow.value >= 0 ? 'Net Cash Inflow' : 'Net Cash Outflow',
                      ctrl.formatRupiah(ctrl.netMonthlyFlow.value.abs()),
                      Icons.swap_vert,
                      ctrl.netMonthlyFlow.value >= 0 ? Colors.lightGreenAccent : Colors.redAccent,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Quick Navigation Shortcuts
                const Text(
                  'Akses Cepat Modul Keuangan',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _buildQuickAction(context, 'Penerimaan Kas/Bank', Icons.input, 'cash_receipt_screen.dart'),
                    _buildQuickAction(context, 'Pengeluaran Kas/Bank', Icons.output, 'cash_payment_screen.dart'),
                    _buildQuickAction(context, 'Transfer Kas/Bank', Icons.sync_alt, 'bank_transfer_screen.dart'),
                    _buildQuickAction(context, 'Buku Kas & Bank', Icons.menu_book, 'cash_bank_book_screen.dart'),
                    _buildQuickAction(context, 'Master Arus Kas', Icons.account_tree, 'master_cash_flow_screen.dart'),
                  ],
                ),
                const SizedBox(height: 24),

                // Account Balances Section
                const Text(
                  'Saldo Per Rekening Kas & Bank',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 14,
                  runSpacing: 14,
                  children: ctrl.accountBalances.map((acc) {
                    final bal = acc['current_balance'] as int? ?? 0;
                    return Container(
                      width: 280,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF25252D),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.teal.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                acc['code'] as String? ?? '',
                                style: const TextStyle(color: Colors.cyanAccent, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.teal.withValues(alpha: 0.2),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  acc['bank_name'] as String? ?? 'KAS',
                                  style: const TextStyle(color: Colors.tealAccent, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            acc['name'] as String? ?? '',
                            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'No: ${acc['account_number'] ?? '-'}',
                            style: const TextStyle(color: Colors.white38, fontSize: 12),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            ctrl.formatRupiah(bal),
                            style: const TextStyle(
                              color: Colors.lightGreenAccent,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 24),

                // Recent Transactions Section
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
                      const Text(
                        'Mutasi Kas & Bank Terbaru',
                        style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 14),
                      if (ctrl.recentTransactions.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(24.0),
                          child: Center(
                            child: Text('Belum ada mutasi transaksi kas/bank', style: TextStyle(color: Colors.white38)),
                          ),
                        )
                      else
                        ...ctrl.recentTransactions.map((tx) {
                          final isMasuk = tx['direction'] == 'MASUK';
                          final amount = tx['total_amount'] as int? ?? 0;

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
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isMasuk ? Colors.green.withValues(alpha: 0.2) : Colors.orange.withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: isMasuk ? Colors.green : Colors.orange),
                                  ),
                                  child: Text(
                                    isMasuk ? 'KAS MASUK' : 'KAS KELUAR',
                                    style: TextStyle(
                                      color: isMasuk ? Colors.lightGreenAccent : Colors.orangeAccent,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Text(
                                  tx['doc_no'] as String? ?? '-',
                                  style: const TextStyle(color: Colors.cyanAccent, fontFamily: 'monospace', fontWeight: FontWeight.bold, fontSize: 13),
                                ),
                                const SizedBox(width: 12),
                                Text(
                                  tx['doc_date'] as String? ?? '-',
                                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Text(
                                    tx['party'] as String? ?? '-',
                                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Text(
                                  (isMasuk ? '+ ' : '- ') + ctrl.formatRupiah(amount),
                                  style: TextStyle(
                                    color: isMasuk ? Colors.lightGreenAccent : Colors.orangeAccent,
                                    fontFamily: 'monospace',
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
            Icon(icon, color: Colors.tealAccent, size: 20),
            const SizedBox(width: 8),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

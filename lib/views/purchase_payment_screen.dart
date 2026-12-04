import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/controllers/PurchasePaymentController.dart';

class PurchasePaymentScreen extends StatelessWidget {
  const PurchasePaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(PurchasePaymentController());
    final fmt = NumberFormat('#,###', 'id_ID');

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? 'Input Pembayaran Pembelian (Auto Jurnal)'
                : 'Pembayaran Pembelian',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 71, 71, 73),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Obx(() {
              if (ctrl.isFormMode.value) {
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[700],
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => ctrl.isFormMode.value = false,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Batal'),
                );
              }
              return ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
                onPressed: () => ctrl.bukaFormTambah(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Bayar Pembelian'),
              );
            }),
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isFormMode.value) {
          return _buildForm(ctrl, fmt);
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Cari No. Pembayaran / No. PO Receipt / Supplier...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  prefixIcon: const Icon(Icons.search, color: Colors.white54),
                  filled: true,
                  fillColor: const Color(0xFF2B2B36),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  isDense: true,
                ),
                onChanged: (v) {
                  ctrl.searchQuery.value = v;
                  ctrl.loadData();
                },
              ),
            ),
            Expanded(child: _buildList(ctrl, fmt)),
          ],
        );
      }),
    );
  }

  Widget _buildList(PurchasePaymentController ctrl, NumberFormat fmt) {
    if (ctrl.isLoading.value) {
      return const Center(child: CircularProgressIndicator());
    }
    if (ctrl.paymentList.isEmpty) {
      return const Center(
        child: Text('Belum ada riwayat Pembayaran Pembelian', style: TextStyle(color: Colors.white70)),
      );
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: const Color(0xFF2B2B36),
          borderRadius: BorderRadius.circular(10),
        ),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(const Color(0xFF353545)),
            columns: const [
              DataColumn(label: Text('No. Pembayaran', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Tanggal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('No. PO Receipt', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Supplier', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Sumber Kas/Bank', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Metode', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Jumlah Bayar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('No. Jurnal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            ],
            rows: ctrl.paymentList.map((p) {
              return DataRow(
                cells: [
                  DataCell(Text(p.paymentNumber, style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w600))),
                  DataCell(Text(p.paymentDate, style: const TextStyle(color: Colors.white))),
                  DataCell(Text(p.receiptNumber, style: const TextStyle(color: Colors.cyanAccent))),
                  DataCell(Text(p.supplierName ?? '-', style: const TextStyle(color: Colors.white))),
                  DataCell(Text(p.cashBankName ?? '-', style: const TextStyle(color: Colors.white))),
                  DataCell(Text(p.paymentMethod, style: const TextStyle(color: Colors.white70))),
                  DataCell(Text('Rp ${fmt.format(p.amount)}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
                  DataCell(Text(p.journalNumber ?? '-', style: const TextStyle(color: Colors.lightGreenAccent))),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(PurchasePaymentController ctrl, NumberFormat fmt) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 750),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF2B2B36),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: _field(ctrl.paymentNumberController, 'No. Pembayaran *')),
                  const SizedBox(width: 12),
                  Expanded(child: _field(ctrl.paymentDateController, 'Tanggal Pembayaran *')),
                ],
              ),
              const SizedBox(height: 14),
              Obx(
                () => DropdownButtonFormField<int>(
                  value: ctrl.selectedReceiptId.value,
                  dropdownColor: const Color(0xFF2B2B36),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Lawan Nomor PO Receipt (Yang Belum Lunas) *',
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF1E1E24),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  items: ctrl.unpaidReceipts
                      .map((r) => DropdownMenuItem<int>(
                            value: r.id,
                            child: Text(
                              '${r.receiptNumber} | ${r.supplierName} | Sisa: Rp ${fmt.format(r.remainingAmount)}',
                            ),
                          ))
                      .toList(),
                  onChanged: (val) => ctrl.onSelectReceipt(val),
                ),
              ),
              const SizedBox(height: 14),
              Obx(() {
                final rec = ctrl.selectedReceipt.value;
                if (rec == null) return const SizedBox.shrink();
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 14),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.indigo.withOpacity(0.18),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.indigoAccent.withOpacity(0.4)),
                  ),
                  child: Text(
                    'Supplier: ${rec.supplierName}  •  Total Tagihan: Rp ${fmt.format(rec.totalAmount)}  •  Sudah Dibayar: Rp ${fmt.format(rec.paidAmount)}  •  Sisa: Rp ${fmt.format(rec.remainingAmount)}',
                    style: const TextStyle(color: Colors.cyanAccent, fontSize: 13),
                  ),
                );
              }),
              Obx(
                () => DropdownButtonFormField<int>(
                  value: ctrl.selectedCashBankId.value,
                  dropdownColor: const Color(0xFF2B2B36),
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Ambil dari Akun Kas / Bank *',
                    labelStyle: const TextStyle(color: Colors.white70),
                    filled: true,
                    fillColor: const Color(0xFF1E1E24),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  items: ctrl.bankAccountsMap.entries
                      .map((e) => DropdownMenuItem<int>(
                            value: int.tryParse(e.key),
                            child: Text(e.value),
                          ))
                      .toList(),
                  onChanged: (val) => ctrl.selectedCashBankId.value = val,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Obx(
                      () => DropdownButtonFormField<String>(
                        value: ctrl.selectedPaymentMethod.value,
                        dropdownColor: const Color(0xFF2B2B36),
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Metode Pembayaran',
                          labelStyle: const TextStyle(color: Colors.white70),
                          filled: true,
                          fillColor: const Color(0xFF1E1E24),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        items: ['TRANSFER', 'CASH', 'GIRO']
                            .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) ctrl.selectedPaymentMethod.value = v;
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _field(
                      ctrl.amountController,
                      'Jumlah Bayar (Rp) *',
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(child: _field(ctrl.refNumberController, 'No. Referensi / Bukti Transfer')),
                  const SizedBox(width: 12),
                  Expanded(flex: 2, child: _field(ctrl.descController, 'Keterangan')),
                ],
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green[700],
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => ctrl.simpanDanPosting(),
                  icon: const Icon(Icons.check_circle),
                  label: const Text(
                    'Bayar & Langsung Catat ke Jurnal Accounting',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
    String label, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: c,
      keyboardType: keyboardType,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        filled: true,
        fillColor: const Color(0xFF1E1E24),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}

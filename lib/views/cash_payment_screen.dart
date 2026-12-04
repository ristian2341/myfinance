import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:two_dimensional_scrollables/two_dimensional_scrollables.dart';
import 'package:myfinance/controllers/CashPaymentController.dart';
import 'package:myfinance/models/PaymentModel.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class CashPaymentScreen extends StatelessWidget {
  const CashPaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final CashPaymentController ctrl = Get.put(CashPaymentController());
    final double lebarLayar = MediaQuery.of(context).size.width;
    const double minLebarTabel = 1100;

    final double lebarAktif = (lebarLayar - 32) > minLebarTabel
        ? (lebarLayar - 32)
        : minLebarTabel;

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? 'Input Pengeluaran Kas / Bank'
                : 'Pengeluaran Kas & Bank (Cash Payment)',
            style: const TextStyle(
              color: Color.fromARGB(248, 243, 239, 239),
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 71, 71, 73),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Obx(() {
              if (ctrl.isFormMode.value) {
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey[700],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => ctrl.isFormMode.value = false,
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text('Batal', style: TextStyle(fontWeight: FontWeight.bold)),
                );
              } else {
                return ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () => ctrl.bukaFormTambah(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Pengeluaran Baru', style: TextStyle(fontWeight: FontWeight.bold)),
                );
              }
            }),
          ),
        ],
      ),
      body: Obx(() {
        if (ctrl.isFormMode.value) {
          return _buildFormInput(context, ctrl);
        } else {
          return _buildTable(context, ctrl, lebarAktif, lebarLayar);
        }
      }),
    );
  }

  Widget _buildTable(
    BuildContext context,
    CashPaymentController ctrl,
    double lebarAktif,
    double lebarLayar,
  ) {
    final Map<String, double> allColumns = {
      'No. Pengeluaran': 0.16,
      'Tanggal': 0.10,
      'Tipe': 0.08,
      'Dibayarkan Kepada': 0.16,
      'Rekening Asal': 0.16,
      'Metode': 0.08,
      'Total (Rp)': 0.12,
      'Status': 0.08,
      'Aksi': 0.14,
    };

    final List<String> activeColumnNames = allColumns.keys
        .where((key) => ctrl.columnVisibility[key] ?? false)
        .toList();

    final double totalActivePercentage = activeColumnNames.fold(
      0.0,
      (sum, item) => sum + (allColumns[item] ?? 0.0),
    );

    final int columnCount = activeColumnNames.length;
    final int rowCount = ctrl.paymentList.length + 1;

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Filter Toolbar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Text(
                    'Total: ${ctrl.paymentList.length} transaksi',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(width: 14),
                  Obx(
                    () => DropdownButton<String>(
                      value: ctrl.selectedStatusFilter.value,
                      dropdownColor: const Color(0xFF2C2C34),
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      underline: const SizedBox(),
                      items: const [
                        DropdownMenuItem(value: 'SEMUA', child: Text('Semua Status')),
                        DropdownMenuItem(value: 'DRAFT', child: Text('Status DRAFT')),
                        DropdownMenuItem(value: 'POSTED', child: Text('Status POSTED')),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          ctrl.selectedStatusFilter.value = val;
                          ctrl.loadPayments();
                        }
                      },
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  SizedBox(
                    width: (lebarLayar * 0.35).clamp(200.0, 320.0),
                    height: 40,
                    child: TextField(
                      onChanged: (val) {
                        ctrl.searchQuery.value = val;
                        ctrl.loadPayments();
                      },
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: const Color(0xFF2C2C34),
                        hintText: 'Cari No. Pengeluaran / Penerima...',
                        hintStyle: TextStyle(
                          fontSize: 13,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                        prefixIcon: const Icon(Icons.search, size: 16, color: Colors.white54),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(Icons.refresh, color: Colors.white70),
                    tooltip: 'Segarkan Data',
                    onPressed: () => ctrl.loadPayments(),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // TableView
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF25252D),
                border: Border.all(color: const Color(0xFF3F3F4C)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: TableView.builder(
                verticalDetails: const ScrollableDetails.vertical(),
                horizontalDetails: const ScrollableDetails.horizontal(),
                pinnedRowCount: 1,
                columnCount: columnCount,
                rowCount: rowCount,
                columnBuilder: (int colIndex) {
                  final colName = activeColumnNames[colIndex];
                  final double p = (allColumns[colName] ?? 0.1) / totalActivePercentage;
                  return TableSpan(extent: FixedTableSpanExtent(lebarAktif * p));
                },
                rowBuilder: (int rowIndex) => TableSpan(
                  extent: FixedTableSpanExtent(rowIndex == 0 ? 42 : 46),
                ),
                cellBuilder: (BuildContext context, TableVicinity vicinity) {
                  final int r = vicinity.row;
                  final int c = vicinity.column;
                  final String colName = activeColumnNames[c];

                  // Header
                  if (r == 0) {
                    return TableViewCell(
                      child: Container(
                        decoration: const BoxDecoration(
                          color: Color(0xFF32323D),
                          border: Border(
                            bottom: BorderSide(color: Color(0xFF4F4F60), width: 1.5),
                            right: BorderSide(color: Color(0xFF3F3F4C), width: 0.5),
                          ),
                        ),
                        alignment: (colName == 'Total (Rp)')
                            ? Alignment.centerRight
                            : ((colName == 'Status' || colName == 'Aksi' || colName == 'Tipe' || colName == 'Tanggal' || colName == 'Metode')
                                ? Alignment.center
                                : Alignment.centerLeft),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          colName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }

                  // Data
                  final item = ctrl.paymentList[r - 1];
                  return TableViewCell(
                    child: Container(
                      decoration: BoxDecoration(
                        color: r % 2 == 0 ? const Color(0xFF2A2A35) : const Color(0xFF25252D),
                        border: const Border(
                          bottom: BorderSide(color: Color(0xFF3F3F4C), width: 0.5),
                          right: BorderSide(color: Color(0xFF3F3F4C), width: 0.5),
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      alignment: (colName == 'Total (Rp)')
                          ? Alignment.centerRight
                          : ((colName == 'Status' || colName == 'Aksi' || colName == 'Tipe' || colName == 'Tanggal' || colName == 'Metode')
                              ? Alignment.center
                              : Alignment.centerLeft),
                      child: _buildDataCell(context, ctrl, colName, item),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDataCell(
    BuildContext context,
    CashPaymentController ctrl,
    String colName,
    PaymentModel item,
  ) {
    switch (colName) {
      case 'No. Pengeluaran':
        return Text(
          item.paymentNumber,
          style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13),
        );
      case 'Tanggal':
        return Text(item.paymentDate, style: const TextStyle(color: Colors.white70, fontSize: 12.5));
      case 'Tipe':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.blueGrey.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(4),
          ),
          child: Text(item.paymentType, style: const TextStyle(color: Colors.white, fontSize: 11)),
        );
      case 'Dibayarkan Kepada':
        return Text(
          item.payeeName.isNotEmpty ? item.payeeName : '-',
          style: const TextStyle(color: Colors.white, fontSize: 13),
          overflow: TextOverflow.ellipsis,
        );
      case 'Rekening Asal':
        return Text(
          item.cashBankName ?? 'ID: ${item.cashBankId}',
          style: const TextStyle(color: Colors.white70, fontSize: 12.5),
          overflow: TextOverflow.ellipsis,
        );
      case 'Metode':
        return Text(item.paymentMethod, style: const TextStyle(color: Colors.white70, fontSize: 12));
      case 'Total (Rp)':
        return Text(
          ctrl.formatRupiah(item.totalAmount),
          style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontFamily: 'monospace', fontSize: 13),
        );
      case 'Status':
        final isPosted = item.status == 'POSTED';
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: isPosted ? Colors.green.withValues(alpha: 0.2) : Colors.amber.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: isPosted ? Colors.green : Colors.amber, width: 0.8),
          ),
          child: Text(
            item.status,
            style: TextStyle(
              color: isPosted ? Colors.lightGreenAccent : Colors.amberAccent,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        );
      case 'Aksi':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.visibility, color: Colors.cyanAccent, size: 18),
              tooltip: 'Lihat Rincian',
              onPressed: () => _tampilkanDetailModal(context, ctrl, item),
            ),
            if (item.status == 'DRAFT') ...[
              IconButton(
                icon: const Icon(Icons.check_circle_outline, color: Colors.lightGreenAccent, size: 18),
                tooltip: 'Posting ke Jurnal',
                onPressed: () => _konfirmasiPosting(context, ctrl, item),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                tooltip: 'Hapus Draft',
                onPressed: () => _konfirmasiHapus(context, ctrl, item),
              ),
            ],
          ],
        );
      default:
        return const SizedBox();
    }
  }

  Widget _buildFormInput(BuildContext context, CashPaymentController ctrl) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Form Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF25252D),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Informasi Pengeluaran',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 16,
                  runSpacing: 14,
                  children: [
                    SizedBox(
                      width: 220,
                      child: TextField(
                        controller: ctrl.paymentNumberController,
                        readOnly: true,
                        style: const TextStyle(color: Colors.cyanAccent, fontFamily: 'monospace', fontWeight: FontWeight.bold),
                        decoration: const InputDecoration(
                          labelText: 'No. Pengeluaran',
                          labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Color(0xFF1E1E24),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: TextField(
                        controller: ctrl.paymentDateController,
                        readOnly: true,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(
                          labelText: 'Tanggal',
                          labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Color(0xFF1E1E24),
                          suffixIcon: Icon(Icons.calendar_month, size: 18, color: Colors.white54),
                        ),
                        onTap: () async {
                          DateTime initial = DateTime.now();
                          try {
                            initial = DateFormat('yyyy-MM-dd').parse(ctrl.paymentDateController.text);
                          } catch (_) {}
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (picked != null) {
                            ctrl.paymentDateController.text = DateFormat('yyyy-MM-dd').format(picked);
                          }
                        },
                      ),
                    ),
                    SizedBox(
                      width: 280,
                      child: TextField(
                        controller: ctrl.payeeNameController,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(
                          labelText: 'Dibayarkan Kepada / Vendor',
                          labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Color(0xFF1E1E24),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 320,
                      child: Obx(() {
                        final val = ctrl.selectedCashBankId.value?.toString();
                        return DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: ctrl.bankAccountsMap.containsKey(val) ? val : null,
                          dropdownColor: const Color(0xFF2C2C34),
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: const InputDecoration(
                            labelText: 'Keluar dari Rekening Kas/Bank *',
                            labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                            border: OutlineInputBorder(),
                            filled: true,
                            fillColor: Color(0xFF1E1E24),
                          ),
                          hint: const Text('Pilih Rekening...', style: TextStyle(color: Colors.white38, fontSize: 12)),
                          items: ctrl.bankAccountsMap.entries.map((e) {
                            return DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis));
                          }).toList(),
                          onChanged: (v) {
                            if (v != null) ctrl.selectedCashBankId.value = int.tryParse(v);
                          },
                        );
                      }),
                    ),
                    SizedBox(
                      width: 160,
                      child: Obx(
                        () => DropdownButtonFormField<String>(
                          initialValue: ctrl.selectedPaymentMethod.value,
                          dropdownColor: const Color(0xFF2C2C34),
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: const InputDecoration(
                            labelText: 'Metode Bayar',
                            labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                            border: OutlineInputBorder(),
                            filled: true,
                            fillColor: Color(0xFF1E1E24),
                          ),
                          items: const [
                            DropdownMenuItem(value: 'TRANSFER', child: Text('TRANSFER BANK')),
                            DropdownMenuItem(value: 'CASH', child: Text('CASH / TUNAI')),
                            DropdownMenuItem(value: 'GIRO', child: Text('CEK / GIRO')),
                          ],
                          onChanged: (v) {
                            if (v != null) ctrl.selectedPaymentMethod.value = v;
                          },
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: TextField(
                        controller: ctrl.refNumberController,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(
                          labelText: 'No. Referensi / Bukti',
                          labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Color(0xFF1E1E24),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 480,
                      child: TextField(
                        controller: ctrl.descriptionController,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(
                          labelText: 'Keterangan Umum',
                          labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                          border: OutlineInputBorder(),
                          filled: true,
                          fillColor: Color(0xFF1E1E24),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Detail Section Card
          Container(
            padding: const EdgeInsets.all(16),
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
                      'Rincian Beban / Alokasi Akun (Debit)',
                      style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      ),
                      onPressed: () => ctrl.tambahBarisDetail(),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text('Tambah Baris'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Table Rows
                Obx(() {
                  return Column(
                    children: List.generate(ctrl.detailRows.length, (index) {
                      return _buildDetailRowInput(context, ctrl, index);
                    }),
                  );
                }),
                const SizedBox(height: 16),

                // Summary & Submit Row
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1E1E24),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text('Total Pengeluaran:', style: TextStyle(color: Colors.white70, fontSize: 14)),
                          const SizedBox(width: 8),
                          Obx(
                            () => Text(
                              ctrl.formatRupiah(ctrl.totalAmount.value),
                              style: const TextStyle(
                                color: Colors.orangeAccent,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ),
                        ],
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.teal,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        onPressed: () => ctrl.simpanPayment(),
                        icon: const Icon(Icons.save, size: 18),
                        label: const Text('Simpan Pengeluaran (Draft)', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRowInput(BuildContext context, CashPaymentController ctrl, int index) {
    final item = ctrl.detailRows[index];
    final selectedCoaStr = item.coaId?.toString();
    final selectedCfStr = item.cashFlowId?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(color: Colors.white24),
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(
          children: [
            Text('#${index + 1}', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
            const SizedBox(width: 10),

            // 1. Akun COA (Typeable Select2 Search)
            Expanded(
              flex: 4,
              child: CoaSelect2Dropdown(
                items: ctrl.coaDropdownItems,
                selectedItem: selectedCoaStr,
                label: 'Alokasi Akun COA *',
                hint: 'Ketik kode / nama akun...',
                onChanged: (val) {
                  if (val != null) {
                    item.coaId = int.tryParse(val);
                    ctrl.detailRows.refresh();
                  }
                },
              ),
            ),
            const SizedBox(width: 8),

            // 2. Keterangan
            Expanded(
              flex: 4,
              child: TextField(
                controller: item.descController,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: 'Keterangan Rincian',
                  labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // 3. Arus Kas
            Expanded(
              flex: 3,
              child: DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: ctrl.cashFlowDropdownItems.containsKey(selectedCfStr) ? selectedCfStr : null,
                dropdownColor: const Color(0xFF2C2C34),
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: 'Pos Arus Kas',
                  labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  border: OutlineInputBorder(),
                ),
                hint: const Text('Opsional...', style: TextStyle(color: Colors.white38, fontSize: 12)),
                items: ctrl.cashFlowDropdownItems.entries.map((e) {
                  return DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis));
                }).toList(),
                onChanged: (val) {
                  item.cashFlowId = val != null ? int.tryParse(val) : null;
                },
              ),
            ),
            const SizedBox(width: 8),

            // 4. Nominal
            Expanded(
              flex: 3,
              child: TextField(
                controller: item.amountController,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 13),
                decoration: const InputDecoration(
                  labelText: 'Nominal (Rp) *',
                  labelStyle: TextStyle(color: Colors.white70, fontSize: 12),
                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(width: 6),

            // Hapus
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
              tooltip: 'Hapus Baris',
              onPressed: () => ctrl.hapusBarisDetail(index),
            ),
          ],
        ),
      ),
    );
  }

  void _tampilkanDetailModal(BuildContext context, CashPaymentController ctrl, PaymentModel item) async {
    await ctrl.lihatDetail(item);
    if (!context.mounted) return;
    final detail = ctrl.selectedPayment.value;
    if (detail == null) return;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Detail Pengeluaran: ${detail.paymentNumber}', style: const TextStyle(color: Colors.white, fontSize: 16)),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: detail.status == 'POSTED' ? Colors.green.withValues(alpha: 0.2) : Colors.amber.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                detail.status,
                style: TextStyle(
                  color: detail.status == 'POSTED' ? Colors.lightGreenAccent : Colors.amberAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 650,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Tanggal: ${detail.paymentDate}', style: const TextStyle(color: Colors.white70)),
              Text('Dibayarkan Kepada: ${detail.payeeName.isNotEmpty ? detail.payeeName : '-'}', style: const TextStyle(color: Colors.white70)),
              Text('Rekening: ${detail.cashBankName ?? '-'}', style: const TextStyle(color: Colors.white70)),
              Text('Metode: ${detail.paymentMethod}', style: const TextStyle(color: Colors.white70)),
              if (detail.journalNumber != null)
                Text('No. Jurnal Terkait: ${detail.journalNumber}', style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
              const Divider(color: Colors.white24, height: 20),
              const Text('Rincian Baris:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              ...detail.details.map((d) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2.0),
                  child: Row(
                    children: [
                      Text('${d.accountCode ?? ''} ${d.accountName ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
                      const Spacer(),
                      Text(ctrl.formatRupiah(d.amount), style: const TextStyle(color: Colors.orangeAccent, fontFamily: 'monospace', fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }),
              const Divider(color: Colors.white24, height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total:', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                  Text(ctrl.formatRupiah(detail.totalAmount), style: const TextStyle(color: Colors.orangeAccent, fontSize: 16, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Tutup', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _konfirmasiPosting(BuildContext context, CashPaymentController ctrl, PaymentModel item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text('Konfirmasi Posting Jurnal', style: TextStyle(color: Colors.white)),
        content: Text(
          'Apakah Anda yakin ingin memposting pengeluaran ${item.paymentNumber} sebesar ${ctrl.formatRupiah(item.totalAmount)} ke Jurnal Umum?\n\nSaldo kas/bank akan otomatis berkurang.',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () {
              Navigator.pop(ctx);
              ctrl.postPayment(item);
            },
            child: const Text('Posting Sekarang', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _konfirmasiHapus(BuildContext context, CashPaymentController ctrl, PaymentModel item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text('Hapus Draft Pengeluaran', style: TextStyle(color: Colors.white)),
        content: Text('Apakah Anda yakin ingin menghapus draft ${item.paymentNumber}?', style: const TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal', style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              ctrl.hapusPayment(item);
            },
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

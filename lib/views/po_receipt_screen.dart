import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/controllers/PoReceiptController.dart';
import 'package:myfinance/widgets/coa_select2_dropdown.dart';

class PoReceiptScreen extends StatelessWidget {
  const PoReceiptScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.put(PoReceiptController());
    final fmt = NumberFormat('#,###', 'id_ID');

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
      appBar: AppBar(
        title: Obx(
          () => Text(
            ctrl.isFormMode.value
                ? (ctrl.isEditMode.value ? 'Edit PO Receipt' : 'Input PO Receipt (Auto Jurnal)')
                : 'PO Receipt (Penerimaan Pembelian)',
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
                label: const Text('Buat PO Receipt'),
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
            _buildFilterBar(ctrl),
            Expanded(child: _buildList(ctrl, fmt)),
          ],
        );
      }),
    );
  }

  Widget _buildFilterBar(PoReceiptController ctrl) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          SizedBox(
            width: 300,
            child: TextField(
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Cari No. Receipt / No. PO / Supplier...',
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
          Obx(
            () => DropdownButton<String>(
              value: ctrl.selectedStatusFilter.value,
              dropdownColor: const Color(0xFF2B2B36),
              style: const TextStyle(color: Colors.white),
              items: ['SEMUA', 'DRAFT', 'POSTED']
                  .map((s) => DropdownMenuItem(value: s, child: Text('Status: $s')))
                  .toList(),
              onChanged: (v) {
                if (v != null) {
                  ctrl.selectedStatusFilter.value = v;
                  ctrl.loadData();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList(PoReceiptController ctrl, NumberFormat fmt) {
    if (ctrl.isLoading.value) {
      return const Center(child: CircularProgressIndicator());
    }
    if (ctrl.receiptList.isEmpty) {
      return const Center(
        child: Text('Belum ada data PO Receipt', style: TextStyle(color: Colors.white70)),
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
              DataColumn(label: Text('No. PO Receipt', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Tanggal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Ref. PO', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Supplier', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Total (Rp)', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Terbayar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Bayar', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Status Jurnal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('No. Jurnal', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
              DataColumn(label: Text('Aksi', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
            ],
            rows: ctrl.receiptList.map((r) {
              return DataRow(
                cells: [
                  DataCell(Text(r.receiptNumber, style: const TextStyle(color: Colors.amberAccent, fontWeight: FontWeight.w600))),
                  DataCell(Text(r.receiptDate, style: const TextStyle(color: Colors.white))),
                  DataCell(Text(r.poNumber ?? 'Tanpa PO/PR', style: const TextStyle(color: Colors.cyanAccent))),
                  DataCell(Text(r.supplierName, style: const TextStyle(color: Colors.white))),
                  DataCell(Text('Rp ${fmt.format(r.totalAmount)}', style: const TextStyle(color: Colors.white))),
                  DataCell(Text('Rp ${fmt.format(r.paidAmount)}', style: const TextStyle(color: Colors.white70))),
                  DataCell(_badge(r.paymentStatus)),
                  DataCell(_badge(r.status)),
                  DataCell(Text(r.journalNumber ?? '-', style: const TextStyle(color: Colors.lightGreenAccent))),
                  DataCell(
                    Row(
                      children: [
                        if (r.status == 'DRAFT') ...[
                          IconButton(
                            icon: const Icon(Icons.edit, color: Colors.blueAccent, size: 20),
                            onPressed: () => ctrl.bukaFormEdit(r),
                          ),
                          IconButton(
                            icon: const Icon(Icons.publish, color: Colors.greenAccent, size: 20),
                            tooltip: 'Posting ke Jurnal',
                            onPressed: () => ctrl.postingDraft(r.id!),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete, color: Colors.redAccent, size: 20),
                            onPressed: () => ctrl.hapusDraft(r.id!),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(PoReceiptController ctrl, NumberFormat fmt) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: const Color(0xFF2B2B36),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Obx(
              () => DropdownButtonFormField<int?>(
                value: ctrl.selectedPoId.value,
                dropdownColor: const Color(0xFF2B2B36),
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: 'Ambil dari Purchase Order (Opsional — boleh tanpa PO & PR)',
                  labelStyle: const TextStyle(color: Colors.white70),
                  filled: true,
                  fillColor: const Color(0xFF1E1E24),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                ),
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('-- Tanpa PO & PR (Penerimaan Langsung) --'),
                  ),
                  ...ctrl.availablePoList.map(
                    (po) => DropdownMenuItem<int?>(
                      value: po.id,
                      child: Text('${po.poNumber} - ${po.supplierName} (${po.poDate})'),
                    ),
                  ),
                ],
                onChanged: (val) => ctrl.onSelectPo(val),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _field(ctrl.receiptNumberController, 'No. PO Receipt *')),
                const SizedBox(width: 12),
                Expanded(child: _field(ctrl.receiptDateController, 'Tanggal Receipt *')),
                const SizedBox(width: 12),
                Expanded(child: _field(ctrl.supplierController, 'Nama Supplier *')),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Obx(
                    () => CoaSelect2Dropdown(
                      items: ctrl.coaDropdownMap,
                      selectedItem: ctrl.selectedApCoaId.value,
                      label: 'Akun Kredit (Hutang Usaha) *',
                      hint: 'Default: 2101 - Hutang Usaha',
                      onChanged: (val) => ctrl.selectedApCoaId.value = val,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: _field(ctrl.descController, 'Keterangan')),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Detail Barang Diterima (COA otomatis dari Master Barang)',
                  style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.teal, foregroundColor: Colors.white),
                  onPressed: () => ctrl.tambahBarisDetail(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah Baris'),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Obx(
              () => Column(
                children: List.generate(ctrl.detailRows.length, (i) {
                  final row = ctrl.detailRows[i];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E1E24),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: DropdownButtonFormField<int>(
                                value: row.itemId,
                                dropdownColor: const Color(0xFF2B2B36),
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                                decoration: const InputDecoration(
                                  labelText: 'Pilih Master Barang',
                                  labelStyle: TextStyle(color: Colors.white70),
                                  isDense: true,
                                ),
                                items: ctrl.itemOptions
                                    .map((it) => DropdownMenuItem<int>(
                                          value: it.id,
                                          child: Text('${it.code} - ${it.name} (${it.itemTypeName ?? '-'})'),
                                        ))
                                    .toList(),
                                onChanged: (val) => ctrl.onSelectItem(i, val),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(flex: 2, child: _smallField(row.itemNameController, 'Nama Barang *')),
                            const SizedBox(width: 8),
                            SizedBox(width: 70, child: _smallField(row.unitController, 'Satuan')),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 75,
                              child: _smallField(
                                row.qtyController,
                                'Qty',
                                keyboardType: TextInputType.number,
                                onChanged: (_) => ctrl.hitungTotal(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 115,
                              child: _smallField(
                                row.priceController,
                                'Harga Satuan',
                                keyboardType: TextInputType.number,
                                onChanged: (_) => ctrl.hitungTotal(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.redAccent),
                              onPressed: () => ctrl.hapusBarisDetail(i),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        CoaSelect2Dropdown(
                          items: ctrl.coaDropdownMap,
                          selectedItem: row.coaId?.toString(),
                          label: 'Account Code Debit (Otomatis dari Type/Master Barang)',
                          hint: 'Pilih COA Debit...',
                          onChanged: (val) {
                            row.coaId = val != null ? int.tryParse(val) : null;
                          },
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 16),
            Obx(
              () => Align(
                alignment: Alignment.centerRight,
                child: Text(
                  'Total PO Receipt: Rp ${fmt.format(ctrl.totalAmount.value)}',
                  style: const TextStyle(color: Colors.amberAccent, fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.grey[700], foregroundColor: Colors.white),
                  onPressed: () => ctrl.simpan(postNow: false),
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Simpan Draft'),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700], foregroundColor: Colors.white),
                  onPressed: () => ctrl.simpan(postNow: true),
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Simpan & Catat ke Jurnal'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label) {
    return TextField(
      controller: c,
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

  Widget _smallField(
    TextEditingController c,
    String label, {
    TextInputType keyboardType = TextInputType.text,
    ValueChanged<String>? onChanged,
  }) {
    return TextField(
      controller: c,
      keyboardType: keyboardType,
      onChanged: onChanged,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70, fontSize: 12),
        isDense: true,
      ),
    );
  }

  Widget _badge(String status) {
    Color color = Colors.grey;
    if (status == 'POSTED' || status == 'PAID') color = Colors.greenAccent;
    if (status == 'PARTIAL') color = Colors.amberAccent;
    if (status == 'UNPAID') color = Colors.redAccent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withOpacity(0.18), borderRadius: BorderRadius.circular(6)),
      child: Text(status, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.bold)),
    );
  }
}

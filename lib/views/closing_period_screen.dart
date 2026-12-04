import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/controllers/ClosingPeriodController.dart';
import 'package:myfinance/repository/ClosingRepository.dart';

class ClosingPeriodScreen extends StatelessWidget {
  const ClosingPeriodScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ClosingPeriodController ctrl = Get.put(ClosingPeriodController());

    return Scaffold(
      backgroundColor: const Color(0xFF1E1E24),
        appBar: AppBar(
          title: const Text(
            'Tutup Buku & Periode Akuntansi (Closing Period)',
            style: TextStyle(
              color: Color.fromARGB(248, 243, 239, 239),
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: const Color.fromARGB(255, 71, 71, 73),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                onPressed: () => _tampilkanDialogTambah(context, ctrl),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Buka Periode Baru', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Notice / Petunjuk
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF25252D),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: Colors.amberAccent, size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Proses Tutup Buku (Closing Period) akan menghitung laba/rugi bersih, membuat Jurnal Penutup (JPEN) otomatis untuk menolkan akun nominal (Pendapatan & Beban), dan memindahkan hasilnya ke Laba Ditahan (Retained Earnings). Setelah ditutup, transaksi pada periode tersebut terkunci.',
                        style: TextStyle(color: Colors.grey[300], fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Daftar Periode
              Expanded(
                child: Obx(() {
                  if (ctrl.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (ctrl.periodsList.isEmpty) {
                    return const Center(
                      child: Text('Belum ada periode akuntansi terdaftar', style: TextStyle(color: Colors.white54)),
                    );
                  }

                  return ListView.builder(
                    itemCount: ctrl.periodsList.length,
                    itemBuilder: (ctx, index) {
                      final item = ctrl.periodsList[index];
                      return _buildPeriodCard(context, ctrl, item);
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      );
  }

  Widget _buildPeriodCard(BuildContext context, ClosingPeriodController ctrl, ClosingPeriodItem item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF25252D),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: item.isClosed ? Colors.white10 : Colors.teal.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: item.isClosed ? Colors.grey[800] : Colors.teal.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              item.isClosed ? Icons.lock : Icons.lock_open,
              color: item.isClosed ? Colors.grey[400] : Colors.tealAccent,
              size: 26,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      item.periodName,
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: item.isClosed ? Colors.grey[700] : Colors.green.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: item.isClosed ? Colors.grey : Colors.green),
                      ),
                      child: Text(
                        item.status,
                        style: TextStyle(
                          color: item.isClosed ? Colors.grey[300] : Colors.lightGreenAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Rentang Tanggal: ${item.startDate} s/d ${item.endDate}',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                if (item.isClosed && item.closedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Text(
                      'Ditutup pada: ${item.closedAt} oleh ${item.closedBy ?? 'SYSTEM'}',
                      style: const TextStyle(color: Colors.white38, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
          if (!item.isClosed)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red[800],
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () => _konfirmasiTutupBuku(context, ctrl, item),
              icon: const Icon(Icons.lock, size: 16),
              label: const Text('Tutup Buku Sekarang', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          else
            const Text(
              'Terkunci (Selesai)',
              style: TextStyle(color: Colors.white38, fontSize: 13, fontStyle: FontStyle.italic),
            ),
        ],
      ),
    );
  }

  void _konfirmasiTutupBuku(BuildContext context, ClosingPeriodController ctrl, ClosingPeriodItem item) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: Colors.amberAccent),
            SizedBox(width: 8),
            Text('Konfirmasi Tutup Buku', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: Text(
          'PERINGATAN!\n\nApakah Anda yakin ingin menutup periode "${item.periodName}" (${item.startDate} s/d ${item.endDate})?\n\nSistem akan secara otomatis:\n1. Mengakumulasi Laba/Rugi Bersih\n2. Membuat Jurnal Penutup (JPEN)\n3. Menolkan seluruh saldo akun Pendapatan & Beban\n4. Mengalihkan Laba Bersih ke Laba Ditahan\n5. Mengunci periode dari posting transaksi baru.',
          style: const TextStyle(color: Colors.white70, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(ctx);
              ctrl.tutupBuku(item);
            },
            child: const Text('Ya, Tutup Buku Sekarang', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _tampilkanDialogTambah(BuildContext context, ClosingPeriodController ctrl) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C34),
        title: const Text('Buka Periode Akuntansi Baru', style: TextStyle(color: Colors.white)),
        content: SizedBox(
          width: 400,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl.periodNameController,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Nama Periode (Contoh: Tahun Buku 2027)',
                  labelStyle: TextStyle(color: Colors.white70),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl.startDateController,
                readOnly: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Tanggal Mulai (yyyy-MM-dd)',
                  labelStyle: TextStyle(color: Colors.white70),
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_month, color: Colors.white54),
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
                  }
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: ctrl.endDateController,
                readOnly: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  labelText: 'Tanggal Selesai (yyyy-MM-dd)',
                  labelStyle: TextStyle(color: Colors.white70),
                  border: OutlineInputBorder(),
                  suffixIcon: Icon(Icons.calendar_month, color: Colors.white54),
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
                  }
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
            onPressed: () {
              Navigator.pop(ctx);
              ctrl.tambahPeriode();
            },
            child: const Text('Simpan Periode', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

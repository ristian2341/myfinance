import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/repository/ClosingRepository.dart';
import 'package:myfinance/utils/database_service.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class ClosingPeriodController extends GetxController {
  final Database db = Get.find<DatabaseService>().db;
  late ClosingRepository repo;

  var periodsList = <ClosingPeriodItem>[].obs;
  var isLoading = false.obs;

  final periodNameController = TextEditingController();
  final startDateController = TextEditingController();
  final endDateController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    repo = ClosingRepository(db);

    final now = DateTime.now();
    periodNameController.text = 'Tahun Buku ${now.year}';
    startDateController.text = '${now.year}-01-01';
    endDateController.text = '${now.year}-12-31';

    loadPeriods();
  }

  Future<void> loadPeriods() async {
    try {
      isLoading.value = true;
      final data = await repo.getAllPeriods();
      periodsList.assignAll(data);
    } catch (e) {
      SnackbarHelper.danger('Gagal memuat periode: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> tambahPeriode() async {
    final name = periodNameController.text.trim();
    final start = startDateController.text.trim();
    final end = endDateController.text.trim();

    if (name.isEmpty || start.isEmpty || end.isEmpty) {
      SnackbarHelper.danger('Semua bidang harus diisi!');
      return;
    }

    try {
      isLoading.value = true;
      await repo.createPeriod(name, start, end);
      SnackbarHelper.success('Periode akuntansi baru berhasil ditambahkan');
      await loadPeriods();
    } catch (e) {
      SnackbarHelper.danger('Gagal membuat periode: $e');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> tutupBuku(ClosingPeriodItem period) async {
    try {
      isLoading.value = true;
      await repo.closePeriod(period.id, 'OPERATOR');
      SnackbarHelper.success('Periode ${period.periodName} berhasil ditutup! Jurnal penutup telah diposting.');
      await loadPeriods();
    } catch (e) {
      SnackbarHelper.danger('Gagal tutup buku: $e');
    } finally {
      isLoading.value = false;
    }
  }

  String formatRupiah(int val) {
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(val);
  }

  @override
  void onClose() {
    periodNameController.dispose();
    startDateController.dispose();
    endDateController.dispose();
    super.onClose();
  }
}

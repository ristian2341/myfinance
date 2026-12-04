import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/GeneralLedgerModel.dart';
import 'package:myfinance/models/TrialBalanceModel.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class LedgerRepository {
  final Database _db;

  LedgerRepository(this._db);

  Future<GeneralLedgerModel?> getGeneralLedger({
    required int coaId,
    required String startDate,
    required String endDate,
  }) async {
    try {
      // 1. Ambil Informasi Akun COA
      final coaRes = await _db.query('m_coa', where: 'id = ?', whereArgs: [coaId], limit: 1);
      if (coaRes.isEmpty) return null;

      final accountCode = coaRes.first['account_code']?.toString() ?? '';
      final accountName = coaRes.first['account_name']?.toString() ?? '';
      final normalBalance = coaRes.first['normal_balance']?.toString() ?? 'DEBIT';
      final isDebitNormal = normalBalance.toUpperCase() == 'DEBIT';

      // 2. Hitung Saldo Awal (Sebelum startDate)
      final openingRes = await _db.rawQuery(
        '''
        SELECT 
          COALESCE(SUM(d.debit), 0) AS sum_debit,
          COALESCE(SUM(d.credit), 0) AS sum_credit
        FROM t_journal_detail d
        JOIN t_journal j ON d.journal_id = j.id
        WHERE d.coa_id = ? AND j.status = 'POSTED' AND j.journal_date < ?
        ''',
        [coaId, startDate],
      );

      final openDebit = int.tryParse(openingRes.first['sum_debit']?.toString() ?? '0') ?? 0;
      final openCredit = int.tryParse(openingRes.first['sum_credit']?.toString() ?? '0') ?? 0;

      int openingBalance = isDebitNormal ? (openDebit - openCredit) : (openCredit - openDebit);

      // 3. Ambil Seluruh Baris Transaksi Periode Terpilih
      final txRes = await _db.rawQuery(
        '''
        SELECT 
          j.journal_date,
          j.journal_number,
          j.reference_number,
          d.description,
          d.debit,
          d.credit
        FROM t_journal_detail d
        JOIN t_journal j ON d.journal_id = j.id
        WHERE d.coa_id = ? AND j.status = 'POSTED' 
          AND j.journal_date >= ? AND j.journal_date <= ?
        ORDER BY j.journal_date ASC, j.id ASC
        ''',
        [coaId, startDate, endDate],
      );

      List<LedgerItemModel> items = [];
      int currentRunning = openingBalance;
      int totalPeriodDebit = 0;
      int totalPeriodCredit = 0;

      for (var row in txRes) {
        final dVal = int.tryParse(row['debit']?.toString() ?? '0') ?? 0;
        final cVal = int.tryParse(row['credit']?.toString() ?? '0') ?? 0;
        totalPeriodDebit += dVal;
        totalPeriodCredit += cVal;

        if (isDebitNormal) {
          currentRunning += (dVal - cVal);
        } else {
          currentRunning += (cVal - dVal);
        }

        items.add(LedgerItemModel(
          date: row['journal_date']?.toString() ?? '',
          journalNumber: row['journal_number']?.toString() ?? '',
          referenceNumber: row['reference_number']?.toString(),
          description: row['description']?.toString() ?? '',
          debit: dVal,
          credit: cVal,
          runningBalance: currentRunning,
        ));
      }

      return GeneralLedgerModel(
        coaId: coaId,
        accountCode: accountCode,
        accountName: accountName,
        normalBalance: normalBalance,
        openingBalance: openingBalance,
        totalDebit: totalPeriodDebit,
        totalCredit: totalPeriodCredit,
        endingBalance: currentRunning,
        items: items,
      );
    } catch (e) {
      print('❌ ERROR [getGeneralLedger]: $e');
      SnackbarHelper.danger('Gagal memuat buku besar: $e');
      return null;
    }
  }

  Future<TrialBalanceModel?> getTrialBalance({
    required String startDate,
    required String endDate,
  }) async {
    try {
      // Ambil seluruh akun COA yang merupakan akun posting
      final coaList = await _db.query(
        'm_coa',
        where: 'is_header = 0 AND is_active = 1',
        orderBy: 'account_code ASC',
      );

      List<TrialBalanceItemModel> items = [];
      int grandOpeningDebit = 0;
      int grandOpeningCredit = 0;
      int grandMovementDebit = 0;
      int grandMovementCredit = 0;
      int grandEndingDebit = 0;
      int grandEndingCredit = 0;

      for (var coa in coaList) {
        final coaId = int.tryParse(coa['id']?.toString() ?? '0') ?? 0;
        final normalBalance = coa['normal_balance']?.toString() ?? 'DEBIT';
        final isDebitNormal = normalBalance.toUpperCase() == 'DEBIT';

        // 1. Saldo Awal sebelum startDate
        final openRes = await _db.rawQuery(
          '''
          SELECT 
            COALESCE(SUM(d.debit), 0) AS sum_debit,
            COALESCE(SUM(d.credit), 0) AS sum_credit
          FROM t_journal_detail d
          JOIN t_journal j ON d.journal_id = j.id
          WHERE d.coa_id = ? AND j.status = 'POSTED' AND j.journal_date < ?
          ''',
          [coaId, startDate],
        );

        final rawOpenDeb = int.tryParse(openRes.first['sum_debit']?.toString() ?? '0') ?? 0;
        final rawOpenCre = int.tryParse(openRes.first['sum_credit']?.toString() ?? '0') ?? 0;

        int openDeb = 0;
        int openCre = 0;
        if (isDebitNormal) {
          int net = rawOpenDeb - rawOpenCre;
          if (net >= 0) openDeb = net; else openCre = -net;
        } else {
          int net = rawOpenCre - rawOpenDeb;
          if (net >= 0) openCre = net; else openDeb = -net;
        }

        // 2. Mutasi Periode
        final moveRes = await _db.rawQuery(
          '''
          SELECT 
            COALESCE(SUM(d.debit), 0) AS sum_debit,
            COALESCE(SUM(d.credit), 0) AS sum_credit
          FROM t_journal_detail d
          JOIN t_journal j ON d.journal_id = j.id
          WHERE d.coa_id = ? AND j.status = 'POSTED' 
            AND j.journal_date >= ? AND j.journal_date <= ?
          ''',
          [coaId, startDate, endDate],
        );

        final moveDeb = int.tryParse(moveRes.first['sum_debit']?.toString() ?? '0') ?? 0;
        final moveCre = int.tryParse(moveRes.first['sum_credit']?.toString() ?? '0') ?? 0;

        // 3. Saldo Akhir
        int endDeb = 0;
        int endCre = 0;

        int netTotal = (rawOpenDeb + moveDeb) - (rawOpenCre + moveCre);
        if (isDebitNormal) {
          if (netTotal >= 0) endDeb = netTotal; else endCre = -netTotal;
        } else {
          int creditNet = (rawOpenCre + moveCre) - (rawOpenDeb + moveDeb);
          if (creditNet >= 0) endCre = creditNet; else endDeb = -creditNet;
        }

        // Tampilkan akun jika ada saldo awal atau mutasi
        if (openDeb != 0 || openCre != 0 || moveDeb != 0 || moveCre != 0 || endDeb != 0 || endCre != 0) {
          items.add(TrialBalanceItemModel(
            coaId: coaId,
            accountCode: coa['account_code']?.toString() ?? '',
            accountName: coa['account_name']?.toString() ?? '',
            accountCategory: coa['account_category']?.toString() ?? '',
            normalBalance: normalBalance,
            openingDebit: openDeb,
            openingCredit: openCre,
            movementDebit: moveDeb,
            movementCredit: moveCre,
            endingDebit: endDeb,
            endingCredit: endCre,
          ));

          grandOpeningDebit += openDeb;
          grandOpeningCredit += openCre;
          grandMovementDebit += moveDeb;
          grandMovementCredit += moveCre;
          grandEndingDebit += endDeb;
          grandEndingCredit += endCre;
        }
      }

      return TrialBalanceModel(
        items: items,
        totalOpeningDebit: grandOpeningDebit,
        totalOpeningCredit: grandOpeningCredit,
        totalMovementDebit: grandMovementDebit,
        totalMovementCredit: grandMovementCredit,
        totalEndingDebit: grandEndingDebit,
        totalEndingCredit: grandEndingCredit,
      );
    } catch (e) {
      print('❌ ERROR [getTrialBalance]: $e');
      SnackbarHelper.danger('Gagal memuat neraca saldo: $e');
      return null;
    }
  }
}

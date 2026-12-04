import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';

class ClosingPeriodItem {
  final int id;
  final String periodName;
  final String startDate;
  final String endDate;
  final String status;
  final bool isClosed;
  final String? closedAt;
  final String? closedBy;

  ClosingPeriodItem({
    required this.id,
    required this.periodName,
    required this.startDate,
    required this.endDate,
    required this.status,
    required this.isClosed,
    this.closedAt,
    this.closedBy,
  });

  factory ClosingPeriodItem.fromMap(Map<String, dynamic> map) {
    return ClosingPeriodItem(
      id: map['id'],
      periodName: map['period_name'] ?? '',
      startDate: map['start_date'] ?? '',
      endDate: map['end_date'] ?? '',
      status: map['status'] ?? 'OPEN',
      isClosed: (map['is_closed'] as int? ?? 0) == 1,
      closedAt: map['closed_at'],
      closedBy: map['closed_by'],
    );
  }
}

class ClosingRepository {
  final Database db;

  ClosingRepository(this.db);

  Future<List<ClosingPeriodItem>> getAllPeriods() async {
    final rows = await db.query('t_accounting_period', orderBy: 'start_date DESC');
    return rows.map((e) => ClosingPeriodItem.fromMap(e)).toList();
  }

  Future<void> createPeriod(String name, String startDate, String endDate) async {
    await db.insert('t_accounting_period', {
      'period_name': name,
      'start_date': startDate,
      'end_date': endDate,
      'status': 'OPEN',
      'is_closed': 0,
    });
  }

  Future<void> closePeriod(int periodId, String closedBy) async {
    await db.transaction((txn) async {
      final periodRows = await txn.query('t_accounting_period', where: 'id = ?', whereArgs: [periodId]);
      if (periodRows.isEmpty) throw Exception('Periode tidak ditemukan');
      final period = periodRows.first;

      if ((period['is_closed'] as int? ?? 0) == 1) {
        throw Exception('Periode ini sudah ditutup sebelumnya');
      }

      final startDate = period['start_date'] as String;
      final endDate = period['end_date'] as String;

      // 1. Ambil Laba Ditahan COA (3103)
      final retainedRows = await txn.rawQuery("SELECT id FROM m_coa WHERE account_code = '3103' LIMIT 1");
      if (retainedRows.isEmpty) throw Exception('Akun COA Laba Ditahan (3103) tidak ditemukan');
      final retainedCoaId = retainedRows.first['id'] as int;

      // 2. Hitung saldo pendapatan dan beban selama periode
      final nominalAccounts = await txn.rawQuery('''
        SELECT 
          c.id,
          c.account_code,
          c.account_name,
          c.account_type,
          c.normal_balance,
          COALESCE(SUM(jd.debit), 0) as total_debit,
          COALESCE(SUM(jd.credit), 0) as total_credit
        FROM m_coa c
        JOIN t_journal_detail jd ON c.id = jd.coa_id
        JOIN t_journal j ON jd.journal_id = j.id
        WHERE c.account_type IN ('REVENUE', 'CONTRA_REVENUE', 'EXPENSE')
          AND j.status = 'POSTED'
          AND j.journal_date >= ?
          AND j.journal_date <= ?
        GROUP BY c.id
      ''', [startDate, endDate]);

      int totRevenue = 0;
      int totExpense = 0;
      final List<Map<String, dynamic>> closingDetails = [];

      for (var a in nominalAccounts) {
        final id = a['id'] as int;
        final type = a['account_type'] as String;
        final d = a['total_debit'] as int? ?? 0;
        final c = a['total_credit'] as int? ?? 0;

        if (type == 'REVENUE') {
          final net = c - d;
          if (net > 0) {
            totRevenue += net;
            // Tutup Pendapatan: DEBIT akun pendapatan
            closingDetails.add({
              'coa_id': id,
              'description': 'Tutup Pendapatan: ${a['account_name']}',
              'debit': net,
              'credit': 0,
            });
          }
        } else if (type == 'CONTRA_REVENUE') {
          final net = d - c;
          if (net > 0) {
            totRevenue -= net;
            // Tutup Kontra Pendapatan: KREDIT akun
            closingDetails.add({
              'coa_id': id,
              'description': 'Tutup Kontra Pendapatan: ${a['account_name']}',
              'debit': 0,
              'credit': net,
            });
          }
        } else if (type == 'EXPENSE') {
          final net = d - c;
          if (net > 0) {
            totExpense += net;
            // Tutup Beban: KREDIT akun beban
            closingDetails.add({
              'coa_id': id,
              'description': 'Tutup Beban: ${a['account_name']}',
              'debit': 0,
              'credit': net,
            });
          }
        }
      }

      final netIncome = totRevenue - totExpense;
      final now = DateTime.now().toIso8601String();
      final today = DateFormat('yyyyMMdd').format(DateTime.now());
      final journalNumber = 'JPEN-$today-${period['period_name']}';

      int journalId = 0;
      if (closingDetails.isNotEmpty) {
        // Alokasikan Laba/Rugi ke Laba Ditahan
        if (netIncome >= 0) {
          // Laba: KREDIT Laba Ditahan
          closingDetails.add({
            'coa_id': retainedCoaId,
            'description': 'Alokasi Laba Bersih ke Laba Ditahan',
            'debit': 0,
            'credit': netIncome,
          });
        } else {
          // Rugi: DEBIT Laba Ditahan
          closingDetails.add({
            'coa_id': retainedCoaId,
            'description': 'Alokasi Rugi Bersih ke Laba Ditahan',
            'debit': netIncome.abs(),
            'credit': 0,
          });
        }

        final int totalDebit = closingDetails.fold(0, (sum, i) => sum + (i['debit'] as int));
        final int totalCredit = closingDetails.fold(0, (sum, i) => sum + (i['credit'] as int));

        // Buat Jurnal Penutup
        journalId = await txn.insert('t_journal', {
          'uuid': 'JRN-${DateTime.now().millisecondsSinceEpoch}',
          'journal_number': journalNumber,
          'journal_date': endDate,
          'journal_type': 'JPEN',
          'reference_number': 'TUTUP-BUKU',
          'description': 'Jurnal Penutup Periode ${period['period_name']}',
          'total_debit': totalDebit,
          'total_credit': totalCredit,
          'status': 'POSTED',
          'is_reversal': 0,
          'created_by': closedBy,
          'created_at': now,
          'posted_by': closedBy,
          'posted_at': now,
        });

        for (var cd in closingDetails) {
          await txn.insert('t_journal_detail', {
            'journal_id': journalId,
            'coa_id': cd['coa_id'],
            'description': cd['description'],
            'debit': cd['debit'],
            'credit': cd['credit'],
          });
        }
      }

      // Update Periode
      await txn.update(
        't_accounting_period',
        {
          'status': 'CLOSED',
          'is_closed': 1,
          'closed_at': now,
          'closed_by': closedBy,
        },
        where: 'id = ?',
        whereArgs: [periodId],
      );

      // Catat di t_period_closing
      await txn.insert('t_period_closing', {
        'period_id': periodId,
        'closing_type': 'ANNUAL',
        'closing_date': endDate,
        'total_revenue': totRevenue,
        'total_expense': totExpense,
        'net_income': netIncome,
        'retained_earnings_coa_id': retainedCoaId,
        'journal_id': journalId > 0 ? journalId : null,
        'closed_by': closedBy,
        'closed_at': now,
      });

      // Audit Log
      await txn.insert('audit_accounting', {
        'user_id': closedBy,
        'activity': 'CLOSE_PERIOD',
        'module': 'CLOSING_PERIOD',
        'transaction_id': periodId.toString(),
        'document_number': journalNumber,
        'before_data': 'OPEN',
        'after_data': 'CLOSED: Laba Bersih = Rp $netIncome',
        'timestamp': now,
        'reason': 'Proses tutup buku akhir periode akuntansi',
      });
    });
  }
}

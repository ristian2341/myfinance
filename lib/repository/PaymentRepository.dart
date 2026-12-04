import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/PaymentModel.dart';
import 'package:intl/intl.dart';

class PaymentRepository {
  final Database db;

  PaymentRepository(this.db);

  Future<List<PaymentModel>> getAllPayments({
    String? status,
    String? searchQuery,
    int? cashBankId,
  }) async {
    String whereClause = '1=1';
    List<dynamic> whereArgs = [];

    if (status != null && status != 'SEMUA') {
      whereClause += ' AND p.status = ?';
      whereArgs.add(status);
    }

    if (cashBankId != null) {
      whereClause += ' AND p.cash_bank_id = ?';
      whereArgs.add(cashBankId);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClause += ' AND (p.payment_number LIKE ? OR p.payee_name LIKE ? OR p.description LIKE ?)';
      final q = '%$searchQuery%';
      whereArgs.addAll([q, q, q]);
    }

    final sql = '''
      SELECT p.*, cb.name as cash_bank_name, j.journal_number
      FROM t_cash_payment p
      LEFT JOIN m_cash_bank_account cb ON p.cash_bank_id = cb.id
      LEFT JOIN t_journal j ON p.journal_id = j.id
      WHERE $whereClause
      ORDER BY p.payment_date DESC, p.id DESC
    ''';

    final rows = await db.rawQuery(sql, whereArgs);
    return rows.map((e) => PaymentModel.fromMap(e)).toList();
  }

  Future<PaymentModel?> getPaymentById(int id) async {
    final rows = await db.rawQuery('''
      SELECT p.*, cb.name as cash_bank_name, j.journal_number
      FROM t_cash_payment p
      LEFT JOIN m_cash_bank_account cb ON p.cash_bank_id = cb.id
      LEFT JOIN t_journal j ON p.journal_id = j.id
      WHERE p.id = ?
    ''', [id]);

    if (rows.isEmpty) return null;

    final detailRows = await db.rawQuery('''
      SELECT d.*, c.account_code, c.account_name
      FROM t_cash_payment_detail d
      LEFT JOIN m_coa c ON d.coa_id = c.id
      WHERE d.payment_id = ?
      ORDER BY d.id ASC
    ''', [id]);

    final details = detailRows.map((e) => PaymentDetailModel.fromMap(e)).toList();
    return PaymentModel.fromMap(rows.first, details: details);
  }

  Future<String> generatePaymentNumber() async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final prefix = 'KK-$today-';
    final rows = await db.rawQuery(
      'SELECT payment_number FROM t_cash_payment WHERE payment_number LIKE ? ORDER BY payment_number DESC LIMIT 1',
      ['$prefix%'],
    );
    if (rows.isEmpty) {
      return '${prefix}0001';
    }
    final lastCode = rows.first['payment_number'] as String;
    final lastSeqStr = lastCode.split('-').last;
    final lastSeq = int.tryParse(lastSeqStr) ?? 0;
    final newSeq = (lastSeq + 1).toString().padLeft(4, '0');
    return '$prefix$newSeq';
  }

  Future<int> insertPayment(PaymentModel model, List<PaymentDetailModel> details) async {
    return await db.transaction<int>((txn) async {
      final paymentId = await txn.insert('t_cash_payment', model.toMap());
      for (var d in details) {
        final dMap = d.toMap();
        dMap['payment_id'] = paymentId;
        await txn.insert('t_cash_payment_detail', dMap);
      }
      return paymentId;
    });
  }

  Future<void> updateDraftPayment(PaymentModel model, List<PaymentDetailModel> details) async {
    if (model.id == null) return;
    await db.transaction((txn) async {
      await txn.update(
        't_cash_payment',
        model.toMap(),
        where: 'id = ? AND status = ?',
        whereArgs: [model.id, 'DRAFT'],
      );

      await txn.delete('t_cash_payment_detail', where: 'payment_id = ?', whereArgs: [model.id]);

      for (var d in details) {
        final dMap = d.toMap();
        dMap['payment_id'] = model.id;
        await txn.insert('t_cash_payment_detail', dMap);
      }
    });
  }

  Future<void> deleteDraftPayment(int id) async {
    await db.transaction((txn) async {
      final payment = await txn.query('t_cash_payment', where: 'id = ?', whereArgs: [id]);
      if (payment.isEmpty) throw Exception('Transaksi pengeluaran tidak ditemukan');
      if (payment.first['status'] != 'DRAFT') {
        throw Exception('Hanya pengeluaran kas/bank berstatus DRAFT yang dapat dihapus');
      }
      await txn.delete('t_cash_payment_detail', where: 'payment_id = ?', whereArgs: [id]);
      await txn.delete('t_cash_payment', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> postPayment(int id, String postedBy) async {
    await db.transaction((txn) async {
      final paymentRows = await txn.rawQuery('''
        SELECT p.*, cb.coa_id as bank_coa_id, cb.current_balance as current_bank_balance
        FROM t_cash_payment p
        JOIN m_cash_bank_account cb ON p.cash_bank_id = cb.id
        WHERE p.id = ?
      ''', [id]);

      if (paymentRows.isEmpty) throw Exception('Pengeluaran kas/bank tidak ditemukan');
      final p = paymentRows.first;

      if (p['status'] == 'POSTED') {
        throw Exception('Pengeluaran kas/bank ini sudah diposting sebelumnya');
      }

      final bankCoaId = p['bank_coa_id'] as int?;
      if (bankCoaId == null) {
        throw Exception('Rekening Kas/Bank belum terhubung dengan akun COA');
      }

      final details = await txn.rawQuery(
        'SELECT * FROM t_cash_payment_detail WHERE payment_id = ?',
        [id],
      );

      if (details.isEmpty) {
        throw Exception('Detail transaksi pengeluaran tidak boleh kosong');
      }

      final totalAmount = p['total_amount'] as int;
      int detailSum = 0;
      for (var d in details) {
        detailSum += (d['amount'] as int? ?? 0);
      }

      if (totalAmount != detailSum) {
        throw Exception('Total pengeluaran (Rp $totalAmount) tidak sama dengan rincian detail (Rp $detailSum)');
      }

      final now = DateTime.now().toIso8601String();
      final today = DateFormat('yyyyMMdd').format(DateTime.now());
      final jrnPrefix = 'JKK-$today-';
      final lastJrn = await txn.rawQuery(
        'SELECT journal_number FROM t_journal WHERE journal_number LIKE ? ORDER BY journal_number DESC LIMIT 1',
        ['$jrnPrefix%'],
      );
      String newSeq = '0001';
      if (lastJrn.isNotEmpty) {
        final lastNum = lastJrn.first['journal_number'] as String;
        final seq = (int.tryParse(lastNum.split('-').last) ?? 0) + 1;
        newSeq = seq.toString().padLeft(4, '0');
      }
      final journalNumber = '$jrnPrefix$newSeq';

      final journalId = await txn.insert('t_journal', {
        'uuid': 'JRN-${DateTime.now().millisecondsSinceEpoch}',
        'journal_number': journalNumber,
        'journal_date': p['payment_date'],
        'journal_type': 'JKK',
        'reference_number': p['payment_number'],
        'description': 'Pengeluaran: ${p['payee_name'] ?? ''} - ${p['description'] ?? ''}',
        'total_debit': totalAmount,
        'total_credit': totalAmount,
        'status': 'POSTED',
        'is_reversal': 0,
        'created_by': postedBy,
        'created_at': now,
        'posted_by': postedBy,
        'posted_at': now,
      });

      // 1. DEBIT Detail akun beban/hutang dsb
      for (var d in details) {
        await txn.insert('t_journal_detail', {
          'journal_id': journalId,
          'coa_id': d['coa_id'],
          'description': d['description'] ?? 'Pengeluaran',
          'debit': d['amount'],
          'credit': 0,
          'cash_flow_id': d['cash_flow_id'],
        });
      }

      // 2. KREDIT Kas/Bank
      await txn.insert('t_journal_detail', {
        'journal_id': journalId,
        'coa_id': bankCoaId,
        'description': 'Kas Keluar - ${p['payment_number']}',
        'debit': 0,
        'credit': totalAmount,
      });

      // Update Saldo Kas/Bank (berkurang)
      await txn.rawUpdate('''
        UPDATE m_cash_bank_account
        SET current_balance = current_balance - ?, updated_at = ?
        WHERE id = ?
      ''', [totalAmount, now, p['cash_bank_id']]);

      // Update Status Payment
      await txn.update(
        't_cash_payment',
        {
          'status': 'POSTED',
          'journal_id': journalId,
          'posted_by': postedBy,
          'posted_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      // Audit Log
      await txn.insert('audit_finance', {
        'user_id': postedBy,
        'activity': 'POSTING_PAYMENT',
        'module': 'CASH_PAYMENT',
        'transaction_id': id.toString(),
        'document_number': p['payment_number'],
        'before_data': 'DRAFT',
        'after_data': 'POSTED: Journal $journalNumber',
        'timestamp': now,
        'reason': 'Posting pengeluaran kas/bank ke jurnal dan saldo buku',
      });
    });
  }
}

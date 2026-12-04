import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/ReceiptModel.dart';
import 'package:intl/intl.dart';

class ReceiptRepository {
  final Database db;

  ReceiptRepository(this.db);

  Future<List<ReceiptModel>> getAllReceipts({
    String? status,
    String? searchQuery,
    int? cashBankId,
  }) async {
    String whereClause = '1=1';
    List<dynamic> whereArgs = [];

    if (status != null && status != 'SEMUA') {
      whereClause += ' AND r.status = ?';
      whereArgs.add(status);
    }

    if (cashBankId != null) {
      whereClause += ' AND r.cash_bank_id = ?';
      whereArgs.add(cashBankId);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClause += ' AND (r.receipt_number LIKE ? OR r.customer_name LIKE ? OR r.description LIKE ?)';
      final q = '%$searchQuery%';
      whereArgs.addAll([q, q, q]);
    }

    final sql = '''
      SELECT r.*, cb.name as cash_bank_name, j.journal_number
      FROM t_cash_receipt r
      LEFT JOIN m_cash_bank_account cb ON r.cash_bank_id = cb.id
      LEFT JOIN t_journal j ON r.journal_id = j.id
      WHERE $whereClause
      ORDER BY r.receipt_date DESC, r.id DESC
    ''';

    final rows = await db.rawQuery(sql, whereArgs);
    return rows.map((e) => ReceiptModel.fromMap(e)).toList();
  }

  Future<ReceiptModel?> getReceiptById(int id) async {
    final rows = await db.rawQuery('''
      SELECT r.*, cb.name as cash_bank_name, j.journal_number
      FROM t_cash_receipt r
      LEFT JOIN m_cash_bank_account cb ON r.cash_bank_id = cb.id
      LEFT JOIN t_journal j ON r.journal_id = j.id
      WHERE r.id = ?
    ''', [id]);

    if (rows.isEmpty) return null;

    final detailRows = await db.rawQuery('''
      SELECT d.*, c.account_code, c.account_name
      FROM t_cash_receipt_detail d
      LEFT JOIN m_coa c ON d.coa_id = c.id
      WHERE d.receipt_id = ?
      ORDER BY d.id ASC
    ''', [id]);

    final details = detailRows.map((e) => ReceiptDetailModel.fromMap(e)).toList();
    return ReceiptModel.fromMap(rows.first, details: details);
  }

  Future<String> generateReceiptNumber() async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final prefix = 'KM-$today-';
    final rows = await db.rawQuery(
      'SELECT receipt_number FROM t_cash_receipt WHERE receipt_number LIKE ? ORDER BY receipt_number DESC LIMIT 1',
      ['$prefix%'],
    );
    if (rows.isEmpty) {
      return '${prefix}0001';
    }
    final lastCode = rows.first['receipt_number'] as String;
    final lastSeqStr = lastCode.split('-').last;
    final lastSeq = int.tryParse(lastSeqStr) ?? 0;
    final newSeq = (lastSeq + 1).toString().padLeft(4, '0');
    return '$prefix$newSeq';
  }

  Future<int> insertReceipt(ReceiptModel model, List<ReceiptDetailModel> details) async {
    return await db.transaction<int>((txn) async {
      final receiptId = await txn.insert('t_cash_receipt', model.toMap());
      for (var d in details) {
        final dMap = d.toMap();
        dMap['receipt_id'] = receiptId;
        await txn.insert('t_cash_receipt_detail', dMap);
      }
      return receiptId;
    });
  }

  Future<void> updateDraftReceipt(ReceiptModel model, List<ReceiptDetailModel> details) async {
    if (model.id == null) return;
    await db.transaction((txn) async {
      await txn.update(
        't_cash_receipt',
        model.toMap(),
        where: 'id = ? AND status = ?',
        whereArgs: [model.id, 'DRAFT'],
      );

      await txn.delete('t_cash_receipt_detail', where: 'receipt_id = ?', whereArgs: [model.id]);

      for (var d in details) {
        final dMap = d.toMap();
        dMap['receipt_id'] = model.id;
        await txn.insert('t_cash_receipt_detail', dMap);
      }
    });
  }

  Future<void> deleteDraftReceipt(int id) async {
    await db.transaction((txn) async {
      final receipt = await txn.query('t_cash_receipt', where: 'id = ?', whereArgs: [id]);
      if (receipt.isEmpty) throw Exception('Transaksi tidak ditemukan');
      if (receipt.first['status'] != 'DRAFT') {
        throw Exception('Hanya penerimaan kas/bank berstatus DRAFT yang dapat dihapus');
      }
      await txn.delete('t_cash_receipt_detail', where: 'receipt_id = ?', whereArgs: [id]);
      await txn.delete('t_cash_receipt', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> postReceipt(int id, String postedBy) async {
    await db.transaction((txn) async {
      final receiptRows = await txn.rawQuery('''
        SELECT r.*, cb.coa_id as bank_coa_id
        FROM t_cash_receipt r
        JOIN m_cash_bank_account cb ON r.cash_bank_id = cb.id
        WHERE r.id = ?
      ''', [id]);

      if (receiptRows.isEmpty) throw Exception('Penerimaan kas/bank tidak ditemukan');
      final r = receiptRows.first;

      if (r['status'] == 'POSTED') {
        throw Exception('Penerimaan kas/bank ini sudah diposting sebelumnya');
      }

      final bankCoaId = r['bank_coa_id'] as int?;
      if (bankCoaId == null) {
        throw Exception('Rekening Kas/Bank belum terhubung dengan akun COA');
      }

      final details = await txn.rawQuery(
        'SELECT * FROM t_cash_receipt_detail WHERE receipt_id = ?',
        [id],
      );

      if (details.isEmpty) {
        throw Exception('Detail transaksi penerimaan tidak boleh kosong');
      }

      final totalAmount = r['total_amount'] as int;
      int detailSum = 0;
      for (var d in details) {
        detailSum += (d['amount'] as int? ?? 0);
      }

      if (totalAmount != detailSum) {
        throw Exception('Total penerimaan (Rp $totalAmount) tidak sama dengan rincian detail (Rp $detailSum)');
      }

      final now = DateTime.now().toIso8601String();
      final today = DateFormat('yyyyMMdd').format(DateTime.now());
      final jrnPrefix = 'JKM-$today-';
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
        'journal_date': r['receipt_date'],
        'journal_type': 'JKM',
        'reference_number': r['receipt_number'],
        'description': 'Penerimaan: ${r['customer_name'] ?? ''} - ${r['description'] ?? ''}',
        'total_debit': totalAmount,
        'total_credit': totalAmount,
        'status': 'POSTED',
        'is_reversal': 0,
        'created_by': postedBy,
        'created_at': now,
        'posted_by': postedBy,
        'posted_at': now,
      });

      // 1. DEBIT Kas/Bank
      await txn.insert('t_journal_detail', {
        'journal_id': journalId,
        'coa_id': bankCoaId,
        'description': 'Kas Masuk - ${r['receipt_number']}',
        'debit': totalAmount,
        'credit': 0,
      });

      // 2. KREDIT Detail akun pendapatan/piutang dsb
      for (var d in details) {
        await txn.insert('t_journal_detail', {
          'journal_id': journalId,
          'coa_id': d['coa_id'],
          'description': d['description'] ?? 'Penerimaan',
          'debit': 0,
          'credit': d['amount'],
          'cash_flow_id': d['cash_flow_id'],
        });
      }

      // Update Saldo Kas/Bank
      await txn.rawUpdate('''
        UPDATE m_cash_bank_account
        SET current_balance = current_balance + ?, updated_at = ?
        WHERE id = ?
      ''', [totalAmount, now, r['cash_bank_id']]);

      // Update Status Receipt
      await txn.update(
        't_cash_receipt',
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
        'activity': 'POSTING_RECEIPT',
        'module': 'CASH_RECEIPT',
        'transaction_id': id.toString(),
        'document_number': r['receipt_number'],
        'before_data': 'DRAFT',
        'after_data': 'POSTED: Journal $journalNumber',
        'timestamp': now,
        'reason': 'Posting penerimaan kas/bank ke jurnal dan saldo buku',
      });
    });
  }
}

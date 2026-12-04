import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/TransferModel.dart';
import 'package:intl/intl.dart';

class TransferRepository {
  final Database db;

  TransferRepository(this.db);

  Future<List<TransferModel>> getAllTransfers({
    String? status,
    String? searchQuery,
  }) async {
    String whereClause = '1=1';
    List<dynamic> whereArgs = [];

    if (status != null && status != 'SEMUA') {
      whereClause += ' AND t.status = ?';
      whereArgs.add(status);
    }

    if (searchQuery != null && searchQuery.isNotEmpty) {
      whereClause += ' AND (t.transfer_number LIKE ? OR t.description LIKE ?)';
      final q = '%$searchQuery%';
      whereArgs.addAll([q, q]);
    }

    final sql = '''
      SELECT t.*, 
             sb.name as source_bank_name, 
             db.name as dest_bank_name, 
             j.journal_number
      FROM t_bank_transfer t
      LEFT JOIN m_cash_bank_account sb ON t.source_cash_bank_id = sb.id
      LEFT JOIN m_cash_bank_account db ON t.dest_cash_bank_id = db.id
      LEFT JOIN t_journal j ON t.journal_id = j.id
      WHERE $whereClause
      ORDER BY t.transfer_date DESC, t.id DESC
    ''';

    final rows = await db.rawQuery(sql, whereArgs);
    return rows.map((e) => TransferModel.fromMap(e)).toList();
  }

  Future<String> generateTransferNumber() async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final prefix = 'TRF-$today-';
    final rows = await db.rawQuery(
      'SELECT transfer_number FROM t_bank_transfer WHERE transfer_number LIKE ? ORDER BY transfer_number DESC LIMIT 1',
      ['$prefix%'],
    );
    if (rows.isEmpty) {
      return '${prefix}0001';
    }
    final lastCode = rows.first['transfer_number'] as String;
    final lastSeqStr = lastCode.split('-').last;
    final lastSeq = int.tryParse(lastSeqStr) ?? 0;
    final newSeq = (lastSeq + 1).toString().padLeft(4, '0');
    return '$prefix$newSeq';
  }

  Future<int> insertTransfer(TransferModel model) async {
    return await db.insert('t_bank_transfer', model.toMap());
  }

  Future<void> deleteDraftTransfer(int id) async {
    await db.transaction((txn) async {
      final transfer = await txn.query('t_bank_transfer', where: 'id = ?', whereArgs: [id]);
      if (transfer.isEmpty) throw Exception('Transaksi transfer tidak ditemukan');
      if (transfer.first['status'] != 'DRAFT') {
        throw Exception('Hanya transfer kas/bank berstatus DRAFT yang dapat dihapus');
      }
      await txn.delete('t_bank_transfer', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> postTransfer(int id, String postedBy) async {
    await db.transaction((txn) async {
      final transferRows = await txn.rawQuery('''
        SELECT t.*, 
               sb.coa_id as source_coa_id,
               db.coa_id as dest_coa_id
        FROM t_bank_transfer t
        JOIN m_cash_bank_account sb ON t.source_cash_bank_id = sb.id
        JOIN m_cash_bank_account db ON t.dest_cash_bank_id = db.id
        WHERE t.id = ?
      ''', [id]);

      if (transferRows.isEmpty) throw Exception('Transaksi transfer tidak ditemukan');
      final t = transferRows.first;

      if (t['status'] == 'POSTED') {
        throw Exception('Transfer ini sudah diposting sebelumnya');
      }

      final sourceCoaId = t['source_coa_id'] as int?;
      final destCoaId = t['dest_coa_id'] as int?;

      if (sourceCoaId == null || destCoaId == null) {
        throw Exception('Rekening asal atau rekening tujuan belum terhubung dengan akun COA');
      }

      final amount = t['amount'] as int;
      final feeAmount = t['fee_amount'] as int? ?? 0;
      final totalDeduction = amount + feeAmount;

      final now = DateTime.now().toIso8601String();
      final today = DateFormat('yyyyMMdd').format(DateTime.now());
      final jrnPrefix = 'JU-$today-';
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
        'journal_date': t['transfer_date'],
        'journal_type': 'JU',
        'reference_number': t['transfer_number'],
        'description': 'Transfer Bank: ${t['description'] ?? ''}',
        'total_debit': totalDeduction,
        'total_credit': totalDeduction,
        'status': 'POSTED',
        'is_reversal': 0,
        'created_by': postedBy,
        'created_at': now,
        'posted_by': postedBy,
        'posted_at': now,
      });

      // 1. DEBIT Rekening Tujuan
      await txn.insert('t_journal_detail', {
        'journal_id': journalId,
        'coa_id': destCoaId,
        'description': 'Penerimaan Transfer - ${t['transfer_number']}',
        'debit': amount,
        'credit': 0,
      });

      // 2. (Optional) DEBIT Biaya Administrasi Bank
      if (feeAmount > 0) {
        // Cari COA beban bank (6201 Beban Bunga atau beban operasional)
        final feeCoaRows = await txn.rawQuery(
          "SELECT id FROM m_coa WHERE account_code = '6201' OR account_category = 'Beban Operasional' LIMIT 1",
        );
        final feeCoaId = feeCoaRows.isNotEmpty ? feeCoaRows.first['id'] as int : destCoaId;

        await txn.insert('t_journal_detail', {
          'journal_id': journalId,
          'coa_id': feeCoaId,
          'description': 'Biaya Transfer Bank - ${t['transfer_number']}',
          'debit': feeAmount,
          'credit': 0,
        });
      }

      // 3. KREDIT Rekening Asal
      await txn.insert('t_journal_detail', {
        'journal_id': journalId,
        'coa_id': sourceCoaId,
        'description': 'Pengeluaran Transfer - ${t['transfer_number']}',
        'debit': 0,
        'credit': totalDeduction,
      });

      // Update Saldo Rekening Asal & Tujuan
      await txn.rawUpdate('''
        UPDATE m_cash_bank_account
        SET current_balance = current_balance - ?, updated_at = ?
        WHERE id = ?
      ''', [totalDeduction, now, t['source_cash_bank_id']]);

      await txn.rawUpdate('''
        UPDATE m_cash_bank_account
        SET current_balance = current_balance + ?, updated_at = ?
        WHERE id = ?
      ''', [amount, now, t['dest_cash_bank_id']]);

      // Update Status Transfer
      await txn.update(
        't_bank_transfer',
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
        'activity': 'POSTING_TRANSFER',
        'module': 'BANK_TRANSFER',
        'transaction_id': id.toString(),
        'document_number': t['transfer_number'],
        'before_data': 'DRAFT',
        'after_data': 'POSTED: Journal $journalNumber',
        'timestamp': now,
        'reason': 'Posting transfer antar rekening bank ke jurnal dan mutasi kas',
      });
    });
  }
}

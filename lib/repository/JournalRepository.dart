import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/JournalModel.dart';
import 'package:myfinance/utils/snackbar_helper.dart';
import 'package:intl/intl.dart';

class JournalRepository {
  final Database _db;

  JournalRepository(this._db);

  Future<List<JournalModel>> getAllJournals({
    String? status,
    String? type,
    String? search,
    String? startDate,
    String? endDate,
  }) async {
    try {
      String query = 'SELECT * FROM t_journal';
      List<String> whereClauses = [];
      List<dynamic> whereArgs = [];

      if (status != null && status.isNotEmpty && status != 'SEMUA') {
        whereClauses.add('status = ?');
        whereArgs.add(status);
      }

      if (type != null && type.isNotEmpty && type != 'SEMUA') {
        whereClauses.add('journal_type = ?');
        whereArgs.add(type);
      }

      if (startDate != null && startDate.isNotEmpty) {
        whereClauses.add('journal_date >= ?');
        whereArgs.add(startDate);
      }

      if (endDate != null && endDate.isNotEmpty) {
        whereClauses.add('journal_date <= ?');
        whereArgs.add(endDate);
      }

      if (search != null && search.isNotEmpty) {
        whereClauses.add('(journal_number LIKE ? OR reference_number LIKE ? OR description LIKE ?)');
        whereArgs.add('%$search%');
        whereArgs.add('%$search%');
        whereArgs.add('%$search%');
      }

      if (whereClauses.isNotEmpty) {
        query += ' WHERE ${whereClauses.join(" AND ")}';
      }

      query += ' ORDER BY journal_date DESC, id DESC';

      final List<Map<String, dynamic>> maps = await _db.rawQuery(query, whereArgs);
      return List.generate(maps.length, (i) => JournalModel.fromMap(maps[i]));
    } catch (e) {
      print('❌ ERROR [getAllJournals]: $e');
      SnackbarHelper.danger('Gagal memuat daftar jurnal: $e');
      return [];
    }
  }

  Future<JournalModel?> getJournalById(int id) async {
    try {
      final headerRes = await _db.query('t_journal', where: 'id = ?', whereArgs: [id], limit: 1);
      if (headerRes.isEmpty) return null;

      final detailRes = await _db.query(
        't_journal_detail',
        where: 'journal_id = ?',
        whereArgs: [id],
        orderBy: 'debit DESC, id ASC',
      );

      final details = List.generate(detailRes.length, (i) => JournalDetailModel.fromMap(detailRes[i]));
      return JournalModel.fromMap(headerRes.first, details: details);
    } catch (e) {
      print('❌ ERROR [getJournalById]: $e');
      return null;
    }
  }

  Future<String> generateJournalNumber(String type) async {
    try {
      final dateStr = DateFormat('yyMM').format(DateTime.now());
      String prefix = type;
      if (prefix.isEmpty) prefix = 'JU';

      final result = await _db.rawQuery(
        '''
        SELECT journal_number FROM t_journal 
        WHERE journal_number LIKE ? 
        ORDER BY id DESC LIMIT 1
        ''',
        ['$prefix-$dateStr-%'],
      );

      int nextSeq = 1;
      if (result.isNotEmpty && result.first['journal_number'] != null) {
        final lastNum = result.first['journal_number'].toString();
        final parts = lastNum.split('-');
        if (parts.length == 3) {
          nextSeq = (int.tryParse(parts[2]) ?? 0) + 1;
        }
      }

      return '$prefix-$dateStr-${nextSeq.toString().padLeft(4, '0')}';
    } catch (e) {
      final dateStr = DateFormat('yyMM').format(DateTime.now());
      return '$type-$dateStr-0001';
    }
  }

  Future<bool> insertJournal(JournalModel journal, List<JournalDetailModel> details) async {
    try {
      return await _db.transaction((txn) async {
        final headerMap = journal.toMap();
        headerMap.remove('id');
        final journalId = await txn.insert('t_journal', headerMap);

        for (var d in details) {
          final detailMap = d.toMap(parentJournalId: journalId);
          detailMap.remove('id');
          await txn.insert('t_journal_detail', detailMap);
        }

        // Catat Audit Log
        await txn.insert('audit_accounting', {
          'user_id': journal.createdBy ?? 'SYSTEM',
          'activity': 'CREATE_JOURNAL',
          'module': 'JOURNAL',
          'transaction_id': journalId.toString(),
          'document_number': journal.journalNumber,
          'before_data': null,
          'after_data': 'Debit: ${journal.totalDebit}, Credit: ${journal.totalCredit}, Status: ${journal.status}',
          'timestamp': DateTime.now().toIso8601String(),
          'reason': journal.description,
        });

        return true;
      });
    } catch (e) {
      print('❌ ERROR [insertJournal]: $e');
      SnackbarHelper.danger('Gagal menyimpan jurnal: $e');
      return false;
    }
  }

  Future<bool> updateDraftJournal(JournalModel journal, List<JournalDetailModel> details) async {
    try {
      if (journal.id == null) return false;

      // Cek apakah jurnal masih draft
      final check = await _db.query('t_journal', where: 'id = ?', whereArgs: [journal.id], limit: 1);
      if (check.isEmpty || check.first['status'] != 'DRAFT') {
        SnackbarHelper.warning('Jurnal yang sudah diposting atau dibatalkan tidak boleh diedit.');
        return false;
      }

      return await _db.transaction((txn) async {
        final headerMap = journal.toMap();
        await txn.update('t_journal', headerMap, where: 'id = ?', whereArgs: [journal.id]);

        // Hapus detail lama, masukkan detail baru
        await txn.delete('t_journal_detail', where: 'journal_id = ?', whereArgs: [journal.id]);
        for (var d in details) {
          final detailMap = d.toMap(parentJournalId: journal.id);
          detailMap.remove('id');
          await txn.insert('t_journal_detail', detailMap);
        }

        await txn.insert('audit_accounting', {
          'user_id': journal.createdBy ?? 'SYSTEM',
          'activity': 'UPDATE_DRAFT_JOURNAL',
          'module': 'JOURNAL',
          'transaction_id': journal.id.toString(),
          'document_number': journal.journalNumber,
          'before_data': 'Total: ${check.first['total_debit']}',
          'after_data': 'Total: ${journal.totalDebit}',
          'timestamp': DateTime.now().toIso8601String(),
          'reason': 'Edit draft journal',
        });

        return true;
      });
    } catch (e) {
      print('❌ ERROR [updateDraftJournal]: $e');
      SnackbarHelper.danger('Gagal memperbarui jurnal: $e');
      return false;
    }
  }

  Future<bool> deleteDraftJournal(int journalId) async {
    try {
      final check = await _db.query('t_journal', where: 'id = ?', whereArgs: [journalId], limit: 1);
      if (check.isEmpty) return false;
      if (check.first['status'] != 'DRAFT') {
        SnackbarHelper.warning('Hanya jurnal berstatus DRAFT yang dapat dihapus.');
        return false;
      }

      return await _db.transaction((txn) async {
        await txn.delete('t_journal_detail', where: 'journal_id = ?', whereArgs: [journalId]);
        final rows = await txn.delete('t_journal', where: 'id = ?', whereArgs: [journalId]);

        await txn.insert('audit_accounting', {
          'user_id': 'SYSTEM',
          'activity': 'DELETE_DRAFT_JOURNAL',
          'module': 'JOURNAL',
          'transaction_id': journalId.toString(),
          'document_number': check.first['journal_number']?.toString(),
          'before_data': 'DRAFT',
          'after_data': 'DELETED',
          'timestamp': DateTime.now().toIso8601String(),
          'reason': 'Delete draft journal',
        });

        return rows > 0;
      });
    } catch (e) {
      print('❌ ERROR [deleteDraftJournal]: $e');
      SnackbarHelper.danger('Gagal menghapus jurnal: $e');
      return false;
    }
  }

  Future<bool> postJournal(int journalId, String username) async {
    try {
      final journal = await getJournalById(journalId);
      if (journal == null) {
        SnackbarHelper.warning('Jurnal tidak ditemukan.');
        return false;
      }

      if (journal.status == 'POSTED') {
        SnackbarHelper.warning('Jurnal ini sudah diposting sebelumnya.');
        return false;
      }

      if (journal.totalDebit != journal.totalCredit || journal.totalDebit <= 0) {
        SnackbarHelper.warning('Jurnal tidak seimbang! Total Debit (Rp ${journal.totalDebit}) harus sama dengan Kredit (Rp ${journal.totalCredit}).');
        return false;
      }

      if (journal.details.length < 2) {
        SnackbarHelper.warning('Jurnal harus memiliki minimal 2 baris transaksi.');
        return false;
      }

      final now = DateTime.now().toIso8601String();

      return await _db.transaction((txn) async {
        final rows = await txn.update(
          't_journal',
          {
            'status': 'POSTED',
            'posted_by': username,
            'posted_at': now,
          },
          where: 'id = ?',
          whereArgs: [journalId],
        );

        await txn.insert('audit_accounting', {
          'user_id': username,
          'activity': 'POST_JOURNAL',
          'module': 'JOURNAL',
          'transaction_id': journalId.toString(),
          'document_number': journal.journalNumber,
          'before_data': 'DRAFT',
          'after_data': 'POSTED',
          'timestamp': now,
          'reason': 'Posting general journal to ledger',
        });

        return rows > 0;
      });
    } catch (e) {
      print('❌ ERROR [postJournal]: $e');
      SnackbarHelper.danger('Gagal memposting jurnal: $e');
      return false;
    }
  }

  Future<bool> reverseJournal(int journalId, String reason, String username) async {
    try {
      final orig = await getJournalById(journalId);
      if (orig == null) return false;

      if (orig.status != 'POSTED') {
        SnackbarHelper.warning('Hanya jurnal berstatus POSTED yang dapat di-reverse.');
        return false;
      }

      final now = DateTime.now().toIso8601String();
      final dateToday = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final revNumber = await generateJournalNumber('JU');

      return await _db.transaction((txn) async {
        // 1. Buat Header Jurnal Pembalik
        final reversalJournalId = await txn.insert('t_journal', {
          'uuid': 'REV-${orig.uuid}',
          'journal_number': revNumber,
          'journal_date': dateToday,
          'reference_number': 'REV: ${orig.journalNumber}',
          'journal_type': 'JU',
          'description': 'Jurnal Pembalik (${orig.journalNumber}): $reason',
          'period_id': orig.periodId,
          'total_debit': orig.totalCredit,
          'total_credit': orig.totalDebit,
          'status': 'POSTED',
          'source_module': 'REVERSAL',
          'source_id': orig.id.toString(),
          'source_document': orig.journalNumber,
          'created_by': username,
          'created_at': now,
          'posted_by': username,
          'posted_at': now,
        });

        // 2. Balik posisi Debit & Kredit detail jurnal
        for (var d in orig.details) {
          await txn.insert('t_journal_detail', {
            'journal_id': reversalJournalId,
            'coa_id': d.coaId,
            'account_code': d.accountCode,
            'account_name': d.accountName,
            'description': 'Reversal: ${d.description ?? ''}',
            'debit': d.credit, // Dibalik
            'credit': d.debit, // Dibalik
            'reference': orig.journalNumber,
            'cash_flow_id': d.cashFlowId,
          });
        }

        // 3. Update status jurnal asli menjadi REVERSED
        await txn.update(
          't_journal',
          {
            'status': 'REVERSED',
            'reversed_by': username,
            'reversed_at': now,
          },
          where: 'id = ?',
          whereArgs: [journalId],
        );

        // 4. Catat di tabel riwayat pembalik t_journal_reversal
        await txn.insert('t_journal_reversal', {
          'original_journal_id': journalId,
          'reversal_journal_id': reversalJournalId,
          'reason': reason,
          'reversed_by': username,
          'reversed_at': now,
        });

        // 5. Audit Log
        await txn.insert('audit_accounting', {
          'user_id': username,
          'activity': 'REVERSE_JOURNAL',
          'module': 'JOURNAL',
          'transaction_id': journalId.toString(),
          'document_number': orig.journalNumber,
          'before_data': 'POSTED',
          'after_data': 'REVERSED (Reversal: $revNumber)',
          'timestamp': now,
          'reason': reason,
        });

        return true;
      });
    } catch (e) {
      print('❌ ERROR [reverseJournal]: $e');
      SnackbarHelper.danger('Gagal membalik jurnal: $e');
      return false;
    }
  }
}

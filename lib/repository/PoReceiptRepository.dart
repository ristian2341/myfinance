import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/models/PoReceiptModel.dart';

class PoReceiptRepository {
  final Database db;

  PoReceiptRepository(this.db);

  Future<List<PoReceiptModel>> getAll({
    String? status,
    String? paymentStatus,
    String? search,
  }) async {
    final List<String> where = [];
    final List<dynamic> args = [];

    if (status != null && status != 'SEMUA') {
      where.add('r.status = ?');
      args.add(status);
    }
    if (paymentStatus != null && paymentStatus != 'SEMUA') {
      where.add('r.payment_status = ?');
      args.add(paymentStatus);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add(
        '(r.receipt_number LIKE ? OR r.po_number LIKE ? OR r.supplier_name LIKE ? OR r.description LIKE ?)',
      );
      final q = '%${search.trim()}%';
      args.addAll([q, q, q, q]);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT r.*,
             j.journal_number,
             ap.account_code as ap_account_code,
             ap.account_name as ap_account_name
      FROM t_po_receipt r
      LEFT JOIN t_journal j ON r.journal_id = j.id
      LEFT JOIN m_coa ap ON r.ap_coa_id = ap.id
      $whereClause
      ORDER BY r.receipt_date DESC, r.id DESC
    ''', args);

    return rows.map((e) => PoReceiptModel.fromMap(e)).toList();
  }

  Future<PoReceiptModel?> getById(int id) async {
    final rows = await db.rawQuery('''
      SELECT r.*,
             j.journal_number,
             ap.account_code as ap_account_code,
             ap.account_name as ap_account_name
      FROM t_po_receipt r
      LEFT JOIN t_journal j ON r.journal_id = j.id
      LEFT JOIN m_coa ap ON r.ap_coa_id = ap.id
      WHERE r.id = ?
      LIMIT 1
    ''', [id]);
    if (rows.isEmpty) return null;

    final detailRows = await db.rawQuery('''
      SELECT d.*, c.account_code, c.account_name
      FROM t_po_receipt_detail d
      LEFT JOIN m_coa c ON d.coa_id = c.id
      WHERE d.receipt_id = ?
      ORDER BY d.id ASC
    ''', [id]);

    final details =
        detailRows.map((e) => PoReceiptDetailModel.fromMap(e)).toList();
    return PoReceiptModel.fromMap(rows.first, details: details);
  }

  Future<String> generateReceiptNumber() async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final prefix = 'GR-$today-';
    final rows = await db.rawQuery(
      'SELECT receipt_number FROM t_po_receipt WHERE receipt_number LIKE ? ORDER BY receipt_number DESC LIMIT 1',
      ['$prefix%'],
    );
    int seq = 1;
    if (rows.isNotEmpty) {
      final last = rows.first['receipt_number'].toString();
      seq = (int.tryParse(last.split('-').last) ?? 0) + 1;
    }
    return '$prefix${seq.toString().padLeft(4, '0')}';
  }

  Future<int> insert(
    PoReceiptModel model,
    List<PoReceiptDetailModel> details,
  ) async {
    return await db.transaction<int>((txn) async {
      final header = model.toMap();
      header.remove('id');
      final receiptId = await txn.insert('t_po_receipt', header);

      for (var d in details) {
        final dMap = d.toMap();
        dMap.remove('id');
        dMap['receipt_id'] = receiptId;
        await txn.insert('t_po_receipt_detail', dMap);
      }
      return receiptId;
    });
  }

  Future<void> updateDraft(
    PoReceiptModel model,
    List<PoReceiptDetailModel> details,
  ) async {
    if (model.id == null) return;
    await db.transaction((txn) async {
      final header = model.toMap();
      header.remove('id');
      await txn.update(
        't_po_receipt',
        header,
        where: 'id = ? AND status = ?',
        whereArgs: [model.id, 'DRAFT'],
      );
      await txn.delete(
        't_po_receipt_detail',
        where: 'receipt_id = ?',
        whereArgs: [model.id],
      );
      for (var d in details) {
        final dMap = d.toMap();
        dMap.remove('id');
        dMap['receipt_id'] = model.id;
        await txn.insert('t_po_receipt_detail', dMap);
      }
    });
  }

  Future<void> deleteDraft(int id) async {
    await db.transaction((txn) async {
      final check = await txn.query(
        't_po_receipt',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (check.isEmpty) throw Exception('PO Receipt tidak ditemukan');
      if (check.first['status'] != 'DRAFT') {
        throw Exception('Hanya PO Receipt berstatus DRAFT yang dapat dihapus');
      }
      await txn.delete(
        't_po_receipt_detail',
        where: 'receipt_id = ?',
        whereArgs: [id],
      );
      await txn.delete('t_po_receipt', where: 'id = ?', whereArgs: [id]);
    });
  }

  /// Posting PO Receipt -> langsung membuat Jurnal Otomatis ke t_journal & t_journal_detail
  /// Debit: COA masing-masing barang (berdasarkan Master Barang / Type Barang)
  /// Kredit: Akun Hutang Usaha (ap_coa_id / default 2101)
  Future<void> postReceipt(int id, String postedBy) async {
    await db.transaction((txn) async {
      final headerRows = await txn.query(
        't_po_receipt',
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      if (headerRows.isEmpty) throw Exception('PO Receipt tidak ditemukan');
      final r = headerRows.first;
      if (r['status'] == 'POSTED') {
        throw Exception('PO Receipt ini sudah diposting ke jurnal');
      }

      final details = await txn.query(
        't_po_receipt_detail',
        where: 'receipt_id = ?',
        whereArgs: [id],
      );
      if (details.isEmpty) {
        throw Exception('Detail barang PO Receipt tidak boleh kosong');
      }

      // Resolve AP COA (default 2101 - Hutang Usaha)
      int? apCoaId = r['ap_coa_id'] as int?;
      if (apCoaId == null) {
        final apRes = await txn.query(
          'm_coa',
          where: 'account_code = ?',
          whereArgs: ['2101'],
          limit: 1,
        );
        if (apRes.isEmpty) {
          throw Exception('Akun COA Hutang Usaha (2101) tidak ditemukan');
        }
        apCoaId = apRes.first['id'] as int;
      }

      final apCoaRow = await txn.query(
        'm_coa',
        where: 'id = ?',
        whereArgs: [apCoaId],
        limit: 1,
      );
      if (apCoaRow.isEmpty) {
        throw Exception('Akun COA Hutang tidak valid');
      }
      final apCode = apCoaRow.first['account_code'].toString();
      final apName = apCoaRow.first['account_name'].toString();

      final totalAmount = (r['total_amount'] as num? ?? 0).toInt();
      if (totalAmount <= 0) {
        throw Exception('Total nilai PO Receipt harus lebih dari 0');
      }

      // Ambil periode akuntansi aktif
      final periodRows = await txn.query(
        't_accounting_period',
        where: 'status = ? AND is_closed = 0',
        whereArgs: ['OPEN'],
        orderBy: 'id DESC',
        limit: 1,
      );
      final int? periodId =
          periodRows.isNotEmpty ? periodRows.first['id'] as int : null;

      // Generate Nomor Jurnal (JU-yyMM-XXXX)
      final now = DateTime.now().toIso8601String();
      final ym = DateFormat('yyMM').format(DateTime.now());
      final jrnPrefix = 'JU-$ym-';
      final lastJrn = await txn.rawQuery(
        'SELECT journal_number FROM t_journal WHERE journal_number LIKE ? ORDER BY id DESC LIMIT 1',
        ['$jrnPrefix%'],
      );
      int nextSeq = 1;
      if (lastJrn.isNotEmpty) {
        final lastNum = lastJrn.first['journal_number'].toString();
        final parts = lastNum.split('-');
        if (parts.length == 3) {
          nextSeq = (int.tryParse(parts[2]) ?? 0) + 1;
        }
      }
      final journalNumber = '$jrnPrefix${nextSeq.toString().padLeft(4, '0')}';

      final journalId = await txn.insert('t_journal', {
        'uuid': 'JRN-GR-${DateTime.now().millisecondsSinceEpoch}',
        'journal_number': journalNumber,
        'journal_date': r['receipt_date'],
        'reference_number': r['receipt_number'],
        'journal_type': 'JU',
        'description':
            'Penerimaan Pembelian ${r['receipt_number']} - ${r['supplier_name']}',
        'period_id': periodId,
        'total_debit': totalAmount,
        'total_credit': totalAmount,
        'status': 'POSTED',
        'source_module': 'PO_RECEIPT',
        'source_id': id.toString(),
        'source_document': r['receipt_number'],
        'created_by': postedBy,
        'created_at': now,
        'posted_by': postedBy,
        'posted_at': now,
      });

      // 1. DEBIT: Akun COA per item detail & tambah stok barang
      for (var d in details) {
        final int? itemCoaId = d['coa_id'] as int?;
        if (itemCoaId == null) {
          throw Exception(
            'Barang "${d['item_name']}" belum memiliki akun COA untuk jurnal otomatis',
          );
        }
        final coaRow = await txn.query(
          'm_coa',
          where: 'id = ?',
          whereArgs: [itemCoaId],
          limit: 1,
        );
        if (coaRow.isEmpty) {
          throw Exception('Akun COA untuk "${d['item_name']}" tidak ditemukan');
        }

        final int subtotal = (d['subtotal'] as num? ?? 0).toInt();
        await txn.insert('t_journal_detail', {
          'journal_id': journalId,
          'coa_id': itemCoaId,
          'account_code': coaRow.first['account_code'].toString(),
          'account_name': coaRow.first['account_name'].toString(),
          'description':
              'Terima ${d['item_name']} (${d['qty']} ${d['unit']}) - ${r['receipt_number']}',
          'debit': subtotal,
          'credit': 0,
          'reference': r['receipt_number'],
        });

        // Update stok master barang jika tertaut ke m_item
        final int? itemId = d['item_id'] as int?;
        final double qty = (d['qty'] as num? ?? 0).toDouble();
        if (itemId != null && qty > 0) {
          await txn.rawUpdate(
            'UPDATE m_item SET current_stock = current_stock + ?, updated_at = ? WHERE id = ?',
            [qty, now, itemId],
          );
        }
      }

      // 2. KREDIT: Hutang Usaha
      await txn.insert('t_journal_detail', {
        'journal_id': journalId,
        'coa_id': apCoaId,
        'account_code': apCode,
        'account_name': apName,
        'description':
            'Hutang Pembelian ${r['supplier_name']} (${r['receipt_number']})',
        'debit': 0,
        'credit': totalAmount,
        'reference': r['receipt_number'],
      });

      // Update status PO jika PO Receipt berasal dari PO
      final int? poId = r['po_id'] as int?;
      if (poId != null) {
        for (var d in details) {
          final int? itemId = d['item_id'] as int?;
          final double qty = (d['qty'] as num? ?? 0).toDouble();
          if (itemId != null && qty > 0) {
            await txn.rawUpdate(
              'UPDATE t_purchase_order_detail SET received_qty = received_qty + ? WHERE po_id = ? AND item_id = ?',
              [qty, poId, itemId],
            );
          }
        }
        await txn.update(
          't_purchase_order',
          {'status': 'RECEIVED', 'updated_at': now},
          where: 'id = ?',
          whereArgs: [poId],
        );
      }

      // Update status PO Receipt
      await txn.update(
        't_po_receipt',
        {
          'ap_coa_id': apCoaId,
          'status': 'POSTED',
          'journal_id': journalId,
          'posted_by': postedBy,
          'posted_at': now,
        },
        where: 'id = ?',
        whereArgs: [id],
      );

      // Audit Log Accounting
      await txn.insert('audit_accounting', {
        'user_id': postedBy,
        'activity': 'POSTING_PO_RECEIPT',
        'module': 'PO_RECEIPT',
        'transaction_id': id.toString(),
        'document_number': r['receipt_number'],
        'before_data': 'DRAFT',
        'after_data': 'POSTED: Journal $journalNumber (Rp $totalAmount)',
        'timestamp': now,
        'reason': 'Posting penerimaan pembelian ke jurnal otomatis',
      });
    });
  }
}

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/models/PurchasePaymentModel.dart';

class PurchasePaymentRepository {
  final Database db;

  PurchasePaymentRepository(this.db);

  Future<List<PurchasePaymentModel>> getAll({String? search}) async {
    final List<String> where = [];
    final List<dynamic> args = [];

    if (search != null && search.trim().isNotEmpty) {
      where.add(
        '(p.payment_number LIKE ? OR p.receipt_number LIKE ? OR p.supplier_name LIKE ?)',
      );
      final q = '%${search.trim()}%';
      args.addAll([q, q, q]);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT p.*,
             cb.name as cash_bank_name,
             j.journal_number
      FROM t_purchase_payment p
      LEFT JOIN m_cash_bank_account cb ON p.cash_bank_id = cb.id
      LEFT JOIN t_journal j ON p.journal_id = j.id
      $whereClause
      ORDER BY p.payment_date DESC, p.id DESC
    ''', args);

    return rows.map((e) => PurchasePaymentModel.fromMap(e)).toList();
  }

  Future<String> generatePaymentNumber() async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final prefix = 'PP-$today-';
    final rows = await db.rawQuery(
      'SELECT payment_number FROM t_purchase_payment WHERE payment_number LIKE ? ORDER BY payment_number DESC LIMIT 1',
      ['$prefix%'],
    );
    int seq = 1;
    if (rows.isNotEmpty) {
      final last = rows.first['payment_number'].toString();
      seq = (int.tryParse(last.split('-').last) ?? 0) + 1;
    }
    return '$prefix${seq.toString().padLeft(4, '0')}';
  }

  /// Simpan Pembayaran Pembelian & Langsung Posting ke Jurnal Accounting + Potong Saldo Kas/Bank
  /// Debit: Hutang Usaha (dari ap_coa_id PO Receipt / default 2101)
  /// Kredit: Akun Kas/Bank (dari m_cash_bank_account.coa_id)
  Future<int> createAndPostPayment(
    PurchasePaymentModel model,
    String postedBy,
  ) async {
    return await db.transaction<int>((txn) async {
      // 1. Validasi PO Receipt
      final recRows = await txn.query(
        't_po_receipt',
        where: 'id = ?',
        whereArgs: [model.poReceiptId],
        limit: 1,
      );
      if (recRows.isEmpty) {
        throw Exception('Nomor PO Receipt tidak ditemukan');
      }
      final rec = recRows.first;
      if (rec['status'] != 'POSTED') {
        throw Exception('PO Receipt harus berstatus POSTED sebelum dibayar');
      }

      final int totalAmount = (rec['total_amount'] as num? ?? 0).toInt();
      final int paidAmount = (rec['paid_amount'] as num? ?? 0).toInt();
      final int remaining = totalAmount - paidAmount;

      if (model.amount <= 0) {
        throw Exception('Jumlah pembayaran harus lebih dari 0');
      }
      if (model.amount > remaining) {
        throw Exception(
          'Jumlah pembayaran melebihi sisa tagihan PO Receipt (Sisa: Rp $remaining)',
        );
      }

      // 2. Validasi Rekening Kas/Bank & COA-nya
      final bankRows = await txn.query(
        'm_cash_bank_account',
        where: 'id = ?',
        whereArgs: [model.cashBankId],
        limit: 1,
      );
      if (bankRows.isEmpty) {
        throw Exception('Rekening Kas/Bank tidak ditemukan');
      }
      final bank = bankRows.first;
      final int? bankCoaId = bank['coa_id'] as int?;
      if (bankCoaId == null) {
        throw Exception('Rekening Kas/Bank belum terhubung dengan akun COA');
      }
      final bankCoaRows = await txn.query(
        'm_coa',
        where: 'id = ?',
        whereArgs: [bankCoaId],
        limit: 1,
      );
      if (bankCoaRows.isEmpty) {
        throw Exception('Akun COA Kas/Bank tidak ditemukan');
      }
      final bankCoaCode = bankCoaRows.first['account_code'].toString();
      final bankCoaName = bankCoaRows.first['account_name'].toString();

      // 3. Resolve AP COA dari PO Receipt (default 2101)
      int? apCoaId = rec['ap_coa_id'] as int?;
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
      final apCoaRows = await txn.query(
        'm_coa',
        where: 'id = ?',
        whereArgs: [apCoaId],
        limit: 1,
      );
      if (apCoaRows.isEmpty) {
        throw Exception('Akun COA Hutang Usaha tidak valid');
      }
      final apCoaCode = apCoaRows.first['account_code'].toString();
      final apCoaName = apCoaRows.first['account_name'].toString();

      // 4. Periode akuntansi aktif
      final periodRows = await txn.query(
        't_accounting_period',
        where: 'status = ? AND is_closed = 0',
        whereArgs: ['OPEN'],
        orderBy: 'id DESC',
        limit: 1,
      );
      final int? periodId =
          periodRows.isNotEmpty ? periodRows.first['id'] as int : null;

      // 5. Generate Nomor Jurnal Kas Keluar (JKK-yyMM-XXXX)
      final now = DateTime.now().toIso8601String();
      final ym = DateFormat('yyMM').format(DateTime.now());
      final jrnPrefix = 'JKK-$ym-';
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
        'uuid': 'JRN-PP-${DateTime.now().millisecondsSinceEpoch}',
        'journal_number': journalNumber,
        'journal_date': model.paymentDate,
        'reference_number': model.paymentNumber,
        'journal_type': 'JKK',
        'description':
            'Pembayaran Pembelian ${rec['receipt_number']} (${rec['supplier_name']})',
        'period_id': periodId,
        'total_debit': model.amount,
        'total_credit': model.amount,
        'status': 'POSTED',
        'source_module': 'PURCHASE_PAYMENT',
        'source_id': model.poReceiptId.toString(),
        'source_document': model.paymentNumber,
        'created_by': postedBy,
        'created_at': now,
        'posted_by': postedBy,
        'posted_at': now,
      });

      // DEBIT: Hutang Usaha
      await txn.insert('t_journal_detail', {
        'journal_id': journalId,
        'coa_id': apCoaId,
        'account_code': apCoaCode,
        'account_name': apCoaName,
        'description':
            'Pelunasan PO Receipt ${rec['receipt_number']} - ${rec['supplier_name']}',
        'debit': model.amount,
        'credit': 0,
        'reference': model.paymentNumber,
      });

      // KREDIT: Kas / Bank
      await txn.insert('t_journal_detail', {
        'journal_id': journalId,
        'coa_id': bankCoaId,
        'account_code': bankCoaCode,
        'account_name': bankCoaName,
        'description':
            'Pembayaran ${bank['name']} - ${model.paymentNumber}',
        'debit': 0,
        'credit': model.amount,
        'reference': model.paymentNumber,
      });

      // 6. Simpan Pembayaran Pembelian
      final payMap = model.toMap();
      payMap.remove('id');
      payMap['supplier_name'] = rec['supplier_name'];
      payMap['receipt_number'] = rec['receipt_number'];
      payMap['status'] = 'POSTED';
      payMap['journal_id'] = journalId;
      payMap['posted_by'] = postedBy;
      payMap['posted_at'] = now;
      payMap['created_at'] = payMap['created_at'] ?? now;

      final paymentId = await txn.insert('t_purchase_payment', payMap);

      // 7. Kurangi Saldo Kas/Bank
      await txn.rawUpdate(
        'UPDATE m_cash_bank_account SET current_balance = current_balance - ?, updated_at = ? WHERE id = ?',
        [model.amount, now, model.cashBankId],
      );

      // 8. Update paid_amount & payment_status di PO Receipt
      final newPaid = paidAmount + model.amount;
      final newPayStatus = newPaid >= totalAmount ? 'PAID' : 'PARTIAL';
      await txn.update(
        't_po_receipt',
        {
          'paid_amount': newPaid,
          'payment_status': newPayStatus,
        },
        where: 'id = ?',
        whereArgs: [model.poReceiptId],
      );

      // 9. Audit Log
      await txn.insert('audit_finance', {
        'user_id': postedBy,
        'activity': 'PURCHASE_PAYMENT',
        'module': 'PURCHASE_PAYMENT',
        'transaction_id': paymentId.toString(),
        'document_number': model.paymentNumber,
        'before_data': 'UNPAID/PARTIAL (Paid: $paidAmount)',
        'after_data': 'POSTED: Journal $journalNumber (Paid: $newPaid, Status: $newPayStatus)',
        'timestamp': now,
        'reason': 'Pembayaran pembelian untuk PO Receipt ${rec['receipt_number']}',
      });

      return paymentId;
    });
  }
}

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/models/PurchaseOrderModel.dart';

class PurchaseOrderRepository {
  final Database db;

  PurchaseOrderRepository(this.db);

  Future<List<PurchaseOrderModel>> getAll({
    String? status,
    String? search,
  }) async {
    final List<String> where = [];
    final List<dynamic> args = [];

    if (status != null && status != 'SEMUA') {
      where.add('status = ?');
      args.add(status);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(po_number LIKE ? OR pr_number LIKE ? OR supplier_name LIKE ? OR description LIKE ?)');
      final q = '%${search.trim()}%';
      args.addAll([q, q, q, q]);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT * FROM t_purchase_order
      $whereClause
      ORDER BY po_date DESC, id DESC
    ''', args);

    return rows.map((e) => PurchaseOrderModel.fromMap(e)).toList();
  }

  Future<PurchaseOrderModel?> getById(int id) async {
    final rows = await db.query(
      't_purchase_order',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final detailRows = await db.query(
      't_purchase_order_detail',
      where: 'po_id = ?',
      whereArgs: [id],
      orderBy: 'id ASC',
    );
    final details =
        detailRows.map((e) => PurchaseOrderDetailModel.fromMap(e)).toList();
    return PurchaseOrderModel.fromMap(rows.first, details: details);
  }

  Future<String> generatePoNumber() async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final prefix = 'PO-$today-';
    final rows = await db.rawQuery(
      'SELECT po_number FROM t_purchase_order WHERE po_number LIKE ? ORDER BY po_number DESC LIMIT 1',
      ['$prefix%'],
    );
    int seq = 1;
    if (rows.isNotEmpty) {
      final last = rows.first['po_number'].toString();
      seq = (int.tryParse(last.split('-').last) ?? 0) + 1;
    }
    return '$prefix${seq.toString().padLeft(4, '0')}';
  }

  Future<int> insert(
    PurchaseOrderModel model,
    List<PurchaseOrderDetailModel> details,
  ) async {
    return await db.transaction<int>((txn) async {
      final header = model.toMap();
      header.remove('id');
      final poId = await txn.insert('t_purchase_order', header);

      for (var d in details) {
        final dMap = d.toMap();
        dMap.remove('id');
        dMap['po_id'] = poId;
        await txn.insert('t_purchase_order_detail', dMap);
      }

      if (model.prId != null) {
        await txn.update(
          't_purchase_request',
          {'status': 'CLOSED', 'updated_at': DateTime.now().toIso8601String()},
          where: 'id = ?',
          whereArgs: [model.prId],
        );
      }

      return poId;
    });
  }

  Future<void> update(
    PurchaseOrderModel model,
    List<PurchaseOrderDetailModel> details,
  ) async {
    if (model.id == null) return;
    await db.transaction((txn) async {
      final header = model.toMap();
      header.remove('id');
      await txn.update(
        't_purchase_order',
        header,
        where: 'id = ?',
        whereArgs: [model.id],
      );
      await txn.delete(
        't_purchase_order_detail',
        where: 'po_id = ?',
        whereArgs: [model.id],
      );
      for (var d in details) {
        final dMap = d.toMap();
        dMap.remove('id');
        dMap['po_id'] = model.id;
        await txn.insert('t_purchase_order_detail', dMap);
      }
    });
  }

  Future<void> updateStatus(int id, String status) async {
    await db.update(
      't_purchase_order',
      {'status': status, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) async {
    await db.transaction((txn) async {
      await txn.delete(
        't_purchase_order_detail',
        where: 'po_id = ?',
        whereArgs: [id],
      );
      await txn.delete('t_purchase_order', where: 'id = ?', whereArgs: [id]);
    });
  }
}

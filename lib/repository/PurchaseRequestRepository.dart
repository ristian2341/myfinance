import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:intl/intl.dart';
import 'package:myfinance/models/PurchaseRequestModel.dart';

class PurchaseRequestRepository {
  final Database db;

  PurchaseRequestRepository(this.db);

  Future<List<PurchaseRequestModel>> getAll({
    String? userCode,
    String? status,
    String? search,
  }) async {
    final List<String> where = [];
    final List<dynamic> args = [];

    if (userCode != null && userCode.isNotEmpty) {
      where.add('requester_user_code = ?');
      args.add(userCode);
    }
    if (status != null && status != 'SEMUA') {
      where.add('status = ?');
      args.add(status);
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(pr_number LIKE ? OR requester_name LIKE ? OR description LIKE ?)');
      final q = '%${search.trim()}%';
      args.addAll([q, q, q]);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery('''
      SELECT * FROM t_purchase_request
      $whereClause
      ORDER BY pr_date DESC, id DESC
    ''', args);

    return rows.map((e) => PurchaseRequestModel.fromMap(e)).toList();
  }

  Future<PurchaseRequestModel?> getById(int id) async {
    final rows = await db.query(
      't_purchase_request',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;

    final detailRows = await db.query(
      't_purchase_request_detail',
      where: 'pr_id = ?',
      whereArgs: [id],
      orderBy: 'id ASC',
    );
    final details =
        detailRows.map((e) => PurchaseRequestDetailModel.fromMap(e)).toList();
    return PurchaseRequestModel.fromMap(rows.first, details: details);
  }

  Future<String> generatePrNumber() async {
    final today = DateFormat('yyyyMMdd').format(DateTime.now());
    final prefix = 'PR-$today-';
    final rows = await db.rawQuery(
      'SELECT pr_number FROM t_purchase_request WHERE pr_number LIKE ? ORDER BY pr_number DESC LIMIT 1',
      ['$prefix%'],
    );
    int seq = 1;
    if (rows.isNotEmpty) {
      final last = rows.first['pr_number'].toString();
      seq = (int.tryParse(last.split('-').last) ?? 0) + 1;
    }
    return '$prefix${seq.toString().padLeft(4, '0')}';
  }

  Future<int> insert(
    PurchaseRequestModel model,
    List<PurchaseRequestDetailModel> details,
  ) async {
    return await db.transaction<int>((txn) async {
      final header = model.toMap();
      header.remove('id');
      final prId = await txn.insert('t_purchase_request', header);

      for (var d in details) {
        final dMap = d.toMap();
        dMap.remove('id');
        dMap['pr_id'] = prId;
        await txn.insert('t_purchase_request_detail', dMap);
      }
      return prId;
    });
  }

  Future<void> update(
    PurchaseRequestModel model,
    List<PurchaseRequestDetailModel> details,
  ) async {
    if (model.id == null) return;
    await db.transaction((txn) async {
      final header = model.toMap();
      header.remove('id');
      await txn.update(
        't_purchase_request',
        header,
        where: 'id = ?',
        whereArgs: [model.id],
      );
      await txn.delete(
        't_purchase_request_detail',
        where: 'pr_id = ?',
        whereArgs: [model.id],
      );
      for (var d in details) {
        final dMap = d.toMap();
        dMap.remove('id');
        dMap['pr_id'] = model.id;
        await txn.insert('t_purchase_request_detail', dMap);
      }
    });
  }

  Future<void> updateStatus(int id, String status) async {
    await db.update(
      't_purchase_request',
      {'status': status, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> delete(int id) async {
    await db.transaction((txn) async {
      await txn.delete(
        't_purchase_request_detail',
        where: 'pr_id = ?',
        whereArgs: [id],
      );
      await txn.delete('t_purchase_request', where: 'id = ?', whereArgs: [id]);
    });
  }
}

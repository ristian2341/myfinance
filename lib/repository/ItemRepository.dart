import 'package:intl/intl.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/ItemModel.dart';

class ItemRepository {
  final Database db;

  ItemRepository(this.db);

  Future<List<ItemModel>> getAll({bool onlyActive = false, String? search}) async {
    final List<String> where = [];
    final List<dynamic> args = [];

    if (onlyActive) {
      where.add('i.is_active = 1');
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(i.code LIKE ? OR i.name LIKE ? OR i.barcode LIKE ? OR t.name LIKE ?)');
      final q = '%${search.trim()}%';
      args.addAll([q, q, q, q]);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';

    final rows = await db.rawQuery('''
      SELECT i.*,
             t.code as item_type_code,
             t.name as item_type_name,
             COALESCE(c.account_code, ct.account_code) as account_code,
             COALESCE(c.account_name, ct.account_name) as account_name,
             COALESCE(i.coa_id, t.coa_id) as effective_coa_id
      FROM m_item i
      LEFT JOIN m_item_type t ON i.item_type_id = t.id
      LEFT JOIN m_coa c ON i.coa_id = c.id
      LEFT JOIN m_coa ct ON t.coa_id = ct.id
      $whereClause
      ORDER BY i.code ASC
    ''', args);

    return rows.map((e) {
      final map = Map<String, dynamic>.from(e);
      if (map['coa_id'] == null && map['effective_coa_id'] != null) {
        map['coa_id'] = map['effective_coa_id'];
      }
      return ItemModel.fromMap(map);
    }).toList();
  }

  Future<ItemModel?> getByBarcode(String barcode) async {
    final rows = await db.rawQuery('''
      SELECT i.*,
             t.code as item_type_code,
             t.name as item_type_name,
             COALESCE(c.account_code, ct.account_code) as account_code,
             COALESCE(c.account_name, ct.account_name) as account_name
      FROM m_item i
      LEFT JOIN m_item_type t ON i.item_type_id = t.id
      LEFT JOIN m_coa c ON i.coa_id = c.id
      LEFT JOIN m_coa ct ON t.coa_id = ct.id
      WHERE i.barcode = ?
      LIMIT 1
    ''', [barcode.trim()]);
    if (rows.isEmpty) return null;
    return ItemModel.fromMap(rows.first);
  }

  Future<String> generateCode({String? typeCode}) async {
    final prefix = (typeCode != null && typeCode.trim().isNotEmpty)
        ? typeCode.trim().toUpperCase()
        : 'BRG';
    final yymm = DateFormat('yyMM').format(DateTime.now());
    final fullPrefix = '$prefix-$yymm';

    final rows = await db.rawQuery(
      'SELECT code FROM m_item WHERE code LIKE ?',
      ['$fullPrefix%'],
    );
    int maxSeq = 0;
    for (final row in rows) {
      final code = row['code']?.toString() ?? '';
      if (code.startsWith(fullPrefix)) {
        final suffix = code.substring(fullPrefix.length);
        final parsed = int.tryParse(suffix);
        if (parsed != null && parsed > maxSeq) {
          maxSeq = parsed;
        }
      }
    }
    final nextSeq = maxSeq + 1;
    return '$fullPrefix${nextSeq.toString().padLeft(5, '0')}';
  }

  Future<int> insert(ItemModel model) async {
    final map = model.toMap();
    map.remove('id');
    return await db.insert('m_item', map);
  }

  Future<int> update(ItemModel model) async {
    if (model.id == null) return 0;
    final map = model.toMap();
    map.remove('id');
    return await db.update(
      'm_item',
      map,
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  Future<int> delete(int id) async {
    return await db.delete('m_item', where: 'id = ?', whereArgs: [id]);
  }
}

import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/ItemTypeModel.dart';

class ItemTypeRepository {
  final Database db;

  ItemTypeRepository(this.db);

  Future<List<ItemTypeModel>> getAll({bool onlyActive = false}) async {
    final where = onlyActive ? 'WHERE t.is_active = 1' : '';
    final rows = await db.rawQuery('''
      SELECT t.*, c.account_code, c.account_name
      FROM m_item_type t
      LEFT JOIN m_coa c ON t.coa_id = c.id
      $where
      ORDER BY t.id ASC
    ''');
    return rows.map((e) => ItemTypeModel.fromMap(e)).toList();
  }

  Future<int> insert(ItemTypeModel model) async {
    final map = model.toMap();
    map.remove('id');
    return await db.insert('m_item_type', map);
  }

  Future<int> update(ItemTypeModel model) async {
    if (model.id == null) return 0;
    final map = model.toMap();
    map.remove('id');
    return await db.update(
      'm_item_type',
      map,
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  Future<int> delete(int id) async {
    return await db.delete('m_item_type', where: 'id = ?', whereArgs: [id]);
  }
}

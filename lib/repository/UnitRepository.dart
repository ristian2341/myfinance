import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/UnitModel.dart';

class UnitRepository {
  final Database db;

  UnitRepository(this.db);

  /// Memastikan tabel m_unit ada dan terisi satuan dasar default
  Future<void> ensureTableExists() async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS m_unit (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        description TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT
      )
    ''');

    try {
      final rows = await db.rawQuery('SELECT COUNT(*) as cnt FROM m_unit');
      final int count = rows.isNotEmpty ? (rows.first['cnt'] as int? ?? 0) : 0;
      if (count == 0) {
        final now = DateTime.now().toIso8601String();
        final defaultUnits = [
          {'code': 'PCS', 'name': 'Pieces', 'description': 'Satuan buah / biji / pcs'},
          {'code': 'BOX', 'name': 'Box / Dus', 'description': 'Satuan kotak / box'},
          {'code': 'KG', 'name': 'Kilogram', 'description': 'Satuan berat kilogram'},
          {'code': 'GRAM', 'name': 'Gram', 'description': 'Satuan berat gram'},
          {'code': 'LTR', 'name': 'Liter', 'description': 'Satuan volume liter'},
          {'code': 'MTR', 'name': 'Meter', 'description': 'Satuan panjang meter'},
          {'code': 'PACK', 'name': 'Pack', 'description': 'Satuan pak / bungkus'},
          {'code': 'RIM', 'name': 'Rim', 'description': 'Satuan kertas rim (500 lembar)'},
          {'code': 'ROLL', 'name': 'Roll', 'description': 'Satuan gulungan roll'},
          {'code': 'UNIT', 'name': 'Unit', 'description': 'Satuan unit perangkat'},
          {'code': 'SET', 'name': 'Set', 'description': 'Satuan perangkat lengkap / set'},
          {'code': 'PAIR', 'name': 'Pasang', 'description': 'Satuan pasang'},
        ];
        for (var u in defaultUnits) {
          await db.insert(
            'm_unit',
            {
              'code': u['code'],
              'name': u['name'],
              'description': u['description'],
              'is_active': 1,
              'created_at': now,
              'updated_at': now,
            },
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      }
    } catch (_) {}
  }

  Future<List<UnitModel>> getAll({bool onlyActive = false, String? search}) async {
    await ensureTableExists();
    final List<String> where = [];
    final List<dynamic> args = [];

    if (onlyActive) {
      where.add('is_active = 1');
    }
    if (search != null && search.trim().isNotEmpty) {
      where.add('(code LIKE ? OR name LIKE ?)');
      final q = '%${search.trim()}%';
      args.addAll([q, q]);
    }

    final whereClause = where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}';
    final rows = await db.rawQuery(
      'SELECT * FROM m_unit $whereClause ORDER BY code ASC',
      args,
    );
    return rows.map((e) => UnitModel.fromMap(Map<String, dynamic>.from(e))).toList();
  }

  Future<UnitModel?> getByCode(String code) async {
    await ensureTableExists();
    final rows = await db.query(
      'm_unit',
      where: 'UPPER(code) = ?',
      whereArgs: [code.trim().toUpperCase()],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return UnitModel.fromMap(rows.first);
  }

  Future<int> insert(UnitModel model) async {
    await ensureTableExists();
    final map = model.toMap();
    map.remove('id');
    return await db.insert('m_unit', map);
  }

  Future<int> update(UnitModel model) async {
    await ensureTableExists();
    if (model.id == null) return 0;
    final map = model.toMap();
    map.remove('id');
    return await db.update(
      'm_unit',
      map,
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  Future<int> delete(int id) async {
    await ensureTableExists();
    return await db.delete('m_unit', where: 'id = ?', whereArgs: [id]);
  }
}

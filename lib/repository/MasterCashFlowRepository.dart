import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/MasterCashFlowModel.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class MasterCashFlowRepository {
  final Database _db;

  MasterCashFlowRepository(this._db);

  Future<void> ensureTableExists() async {
    try {
      await _db.execute('''
        CREATE TABLE IF NOT EXISTS master_cash_flow (
          code TEXT NOT NULL DEFAULT '',
          parent_code TEXT DEFAULT NULL,
          nama TEXT DEFAULT NULL,
          debet REAL DEFAULT 0,
          kredit REAL DEFAULT 0,
          created_at TEXT DEFAULT NULL,
          created_by TEXT DEFAULT NULL,
          updated_by TEXT DEFAULT NULL,
          updated_at TEXT DEFAULT NULL,
          PRIMARY KEY (code)
        )
      ''');
      await _db.execute('''
        CREATE TABLE IF NOT EXISTS mastet_cash_flow (
          code TEXT NOT NULL DEFAULT '',
          parent_code TEXT DEFAULT NULL,
          nama TEXT DEFAULT NULL,
          debet REAL DEFAULT 0,
          kredit REAL DEFAULT 0,
          created_at TEXT DEFAULT NULL,
          created_by TEXT DEFAULT NULL,
          updated_by TEXT DEFAULT NULL,
          updated_at TEXT DEFAULT NULL,
          PRIMARY KEY (code)
        )
      ''');
    } catch (_) {}
  }

  Future<List<MasterCashFlowModel>> getAllCashFlow() async {
    await ensureTableExists();
    try {
      final List<Map<String, dynamic>> maps = await _db.rawQuery('''
        SELECT 
          cf.code,
          cf.parent_code,
          cf.nama,
          cf.debet,
          cf.kredit,
          cf.created_at,
          cf.created_by,
          cf.updated_by,
          cf.updated_at,
          p.nama AS parent_nama
        FROM master_cash_flow cf
        LEFT JOIN master_cash_flow p ON cf.parent_code = p.code
        ORDER BY cf.code ASC
      ''');

      return List.generate(maps.length, (i) => MasterCashFlowModel.fromMap(maps[i]));
    } catch (e) {
      // Fallback jika query join gagal atau tabel baru
      try {
        final List<Map<String, dynamic>> fallback = await _db.query(
          'master_cash_flow',
          orderBy: 'code ASC',
        );
        return List.generate(fallback.length, (i) => MasterCashFlowModel.fromMap(fallback[i]));
      } catch (err) {
        SnackbarHelper.danger("Error SQLite Master Cash Flow: $err");
        return [];
      }
    }
  }

  Future<List<Map<String, dynamic>>> getParentCandidates({String? excludeCode}) async {
    try {
      if (excludeCode != null && excludeCode.isNotEmpty) {
        return await _db.rawQuery(
          'SELECT code, nama FROM master_cash_flow WHERE code != ? ORDER BY code ASC',
          [excludeCode],
        );
      } else {
        return await _db.rawQuery(
          'SELECT code, nama FROM master_cash_flow ORDER BY code ASC',
        );
      }
    } catch (e) {
      return [];
    }
  }

  Future<bool> insertCashFlow(MasterCashFlowModel item) async {
    await ensureTableExists();
    try {
      final mapData = item.toMap();
      await _db.insert(
        'master_cash_flow',
        mapData,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      // Juga simpan ke mastet_cash_flow agar konsisten dengan variasi nama tabel
      try {
        await _db.insert(
          'mastet_cash_flow',
          mapData,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      } catch (_) {}

      return true;
    } catch (e) {
      print('❌ ERROR [insertCashFlow]: $e');
      SnackbarHelper.danger("Gagal menyimpan Cash Flow: $e");
      return false;
    }
  }

  Future<bool> updateCashFlow(MasterCashFlowModel item) async {
    try {
      final mapData = item.toMap();
      final int rows = await _db.update(
        'master_cash_flow',
        mapData,
        where: 'code = ?',
        whereArgs: [item.code],
      );

      try {
        await _db.update(
          'mastet_cash_flow',
          mapData,
          where: 'code = ?',
          whereArgs: [item.code],
        );
      } catch (_) {}

      return rows > 0;
    } catch (e) {
      print('❌ ERROR [updateCashFlow]: $e');
      SnackbarHelper.danger("Gagal memperbarui Cash Flow: $e");
      return false;
    }
  }

  Future<bool> deleteCashFlow(String code) async {
    try {
      final int rows = await _db.delete(
        'master_cash_flow',
        where: 'code = ?',
        whereArgs: [code],
      );

      try {
        await _db.delete(
          'mastet_cash_flow',
          where: 'code = ?',
          whereArgs: [code],
        );
      } catch (_) {}

      return rows > 0;
    } catch (e) {
      print('❌ ERROR [deleteCashFlow]: $e');
      SnackbarHelper.danger("Gagal menghapus Cash Flow: $e");
      return false;
    }
  }

  Future<String> generateNextCode() async {
    try {
      final result = await _db.rawQuery('''
        SELECT code FROM master_cash_flow 
        WHERE code LIKE 'CF-%' 
        ORDER BY code DESC LIMIT 1
      ''');

      if (result.isNotEmpty && result.first['code'] != null) {
        String lastCode = result.first['code'].toString();
        String numericPart = lastCode.replaceAll(RegExp(r'[^0-9]'), '');
        int nextNum = (int.tryParse(numericPart) ?? 0) + 1;
        return 'CF-${nextNum.toString().padLeft(3, '0')}';
      }
      return 'CF-001';
    } catch (e) {
      return 'CF-001';
    }
  }
}


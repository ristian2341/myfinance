import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/models/CoaModel.dart';
import 'package:myfinance/utils/snackbar_helper.dart';

class CoaRepository {
  final Database _db;

  CoaRepository(this._db);

  Future<List<CoaModel>> getAllCoa({String? category, String? search}) async {
    try {
      String query = '''
        SELECT 
          c.*,
          p.account_name AS parent_name
        FROM m_coa c
        LEFT JOIN m_coa p ON c.parent_id = p.id
      ''';

      List<String> whereClauses = [];
      List<dynamic> whereArgs = [];

      if (category != null && category.isNotEmpty && category != 'SEMUA') {
        whereClauses.add('c.account_type = ?');
        whereArgs.add(category);
      }

      if (search != null && search.isNotEmpty) {
        whereClauses.add('(c.account_code LIKE ? OR c.account_name LIKE ?)');
        whereArgs.add('%$search%');
        whereArgs.add('%$search%');
      }

      if (whereClauses.isNotEmpty) {
        query += ' WHERE ${whereClauses.join(' AND ')}';
      }

      query += ' ORDER BY c.account_code ASC';

      final List<Map<String, dynamic>> maps = await _db.rawQuery(query, whereArgs);
      return List.generate(maps.length, (i) => CoaModel.fromMap(maps[i]));
    } catch (e) {
      print('❌ ERROR [getAllCoa]: $e');
      SnackbarHelper.danger('Gagal memuat Chart of Accounts: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getParentHeaderCandidates({int? excludeId}) async {
    try {
      if (excludeId != null) {
        return await _db.rawQuery(
          'SELECT id, account_code, account_name FROM m_coa WHERE is_header = 1 AND id != ? ORDER BY account_code ASC',
          [excludeId],
        );
      } else {
        return await _db.rawQuery(
          'SELECT id, account_code, account_name FROM m_coa WHERE is_header = 1 ORDER BY account_code ASC',
        );
      }
    } catch (e) {
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getCategories() async {
    try {
      return await _db.query('m_coa_category', orderBy: 'code ASC');
    } catch (e) {
      return [];
    }
  }

  Future<bool> checkCodeExists(String code, {int? excludeId}) async {
    try {
      List<Map<String, dynamic>> res;
      if (excludeId != null) {
        res = await _db.rawQuery(
          'SELECT id FROM m_coa WHERE account_code = ? AND id != ? LIMIT 1',
          [code, excludeId],
        );
      } else {
        res = await _db.rawQuery(
          'SELECT id FROM m_coa WHERE account_code = ? LIMIT 1',
          [code],
        );
      }
      return res.isNotEmpty;
    } catch (e) {
      return false;
    }
  }

  Future<bool> insertCoa(CoaModel coa) async {
    try {
      final exists = await checkCodeExists(coa.accountCode);
      if (exists) {
        SnackbarHelper.warning('Kode Akun "${coa.accountCode}" sudah digunakan!');
        return false;
      }

      final map = coa.toMap();
      map.remove('id');
      await _db.insert('m_coa', map);
      return true;
    } catch (e) {
      print('❌ ERROR [insertCoa]: $e');
      SnackbarHelper.danger('Gagal menambahkan akun COA: $e');
      return false;
    }
  }

  Future<bool> updateCoa(CoaModel coa) async {
    try {
      if (coa.id == null) return false;

      final exists = await checkCodeExists(coa.accountCode, excludeId: coa.id);
      if (exists) {
        SnackbarHelper.warning('Kode Akun "${coa.accountCode}" sudah digunakan oleh akun lain!');
        return false;
      }

      final map = coa.toMap();
      final rows = await _db.update(
        'm_coa',
        map,
        where: 'id = ?',
        whereArgs: [coa.id],
      );
      return rows > 0;
    } catch (e) {
      print('❌ ERROR [updateCoa]: $e');
      SnackbarHelper.danger('Gagal memperbarui akun COA: $e');
      return false;
    }
  }

  Future<bool> deleteCoa(int id, String accountCode) async {
    try {
      // 1. Cek apakah sudah pernah ada transaksi di t_journal_detail
      final usedInJournal = await _db.rawQuery(
        'SELECT id FROM t_journal_detail WHERE coa_id = ? LIMIT 1',
        [id],
      );
      if (usedInJournal.isNotEmpty) {
        SnackbarHelper.warning('Akun $accountCode memiliki riwayat transaksi jurnal dan tidak boleh dihapus. Silakan nonaktifkan akun.');
        return false;
      }

      // 2. Cek apakah memiliki child account
      final hasChildren = await _db.rawQuery(
        'SELECT id FROM m_coa WHERE parent_id = ? LIMIT 1',
        [id],
      );
      if (hasChildren.isNotEmpty) {
        SnackbarHelper.warning('Akun $accountCode memiliki sub-akun (child) dan tidak dapat dihapus sebelum sub-akunnya dipindahkan atau dihapus.');
        return false;
      }

      final rows = await _db.delete('m_coa', where: 'id = ?', whereArgs: [id]);
      return rows > 0;
    } catch (e) {
      print('❌ ERROR [deleteCoa]: $e');
      SnackbarHelper.danger('Gagal menghapus akun: $e');
      return false;
    }
  }

  Future<bool> toggleActive(int id, bool isActive) async {
    try {
      final rows = await _db.update(
        'm_coa',
        {'is_active': isActive ? 1 : 0, 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [id],
      );
      return rows > 0;
    } catch (e) {
      return false;
    }
  }
}

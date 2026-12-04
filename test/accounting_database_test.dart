import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/utils/accounting_database_schema.dart';
import 'package:path/path.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('Accounting Database Schema & Seeding Test', () async {
    final dbPath = await getDatabasesPath();
    final folderPath = join(dbPath, 'database');
    final path = join(folderPath, 'my_app_database.db');

    final db = await openDatabase(path);

    await AccountingDatabaseSchema.createTables(db);
    await AccountingDatabaseSchema.seedDefaults(db);

    final coaList = await db.query('m_coa');
    print('Total COA in Database: ${coaList.length}');
    expect(coaList.isNotEmpty, true);

    final catList = await db.query('m_coa_category');
    print('Total COA Category in Database: ${catList.length}');
    expect(catList.isNotEmpty, true);

    final bankList = await db.query('m_cash_bank_account');
    print('Total Cash/Bank Account: ${bankList.length}');
    expect(bankList.isNotEmpty, true);

    final menuList = await db.query('menu');
    print('Total Menu in Database: ${menuList.length}');
    expect(menuList.isNotEmpty, true);

    await db.close();
  });
}

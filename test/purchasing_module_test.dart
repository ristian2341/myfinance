import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:myfinance/utils/accounting_database_schema.dart';
import 'package:myfinance/models/ItemModel.dart';
import 'package:myfinance/models/PurchaseRequestModel.dart';
import 'package:myfinance/models/PurchaseOrderModel.dart';
import 'package:myfinance/models/PoReceiptModel.dart';
import 'package:myfinance/models/PurchasePaymentModel.dart';
import 'package:myfinance/repository/ItemTypeRepository.dart';
import 'package:myfinance/repository/ItemRepository.dart';
import 'package:myfinance/repository/PurchaseRequestRepository.dart';
import 'package:myfinance/repository/PurchaseOrderRepository.dart';
import 'package:myfinance/repository/PoReceiptRepository.dart';
import 'package:myfinance/repository/PurchasePaymentRepository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  test('Purchasing Module End-to-End Flow & Auto-Journal Test', () async {
    final db = await openDatabase(inMemoryDatabasePath);
    // Minimal menu & menu_user tables needed by _registerModuleMenus
    await db.execute('''
      CREATE TABLE IF NOT EXISTS menu (
        id_menu INTEGER PRIMARY KEY,
        nama TEXT, id_header INTEGER, level INTEGER, urutan INTEGER,
        url_menu TEXT, posisi TEXT, `read` INTEGER, `create` INTEGER, `update` INTEGER, `delete` INTEGER
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS menu_user (
        id_menu_user INTEGER PRIMARY KEY AUTOINCREMENT,
        id_menu INTEGER, user_code TEXT, `read` INTEGER, `create` INTEGER, `update` INTEGER, `delete` INTEGER
      )
    ''');

    await AccountingDatabaseSchema.createTables(db);
    await AccountingDatabaseSchema.seedDefaults(db);

    // 1. Verify 5 Master Type Barang seeded
    final typeRepo = ItemTypeRepository(db);
    final types = await typeRepo.getAll();
    expect(types.length, 5);
    final bahanBaku = types.firstWhere((t) => t.code == 'BAHAN_BAKU');
    expect(bahanBaku.coaId, isNotNull);

    // 2. Create Master Barang inheriting COA from Type Barang
    final itemRepo = ItemRepository(db);
    final itemId = await itemRepo.insert(
      ItemModel(
        code: 'BRG-0001',
        name: 'Biji Plastik PP',
        itemTypeId: bahanBaku.id!,
        coaId: bahanBaku.coaId,
        unit: 'KG',
        defaultPrice: 25000,
      ),
    );
    final items = await itemRepo.getAll();
    expect(items.length, 1);
    expect(items.first.accountCode, '1110');

    // 3. Create PR from User A
    final prRepo = PurchaseRequestRepository(db);
    final prId = await prRepo.insert(
      PurchaseRequestModel(
        uuid: 'PR-TEST-1',
        prNumber: 'PR-20261126-0001',
        prDate: '2026-11-26',
        requesterUserCode: 'USR-A',
        requesterName: 'User A',
        totalEstimatedAmount: 250000,
        status: 'SUBMITTED',
      ),
      [
        PurchaseRequestDetailModel(
          itemId: itemId,
          itemCode: 'BRG-0001',
          itemName: 'Biji Plastik PP',
          unit: 'KG',
          qty: 10,
          estimatedPrice: 25000,
          subtotal: 250000,
        ),
      ],
    );
    expect(prId, greaterThan(0));

    // 4. Create PO without PR
    final poRepo = PurchaseOrderRepository(db);
    final poId = await poRepo.insert(
      PurchaseOrderModel(
        uuid: 'PO-TEST-1',
        poNumber: 'PO-20261126-0001',
        poDate: '2026-11-26',
        prId: null,
        supplierName: 'PT Sumber Plastik',
        totalAmount: 500000,
        status: 'APPROVED',
      ),
      [
        PurchaseOrderDetailModel(
          itemId: itemId,
          itemCode: 'BRG-0001',
          itemName: 'Biji Plastik PP',
          unit: 'KG',
          qty: 20,
          unitPrice: 25000,
          subtotal: 500000,
        ),
      ],
    );
    expect(poId, greaterThan(0));

    // 5. Create PO Receipt WITHOUT PO and WITHOUT PR, then Post -> Auto Journal
    final receiptRepo = PoReceiptRepository(db);
    final recId = await receiptRepo.insert(
      PoReceiptModel(
        uuid: 'GR-TEST-1',
        receiptNumber: 'GR-20261126-0001',
        receiptDate: '2026-11-26',
        poId: null,
        prId: null,
        supplierName: 'Toko Kimia Jaya',
        totalAmount: 500000,
        status: 'DRAFT',
      ),
      [
        PoReceiptDetailModel(
          itemId: itemId,
          itemCode: 'BRG-0001',
          itemName: 'Biji Plastik PP',
          itemTypeName: 'Bahan Baku',
          coaId: bahanBaku.coaId,
          unit: 'KG',
          qty: 20,
          unitPrice: 25000,
          subtotal: 500000,
        ),
      ],
    );
    await receiptRepo.postReceipt(recId, 'Tester');

    final postedRec = await receiptRepo.getById(recId);
    expect(postedRec?.status, 'POSTED');
    expect(postedRec?.journalId, isNotNull);

    // Check Journal Details for PO Receipt
    final grJournalDetails = await db.query(
      't_journal_detail',
      where: 'journal_id = ?',
      whereArgs: [postedRec!.journalId],
    );
    expect(grJournalDetails.length, 2);
    expect(grJournalDetails.any((d) => d['account_code'] == '1110' && d['debit'] == 500000), true);
    expect(grJournalDetails.any((d) => d['account_code'] == '2101' && d['credit'] == 500000), true);

    // Check Stock Updated
    final updatedItems = await itemRepo.getAll();
    expect(updatedItems.first.currentStock, 20);

    // 6. Purchase Payment from Kas/Bank against PO Receipt -> Auto Journal
    final payRepo = PurchasePaymentRepository(db);
    final banks = await db.query('m_cash_bank_account', limit: 1);
    final bankId = banks.first['id'] as int;

    final payId = await payRepo.createAndPostPayment(
      PurchasePaymentModel(
        uuid: 'PP-TEST-1',
        paymentNumber: 'PP-20261126-0001',
        paymentDate: '2026-11-26',
        poReceiptId: recId,
        receiptNumber: 'GR-20261126-0001',
        cashBankId: bankId,
        paymentMethod: 'TRANSFER',
        amount: 500000,
      ),
      'Tester',
    );
    expect(payId, greaterThan(0));

    final paidRec = await receiptRepo.getById(recId);
    expect(paidRec?.paymentStatus, 'PAID');
    expect(paidRec?.paidAmount, 500000);

    final updatedBank = await db.query('m_cash_bank_account', where: 'id = ?', whereArgs: [bankId]);
    expect(updatedBank.first['current_balance'], -500000);

    await db.close();
  });
}

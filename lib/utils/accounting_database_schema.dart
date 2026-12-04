import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class AccountingDatabaseSchema {
  static Future<void> createTables(Database db) async {
    // ----------------------------------------------------
    // 1. MASTER TABLES
    // ----------------------------------------------------

    // Kategori COA
    await db.execute('''
      CREATE TABLE IF NOT EXISTS m_coa_category (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        normal_balance TEXT NOT NULL,
        description TEXT
      )
    ''');

    // Chart of Accounts (COA)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS m_coa (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        account_code TEXT NOT NULL UNIQUE,
        account_name TEXT NOT NULL,
        parent_id INTEGER,
        account_type TEXT NOT NULL,
        account_category TEXT NOT NULL,
        normal_balance TEXT NOT NULL,
        is_header INTEGER NOT NULL DEFAULT 0,
        is_postable INTEGER NOT NULL DEFAULT 1,
        is_cash_account INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        description TEXT,
        created_at TEXT,
        updated_at TEXT,
        created_by TEXT,
        updated_by TEXT
      )
    ''');

    // Rekening Kas & Bank
    await db.execute('''
      CREATE TABLE IF NOT EXISTS m_cash_bank_account (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        account_number TEXT,
        bank_name TEXT,
        coa_id INTEGER,
        initial_balance INTEGER NOT NULL DEFAULT 0,
        current_balance INTEGER NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT,
        FOREIGN KEY (coa_id) REFERENCES m_coa(id) ON DELETE SET NULL
      )
    ''');

    // Master Pajak
    await db.execute('''
      CREATE TABLE IF NOT EXISTS m_tax (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        rate REAL NOT NULL DEFAULT 0,
        coa_payable_id INTEGER,
        coa_receivable_id INTEGER,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT
      )
    ''');

    // Account Mapping
    await db.execute('''
      CREATE TABLE IF NOT EXISTS m_account_mapping (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaction_type TEXT NOT NULL UNIQUE,
        debit_coa_id INTEGER,
        credit_coa_id INTEGER,
        cash_flow_id INTEGER,
        description TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        updated_at TEXT,
        updated_by TEXT
      )
    ''');

    // Journal Type
    await db.execute('''
      CREATE TABLE IF NOT EXISTS m_journal_type (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        prefix TEXT NOT NULL,
        description TEXT
      )
    ''');

    // Accounting & App Settings
    await db.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        setting_key TEXT NOT NULL UNIQUE,
        setting_value TEXT
      )
    ''');

    // ----------------------------------------------------
    // 2. ACCOUNTING TRANSACTION TABLES
    // ----------------------------------------------------

    // Periode Akuntansi
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_accounting_period (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        period_name TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'OPEN',
        is_closed INTEGER NOT NULL DEFAULT 0,
        closed_at TEXT,
        closed_by TEXT
      )
    ''');

    // Header Jurnal Umum
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_journal (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        journal_number TEXT NOT NULL UNIQUE,
        journal_date TEXT NOT NULL,
        reference_number TEXT,
        journal_type TEXT NOT NULL DEFAULT 'JU',
        description TEXT,
        period_id INTEGER,
        total_debit INTEGER NOT NULL DEFAULT 0,
        total_credit INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'DRAFT',
        source_module TEXT,
        source_id TEXT,
        source_document TEXT,
        created_by TEXT,
        created_at TEXT,
        posted_by TEXT,
        posted_at TEXT,
        reversed_by TEXT,
        reversed_at TEXT,
        FOREIGN KEY (period_id) REFERENCES t_accounting_period(id)
      )
    ''');

    // Detail Jurnal Umum
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_journal_detail (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        journal_id INTEGER NOT NULL,
        coa_id INTEGER NOT NULL,
        account_code TEXT NOT NULL,
        account_name TEXT NOT NULL,
        description TEXT,
        debit INTEGER NOT NULL DEFAULT 0,
        credit INTEGER NOT NULL DEFAULT 0,
        reference TEXT,
        cash_flow_id INTEGER,
        FOREIGN KEY (journal_id) REFERENCES t_journal(id) ON DELETE CASCADE,
        FOREIGN KEY (coa_id) REFERENCES m_coa(id)
      )
    ''');

    // Penutupan Periode
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_period_closing (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        period_id INTEGER NOT NULL,
        closing_type TEXT NOT NULL,
        net_income INTEGER NOT NULL DEFAULT 0,
        closing_journal_id INTEGER,
        closed_by TEXT,
        closed_at TEXT,
        FOREIGN KEY (period_id) REFERENCES t_accounting_period(id)
      )
    ''');

    // Reversal Jurnal
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_journal_reversal (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        original_journal_id INTEGER NOT NULL,
        reversal_journal_id INTEGER NOT NULL,
        reason TEXT,
        reversed_by TEXT,
        reversed_at TEXT
      )
    ''');

    // ----------------------------------------------------
    // 3. FINANCE TRANSACTION TABLES
    // ----------------------------------------------------

    // Penerimaan Kas/Bank (Receipt)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_cash_receipt (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        receipt_number TEXT NOT NULL UNIQUE,
        receipt_date TEXT NOT NULL,
        customer_name TEXT,
        receipt_type TEXT NOT NULL DEFAULT 'INVOICE',
        cash_bank_id INTEGER,
        payment_method TEXT NOT NULL DEFAULT 'CASH',
        reference_number TEXT,
        description TEXT,
        total_amount INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'DRAFT',
        journal_id INTEGER,
        attachment TEXT,
        created_by TEXT,
        created_at TEXT,
        posted_by TEXT,
        posted_at TEXT,
        FOREIGN KEY (cash_bank_id) REFERENCES m_cash_bank_account(id),
        FOREIGN KEY (journal_id) REFERENCES t_journal(id)
      )
    ''');

    // Detail Penerimaan Kas/Bank
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_cash_receipt_detail (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        receipt_id INTEGER NOT NULL,
        invoice_ref TEXT,
        coa_id INTEGER,
        description TEXT,
        amount INTEGER NOT NULL DEFAULT 0,
        tax_amount INTEGER NOT NULL DEFAULT 0,
        cash_flow_id INTEGER,
        FOREIGN KEY (receipt_id) REFERENCES t_cash_receipt(id) ON DELETE CASCADE,
        FOREIGN KEY (coa_id) REFERENCES m_coa(id)
      )
    ''');

    // Pengeluaran Kas/Bank (Payment)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_cash_payment (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        payment_number TEXT NOT NULL UNIQUE,
        payment_date TEXT NOT NULL,
        payee_name TEXT,
        payment_type TEXT NOT NULL DEFAULT 'EXPENSE',
        cash_bank_id INTEGER,
        payment_method TEXT NOT NULL DEFAULT 'TRANSFER',
        reference_number TEXT,
        description TEXT,
        total_amount INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'DRAFT',
        journal_id INTEGER,
        attachment TEXT,
        created_by TEXT,
        created_at TEXT,
        posted_by TEXT,
        posted_at TEXT,
        FOREIGN KEY (cash_bank_id) REFERENCES m_cash_bank_account(id),
        FOREIGN KEY (journal_id) REFERENCES t_journal(id)
      )
    ''');

    // Detail Pengeluaran Kas/Bank
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_cash_payment_detail (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        payment_id INTEGER NOT NULL,
        invoice_ref TEXT,
        coa_id INTEGER,
        description TEXT,
        amount INTEGER NOT NULL DEFAULT 0,
        tax_amount INTEGER NOT NULL DEFAULT 0,
        cash_flow_id INTEGER,
        FOREIGN KEY (payment_id) REFERENCES t_cash_payment(id) ON DELETE CASCADE,
        FOREIGN KEY (coa_id) REFERENCES m_coa(id)
      )
    ''');

    // Transfer Kas/Bank
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_bank_transfer (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        transfer_number TEXT NOT NULL UNIQUE,
        transfer_date TEXT NOT NULL,
        source_cash_bank_id INTEGER NOT NULL,
        dest_cash_bank_id INTEGER NOT NULL,
        amount INTEGER NOT NULL DEFAULT 0,
        fee_amount INTEGER NOT NULL DEFAULT 0,
        reference_number TEXT,
        description TEXT,
        status TEXT NOT NULL DEFAULT 'DRAFT',
        journal_id INTEGER,
        created_by TEXT,
        created_at TEXT,
        posted_by TEXT,
        posted_at TEXT,
        FOREIGN KEY (source_cash_bank_id) REFERENCES m_cash_bank_account(id),
        FOREIGN KEY (dest_cash_bank_id) REFERENCES m_cash_bank_account(id),
        FOREIGN KEY (journal_id) REFERENCES t_journal(id)
      )
    ''');

    // Rekonsiliasi Bank
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_bank_reconciliation (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cash_bank_id INTEGER NOT NULL,
        statement_date TEXT NOT NULL,
        statement_balance INTEGER NOT NULL DEFAULT 0,
        book_balance INTEGER NOT NULL DEFAULT 0,
        difference INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'DRAFT',
        notes TEXT,
        reconciled_by TEXT,
        reconciled_at TEXT,
        FOREIGN KEY (cash_bank_id) REFERENCES m_cash_bank_account(id)
      )
    ''');

    // ----------------------------------------------------
    // 4. AUDIT TABLES
    // ----------------------------------------------------
    await db.execute('''
      CREATE TABLE IF NOT EXISTS audit_accounting (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT,
        activity TEXT NOT NULL,
        module TEXT NOT NULL,
        transaction_id TEXT,
        document_number TEXT,
        before_data TEXT,
        after_data TEXT,
        timestamp TEXT NOT NULL,
        reason TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS audit_finance (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id TEXT,
        activity TEXT NOT NULL,
        module TEXT NOT NULL,
        transaction_id TEXT,
        document_number TEXT,
        before_data TEXT,
        after_data TEXT,
        timestamp TEXT NOT NULL,
        reason TEXT
      )
    ''');

    // ----------------------------------------------------
    // 5. PURCHASING MODULE TABLES (MODUL PEMBELIAN)
    // ----------------------------------------------------

    // Master Satuan (Unit)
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

    // Master Type Barang
    await db.execute('''
      CREATE TABLE IF NOT EXISTS m_item_type (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        name TEXT NOT NULL,
        coa_id INTEGER,
        description TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT,
        FOREIGN KEY (coa_id) REFERENCES m_coa(id) ON DELETE SET NULL
      )
    ''');

    // Master Barang
    await db.execute('''
      CREATE TABLE IF NOT EXISTS m_item (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL UNIQUE,
        barcode TEXT,
        name TEXT NOT NULL,
        item_type_id INTEGER NOT NULL,
        coa_id INTEGER,
        unit TEXT NOT NULL DEFAULT 'PCS',
        default_price INTEGER NOT NULL DEFAULT 0,
        current_stock REAL NOT NULL DEFAULT 0,
        description TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT,
        updated_at TEXT,
        FOREIGN KEY (item_type_id) REFERENCES m_item_type(id),
        FOREIGN KEY (coa_id) REFERENCES m_coa(id) ON DELETE SET NULL
      )
    ''');

    // Migrasi otomatis m_item: Tambah kolom barcode jika belum ada di database lama
    try {
      final itemInfo = await db.rawQuery("PRAGMA table_info(m_item)");
      final hasBarcode = itemInfo.any((c) => c['name'] == 'barcode');
      if (!hasBarcode) {
        await db.execute("ALTER TABLE m_item ADD COLUMN barcode TEXT");
      }
    } catch (_) {}

    // Purchase Request (PR) Header
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_purchase_request (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        pr_number TEXT NOT NULL UNIQUE,
        pr_date TEXT NOT NULL,
        requester_user_code TEXT NOT NULL,
        requester_name TEXT NOT NULL,
        department TEXT,
        needed_date TEXT,
        description TEXT,
        total_estimated_amount INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'DRAFT',
        created_by TEXT,
        created_at TEXT,
        updated_at TEXT
      )
    ''');

    // Purchase Request (PR) Detail
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_purchase_request_detail (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        pr_id INTEGER NOT NULL,
        item_id INTEGER,
        item_code TEXT,
        item_name TEXT NOT NULL,
        unit TEXT NOT NULL DEFAULT 'PCS',
        qty REAL NOT NULL DEFAULT 1,
        estimated_price INTEGER NOT NULL DEFAULT 0,
        subtotal INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        FOREIGN KEY (pr_id) REFERENCES t_purchase_request(id) ON DELETE CASCADE,
        FOREIGN KEY (item_id) REFERENCES m_item(id) ON DELETE SET NULL
      )
    ''');

    // Purchase Order (PO) Header (Bisa dibuat tanpa PR)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_purchase_order (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        po_number TEXT NOT NULL UNIQUE,
        po_date TEXT NOT NULL,
        pr_id INTEGER,
        pr_number TEXT,
        supplier_name TEXT NOT NULL,
        expected_date TEXT,
        description TEXT,
        total_amount INTEGER NOT NULL DEFAULT 0,
        status TEXT NOT NULL DEFAULT 'DRAFT',
        created_by TEXT,
        created_at TEXT,
        updated_at TEXT,
        FOREIGN KEY (pr_id) REFERENCES t_purchase_request(id) ON DELETE SET NULL
      )
    ''');

    // Purchase Order (PO) Detail
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_purchase_order_detail (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        po_id INTEGER NOT NULL,
        item_id INTEGER,
        item_code TEXT,
        item_name TEXT NOT NULL,
        unit TEXT NOT NULL DEFAULT 'PCS',
        qty REAL NOT NULL DEFAULT 1,
        unit_price INTEGER NOT NULL DEFAULT 0,
        subtotal INTEGER NOT NULL DEFAULT 0,
        received_qty REAL NOT NULL DEFAULT 0,
        notes TEXT,
        FOREIGN KEY (po_id) REFERENCES t_purchase_order(id) ON DELETE CASCADE,
        FOREIGN KEY (item_id) REFERENCES m_item(id) ON DELETE SET NULL
      )
    ''');

    // PO Receipt (Penerimaan Barang) Header (Bisa tanpa PO & PR, langsung jurnal)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_po_receipt (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        receipt_number TEXT NOT NULL UNIQUE,
        receipt_date TEXT NOT NULL,
        po_id INTEGER,
        po_number TEXT,
        pr_id INTEGER,
        pr_number TEXT,
        supplier_name TEXT NOT NULL,
        ap_coa_id INTEGER,
        description TEXT,
        total_amount INTEGER NOT NULL DEFAULT 0,
        paid_amount INTEGER NOT NULL DEFAULT 0,
        payment_status TEXT NOT NULL DEFAULT 'UNPAID',
        status TEXT NOT NULL DEFAULT 'DRAFT',
        journal_id INTEGER,
        created_by TEXT,
        created_at TEXT,
        posted_by TEXT,
        posted_at TEXT,
        FOREIGN KEY (po_id) REFERENCES t_purchase_order(id) ON DELETE SET NULL,
        FOREIGN KEY (pr_id) REFERENCES t_purchase_request(id) ON DELETE SET NULL,
        FOREIGN KEY (ap_coa_id) REFERENCES m_coa(id) ON DELETE SET NULL,
        FOREIGN KEY (journal_id) REFERENCES t_journal(id) ON DELETE SET NULL
      )
    ''');

    // PO Receipt Detail
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_po_receipt_detail (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        receipt_id INTEGER NOT NULL,
        item_id INTEGER,
        item_code TEXT,
        item_name TEXT NOT NULL,
        item_type_name TEXT,
        coa_id INTEGER,
        unit TEXT NOT NULL DEFAULT 'PCS',
        qty REAL NOT NULL DEFAULT 1,
        unit_price INTEGER NOT NULL DEFAULT 0,
        subtotal INTEGER NOT NULL DEFAULT 0,
        notes TEXT,
        FOREIGN KEY (receipt_id) REFERENCES t_po_receipt(id) ON DELETE CASCADE,
        FOREIGN KEY (item_id) REFERENCES m_item(id) ON DELETE SET NULL,
        FOREIGN KEY (coa_id) REFERENCES m_coa(id) ON DELETE SET NULL
      )
    ''');

    // Pembayaran Pembelian (Ambil dari Bank/Kas, lawan dari nomor PO Receipt, langsung jurnal)
    await db.execute('''
      CREATE TABLE IF NOT EXISTS t_purchase_payment (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        uuid TEXT NOT NULL UNIQUE,
        payment_number TEXT NOT NULL UNIQUE,
        payment_date TEXT NOT NULL,
        po_receipt_id INTEGER NOT NULL,
        receipt_number TEXT NOT NULL,
        supplier_name TEXT,
        cash_bank_id INTEGER NOT NULL,
        payment_method TEXT NOT NULL DEFAULT 'TRANSFER',
        amount INTEGER NOT NULL DEFAULT 0,
        reference_number TEXT,
        description TEXT,
        status TEXT NOT NULL DEFAULT 'POSTED',
        journal_id INTEGER,
        created_by TEXT,
        created_at TEXT,
        posted_by TEXT,
        posted_at TEXT,
        FOREIGN KEY (po_receipt_id) REFERENCES t_po_receipt(id),
        FOREIGN KEY (cash_bank_id) REFERENCES m_cash_bank_account(id),
        FOREIGN KEY (journal_id) REFERENCES t_journal(id)
      )
    ''');
  }

  static int _count(List<Map<String, dynamic>> res) {
    if (res.isEmpty) return 0;
    return int.tryParse(res.first.values.first.toString()) ?? 0;
  }

  static Future<void> seedDefaults(Database db) async {
    // 1. Seed COA Categories
    final catCount = _count(
      await db.rawQuery('SELECT COUNT(*) FROM m_coa_category'),
    );
    if (catCount == 0) {
      final categories = [
        {'code': '1', 'name': 'Aset (Asset)', 'normal_balance': 'DEBIT', 'description': 'Harta dan kekayaan perusahaan'},
        {'code': '2', 'name': 'Liabilitas (Liability)', 'normal_balance': 'KREDIT', 'description': 'Kewajiban dan hutang perusahaan'},
        {'code': '3', 'name': 'Ekuitas (Equity)', 'normal_balance': 'KREDIT', 'description': 'Modal pemilik dan laba ditahan'},
        {'code': '4', 'name': 'Pendapatan (Revenue)', 'normal_balance': 'KREDIT', 'description': 'Penjualan dan pendapatan operasional'},
        {'code': '5', 'name': 'Harga Pokok Penjualan (HPP)', 'normal_balance': 'DEBIT', 'description': 'Biaya perolehan barang dagang / jasa'},
        {'code': '6', 'name': 'Beban Operasional & Lainnya (Expense)', 'normal_balance': 'DEBIT', 'description': 'Biaya-biaya operasional dan non-operasional'},
      ];
      for (var c in categories) {
        await db.insert('m_coa_category', c);
      }
    }

    // 2. Seed COA Awal Standar (Sesuai Bagian 4.2 Master Prompt)
    final coaCount = _count(
      await db.rawQuery('SELECT COUNT(*) FROM m_coa'),
    );
    if (coaCount == 0) {
      final now = DateTime.now().toIso8601String();
      final defaultCoas = [
        // --- 1. ASSET ---
        {'uuid': 'COA-1100', 'code': '1100', 'name': 'Aset Lancar', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 1, 'post': 0, 'cash': 0},
        {'uuid': 'COA-1101', 'code': '1101', 'name': 'Kas Kecil', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 1},
        {'uuid': 'COA-1102', 'code': '1102', 'name': 'Kas Besar', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 1},
        {'uuid': 'COA-1103', 'code': '1103', 'name': 'Bank BCA', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 1},
        {'uuid': 'COA-1104', 'code': '1104', 'name': 'Bank Mandiri', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 1},
        {'uuid': 'COA-1105', 'code': '1105', 'name': 'Bank BRI', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 1},
        {'uuid': 'COA-1106', 'code': '1106', 'name': 'Bank Lainnya', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 1},
        {'uuid': 'COA-1107', 'code': '1107', 'name': 'Piutang Usaha', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-1108', 'code': '1108', 'name': 'Piutang Karyawan', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-1109', 'code': '1109', 'name': 'Persediaan Barang Dagang', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-1112', 'code': '1112', 'name': 'Uang Muka Pembelian', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-1113', 'code': '1113', 'name': 'Pajak Dibayar Dimuka', 'type': 'ASSET', 'cat': 'Aset Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},

        {'uuid': 'COA-1200', 'code': '1200', 'name': 'Aset Tidak Lancar', 'type': 'ASSET', 'cat': 'Aset Tidak Lancar', 'bal': 'DEBIT', 'header': 1, 'post': 0, 'cash': 0},
        {'uuid': 'COA-1201', 'code': '1201', 'name': 'Tanah', 'type': 'ASSET', 'cat': 'Aset Tidak Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-1202', 'code': '1202', 'name': 'Bangunan', 'type': 'ASSET', 'cat': 'Aset Tidak Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-1203', 'code': '1203', 'name': 'Kendaraan', 'type': 'ASSET', 'cat': 'Aset Tidak Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-1204', 'code': '1204', 'name': 'Mesin dan Peralatan', 'type': 'ASSET', 'cat': 'Aset Tidak Lancar', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-1207', 'code': '1207', 'name': 'Akumulasi Penyusutan Bangunan', 'type': 'CONTRA_ASSET', 'cat': 'Aset Tidak Lancar', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-1208', 'code': '1208', 'name': 'Akumulasi Penyusutan Kendaraan', 'type': 'CONTRA_ASSET', 'cat': 'Aset Tidak Lancar', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},

        // --- 2. LIABILITY ---
        {'uuid': 'COA-2100', 'code': '2100', 'name': 'Liabilitas Jangka Pendek', 'type': 'LIABILITY', 'cat': 'Liabilitas Jangka Pendek', 'bal': 'KREDIT', 'header': 1, 'post': 0, 'cash': 0},
        {'uuid': 'COA-2101', 'code': '2101', 'name': 'Hutang Usaha', 'type': 'LIABILITY', 'cat': 'Liabilitas Jangka Pendek', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-2103', 'code': '2103', 'name': 'Hutang Gaji', 'type': 'LIABILITY', 'cat': 'Liabilitas Jangka Pendek', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-2104', 'code': '2104', 'name': 'Hutang Pajak', 'type': 'LIABILITY', 'cat': 'Liabilitas Jangka Pendek', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-2106', 'code': '2106', 'name': 'Uang Muka Penjualan Customer', 'type': 'LIABILITY', 'cat': 'Liabilitas Jangka Pendek', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},

        {'uuid': 'COA-2200', 'code': '2200', 'name': 'Liabilitas Jangka Panjang', 'type': 'LIABILITY', 'cat': 'Liabilitas Jangka Panjang', 'bal': 'KREDIT', 'header': 1, 'post': 0, 'cash': 0},
        {'uuid': 'COA-2201', 'code': '2201', 'name': 'Hutang Bank Jangka Panjang', 'type': 'LIABILITY', 'cat': 'Liabilitas Jangka Panjang', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},

        // --- 3. EQUITY ---
        {'uuid': 'COA-3100', 'code': '3100', 'name': 'Ekuitas', 'type': 'EQUITY', 'cat': 'Ekuitas', 'bal': 'KREDIT', 'header': 1, 'post': 0, 'cash': 0},
        {'uuid': 'COA-3101', 'code': '3101', 'name': 'Modal Pemilik', 'type': 'EQUITY', 'cat': 'Ekuitas', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-3103', 'code': '3103', 'name': 'Laba Ditahan', 'type': 'EQUITY', 'cat': 'Ekuitas', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-3104', 'code': '3104', 'name': 'Laba Tahun Berjalan', 'type': 'EQUITY', 'cat': 'Ekuitas', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-3105', 'code': '3105', 'name': 'Prive Pemilik', 'type': 'EQUITY', 'cat': 'Ekuitas', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},

        // --- 4. REVENUE ---
        {'uuid': 'COA-4100', 'code': '4100', 'name': 'Pendapatan Operasional', 'type': 'REVENUE', 'cat': 'Pendapatan', 'bal': 'KREDIT', 'header': 1, 'post': 0, 'cash': 0},
        {'uuid': 'COA-4101', 'code': '4101', 'name': 'Penjualan Barang Dagang', 'type': 'REVENUE', 'cat': 'Pendapatan', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-4103', 'code': '4103', 'name': 'Pendapatan Jasa', 'type': 'REVENUE', 'cat': 'Pendapatan', 'bal': 'KREDIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-4105', 'code': '4105', 'name': 'Retur Penjualan', 'type': 'CONTRA_REVENUE', 'cat': 'Pendapatan', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-4106', 'code': '4106', 'name': 'Diskon Penjualan', 'type': 'CONTRA_REVENUE', 'cat': 'Pendapatan', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},

        // --- 5. COGS / HPP ---
        {'uuid': 'COA-5100', 'code': '5100', 'name': 'Harga Pokok Penjualan', 'type': 'EXPENSE', 'cat': 'HPP', 'bal': 'DEBIT', 'header': 1, 'post': 0, 'cash': 0},
        {'uuid': 'COA-5101', 'code': '5101', 'name': 'HPP Barang Dagang', 'type': 'EXPENSE', 'cat': 'HPP', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},

        // --- 6. EXPENSE ---
        {'uuid': 'COA-6100', 'code': '6100', 'name': 'Beban Operasional', 'type': 'EXPENSE', 'cat': 'Beban Operasional', 'bal': 'DEBIT', 'header': 1, 'post': 0, 'cash': 0},
        {'uuid': 'COA-6101', 'code': '6101', 'name': 'Beban Gaji', 'type': 'EXPENSE', 'cat': 'Beban Operasional', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-6102', 'code': '6102', 'name': 'Beban Sewa', 'type': 'EXPENSE', 'cat': 'Beban Operasional', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-6103', 'code': '6103', 'name': 'Beban Listrik', 'type': 'EXPENSE', 'cat': 'Beban Operasional', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-6104', 'code': '6104', 'name': 'Beban Air', 'type': 'EXPENSE', 'cat': 'Beban Operasional', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-6105', 'code': '6105', 'name': 'Beban Internet & Telepon', 'type': 'EXPENSE', 'cat': 'Beban Operasional', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-6107', 'code': '6107', 'name': 'Beban Transportasi', 'type': 'EXPENSE', 'cat': 'Beban Operasional', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-6111', 'code': '6111', 'name': 'Beban Penyusutan', 'type': 'EXPENSE', 'cat': 'Beban Operasional', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
        {'uuid': 'COA-6201', 'code': '6201', 'name': 'Beban Bunga', 'type': 'EXPENSE', 'cat': 'Beban Lainnya', 'bal': 'DEBIT', 'header': 0, 'post': 1, 'cash': 0},
      ];

      for (var coa in defaultCoas) {
        await db.insert('m_coa', {
          'uuid': coa['uuid'],
          'account_code': coa['code'],
          'account_name': coa['name'],
          'parent_id': null,
          'account_type': coa['type'],
          'account_category': coa['cat'],
          'normal_balance': coa['bal'],
          'is_header': coa['header'],
          'is_postable': coa['post'],
          'is_cash_account': coa['cash'],
          'is_active': 1,
          'description': '',
          'created_at': now,
          'updated_at': now,
          'created_by': 'SYSTEM',
        });
      }
    }

    // 3. Seed Master Rekening Kas & Bank
    final bankCount = _count(
      await db.rawQuery('SELECT COUNT(*) FROM m_cash_bank_account'),
    );
    if (bankCount == 0) {
      final now = DateTime.now().toIso8601String();
      final defaultBanks = [
        {'code': 'KAS-01', 'name': 'Kas Kecil', 'account_number': '-', 'bank_name': 'KAS', 'coa_id': 2},
        {'code': 'KAS-02', 'name': 'Kas Besar', 'account_number': '-', 'bank_name': 'KAS', 'coa_id': 3},
        {'code': 'BNK-01', 'name': 'Bank BCA Operasional', 'account_number': '8291029381', 'bank_name': 'BCA', 'coa_id': 4},
        {'code': 'BNK-02', 'name': 'Bank Mandiri', 'account_number': '141002938192', 'bank_name': 'MANDIRI', 'coa_id': 5},
      ];
      for (var b in defaultBanks) {
        await db.insert('m_cash_bank_account', {
          'code': b['code'],
          'name': b['name'],
          'account_number': b['account_number'],
          'bank_name': b['bank_name'],
          'coa_id': b['coa_id'],
          'initial_balance': 0,
          'current_balance': 0,
          'is_active': 1,
          'created_at': now,
          'updated_at': now,
        });
      }
    }

    // 4. Seed Master Pajak
    final taxCount = _count(
      await db.rawQuery('SELECT COUNT(*) FROM m_tax'),
    );
    if (taxCount == 0) {
      final defaultTaxes = [
        {'code': 'PPN-11', 'name': 'PPN 11%', 'rate': 11.0},
        {'code': 'PPH-21', 'name': 'PPh 21', 'rate': 5.0},
        {'code': 'PPH-23', 'name': 'PPh 23', 'rate': 2.0},
      ];
      for (var t in defaultTaxes) {
        await db.insert('m_tax', {
          'code': t['code'],
          'name': t['name'],
          'rate': t['rate'],
          'is_active': 1,
          'created_at': DateTime.now().toIso8601String(),
        });
      }
    }

    // 5. Seed Master Journal Types
    final jtCount = _count(
      await db.rawQuery('SELECT COUNT(*) FROM m_journal_type'),
    );
    if (jtCount == 0) {
      final defaultJt = [
        {'code': 'JU', 'name': 'Jurnal Umum', 'prefix': 'JU', 'description': 'Transaksi umum non-kas/penyesuaian'},
        {'code': 'JKM', 'name': 'Jurnal Kas Masuk', 'prefix': 'KM', 'description': 'Transaksi penerimaan kas & bank'},
        {'code': 'JKK', 'name': 'Jurnal Kas Keluar', 'prefix': 'KK', 'description': 'Transaksi pengeluaran kas & bank'},
        {'code': 'JPEN', 'name': 'Jurnal Penutup', 'prefix': 'CL', 'description': 'Jurnal penutupan akhir periode'},
      ];
      for (var j in defaultJt) {
        await db.insert('m_journal_type', j);
      }
    }

    // 6. Seed Accounting Settings
    final settingsCount = _count(
      await db.rawQuery('SELECT COUNT(*) FROM app_settings'),
    );
    if (settingsCount == 0) {
      final defaultSettings = [
        {'setting_key': 'accounting_standard', 'setting_value': 'SAK_EMKM'},
        {'setting_key': 'currency_symbol', 'setting_value': 'Rp'},
        {'setting_key': 'fiscal_year_start_month', 'setting_value': '1'},
        {'setting_key': 'auto_post_finance', 'setting_value': '1'},
      ];
      for (var s in defaultSettings) {
        await db.insert('app_settings', s);
      }
    }

    // 7. Seed Periode Akuntansi Aktif Awal
    final periodCount = _count(
      await db.rawQuery('SELECT COUNT(*) FROM t_accounting_period'),
    );
    if (periodCount == 0) {
      final year = DateTime.now().year;
      await db.insert('t_accounting_period', {
        'period_name': 'Tahun Buku $year',
        'start_date': '$year-01-01',
        'end_date': '$year-12-31',
        'status': 'OPEN',
        'is_closed': 0,
      });
    }

    // 8. Seed COA Tambahan untuk Modul Pembelian (jika belum ada)
    await _seedPurchasingCoasAndItemTypes(db);

    // 9. Registrasi Dynamic Menu & Hak Akses ke menu & menu_user
    await _registerModuleMenus(db);
  }

  static Future<void> _seedPurchasingCoasAndItemTypes(Database db) async {
    final now = DateTime.now().toIso8601String();
    final extraCoas = [
      {
        'uuid': 'COA-1110',
        'account_code': '1110',
        'account_name': 'Persediaan Bahan Baku',
        'account_type': 'ASSET',
        'account_category': 'Aset Lancar',
        'normal_balance': 'DEBIT',
      },
      {
        'uuid': 'COA-1111',
        'account_code': '1111',
        'account_name': 'Persediaan Barang Dalam Proses (WIP)',
        'account_type': 'ASSET',
        'account_category': 'Aset Lancar',
        'normal_balance': 'DEBIT',
      },
      {
        'uuid': 'COA-1114',
        'account_code': '1114',
        'account_name': 'Persediaan Barang Jadi',
        'account_type': 'ASSET',
        'account_category': 'Aset Lancar',
        'normal_balance': 'DEBIT',
      },
      {
        'uuid': 'COA-6108',
        'account_code': '6108',
        'account_name': 'Beban Perlengkapan & Operasional',
        'account_type': 'EXPENSE',
        'account_category': 'Beban Operasional',
        'normal_balance': 'DEBIT',
      },
    ];

    for (var coa in extraCoas) {
      final exists = await db.query(
        'm_coa',
        where: 'account_code = ?',
        whereArgs: [coa['account_code']],
        limit: 1,
      );
      if (exists.isEmpty) {
        await db.insert('m_coa', {
          'uuid': coa['uuid'],
          'account_code': coa['account_code'],
          'account_name': coa['account_name'],
          'parent_id': null,
          'account_type': coa['account_type'],
          'account_category': coa['account_category'],
          'normal_balance': coa['normal_balance'],
          'is_header': 0,
          'is_postable': 1,
          'is_cash_account': 0,
          'is_active': 1,
          'description': 'COA Default Modul Pembelian',
          'created_at': now,
          'updated_at': now,
          'created_by': 'SYSTEM',
        });
      }
    }

    Future<int?> getCoaId(String code) async {
      final res = await db.query(
        'm_coa',
        columns: ['id'],
        where: 'account_code = ?',
        whereArgs: [code],
        limit: 1,
      );
      if (res.isEmpty) return null;
      return res.first['id'] as int?;
    }

    // Seed 5 Master Type Barang Default
    final typeCount = _count(
      await db.rawQuery('SELECT COUNT(*) FROM m_item_type'),
    );
    if (typeCount == 0) {
      final types = [
        {
          'code': 'OPERASIONAL',
          'name': 'Barang untuk operasional',
          'coa_id': await getCoaId('6108'),
          'description': 'Barang habis pakai / kebutuhan operasional kantor & usaha',
        },
        {
          'code': 'BAHAN_BAKU',
          'name': 'Bahan Baku',
          'coa_id': await getCoaId('1110'),
          'description': 'Bahan mentah untuk proses produksi',
        },
        {
          'code': 'WIP',
          'name': 'WIP',
          'coa_id': await getCoaId('1111'),
          'description': 'Work In Progress / Barang setengah jadi',
        },
        {
          'code': 'BAHAN_JADI',
          'name': 'Bahan Jadi',
          'coa_id': await getCoaId('1114'),
          'description': 'Barang hasil produksi siap simpan / distribusi',
        },
        {
          'code': 'UNTUK_DIJUAL',
          'name': 'Bahan untuk dijual',
          'coa_id': await getCoaId('1109'),
          'description': 'Persediaan barang dagang untuk dijual kembali',
        },
      ];
      for (var t in types) {
        await db.insert('m_item_type', {
          'code': t['code'],
          'name': t['name'],
          'coa_id': t['coa_id'],
          'description': t['description'],
          'is_active': 1,
          'created_at': now,
          'updated_at': now,
        });
      }
    }

    // Seed Master Satuan Barang (Unit)
    final unitCount = _count(
      await db.rawQuery('SELECT COUNT(*) FROM m_unit'),
    );
    if (unitCount == 0) {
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
        await db.insert('m_unit', {
          'code': u['code'],
          'name': u['name'],
          'description': u['description'],
          'is_active': 1,
          'created_at': now,
          'updated_at': now,
        });
      }
    }
  }

  static Future<void> _registerModuleMenus(Database db) async {
    final modules = [
      // --- HEADER ACCOUNTING ---
      {'id': 100, 'nama': 'Accounting', 'header': 0, 'url': '#', 'urutan': 10},
      {'id': 101, 'nama': 'Dashboard Accounting', 'header': 100, 'url': 'accounting_dashboard_screen.dart', 'urutan': 11},
      {'id': 102, 'nama': 'Master COA', 'header': 100, 'url': 'coa_screen.dart', 'urutan': 12},
      {'id': 103, 'nama': 'General Journal', 'header': 100, 'url': 'general_journal_screen.dart', 'urutan': 13},
      {'id': 104, 'nama': 'General Ledger', 'header': 100, 'url': 'general_ledger_screen.dart', 'urutan': 14},
      {'id': 105, 'nama': 'Trial Balance', 'header': 100, 'url': 'trial_balance_screen.dart', 'urutan': 15},
      {'id': 106, 'nama': 'Income Statement', 'header': 100, 'url': 'income_statement_screen.dart', 'urutan': 16},
      {'id': 107, 'nama': 'Balance Sheet', 'header': 100, 'url': 'balance_sheet_screen.dart', 'urutan': 17},
      {'id': 108, 'nama': 'Cash Flow Statement', 'header': 100, 'url': 'cash_flow_statement_screen.dart', 'urutan': 18},
      {'id': 109, 'nama': 'Closing Period', 'header': 100, 'url': 'closing_period_screen.dart', 'urutan': 19},
      {'id': 110, 'nama': 'Audit Log Accounting', 'header': 100, 'url': 'audit_accounting_screen.dart', 'urutan': 20},

      // --- HEADER FINANCE ---
      {'id': 200, 'nama': 'Finance', 'header': 0, 'url': '#', 'urutan': 30},
      {'id': 201, 'nama': 'Dashboard Finance', 'header': 200, 'url': 'finance_dashboard_screen.dart', 'urutan': 31},
      {'id': 202, 'nama': 'Penerimaan Kas/Bank', 'header': 200, 'url': 'cash_receipt_screen.dart', 'urutan': 32},
      {'id': 203, 'nama': 'Pengeluaran Kas/Bank', 'header': 200, 'url': 'cash_payment_screen.dart', 'urutan': 33},
      {'id': 204, 'nama': 'Transfer Kas/Bank', 'header': 200, 'url': 'bank_transfer_screen.dart', 'urutan': 34},
      {'id': 205, 'nama': 'Rekonsiliasi Bank', 'header': 200, 'url': 'bank_reconciliation_screen.dart', 'urutan': 35},
      {'id': 206, 'nama': 'Buku Kas/Bank', 'header': 200, 'url': 'cash_bank_book_screen.dart', 'urutan': 36},

      // --- HEADER MASTER ACCOUNTING ---
      {'id': 300, 'nama': 'Master Accounting', 'header': 0, 'url': '#', 'urutan': 50},
      {'id': 301, 'nama': 'Master COA Category', 'header': 300, 'url': 'coa_category_screen.dart', 'urutan': 51},
      {'id': 302, 'nama': 'Master Cash/Bank', 'header': 300, 'url': 'cash_bank_account_screen.dart', 'urutan': 52},
      {'id': 303, 'nama': 'Master Cash Flow', 'header': 300, 'url': 'master_cash_flow_screen.dart', 'urutan': 53},
      {'id': 304, 'nama': 'Master Tax', 'header': 300, 'url': 'tax_screen.dart', 'urutan': 54},
      {'id': 305, 'nama': 'Account Mapping', 'header': 300, 'url': 'account_mapping_screen.dart', 'urutan': 55},
      {'id': 306, 'nama': 'Journal Type', 'header': 300, 'url': 'journal_type_screen.dart', 'urutan': 56},
      {'id': 307, 'nama': 'Accounting Settings', 'header': 300, 'url': 'accounting_settings_screen.dart', 'urutan': 57},

      // --- HEADER PEMBELIAN (PURCHASING) ---
      {'id': 400, 'nama': 'Pembelian', 'header': 0, 'url': '#', 'urutan': 40},
      {'id': 401, 'nama': 'Master Type Barang', 'header': 400, 'url': 'master_item_type_screen.dart', 'urutan': 41},
      {'id': 402, 'nama': 'Master Barang', 'header': 400, 'url': 'master_item_screen.dart', 'urutan': 42},
      {'id': 403, 'nama': 'Purchase Request (PR)', 'header': 400, 'url': 'purchase_request_screen.dart', 'urutan': 43},
      {'id': 404, 'nama': 'Purchase Order (PO)', 'header': 400, 'url': 'purchase_order_screen.dart', 'urutan': 44},
      {'id': 405, 'nama': 'PO Receipt', 'header': 400, 'url': 'po_receipt_screen.dart', 'urutan': 45},
      {'id': 406, 'nama': 'Pembayaran Pembelian', 'header': 400, 'url': 'purchase_payment_screen.dart', 'urutan': 46},
      {'id': 407, 'nama': 'Master Satuan Barang', 'header': 400, 'url': 'master_unit_screen.dart', 'urutan': 47},
    ];

    for (var m in modules) {
      final existing = await db.rawQuery(
        'SELECT id_menu FROM menu WHERE id_menu = ?',
        [m['id']],
      );
      if (existing.isEmpty) {
        await db.insert('menu', {
          'id_menu': m['id'],
          'nama': m['nama'],
          'id_header': m['header'],
          'level': m['header'] == 0 ? 1 : 2,
          'urutan': m['urutan'],
          'url_menu': m['url'],
          'posisi': 'main',
          'read': 1,
          'create': 1,
          'update': 1,
          'delete': 1,
        });
      }

      // Pastikan hak akses diberikan ke user developer dan semua user yang terdaftar
      final Set<String> targetUsers = {'USR-2026052601'};
      try {
        final userRows = await db.rawQuery('SELECT DISTINCT user_code FROM user');
        for (var u in userRows) {
          final uCode = u['user_code']?.toString();
          if (uCode != null && uCode.isNotEmpty) {
            targetUsers.add(uCode);
          }
        }
      } catch (_) {}

      for (var uCode in targetUsers) {
        final existingAccess = await db.rawQuery(
          'SELECT id_menu_user FROM menu_user WHERE id_menu = ? AND user_code = ?',
          [m['id'], uCode],
        );
        if (existingAccess.isEmpty) {
          await db.insert('menu_user', {
            'id_menu': m['id'],
            'user_code': uCode,
            'read': 1,
            'create': 1,
            'update': 1,
            'delete': 1,
          });
        }
      }
    }
  }
}

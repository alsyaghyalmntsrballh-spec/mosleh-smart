
PRAGMA foreign_keys = ON;
PRAGMA journal_mode = WAL;
PRAGMA synchronous = FULL;

CREATE TABLE IF NOT EXISTS schema_migrations (
    version INTEGER PRIMARY KEY,
    description TEXT NOT NULL,
    applied_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS business_profile (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    business_name TEXT NOT NULL DEFAULT '',
    owner_name TEXT NOT NULL DEFAULT '',
    phone TEXT NOT NULL DEFAULT '',
    whatsapp TEXT NOT NULL DEFAULT '',
    email TEXT NOT NULL DEFAULT '',
    address TEXT NOT NULL DEFAULT '',
    website_or_social TEXT NOT NULL DEFAULT '',
    business_activity TEXT NOT NULL DEFAULT '',
    logo_uri TEXT,
    stamp_uri TEXT,
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS app_settings (
    key TEXT PRIMARY KEY,
    value TEXT NOT NULL,
    value_type TEXT NOT NULL DEFAULT 'text',
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS backup_settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    destination_tree_uri TEXT,
    destination_display_name TEXT,
    daily_backup_enabled INTEGER NOT NULL DEFAULT 1 CHECK (daily_backup_enabled IN (0,1)),
    preferred_time TEXT NOT NULL DEFAULT '02:00',
    retain_count INTEGER NOT NULL DEFAULT 30 CHECK (retain_count >= 1),
    last_success_at TEXT,
    last_status TEXT NOT NULL DEFAULT 'never',
    last_error TEXT,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS parties (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    party_type TEXT NOT NULL CHECK (party_type IN ('grower','buyer','both')),
    full_name TEXT NOT NULL,
    phone TEXT NOT NULL DEFAULT '',
    whatsapp TEXT NOT NULL DEFAULT '',
    email TEXT NOT NULL DEFAULT '',
    address TEXT NOT NULL DEFAULT '',
    notes TEXT NOT NULL DEFAULT '',
    android_contact_lookup_key TEXT,
    android_contact_id TEXT,
    source TEXT NOT NULL DEFAULT 'manual' CHECK (source IN ('manual','phone_contacts','import')),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_parties_name ON parties(full_name);
CREATE INDEX IF NOT EXISTS idx_parties_phone ON parties(phone);
CREATE INDEX IF NOT EXISTS idx_parties_type_active ON parties(party_type,is_active);

CREATE TABLE IF NOT EXISTS markets (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    market_name TEXT NOT NULL,
    location TEXT NOT NULL DEFAULT '',
    is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0,1)),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
    notes TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS accounting_accounts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    account_code TEXT NOT NULL UNIQUE,
    account_name TEXT NOT NULL,
    account_type TEXT NOT NULL CHECK (account_type IN ('asset','liability','equity','income','expense')),
    normal_side TEXT NOT NULL CHECK (normal_side IN ('debit','credit')),
    party_id INTEGER REFERENCES parties(id),
    is_system INTEGER NOT NULL DEFAULT 0 CHECK (is_system IN (0,1)),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_accounts_party ON accounting_accounts(party_id);

CREATE TABLE IF NOT EXISTS sales_invoices (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    invoice_no TEXT NOT NULL UNIQUE,
    invoice_date TEXT NOT NULL,
    grower_id INTEGER NOT NULL REFERENCES parties(id),
    market_id INTEGER REFERENCES markets(id),
    status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft','posted','cancelled')),
    notes TEXT NOT NULL DEFAULT '',
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    posted_at TEXT,
    cancelled_at TEXT,
    cancellation_reason TEXT,
    created_by TEXT NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS idx_sales_date ON sales_invoices(invoice_date);
CREATE INDEX IF NOT EXISTS idx_sales_grower_date ON sales_invoices(grower_id,invoice_date);
CREATE INDEX IF NOT EXISTS idx_sales_market_date ON sales_invoices(market_id,invoice_date);

CREATE TABLE IF NOT EXISTS sales_lines (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    invoice_id INTEGER NOT NULL REFERENCES sales_invoices(id) ON DELETE RESTRICT,
    line_no INTEGER NOT NULL,
    buyer_id INTEGER NOT NULL REFERENCES parties(id),
    item_description TEXT NOT NULL DEFAULT '',
    quantity TEXT NOT NULL,
    unit_name TEXT NOT NULL DEFAULT 'حبة',
    unit_price_minor INTEGER NOT NULL CHECK (unit_price_minor >= 0),
    gross_amount_minor INTEGER NOT NULL CHECK (gross_amount_minor >= 0),
    commission_rate REAL NOT NULL DEFAULT 0 CHECK (commission_rate >= 0),
    commission_amount_minor INTEGER NOT NULL DEFAULT 0 CHECK (commission_amount_minor >= 0),
    market_expense_minor INTEGER NOT NULL DEFAULT 0 CHECK (market_expense_minor >= 0),
    grower_advance_deduction_minor INTEGER NOT NULL DEFAULT 0 CHECK (grower_advance_deduction_minor >= 0),
    net_grower_due_minor INTEGER NOT NULL CHECK (net_grower_due_minor >= 0),
    notes TEXT NOT NULL DEFAULT '',
    UNIQUE(invoice_id,line_no)
);
CREATE INDEX IF NOT EXISTS idx_sales_lines_buyer ON sales_lines(buyer_id);
CREATE INDEX IF NOT EXISTS idx_sales_lines_invoice ON sales_lines(invoice_id);

CREATE TABLE IF NOT EXISTS commission_settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    default_rate REAL NOT NULL DEFAULT 0 CHECK (default_rate >= 0),
    calculation_method TEXT NOT NULL DEFAULT 'percent' CHECK (calculation_method IN ('percent','fixed_per_line','fixed_per_unit')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS market_expense_settings (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    calculation_method TEXT NOT NULL DEFAULT 'fixed_per_line' CHECK (calculation_method IN ('fixed_per_line','fixed_per_unit','percent','manual')),
    default_value REAL NOT NULL DEFAULT 0 CHECK (default_value >= 0),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS receipts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    receipt_no TEXT NOT NULL UNIQUE,
    party_id INTEGER NOT NULL REFERENCES parties(id),
    receipt_date TEXT NOT NULL,
    amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
    payment_method TEXT NOT NULL DEFAULT 'cash' CHECK (payment_method IN ('cash','bank','other')),
    reference_no TEXT NOT NULL DEFAULT '',
    notes TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'posted' CHECK (status IN ('posted','cancelled')),
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_receipts_party_date ON receipts(party_id,receipt_date);

CREATE TABLE IF NOT EXISTS payments (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    payment_no TEXT NOT NULL UNIQUE,
    party_id INTEGER NOT NULL REFERENCES parties(id),
    payment_date TEXT NOT NULL,
    amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
    payment_method TEXT NOT NULL DEFAULT 'cash' CHECK (payment_method IN ('cash','bank','other')),
    reference_no TEXT NOT NULL DEFAULT '',
    notes TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'posted' CHECK (status IN ('posted','cancelled')),
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_payments_party_date ON payments(party_id,payment_date);

CREATE TABLE IF NOT EXISTS settlement_allocations (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    direction TEXT NOT NULL CHECK (direction IN ('receipt','payment')),
    receipt_id INTEGER REFERENCES receipts(id),
    payment_id INTEGER REFERENCES payments(id),
    invoice_id INTEGER REFERENCES sales_invoices(id),
    allocated_amount_minor INTEGER NOT NULL CHECK (allocated_amount_minor > 0),
    allocation_date TEXT NOT NULL,
    CHECK (
      (direction='receipt' AND receipt_id IS NOT NULL AND payment_id IS NULL) OR
      (direction='payment' AND payment_id IS NOT NULL AND receipt_id IS NULL)
    )
);
CREATE INDEX IF NOT EXISTS idx_alloc_invoice ON settlement_allocations(invoice_id);

CREATE TABLE IF NOT EXISTS grower_advances (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    advance_no TEXT NOT NULL UNIQUE,
    grower_id INTEGER NOT NULL REFERENCES parties(id),
    advance_date TEXT NOT NULL,
    amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
    amount_applied_minor INTEGER NOT NULL DEFAULT 0 CHECK (amount_applied_minor >= 0),
    notes TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'open' CHECK (status IN ('open','partly_applied','applied','cancelled')),
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);
CREATE INDEX IF NOT EXISTS idx_advances_grower_date ON grower_advances(grower_id,advance_date);

CREATE TABLE IF NOT EXISTS advance_applications (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    advance_id INTEGER NOT NULL REFERENCES grower_advances(id),
    sales_line_id INTEGER NOT NULL REFERENCES sales_lines(id),
    amount_minor INTEGER NOT NULL CHECK (amount_minor > 0),
    UNIQUE(advance_id,sales_line_id)
);

CREATE TABLE IF NOT EXISTS journal_entries (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    entry_no TEXT NOT NULL UNIQUE,
    entry_date TEXT NOT NULL,
    source_type TEXT NOT NULL,
    source_id INTEGER NOT NULL,
    description TEXT NOT NULL DEFAULT '',
    status TEXT NOT NULL DEFAULT 'posted' CHECK (status IN ('draft','posted','reversed')),
    reverses_entry_id INTEGER REFERENCES journal_entries(id),
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    UNIQUE(source_type,source_id)
);
CREATE INDEX IF NOT EXISTS idx_journal_date ON journal_entries(entry_date);

CREATE TABLE IF NOT EXISTS journal_lines (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    journal_entry_id INTEGER NOT NULL REFERENCES journal_entries(id) ON DELETE RESTRICT,
    account_id INTEGER NOT NULL REFERENCES accounting_accounts(id),
    party_id INTEGER REFERENCES parties(id),
    description TEXT NOT NULL DEFAULT '',
    debit_minor INTEGER NOT NULL DEFAULT 0 CHECK (debit_minor >= 0),
    credit_minor INTEGER NOT NULL DEFAULT 0 CHECK (credit_minor >= 0),
    CHECK ((debit_minor > 0 AND credit_minor = 0) OR (credit_minor > 0 AND debit_minor = 0))
);
CREATE INDEX IF NOT EXISTS idx_journal_lines_account ON journal_lines(account_id);
CREATE INDEX IF NOT EXISTS idx_journal_lines_party ON journal_lines(party_id);

CREATE TABLE IF NOT EXISTS cash_accounts (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    account_name TEXT NOT NULL,
    account_kind TEXT NOT NULL DEFAULT 'cash' CHECK (account_kind IN ('cash','bank')),
    opening_balance_minor INTEGER NOT NULL DEFAULT 0,
    is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0,1)),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1))
);

CREATE TABLE IF NOT EXISTS message_templates (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    template_name TEXT NOT NULL,
    message_type TEXT NOT NULL CHECK (message_type IN ('buyer_due','grower_due','payment_reminder','account_statement','custom','other')),
    channel TEXT NOT NULL DEFAULT 'whatsapp' CHECK (channel IN ('whatsapp','sms','either')),
    body TEXT NOT NULL,
    is_default INTEGER NOT NULL DEFAULT 0 CHECK (is_default IN (0,1)),
    is_active INTEGER NOT NULL DEFAULT 1 CHECK (is_active IN (0,1)),
    created_at TEXT NOT NULL DEFAULT (datetime('now')),
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS message_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    party_id INTEGER REFERENCES parties(id),
    destination_phone TEXT NOT NULL DEFAULT '',
    channel TEXT NOT NULL CHECK (channel IN ('whatsapp','sms','phone','other')),
    template_id INTEGER REFERENCES message_templates(id),
    message_body TEXT NOT NULL,
    related_invoice_id INTEGER REFERENCES sales_invoices(id),
    prepared_at TEXT NOT NULL DEFAULT (datetime('now')),
    handed_off_at TEXT,
    delivery_status TEXT NOT NULL DEFAULT 'prepared' CHECK (delivery_status IN ('prepared','opened_app','confirmed_by_user','unknown','failed')),
    notes TEXT NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS idx_message_party_date ON message_log(party_id,prepared_at);

CREATE TABLE IF NOT EXISTS audit_log (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    event_time TEXT NOT NULL DEFAULT (datetime('now')),
    user_label TEXT NOT NULL DEFAULT '',
    action TEXT NOT NULL,
    table_name TEXT NOT NULL,
    record_id INTEGER,
    details TEXT NOT NULL DEFAULT ''
);
CREATE INDEX IF NOT EXISTS idx_audit_time ON audit_log(event_time);

CREATE TABLE IF NOT EXISTS license_state (
    id INTEGER PRIMARY KEY CHECK (id = 1),
    license_type TEXT NOT NULL DEFAULT 'trial',
    trial_operation_limit INTEGER NOT NULL DEFAULT 300 CHECK (trial_operation_limit >= 0),
    counted_operations INTEGER NOT NULL DEFAULT 0 CHECK (counted_operations >= 0),
    license_key TEXT,
    activated_at TEXT,
    expires_at TEXT,
    updated_at TEXT NOT NULL DEFAULT (datetime('now'))
);

INSERT OR IGNORE INTO business_profile(id) VALUES (1);
INSERT OR IGNORE INTO backup_settings(id) VALUES (1);
INSERT OR IGNORE INTO commission_settings(id) VALUES (1);
INSERT OR IGNORE INTO market_expense_settings(id) VALUES (1);
INSERT OR IGNORE INTO license_state(id) VALUES (1);

INSERT OR IGNORE INTO app_settings(key,value,value_type) VALUES
 ('currency_code','YER','text'),
 ('currency_symbol','ر.ي','text'),
 ('default_unit','حبة','text'),
 ('backup_cloud_enabled','false','boolean'),
 ('contacts_import_enabled','true','boolean'),
 ('multi_market_supported','true','boolean');

INSERT OR IGNORE INTO accounting_accounts(account_code,account_name,account_type,normal_side,is_system) VALUES
 ('1000','الصندوق','asset','debit',1),
 ('1100','ذمم المقوتين','asset','debit',1),
 ('1200','سلف الرعاة','asset','debit',1),
 ('2000','مستحقات الرعاة','liability','credit',1),
 ('2100','تسوية مصاريف السوق','liability','credit',1),
 ('3000','رأس المال/حقوق المصلح','equity','credit',1),
 ('4000','إيراد الصلحة','income','credit',1),
 ('5000','مصروفات السوق المدفوعة','expense','debit',1);

INSERT OR IGNORE INTO message_templates(template_name,message_type,channel,body,is_default) VALUES
 ('مطالبة مقوت','buyer_due','either','الأخ {اسم_المقوت}، نرجو تسديد المبلغ المستحق عليكم وقدره {المبلغ_المستحق}. شاكرين تعاونكم.',1),
 ('إشعار مستحقات رعوي','grower_due','either','الأخ {اسم_الرعوي}، صافي مستحقاتكم لدينا هو {صافي_المستحق}. شاكرين ثقتكم.',1),
 ('تذكير بالسداد','payment_reminder','either','الأخ {الاسم}، نذكركم بالمبلغ المستحق وقدره {المبلغ_المستحق}.',1);

INSERT OR IGNORE INTO schema_migrations(version,description) VALUES
 (1,'Initial local-first agricultural broker accounting schema');

-- Local license cache (does not replace server-side verification)
CREATE TABLE IF NOT EXISTS license_local_state (id INTEGER PRIMARY KEY CHECK(id=1), customer_id TEXT, phone_e164 TEXT, license_key TEXT, license_type TEXT CHECK(license_type IN ('lifetime','annual')), license_status TEXT NOT NULL DEFAULT 'trial' CHECK(license_status IN ('trial','active','grace','expired','suspended','unverified')), trial_limit INTEGER NOT NULL DEFAULT 300, trial_used INTEGER NOT NULL DEFAULT 0 CHECK(trial_used>=0), max_devices INTEGER NOT NULL DEFAULT 2 CHECK(max_devices=2), last_verified_at TEXT, valid_until TEXT, grace_until TEXT, server_signature TEXT, updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
INSERT OR IGNORE INTO license_local_state(id) VALUES(1);
CREATE TABLE IF NOT EXISTS license_device_cache (device_install_id TEXT PRIMARY KEY, device_label TEXT, registered_at TEXT, last_seen_at TEXT, device_status TEXT NOT NULL DEFAULT 'pending' CHECK(device_status IN ('pending','active','revoked')));
CREATE TABLE IF NOT EXISTS trial_operation_log (id INTEGER PRIMARY KEY AUTOINCREMENT, operation_uuid TEXT NOT NULL UNIQUE, operation_type TEXT NOT NULL, source_table TEXT, source_id TEXT, counted_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP);
CREATE INDEX IF NOT EXISTS idx_trial_operation_counted_at ON trial_operation_log(counted_at);

-- =============================================================================
-- AgriTrack PostgreSQL Database Schema
-- Compatible with PostgreSQL 13+ (Supabase, Neon, AWS RDS, Local PostgreSQL)
-- =============================================================================

-- This file is deliberately safe to run repeatedly. It creates missing tables,
-- indexes, and the primary administrator account without deleting existing data.

-- 1. USERS TABLE
CREATE TABLE IF NOT EXISTS users (
    uid VARCHAR(64) PRIMARY KEY,
    full_name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(32) NOT NULL DEFAULT 'farmer' CHECK (role IN ('farmer', 'admin')),
    farm_name VARCHAR(255),
    location VARCHAR(255),
    phone VARCHAR(64),
    account_status VARCHAR(32) NOT NULL DEFAULT 'active' CHECK (account_status IN ('active', 'deactivated')),
    phone_verified BOOLEAN NOT NULL DEFAULT false,
    email_verified BOOLEAN NOT NULL DEFAULT false,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- Ensure columns exist if table was already created
ALTER TABLE users ADD COLUMN IF NOT EXISTS phone_verified BOOLEAN DEFAULT false;
ALTER TABLE users ADD COLUMN IF NOT EXISTS email_verified BOOLEAN DEFAULT false;
ALTER TABLE users ALTER COLUMN email DROP NOT NULL;
CREATE INDEX IF NOT EXISTS idx_users_phone ON users(phone);

-- 2. CROP CYCLES TABLE
CREATE TABLE IF NOT EXISTS crop_cycles (
    crop_cycle_id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(uid) ON DELETE CASCADE,
    crop_type VARCHAR(255) NOT NULL,
    farm_name VARCHAR(255),
    land_area NUMERIC(10, 2),
    land_area_unit VARCHAR(32) DEFAULT 'Acres',
    seeding_date DATE NOT NULL,
    expected_harvest_date DATE NOT NULL,
    actual_harvest_date DATE,
    status VARCHAR(32) NOT NULL DEFAULT 'Growing' CHECK (status IN ('Planned', 'Growing', 'Ready to Harvest', 'Harvested')),
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT check_harvest_after_seeding CHECK (expected_harvest_date >= seeding_date)
);

-- 3. FARMING EXPENSES TABLE
CREATE TABLE IF NOT EXISTS expenses (
    expense_id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(uid) ON DELETE CASCADE,
    crop_cycle_id VARCHAR(64) REFERENCES crop_cycles(crop_cycle_id) ON DELETE SET NULL,
    type VARCHAR(64) NOT NULL,
    description TEXT NOT NULL,
    amount NUMERIC(12, 2) NOT NULL CHECK (amount > 0),
    duration VARCHAR(128),
    labour_count INTEGER,
    expense_date DATE NOT NULL,
    receipt_url TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 4. AGRICULTURAL INCOME & MANDI SALES TABLE
CREATE TABLE IF NOT EXISTS income (
    income_id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(uid) ON DELETE CASCADE,
    crop_cycle_id VARCHAR(64) REFERENCES crop_cycles(crop_cycle_id) ON DELETE SET NULL,
    crop_type VARCHAR(255) NOT NULL,
    quantity NUMERIC(12, 2) NOT NULL CHECK (quantity > 0),
    quantity_unit VARCHAR(32) NOT NULL DEFAULT 'quintal',
    unit_price NUMERIC(12, 2) NOT NULL CHECK (unit_price > 0),
    total_amount NUMERIC(14, 2) NOT NULL CHECK (total_amount > 0),
    sale_date DATE NOT NULL,
    buyer_name VARCHAR(255),
    notes TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 5. ACTIVITY AUDIT TRAIL TABLE
CREATE TABLE IF NOT EXISTS activity_logs (
    log_id VARCHAR(64) PRIMARY KEY,
    user_id VARCHAR(64) NOT NULL REFERENCES users(uid) ON DELETE CASCADE,
    action_type VARCHAR(32) NOT NULL,
    entity_type VARCHAR(32) NOT NULL,
    entity_id VARCHAR(64) NOT NULL,
    description TEXT NOT NULL,
    timestamp TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 6. PERFORMANCE INDEXES
CREATE INDEX IF NOT EXISTS idx_crop_cycles_user_seeding ON crop_cycles(user_id, seeding_date DESC);
CREATE INDEX IF NOT EXISTS idx_crop_cycles_user_harvest ON crop_cycles(user_id, expected_harvest_date ASC);
CREATE INDEX IF NOT EXISTS idx_expenses_user_date ON expenses(user_id, expense_date DESC);
CREATE INDEX IF NOT EXISTS idx_expenses_crop_cycle ON expenses(crop_cycle_id);
CREATE INDEX IF NOT EXISTS idx_income_user_date ON income(user_id, sale_date DESC);
CREATE INDEX IF NOT EXISTS idx_income_crop_cycle ON income(crop_cycle_id);
CREATE INDEX IF NOT EXISTS idx_activity_logs_user_ts ON activity_logs(user_id, timestamp DESC);

-- =============================================================================
-- INITIAL SEED DATA (Primary Administrator Only — No Demo Accounts)
-- =============================================================================

INSERT INTO users (uid, full_name, email, password_hash, role, farm_name, location, phone, account_status)
VALUES
('admin_krishna', 'Krishna Prasath', 'krishnaprasath720@gmail.com', '$2b$10$LqPnrPd7dON2hM72FIfTJu4MUP71Fgaht3Ue4WXi/vcLnxPtp9saW', 'admin', 'AgriTrack Central Command', 'Tamil Nadu, India', '+917418665001', 'active')
ON CONFLICT (uid) DO NOTHING;

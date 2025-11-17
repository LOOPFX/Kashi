-- Kashi Mobile Wallet Database Schema
-- PostgreSQL 14+
-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";
-- Users table
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    username VARCHAR(50) UNIQUE NOT NULL,
    phone_number VARCHAR(20) UNIQUE NOT NULL,
    phone_verified BOOLEAN DEFAULT FALSE,
    pin_hash VARCHAR(255) NOT NULL,
    -- bcrypt/argon2 hash
    voice_template_encrypted TEXT,
    -- AES-256 encrypted voice biometric
    biometric_enabled BOOLEAN DEFAULT FALSE,
    voice_auth_enabled BOOLEAN DEFAULT FALSE,
    account_balance DECIMAL(15, 2) DEFAULT 0.00,
    account_status VARCHAR(20) DEFAULT 'active',
    -- active, suspended, closed
    accessibility_enabled BOOLEAN DEFAULT TRUE,
    accessibility_settings JSONB DEFAULT '{"tts_speed": 1.0, "tts_volume": 1.0, "haptic_intensity": 0.8, "high_contrast": true, "large_text": true}'::jsonb,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    last_login TIMESTAMP,
    failed_login_attempts INT DEFAULT 0,
    locked_until TIMESTAMP
);
-- Sessions table (JWT session management)
CREATE TABLE sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    token_hash VARCHAR(255) NOT NULL,
    device_info JSONB,
    ip_address INET,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL,
    revoked BOOLEAN DEFAULT FALSE,
    revoked_at TIMESTAMP
);
-- Transactions table
CREATE TABLE transactions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    transaction_ref VARCHAR(50) UNIQUE NOT NULL,
    sender_id UUID REFERENCES users(id) ON DELETE
    SET NULL,
        recipient_phone VARCHAR(20) NOT NULL,
        recipient_id UUID REFERENCES users(id) ON DELETE
    SET NULL,
        amount DECIMAL(15, 2) NOT NULL CHECK (amount > 0),
        transaction_type VARCHAR(20) NOT NULL,
        -- send, receive, deposit, withdrawal
        transaction_status VARCHAR(20) DEFAULT 'pending',
        -- pending, completed, failed, queued
        description TEXT,
        metadata JSONB,
        -- additional transaction data
        requires_reauth BOOLEAN DEFAULT FALSE,
        reauth_completed BOOLEAN DEFAULT FALSE,
        fraud_flag BOOLEAN DEFAULT FALSE,
        fraud_reason TEXT,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
        completed_at TIMESTAMP,
        failed_at TIMESTAMP,
        failure_reason TEXT
);
-- Transaction queue (for offline transactions)
CREATE TABLE transaction_queue (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    transaction_data JSONB NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    sync_attempts INT DEFAULT 0,
    last_sync_attempt TIMESTAMP,
    synced BOOLEAN DEFAULT FALSE,
    synced_at TIMESTAMP,
    transaction_id UUID REFERENCES transactions(id)
);
-- OTP verification table
CREATE TABLE otp_verifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    phone_number VARCHAR(20) NOT NULL,
    otp_code VARCHAR(6) NOT NULL,
    otp_type VARCHAR(20) NOT NULL,
    -- registration, login, transaction
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    expires_at TIMESTAMP NOT NULL,
    verified BOOLEAN DEFAULT FALSE,
    verified_at TIMESTAMP,
    attempts INT DEFAULT 0
);
-- Audit logs (anonymized for research)
CREATE TABLE audit_logs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id_hash VARCHAR(64),
    -- hashed user ID for anonymization
    action VARCHAR(50) NOT NULL,
    resource_type VARCHAR(50),
    resource_id UUID,
    status VARCHAR(20),
    metadata JSONB,
    ip_address INET,
    user_agent TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
-- Research test accounts
CREATE TABLE test_accounts (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID UNIQUE REFERENCES users(id) ON DELETE CASCADE,
    test_group VARCHAR(50),
    -- control, treatment, etc.
    participant_code VARCHAR(20) UNIQUE,
    -- anonymized identifier
    consent_given BOOLEAN DEFAULT FALSE,
    consent_date TIMESTAMP,
    study_completed BOOLEAN DEFAULT FALSE,
    notes TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
-- Indexes for performance
CREATE INDEX idx_users_phone ON users(phone_number);
CREATE INDEX idx_users_username ON users(username);
CREATE INDEX idx_sessions_user ON sessions(user_id);
CREATE INDEX idx_sessions_expires ON sessions(expires_at);
CREATE INDEX idx_transactions_sender ON transactions(sender_id);
CREATE INDEX idx_transactions_recipient ON transactions(recipient_id);
CREATE INDEX idx_transactions_status ON transactions(transaction_status);
CREATE INDEX idx_transactions_created ON transactions(created_at DESC);
CREATE INDEX idx_transaction_queue_user ON transaction_queue(user_id);
CREATE INDEX idx_transaction_queue_synced ON transaction_queue(synced);
CREATE INDEX idx_otp_phone ON otp_verifications(phone_number);
CREATE INDEX idx_audit_logs_action ON audit_logs(action);
CREATE INDEX idx_audit_logs_created ON audit_logs(created_at DESC);
-- Function to update updated_at timestamp
CREATE OR REPLACE FUNCTION update_updated_at_column() RETURNS TRIGGER AS $$ BEGIN NEW.updated_at = CURRENT_TIMESTAMP;
RETURN NEW;
END;
$$ LANGUAGE plpgsql;
-- Trigger for users table
CREATE TRIGGER update_users_updated_at BEFORE
UPDATE ON users FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
-- Function to generate transaction reference
CREATE OR REPLACE FUNCTION generate_transaction_ref() RETURNS TEXT AS $$ BEGIN RETURN 'TXN' || TO_CHAR(NOW(), 'YYYYMMDD') || LPAD(FLOOR(RANDOM() * 999999)::TEXT, 6, '0');
END;
$$ LANGUAGE plpgsql;
-- Seed some test data (optional)
-- Insert test users (for development only)
INSERT INTO users (
        username,
        phone_number,
        pin_hash,
        account_balance,
        phone_verified
    )
VALUES (
        'testuser1',
        '+265991234567',
        '$2b$10$rXKvL6Y3ZL0J1aMoQYN0GuVo6QZxKlRhqhHh.K8U.FVhN5R5dHkGW',
        50000.00,
        TRUE
    ),
    (
        'testuser2',
        '+265992345678',
        '$2b$10$rXKvL6Y3ZL0J1aMoQYN0GuVo6QZxKlRhqhHh.K8U.FVhN5R5dHkGW',
        30000.00,
        TRUE
    ),
    (
        'testuser3',
        '+265993456789',
        '$2b$10$rXKvL6Y3ZL0J1aMoQYN0GuVo6QZxKlRhqhHh.K8U.FVhN5R5dHkGW',
        15000.00,
        TRUE
    );
-- Default PIN for all test users: 123456
COMMENT ON TABLE users IS 'User accounts with encrypted sensitive data';
COMMENT ON TABLE transactions IS 'All wallet transactions with fraud detection flags';
COMMENT ON TABLE transaction_queue IS 'Queued transactions for offline sync';
COMMENT ON TABLE audit_logs IS 'Anonymized audit trail for security and research';
COMMENT ON TABLE test_accounts IS 'Research participant tracking with consent management';
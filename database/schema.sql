-- SLT Care - Hospital Management System
-- PostgreSQL Schema (13 Core Modules + Supporting Operational Tables)

CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ============================================================================
-- 1. ROLES (RBAC permission matrix across the 7 system user roles)
-- ============================================================================
CREATE TABLE IF NOT EXISTS roles (
    id              SERIAL PRIMARY KEY,
    name            VARCHAR(50) NOT NULL UNIQUE,
    description     TEXT,
    permissions     JSONB NOT NULL DEFAULT '{}'::jsonb,
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 2. DEPARTMENTS
-- ============================================================================
CREATE TABLE IF NOT EXISTS departments (
    id              SERIAL PRIMARY KEY,
    code            VARCHAR(20) NOT NULL UNIQUE,
    name            VARCHAR(100) NOT NULL UNIQUE,
    category        VARCHAR(30) NOT NULL DEFAULT 'Clinical'
                    CHECK (category IN ('Clinical', 'Diagnostics', 'Operations', 'Administration')),
    location        VARCHAR(100),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 3. EMPLOYEES (Hospital Staff Directory)
-- ============================================================================
CREATE TABLE IF NOT EXISTS employees (
    id              SERIAL PRIMARY KEY,
    employee_code   VARCHAR(20) NOT NULL UNIQUE,
    full_name       VARCHAR(120) NOT NULL,
    nic             VARCHAR(20) UNIQUE,
    role_id         INTEGER NOT NULL REFERENCES roles(id),
    department_id   INTEGER NOT NULL REFERENCES departments(id),
    shift           VARCHAR(40) NOT NULL DEFAULT '07:00 - 15:00',
    phone           VARCHAR(25),
    email           VARCHAR(120) UNIQUE,
    qualification   VARCHAR(160),
    status          VARCHAR(20) NOT NULL DEFAULT 'Active'
                    CHECK (status IN ('Active', 'On Leave', 'Inactive')),
    created_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at      TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 4. USERS (Authentication & Session Tracking)
-- ============================================================================
CREATE TABLE IF NOT EXISTS users (
    id                  SERIAL PRIMARY KEY,
    username            VARCHAR(60) NOT NULL UNIQUE,
    password_hash       TEXT NOT NULL,
    full_name           VARCHAR(120) NOT NULL,
    role_id             INTEGER NOT NULL REFERENCES roles(id),
    employee_id         INTEGER REFERENCES employees(id) ON DELETE SET NULL,
    is_active           BOOLEAN NOT NULL DEFAULT TRUE,
    last_login_at       TIMESTAMPTZ,
    last_activity_at    TIMESTAMPTZ,
    password_changed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    created_at          TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 5. DOCTORS (Specialists, Department Assignment & Weekly Schedules)
-- ============================================================================
CREATE TABLE IF NOT EXISTS doctors (
    id                SERIAL PRIMARY KEY,
    doctor_code       VARCHAR(20) NOT NULL UNIQUE,
    user_id           INTEGER REFERENCES users(id) ON DELETE SET NULL,
    full_name         VARCHAR(120) NOT NULL,
    slmc_no           VARCHAR(30) NOT NULL UNIQUE,
    qualification     VARCHAR(160),
    specialization    VARCHAR(120) NOT NULL,
    department_id     INTEGER NOT NULL REFERENCES departments(id),
    consultation_room VARCHAR(40),
    consultation_fee  NUMERIC(10, 2) NOT NULL DEFAULT 2000.00,
    phone             VARCHAR(25),
    email             VARCHAR(120),
    duty_status       VARCHAR(20) NOT NULL DEFAULT 'On Duty'
                      CHECK (duty_status IN ('On Duty', 'In Clinic', 'On Leave', 'Off Duty')),
    schedule          JSONB NOT NULL DEFAULT '[]'::jsonb,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 6. PATIENTS (Registration, Demographics & Allergies)
-- ============================================================================
CREATE TABLE IF NOT EXISTS patients (
    id                SERIAL PRIMARY KEY,
    patient_code      VARCHAR(20) NOT NULL UNIQUE,
    full_name         VARCHAR(120) NOT NULL,
    nic               VARCHAR(20) UNIQUE,
    date_of_birth     DATE,
    age_years         INTEGER,
    gender            VARCHAR(15) NOT NULL CHECK (gender IN ('Male', 'Female', 'Other')),
    blood_group       VARCHAR(10),
    phone             VARCHAR(25) NOT NULL,
    emergency_contact VARCHAR(100),
    patient_status    VARCHAR(30) NOT NULL DEFAULT 'OPD',
    address           TEXT,
    allergies         TEXT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 7. APPOINTMENTS (Booking, Reschedule, Cancel & Queue Status)
-- ============================================================================
CREATE TABLE IF NOT EXISTS appointments (
    id                SERIAL PRIMARY KEY,
    appointment_code  VARCHAR(24) NOT NULL UNIQUE,
    token_no          VARCHAR(12) NOT NULL,
    patient_id        INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    doctor_id         INTEGER NOT NULL REFERENCES doctors(id),
    department_id     INTEGER NOT NULL REFERENCES departments(id),
    appointment_date  DATE NOT NULL,
    time_slot         VARCHAR(20) NOT NULL,
    visit_type        VARCHAR(60) NOT NULL DEFAULT 'OPD Consultation',
    status            VARCHAR(25) NOT NULL DEFAULT 'Waiting'
                      CHECK (status IN ('Booked', 'Checked-In', 'Waiting', 'In Consultation', 'Completed', 'Rescheduled', 'Cancelled')),
    notes             TEXT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 8. ADMISSIONS (Inpatient Ward & Bed Assignment)
-- ============================================================================
CREATE TABLE IF NOT EXISTS admissions (
    id                SERIAL PRIMARY KEY,
    admission_code    VARCHAR(24) NOT NULL UNIQUE,
    patient_id        INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    attending_doctor  INTEGER NOT NULL REFERENCES doctors(id),
    ward_name         VARCHAR(60) NOT NULL,
    bed_no            VARCHAR(20) NOT NULL,
    admit_date        DATE NOT NULL DEFAULT CURRENT_DATE,
    discharge_date    DATE,
    daily_rate_lkr    NUMERIC(10, 2) NOT NULL DEFAULT 6500.00,
    status            VARCHAR(25) NOT NULL DEFAULT 'Admitted'
                      CHECK (status IN ('Admitted', 'Admitted (ICU)', 'Discharged')),
    notes             TEXT,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 9. MEDICAL RECORDS (EMR - Diagnosis, Prescriptions, Treatment History)
-- ============================================================================
CREATE TABLE IF NOT EXISTS medical_records (
    id                SERIAL PRIMARY KEY,
    emr_code          VARCHAR(24) NOT NULL UNIQUE,
    patient_id        INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    doctor_id         INTEGER NOT NULL REFERENCES doctors(id),
    appointment_id    INTEGER REFERENCES appointments(id) ON DELETE SET NULL,
    visit_date        DATE NOT NULL DEFAULT CURRENT_DATE,
    vitals            JSONB NOT NULL DEFAULT '{}'::jsonb,
    icd10_code        VARCHAR(20),
    diagnosis         VARCHAR(200) NOT NULL,
    clinical_notes    TEXT,
    medications       JSONB NOT NULL DEFAULT '[]'::jsonb,
    treatment_advice  TEXT,
    status            VARCHAR(25) NOT NULL DEFAULT 'Active Rx'
                      CHECK (status IN ('Active Rx', 'Dispensed', 'Completed')),
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 10. LABORATORY TESTS (Test Requests, Samples, Results & Reports)
-- ============================================================================
CREATE TABLE IF NOT EXISTS laboratory_tests (
    id                SERIAL PRIMARY KEY,
    lab_code          VARCHAR(24) NOT NULL UNIQUE,
    patient_id        INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    doctor_id         INTEGER NOT NULL REFERENCES doctors(id),
    emr_id            INTEGER REFERENCES medical_records(id) ON DELETE SET NULL,
    test_name         VARCHAR(150) NOT NULL,
    category          VARCHAR(60) NOT NULL DEFAULT 'Biochemistry',
    fee_lkr           NUMERIC(10, 2) NOT NULL DEFAULT 1500.00,
    sample_code       VARCHAR(30),
    requested_at      TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    status            VARCHAR(25) NOT NULL DEFAULT 'Pending Collection'
                      CHECK (status IN ('Pending Collection', 'In Analysis', 'Completed')),
    results           JSONB NOT NULL DEFAULT '[]'::jsonb,
    verification_note TEXT,
    verified_by       INTEGER REFERENCES employees(id) ON DELETE SET NULL,
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 11. PHARMACY (Medicine Inventory, Stock Levels & Expiry Monitoring)
-- ============================================================================
CREATE TABLE IF NOT EXISTS pharmacy (
    id                SERIAL PRIMARY KEY,
    med_code          VARCHAR(20) NOT NULL UNIQUE,
    medicine_name     VARCHAR(150) NOT NULL,
    category          VARCHAR(60) NOT NULL DEFAULT 'General',
    batch_no          VARCHAR(30) NOT NULL,
    unit_label        VARCHAR(20) NOT NULL DEFAULT 'Tabs',
    stock_qty         INTEGER NOT NULL DEFAULT 0 CHECK (stock_qty >= 0),
    min_stock_level   INTEGER NOT NULL DEFAULT 100,
    expiry_date       DATE NOT NULL,
    unit_price_lkr    NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 12. BILLING (Invoices across Consultation, Lab, Pharmacy & Admission)
-- ============================================================================
CREATE TABLE IF NOT EXISTS billing (
    id                SERIAL PRIMARY KEY,
    invoice_no        VARCHAR(24) NOT NULL UNIQUE,
    patient_id        INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    doctor_id         INTEGER REFERENCES doctors(id) ON DELETE SET NULL,
    service_summary   VARCHAR(200) NOT NULL,
    line_items        JSONB NOT NULL DEFAULT '[]'::jsonb,
    gross_total_lkr   NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    discount_lkr      NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    net_total_lkr     NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    paid_amount_lkr   NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
    status            VARCHAR(20) NOT NULL DEFAULT 'Pending'
                      CHECK (status IN ('Pending', 'Partial', 'Paid')),
    issued_at         TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- 13. PAYMENTS (Payment Recording & Official Receipts)
-- ============================================================================
CREATE TABLE IF NOT EXISTS payments (
    id                SERIAL PRIMARY KEY,
    receipt_no        VARCHAR(24) NOT NULL UNIQUE,
    billing_id        INTEGER NOT NULL REFERENCES billing(id) ON DELETE CASCADE,
    amount_lkr        NUMERIC(12, 2) NOT NULL CHECK (amount_lkr > 0),
    payment_method    VARCHAR(30) NOT NULL
                      CHECK (payment_method IN ('Cash', 'Card', 'Bank Transfer', 'Insurance')),
    reference_no      VARCHAR(80),
    received_by       INTEGER REFERENCES users(id) ON DELETE SET NULL,
    paid_at           TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- ============================================================================
-- SUPPORTING OPERATIONAL TABLES (Documents, Rx Queue, Attendance, Leaves, Audit)
-- ============================================================================
CREATE TABLE IF NOT EXISTS patient_documents (
    id                SERIAL PRIMARY KEY,
    patient_id        INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    file_name         VARCHAR(180) NOT NULL,
    doc_category      VARCHAR(60) NOT NULL DEFAULT 'Lab Report',
    file_url          TEXT,
    uploaded_at       DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE IF NOT EXISTS prescriptions (
    id                SERIAL PRIMARY KEY,
    rx_code           VARCHAR(24) NOT NULL UNIQUE,
    emr_id            INTEGER REFERENCES medical_records(id) ON DELETE SET NULL,
    patient_id        INTEGER NOT NULL REFERENCES patients(id) ON DELETE CASCADE,
    doctor_id         INTEGER NOT NULL REFERENCES doctors(id),
    billing_id        INTEGER REFERENCES billing(id) ON DELETE SET NULL,
    items             JSONB NOT NULL DEFAULT '[]'::jsonb,
    total_amount_lkr  NUMERIC(10, 2) NOT NULL DEFAULT 0.00,
    status            VARCHAR(25) NOT NULL DEFAULT 'Ready to Dispense'
                      CHECK (status IN ('Ready to Dispense', 'Dispensed', 'Held')),
    dispensed_by      INTEGER REFERENCES users(id) ON DELETE SET NULL,
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    dispensed_at      TIMESTAMPTZ
);

CREATE TABLE IF NOT EXISTS staff_attendance (
    id                SERIAL PRIMARY KEY,
    employee_id       INTEGER NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    attendance_date   DATE NOT NULL DEFAULT CURRENT_DATE,
    clock_in          VARCHAR(10),
    clock_out         VARCHAR(10),
    status            VARCHAR(20) NOT NULL DEFAULT 'Present'
                      CHECK (status IN ('Present', 'On Leave', 'Absent')),
    UNIQUE (employee_id, attendance_date)
);

CREATE TABLE IF NOT EXISTS leave_records (
    id                SERIAL PRIMARY KEY,
    employee_id       INTEGER NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    leave_type        VARCHAR(30) NOT NULL CHECK (leave_type IN ('Annual', 'Medical', 'Casual')),
    start_date        DATE NOT NULL,
    end_date          DATE NOT NULL,
    days_count        INTEGER NOT NULL DEFAULT 1,
    reason            TEXT,
    status            VARCHAR(20) NOT NULL DEFAULT 'Pending'
                      CHECK (status IN ('Pending', 'Approved', 'Declined')),
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS audit_logs (
    id                SERIAL PRIMARY KEY,
    user_id           INTEGER REFERENCES users(id) ON DELETE SET NULL,
    actor_name        VARCHAR(120) NOT NULL,
    actor_role        VARCHAR(50) NOT NULL,
    action            VARCHAR(180) NOT NULL,
    record_ref        VARCHAR(40),
    status            VARCHAR(25) NOT NULL DEFAULT 'Recorded',
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS backup_logs (
    id                SERIAL PRIMARY KEY,
    backup_type       VARCHAR(30) NOT NULL CHECK (backup_type IN ('Daily Incremental', 'Weekly Full', 'Manual')),
    snapshot_ref      VARCHAR(60) NOT NULL,
    status            VARCHAR(20) NOT NULL DEFAULT 'Verified',
    created_at        TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

-- Performance indexes (PDF Section 4.1: Optimized database performance)
CREATE INDEX IF NOT EXISTS idx_patients_code_nic ON patients (patient_code, nic);
CREATE INDEX IF NOT EXISTS idx_appointments_date_doc ON appointments (appointment_date, doctor_id);
CREATE INDEX IF NOT EXISTS idx_emr_patient ON medical_records (patient_id, visit_date DESC);
CREATE INDEX IF NOT EXISTS idx_lab_status ON laboratory_tests (status, requested_at DESC);
CREATE INDEX IF NOT EXISTS idx_pharmacy_expiry ON pharmacy (expiry_date, stock_qty);
CREATE INDEX IF NOT EXISTS idx_billing_status ON billing (status, issued_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_created ON audit_logs (created_at DESC);

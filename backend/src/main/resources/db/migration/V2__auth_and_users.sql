CREATE TABLE hospitals (
    id         UUID PRIMARY KEY,
    name       VARCHAR(160) NOT NULL,
    address    VARCHAR(255) NOT NULL,
    created_at TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE TABLE users (
    id            UUID PRIMARY KEY,
    name          VARCHAR(120) NOT NULL,
    email         VARCHAR(160) NOT NULL UNIQUE,
    phone         VARCHAR(32)  NOT NULL UNIQUE,
    password_hash VARCHAR(255) NOT NULL,
    role          VARCHAR(20)  NOT NULL CHECK (role IN ('PATIENT', 'DOCTOR', 'ADMIN')),
    created_at    TIMESTAMPTZ  NOT NULL DEFAULT NOW()
);

CREATE TABLE patients (
    user_id       UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    date_of_birth DATE
);

CREATE TABLE doctors (
    user_id             UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    hospital_id         UUID REFERENCES hospitals(id) ON DELETE SET NULL,
    specialization      VARCHAR(120)     NOT NULL,
    is_solo             BOOLEAN          NOT NULL DEFAULT FALSE,
    avg_consult_minutes DOUBLE PRECISION NOT NULL DEFAULT 9.0,
    available           BOOLEAN          NOT NULL DEFAULT TRUE
);

CREATE TABLE admins (
    user_id     UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    hospital_id UUID NOT NULL REFERENCES hospitals(id) ON DELETE CASCADE
);

CREATE INDEX idx_users_email ON users(email);
CREATE INDEX idx_users_phone ON users(phone);
CREATE INDEX idx_doctors_hospital ON doctors(hospital_id);

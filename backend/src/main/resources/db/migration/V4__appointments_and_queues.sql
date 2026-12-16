CREATE TABLE appointments (
    id           UUID PRIMARY KEY,
    patient_id   UUID        NOT NULL REFERENCES patients(user_id) ON DELETE CASCADE,
    doctor_id    UUID        NOT NULL REFERENCES doctors(user_id) ON DELETE CASCADE,
    scheduled_at TIMESTAMPTZ NOT NULL,
    status       VARCHAR(24) NOT NULL CHECK (status IN (
        'REQUESTED', 'CONFIRMED', 'CHECKED_IN', 'WAITING',
        'IN_CONSULTATION', 'COMPLETED', 'CANCELLED', 'NO_SHOW'
    )),
    created_at   TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE queues (
    id            UUID PRIMARY KEY,
    doctor_id     UUID        NOT NULL REFERENCES doctors(user_id) ON DELETE CASCADE,
    session_date  DATE        NOT NULL,
    status        VARCHAR(16) NOT NULL DEFAULT 'OPEN' CHECK (status IN ('OPEN', 'CLOSED')),
    next_sequence INT         NOT NULL DEFAULT 1,
    created_at    TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_queues_doctor_date UNIQUE (doctor_id, session_date)
);

CREATE TABLE queue_tokens (
    id              UUID PRIMARY KEY,
    queue_id        UUID        NOT NULL REFERENCES queues(id) ON DELETE CASCADE,
    appointment_id  UUID        NOT NULL UNIQUE REFERENCES appointments(id) ON DELETE CASCADE,
    token_number    VARCHAR(16) NOT NULL,
    sequence_number INT         NOT NULL,
    status          VARCHAR(20) NOT NULL CHECK (status IN (
        'GENERATED', 'WAITING', 'CALLED', 'IN_SERVICE',
        'SKIPPED', 'COMPLETED', 'CANCELLED'
    )),
    priority        BOOLEAN     NOT NULL DEFAULT FALSE,
    priority_reason VARCHAR(255),
    issued_at       TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    called_at       TIMESTAMPTZ,
    started_at      TIMESTAMPTZ,
    completed_at    TIMESTAMPTZ,
    CONSTRAINT uq_queue_token_number UNIQUE (queue_id, token_number)
);

CREATE TABLE consultation_records (
    id               UUID PRIMARY KEY,
    appointment_id   UUID             NOT NULL UNIQUE REFERENCES appointments(id) ON DELETE CASCADE,
    doctor_id        UUID             NOT NULL REFERENCES doctors(user_id) ON DELETE CASCADE,
    patient_id       UUID             NOT NULL REFERENCES patients(user_id) ON DELETE CASCADE,
    started_at       TIMESTAMPTZ      NOT NULL,
    ended_at         TIMESTAMPTZ      NOT NULL,
    duration_minutes DOUBLE PRECISION NOT NULL
);

CREATE TABLE waiting_time_predictions (
    id              UUID PRIMARY KEY,
    token_id        UUID             NOT NULL REFERENCES queue_tokens(id) ON DELETE CASCADE,
    consult_minutes DOUBLE PRECISION NOT NULL,
    predicted_start TIMESTAMPTZ      NOT NULL,
    wait_minutes    INT              NOT NULL,
    change_reason   VARCHAR(255)     NOT NULL,
    model_version   VARCHAR(40)      NOT NULL DEFAULT 'fallback-doctor-avg',
    fallback        BOOLEAN          NOT NULL DEFAULT TRUE,
    created_at      TIMESTAMPTZ      NOT NULL DEFAULT NOW()
);

CREATE INDEX idx_appointments_patient ON appointments(patient_id);
CREATE INDEX idx_appointments_doctor ON appointments(doctor_id);
CREATE INDEX idx_queues_doctor_date ON queues(doctor_id, session_date);
CREATE INDEX idx_queue_tokens_queue_status ON queue_tokens(queue_id, status);
CREATE INDEX idx_predictions_token ON waiting_time_predictions(token_id, created_at DESC);

CREATE TABLE departments (
    id          UUID PRIMARY KEY,
    hospital_id UUID         NOT NULL REFERENCES hospitals(id) ON DELETE CASCADE,
    name        VARCHAR(120) NOT NULL,
    description VARCHAR(255),
    created_at  TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT uq_departments_hospital_name UNIQUE (hospital_id, name)
);

ALTER TABLE doctors
    ADD COLUMN department_id UUID REFERENCES departments(id) ON DELETE SET NULL;

CREATE INDEX idx_departments_hospital ON departments(hospital_id);
CREATE INDEX idx_doctors_department ON doctors(department_id);

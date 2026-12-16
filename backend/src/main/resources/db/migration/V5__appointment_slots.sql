ALTER TABLE appointments
    ADD COLUMN appointment_date DATE,
    ADD COLUMN slot_time        VARCHAR(16),
    ADD COLUMN notes            VARCHAR(255);

UPDATE appointments
SET appointment_date = (scheduled_at AT TIME ZONE 'UTC')::DATE,
    slot_time        = 'WALK_IN'
WHERE appointment_date IS NULL;

ALTER TABLE appointments
    ALTER COLUMN appointment_date SET NOT NULL;

CREATE UNIQUE INDEX uq_appointments_active_slot
    ON appointments(doctor_id, appointment_date, slot_time)
    WHERE slot_time IS NOT NULL
      AND slot_time <> 'WALK_IN'
      AND status NOT IN ('CANCELLED', 'NO_SHOW');

CREATE INDEX idx_appointments_doctor_date ON appointments(doctor_id, appointment_date);

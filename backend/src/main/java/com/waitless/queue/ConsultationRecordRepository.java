package com.waitless.queue;

import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;

public interface ConsultationRecordRepository extends JpaRepository<ConsultationRecord, UUID> {
}

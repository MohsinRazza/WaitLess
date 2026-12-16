package com.waitless.queue;

import java.time.LocalDate;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import jakarta.persistence.LockModeType;

public interface DoctorQueueRepository extends JpaRepository<DoctorQueue, UUID> {

    Optional<DoctorQueue> findByDoctorUserIdAndSessionDate(UUID doctorId, LocalDate sessionDate);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("SELECT q FROM DoctorQueue q WHERE q.doctor.userId = :doctorId AND q.sessionDate = :sessionDate")
    Optional<DoctorQueue> findForUpdate(@Param("doctorId") UUID doctorId, @Param("sessionDate") LocalDate sessionDate);
}

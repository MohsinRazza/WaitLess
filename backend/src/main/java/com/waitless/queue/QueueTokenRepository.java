package com.waitless.queue;

import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface QueueTokenRepository extends JpaRepository<QueueToken, UUID> {

    @Query("""
            SELECT t FROM QueueToken t
            JOIN FETCH t.queue q
            JOIN FETCH t.appointment a
            JOIN FETCH a.patient p
            JOIN FETCH p.user pu
            JOIN FETCH a.doctor d
            JOIN FETCH d.user du
            LEFT JOIN FETCH d.department dep
            LEFT JOIN FETCH d.hospital h
            WHERE q.id = :queueId
            ORDER BY t.priority DESC, t.sequenceNumber ASC
            """)
    List<QueueToken> findByQueueIdWithDetails(@Param("queueId") UUID queueId);

    @Query("""
            SELECT t FROM QueueToken t
            JOIN FETCH t.queue q
            JOIN FETCH t.appointment a
            JOIN FETCH a.patient p
            JOIN FETCH p.user pu
            JOIN FETCH a.doctor d
            JOIN FETCH d.user du
            LEFT JOIN FETCH d.department dep
            LEFT JOIN FETCH d.hospital h
            WHERE p.userId = :patientId
            ORDER BY t.issuedAt DESC
            """)
    List<QueueToken> findByPatientIdWithDetails(@Param("patientId") UUID patientId);

    @Query("""
            SELECT t FROM QueueToken t
            JOIN FETCH t.queue q
            JOIN FETCH t.appointment a
            JOIN FETCH a.patient p
            JOIN FETCH p.user pu
            JOIN FETCH a.doctor d
            JOIN FETCH d.user du
            LEFT JOIN FETCH d.department dep
            LEFT JOIN FETCH d.hospital h
            WHERE t.id = :tokenId
            """)
    Optional<QueueToken> findByIdWithDetails(@Param("tokenId") UUID tokenId);

    @Query("""
            SELECT t FROM QueueToken t
            JOIN FETCH t.queue q
            JOIN FETCH t.appointment a
            JOIN FETCH a.patient p
            JOIN FETCH p.user pu
            JOIN FETCH a.doctor d
            JOIN FETCH d.user du
            LEFT JOIN FETCH d.department dep
            LEFT JOIN FETCH d.hospital h
            WHERE a.id = :appointmentId
            """)
    Optional<QueueToken> findByAppointmentIdWithDetails(@Param("appointmentId") UUID appointmentId);

    @Query("""
            SELECT COUNT(t) > 0 FROM QueueToken t
            JOIN t.queue q
            JOIN t.appointment a
            WHERE a.patient.userId = :patientId
              AND a.doctor.userId = :doctorId
              AND q.sessionDate = :sessionDate
              AND t.status IN :statuses
            """)
    boolean existsActiveForPatientAndDoctorOnDate(
            @Param("patientId") UUID patientId,
            @Param("doctorId") UUID doctorId,
            @Param("sessionDate") LocalDate sessionDate,
            @Param("statuses") Collection<TokenStatus> statuses
    );
}

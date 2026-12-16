package com.waitless.appointment;

import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface AppointmentRepository extends JpaRepository<Appointment, UUID> {

    @Query("""
            SELECT a.slotTime FROM Appointment a
            WHERE a.doctor.userId = :doctorId
              AND a.appointmentDate = :date
              AND a.slotTime IS NOT NULL
              AND a.slotTime <> 'WALK_IN'
              AND a.status NOT IN :inactiveStatuses
            """)
    List<String> findBookedSlotTimes(
            @Param("doctorId") UUID doctorId,
            @Param("date") LocalDate date,
            @Param("inactiveStatuses") Collection<AppointmentStatus> inactiveStatuses
    );

    @Query("""
            SELECT COUNT(a) > 0 FROM Appointment a
            WHERE a.doctor.userId = :doctorId
              AND a.appointmentDate = :date
              AND a.slotTime = :slotTime
              AND a.status NOT IN :inactiveStatuses
            """)
    boolean isSlotBooked(
            @Param("doctorId") UUID doctorId,
            @Param("date") LocalDate date,
            @Param("slotTime") String slotTime,
            @Param("inactiveStatuses") Collection<AppointmentStatus> inactiveStatuses
    );

    @Query("""
            SELECT COUNT(a) > 0 FROM Appointment a
            WHERE a.doctor.userId = :doctorId
              AND a.appointmentDate = :date
              AND a.slotTime = :slotTime
              AND a.status NOT IN :inactiveStatuses
              AND a.id <> :excludeId
            """)
    boolean isSlotBookedByOther(
            @Param("doctorId") UUID doctorId,
            @Param("date") LocalDate date,
            @Param("slotTime") String slotTime,
            @Param("inactiveStatuses") Collection<AppointmentStatus> inactiveStatuses,
            @Param("excludeId") UUID excludeId
    );

    @Query("""
            SELECT COUNT(a) > 0 FROM Appointment a
            WHERE a.patient.userId = :patientId
              AND a.doctor.userId = :doctorId
              AND a.appointmentDate = :date
              AND a.status NOT IN :inactiveStatuses
            """)
    boolean existsActiveForPatientAndDoctorOnDate(
            @Param("patientId") UUID patientId,
            @Param("doctorId") UUID doctorId,
            @Param("date") LocalDate date,
            @Param("inactiveStatuses") Collection<AppointmentStatus> inactiveStatuses
    );

    @Query("""
            SELECT COUNT(a) > 0 FROM Appointment a
            WHERE a.patient.userId = :patientId
              AND a.doctor.userId = :doctorId
              AND a.appointmentDate = :date
              AND a.status NOT IN :inactiveStatuses
              AND a.id <> :excludeId
            """)
    boolean existsOtherActiveForPatientAndDoctorOnDate(
            @Param("patientId") UUID patientId,
            @Param("doctorId") UUID doctorId,
            @Param("date") LocalDate date,
            @Param("inactiveStatuses") Collection<AppointmentStatus> inactiveStatuses,
            @Param("excludeId") UUID excludeId
    );

    @Query("""
            SELECT a FROM Appointment a
            JOIN FETCH a.patient p
            JOIN FETCH p.user pu
            JOIN FETCH a.doctor d
            JOIN FETCH d.user du
            LEFT JOIN FETCH d.department dep
            LEFT JOIN FETCH d.hospital h
            WHERE a.id = :id
            """)
    Optional<Appointment> findByIdWithDetails(@Param("id") UUID id);

    @Query("""
            SELECT a FROM Appointment a
            JOIN FETCH a.patient p
            JOIN FETCH p.user pu
            JOIN FETCH a.doctor d
            JOIN FETCH d.user du
            LEFT JOIN FETCH d.department dep
            LEFT JOIN FETCH d.hospital h
            WHERE p.userId = :patientId
            ORDER BY a.appointmentDate DESC, a.scheduledAt DESC
            """)
    List<Appointment> findByPatientIdWithDetails(@Param("patientId") UUID patientId);

    @Query("""
            SELECT a FROM Appointment a
            JOIN FETCH a.patient p
            JOIN FETCH p.user pu
            JOIN FETCH a.doctor d
            JOIN FETCH d.user du
            LEFT JOIN FETCH d.department dep
            LEFT JOIN FETCH d.hospital h
            WHERE d.userId = :doctorId
              AND a.appointmentDate >= :fromDate
            ORDER BY a.appointmentDate ASC, a.scheduledAt ASC
            """)
    List<Appointment> findByDoctorIdFromDateWithDetails(
            @Param("doctorId") UUID doctorId,
            @Param("fromDate") LocalDate fromDate
    );

    @Query("""
            SELECT a FROM Appointment a
            JOIN FETCH a.patient p
            JOIN FETCH p.user pu
            JOIN FETCH a.doctor d
            JOIN FETCH d.user du
            LEFT JOIN FETCH d.department dep
            LEFT JOIN FETCH d.hospital h
            WHERE d.userId = :doctorId
              AND a.appointmentDate = :date
            ORDER BY a.scheduledAt ASC
            """)
    List<Appointment> findByDoctorIdOnDateWithDetails(
            @Param("doctorId") UUID doctorId,
            @Param("date") LocalDate date
    );
}

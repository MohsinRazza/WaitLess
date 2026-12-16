package com.waitless.user;

import java.util.List;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface DoctorProfileRepository extends JpaRepository<DoctorProfile, UUID> {

    @Query("""
            SELECT d FROM DoctorProfile d
            JOIN FETCH d.user u
            LEFT JOIN FETCH d.hospital h
            ORDER BY d.available DESC, u.name ASC
            """)
    List<DoctorProfile> findAllWithDetails();

    @Query("""
            SELECT d FROM DoctorProfile d
            JOIN FETCH d.user u
            LEFT JOIN FETCH d.hospital h
            WHERE h.id = :hospitalId
            ORDER BY d.available DESC, u.name ASC
            """)
    List<DoctorProfile> findByHospitalIdWithDetails(@Param("hospitalId") UUID hospitalId);

    @Query("""
            SELECT d FROM DoctorProfile d
            JOIN FETCH d.user u
            LEFT JOIN FETCH d.hospital h
            WHERE d.solo = :solo
            ORDER BY d.available DESC, u.name ASC
            """)
    List<DoctorProfile> findBySoloWithDetails(@Param("solo") boolean solo);

    @Query("""
            SELECT d FROM DoctorProfile d
            JOIN FETCH d.user u
            LEFT JOIN FETCH d.hospital h
            WHERE d.userId = :doctorId
            """)
    java.util.Optional<DoctorProfile> findByIdWithDetails(@Param("doctorId") UUID doctorId);

    long countByHospitalId(UUID hospitalId);
}

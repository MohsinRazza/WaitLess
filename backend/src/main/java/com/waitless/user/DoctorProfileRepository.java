package com.waitless.user;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface DoctorProfileRepository extends JpaRepository<DoctorProfile, UUID> {

    @Query("""
            SELECT d FROM DoctorProfile d
            JOIN FETCH d.user u
            LEFT JOIN FETCH d.hospital h
            LEFT JOIN FETCH d.department dep
            ORDER BY d.available DESC, u.name ASC
            """)
    List<DoctorProfile> findAllWithDetails();

    @Query("""
            SELECT d FROM DoctorProfile d
            JOIN FETCH d.user u
            LEFT JOIN FETCH d.hospital h
            LEFT JOIN FETCH d.department dep
            WHERE dep.id = :departmentId
            ORDER BY d.available DESC, u.name ASC
            """)
    List<DoctorProfile> findByDepartmentIdWithDetails(@Param("departmentId") UUID departmentId);

    @Query("""
            SELECT d FROM DoctorProfile d
            JOIN FETCH d.user u
            LEFT JOIN FETCH d.hospital h
            LEFT JOIN FETCH d.department dep
            WHERE h.id = :hospitalId
            ORDER BY d.available DESC, u.name ASC
            """)
    List<DoctorProfile> findByHospitalIdWithDetails(@Param("hospitalId") UUID hospitalId);

    @Query("""
            SELECT d FROM DoctorProfile d
            JOIN FETCH d.user u
            LEFT JOIN FETCH d.hospital h
            LEFT JOIN FETCH d.department dep
            WHERE d.solo = :solo
            ORDER BY d.available DESC, u.name ASC
            """)
    List<DoctorProfile> findBySoloWithDetails(@Param("solo") boolean solo);

    @Query("""
            SELECT d FROM DoctorProfile d
            JOIN FETCH d.user u
            LEFT JOIN FETCH d.hospital h
            LEFT JOIN FETCH d.department dep
            WHERE d.userId = :doctorId
            """)
    Optional<DoctorProfile> findByIdWithDetails(@Param("doctorId") UUID doctorId);

    long countByHospitalId(UUID hospitalId);

    long countByDepartmentId(UUID departmentId);
}

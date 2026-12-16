package com.waitless.directory;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;

public interface DepartmentRepository extends JpaRepository<Department, UUID> {
    List<Department> findAllByOrderByNameAsc();

    List<Department> findByNameContainingIgnoreCaseOrderByNameAsc(String query);

    Optional<Department> findByHospitalIdAndNameIgnoreCase(UUID hospitalId, String name);
}

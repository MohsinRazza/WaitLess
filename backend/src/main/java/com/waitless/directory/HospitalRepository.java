package com.waitless.directory;

import java.util.List;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;

public interface HospitalRepository extends JpaRepository<Hospital, UUID> {
    List<Hospital> findAllByOrderByNameAsc();

    List<Hospital> findByNameContainingIgnoreCaseOrderByNameAsc(String query);
}

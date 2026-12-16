package com.waitless.prediction;

import java.util.Optional;
import java.util.UUID;

import org.springframework.data.jpa.repository.JpaRepository;

public interface WaitingTimePredictionRepository extends JpaRepository<WaitingTimePrediction, UUID> {
    Optional<WaitingTimePrediction> findTopByTokenIdOrderByCreatedAtDesc(UUID tokenId);
}

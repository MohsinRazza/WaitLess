package com.waitless.prediction;

import java.time.Instant;
import java.util.UUID;

import com.waitless.queue.QueueToken;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.ManyToOne;
import jakarta.persistence.PrePersist;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;
import lombok.Setter;

@Entity
@Table(name = "waiting_time_predictions")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class WaitingTimePrediction {

    @Id
    private UUID id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "token_id", nullable = false)
    private QueueToken token;

    @Column(name = "consult_minutes", nullable = false)
    private double consultMinutes;

    @Column(name = "predicted_start", nullable = false)
    private Instant predictedStart;

    @Column(name = "wait_minutes", nullable = false)
    private int waitMinutes;

    @Column(name = "change_reason", nullable = false, length = 255)
    private String changeReason;

    @Column(name = "model_version", nullable = false, length = 40)
    private String modelVersion;

    @Column(nullable = false)
    private boolean fallback;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    void prePersist() {
        if (id == null) {
            id = UUID.randomUUID();
        }
        if (modelVersion == null) {
            modelVersion = "fallback-doctor-avg";
        }
        if (createdAt == null) {
            createdAt = Instant.now();
        }
    }
}

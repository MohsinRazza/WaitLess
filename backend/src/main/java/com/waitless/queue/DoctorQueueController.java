package com.waitless.queue;

import java.util.UUID;

import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import com.waitless.queue.QueueDtos.AvailabilityRequest;
import com.waitless.queue.QueueDtos.DoctorQueueBoardDto;
import com.waitless.security.AuthenticatedUser;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/doctor")
@PreAuthorize("hasRole('DOCTOR')")
@RequiredArgsConstructor
public class DoctorQueueController {

    private final QueueService queueService;

    @GetMapping("/queue/today")
    public DoctorQueueBoardDto getTodayQueue(@AuthenticationPrincipal AuthenticatedUser currentUser) {
        return queueService.getDoctorTodayBoard(currentUser.userId());
    }

    @PostMapping("/queue/call-next")
    public DoctorQueueBoardDto callNext(@AuthenticationPrincipal AuthenticatedUser currentUser) {
        return queueService.callNextPatient(currentUser.userId());
    }

    @PostMapping("/queue/tokens/{tokenId}/start")
    public DoctorQueueBoardDto startConsultation(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID tokenId
    ) {
        return queueService.startConsultation(currentUser.userId(), tokenId);
    }

    @PostMapping("/queue/tokens/{tokenId}/complete")
    public DoctorQueueBoardDto completeConsultation(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID tokenId
    ) {
        return queueService.completeConsultation(currentUser.userId(), tokenId);
    }

    @PostMapping("/queue/tokens/{tokenId}/skip")
    public DoctorQueueBoardDto skipPatient(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID tokenId
    ) {
        return queueService.skipPatient(currentUser.userId(), tokenId);
    }

    @PostMapping("/queue/tokens/{tokenId}/rejoin")
    public DoctorQueueBoardDto rejoinPatient(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID tokenId
    ) {
        return queueService.rejoinAsDoctor(currentUser.userId(), tokenId);
    }

    @PatchMapping("/availability")
    public DoctorQueueBoardDto updateAvailability(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody AvailabilityRequest request
    ) {
        return queueService.updateDoctorAvailability(currentUser.userId(), request.available());
    }
}

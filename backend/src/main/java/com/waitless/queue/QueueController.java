package com.waitless.queue;

import java.util.List;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import com.waitless.queue.QueueDtos.CreateTicketRequest;
import com.waitless.queue.QueueDtos.PatientTicketDto;
import com.waitless.queue.QueueDtos.QueuePreviewDto;
import com.waitless.security.AuthenticatedUser;

import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/queue")
@RequiredArgsConstructor
public class QueueController {

    private final QueueService queueService;

    @GetMapping("/doctors/{doctorId}/preview")
    public QueuePreviewDto getQueuePreview(@PathVariable UUID doctorId) {
        return queueService.getQueuePreview(doctorId);
    }

    @PostMapping("/tickets")
    @ResponseStatus(HttpStatus.CREATED)
    @PreAuthorize("hasRole('PATIENT')")
    public PatientTicketDto issueTicket(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @Valid @RequestBody CreateTicketRequest request
    ) {
        return queueService.issueTicket(currentUser.userId(), request.doctorId());
    }

    @GetMapping("/tickets/my")
    @PreAuthorize("hasRole('PATIENT')")
    public List<PatientTicketDto> myTickets(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @RequestParam(name = "includeHistory", defaultValue = "false") boolean includeHistory
    ) {
        return queueService.getPatientTickets(currentUser.userId(), includeHistory);
    }

    @PostMapping("/tickets/{tokenId}/cancel")
    @PreAuthorize("hasRole('PATIENT')")
    public PatientTicketDto cancelTicket(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID tokenId
    ) {
        return queueService.cancelTicket(currentUser.userId(), tokenId);
    }

    @PostMapping("/tickets/{tokenId}/rejoin")
    @PreAuthorize("hasRole('PATIENT')")
    public PatientTicketDto rejoinTicket(
            @AuthenticationPrincipal AuthenticatedUser currentUser,
            @PathVariable UUID tokenId
    ) {
        return queueService.rejoinAsPatient(currentUser.userId(), tokenId);
    }
}

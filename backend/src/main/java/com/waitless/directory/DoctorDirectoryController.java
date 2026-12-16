package com.waitless.directory;

import java.util.List;
import java.util.UUID;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.waitless.directory.DirectoryDtos.DoctorDto;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/doctors")
@RequiredArgsConstructor
public class DoctorDirectoryController {

    private final DirectoryService directoryService;

    @GetMapping
    public List<DoctorDto> listDoctors(
            @RequestParam(name = "departmentId", required = false) UUID departmentId,
            @RequestParam(name = "hospitalId", required = false) UUID hospitalId,
            @RequestParam(name = "solo", required = false) Boolean solo,
            @RequestParam(name = "q", required = false) String query,
            @RequestParam(name = "availableOnly", defaultValue = "false") boolean availableOnly
    ) {
        return directoryService.listDoctors(departmentId, hospitalId, solo, query, availableOnly);
    }

    @GetMapping("/{doctorId}")
    public DoctorDto getDoctor(@PathVariable UUID doctorId) {
        return directoryService.getDoctor(doctorId);
    }
}

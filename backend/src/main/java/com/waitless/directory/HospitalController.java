package com.waitless.directory;

import java.util.List;
import java.util.UUID;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import com.waitless.directory.DirectoryDtos.DoctorDto;
import com.waitless.directory.DirectoryDtos.HospitalDto;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/hospitals")
@RequiredArgsConstructor
public class HospitalController {

    private final DirectoryService directoryService;

    @GetMapping
    public List<HospitalDto> listHospitals(@RequestParam(name = "q", required = false) String query) {
        return directoryService.listHospitals(query);
    }

    @GetMapping("/{hospitalId}/doctors")
    public List<DoctorDto> listHospitalDoctors(
            @PathVariable UUID hospitalId,
            @RequestParam(name = "q", required = false) String query,
            @RequestParam(name = "availableOnly", defaultValue = "false") boolean availableOnly
    ) {
        return directoryService.listDoctors(null, hospitalId, null, query, availableOnly);
    }
}

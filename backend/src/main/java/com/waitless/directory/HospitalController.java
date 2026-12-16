package com.waitless.directory;

import java.util.List;
import java.util.UUID;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import lombok.RequiredArgsConstructor;

@RestController
@RequestMapping("/api/hospitals")
@RequiredArgsConstructor
public class HospitalController {

    private final HospitalRepository hospitalRepository;

    public record HospitalDto(UUID id, String name, String address) {
        public static HospitalDto from(Hospital h) {
            return new HospitalDto(h.getId(), h.getName(), h.getAddress());
        }
    }

    @GetMapping
    public List<HospitalDto> listHospitals(@RequestParam(name = "q", required = false) String query) {
        List<Hospital> list = (query == null || query.isBlank())
                ? hospitalRepository.findAllByOrderByNameAsc()
                : hospitalRepository.findByNameContainingIgnoreCaseOrderByNameAsc(query.trim());
        return list.stream().map(HospitalDto::from).toList();
    }
}

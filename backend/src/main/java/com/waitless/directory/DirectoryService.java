package com.waitless.directory;

import java.util.List;
import java.util.Locale;
import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.waitless.common.exception.ApiException;
import com.waitless.directory.DirectoryDtos.DoctorDto;
import com.waitless.directory.DirectoryDtos.HospitalDto;
import com.waitless.user.DoctorProfile;
import com.waitless.user.DoctorProfileRepository;

import lombok.RequiredArgsConstructor;

@Service
@RequiredArgsConstructor
public class DirectoryService {

    private final HospitalRepository hospitalRepository;
    private final DoctorProfileRepository doctorProfileRepository;

    @Transactional(readOnly = true)
    public List<HospitalDto> listHospitals(String query) {
        List<Hospital> hospitals = (query == null || query.isBlank())
                ? hospitalRepository.findAllByOrderByNameAsc()
                : hospitalRepository.findByNameContainingIgnoreCaseOrderByNameAsc(query.trim());

        return hospitals.stream()
                .map(h -> HospitalDto.from(h, doctorProfileRepository.countByHospitalId(h.getId())))
                .toList();
    }

    @Transactional(readOnly = true)
    public List<DoctorDto> listDoctors(UUID hospitalId, Boolean solo, String query, boolean availableOnly) {
        List<DoctorProfile> doctors;
        if (hospitalId != null) {
            if (!hospitalRepository.existsById(hospitalId)) {
                throw new ApiException(HttpStatus.NOT_FOUND, "Hospital not found");
            }
            doctors = doctorProfileRepository.findByHospitalIdWithDetails(hospitalId);
        } else if (solo != null) {
            doctors = doctorProfileRepository.findBySoloWithDetails(solo);
        } else {
            doctors = doctorProfileRepository.findAllWithDetails();
        }

        String normalizedQuery = (query == null) ? "" : query.trim().toLowerCase(Locale.ROOT);

        return doctors.stream()
                .filter(d -> !availableOnly || d.isAvailable())
                .filter(d -> matchesQuery(d, normalizedQuery))
                .map(DoctorDto::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public DoctorDto getDoctor(UUID doctorId) {
        DoctorProfile doctor = doctorProfileRepository.findByIdWithDetails(doctorId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Doctor not found"));
        return DoctorDto.from(doctor);
    }

    private boolean matchesQuery(DoctorProfile doctor, String q) {
        if (q.isEmpty()) {
            return true;
        }
        String name = doctor.getUser().getName().toLowerCase(Locale.ROOT);
        String spec = doctor.getSpecialization().toLowerCase(Locale.ROOT);
        String hospitalName = doctor.getHospital() != null
                ? doctor.getHospital().getName().toLowerCase(Locale.ROOT)
                : "private clinic solo";
        return name.contains(q) || spec.contains(q) || hospitalName.contains(q);
    }
}

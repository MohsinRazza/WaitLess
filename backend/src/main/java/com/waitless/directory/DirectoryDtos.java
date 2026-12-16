package com.waitless.directory;

import java.util.UUID;

import com.waitless.user.DoctorProfile;

public final class DirectoryDtos {
    private DirectoryDtos() {
    }

    public record HospitalDto(
            UUID id,
            String name,
            String address,
            long doctorCount
    ) {
        public static HospitalDto from(Hospital hospital, long doctorCount) {
            return new HospitalDto(
                    hospital.getId(),
                    hospital.getName(),
                    hospital.getAddress(),
                    doctorCount
            );
        }
    }

    public record DoctorDto(
            UUID id,
            String name,
            String specialization,
            boolean solo,
            UUID hospitalId,
            String hospitalName,
            String hospitalAddress,
            double avgConsultMinutes,
            boolean available
    ) {
        public static DoctorDto from(DoctorProfile doctor) {
            Hospital hospital = doctor.getHospital();
            return new DoctorDto(
                    doctor.getUser().getId(),
                    doctor.getUser().getName(),
                    doctor.getSpecialization(),
                    doctor.isSolo(),
                    hospital != null ? hospital.getId() : null,
                    hospital != null ? hospital.getName() : null,
                    hospital != null ? hospital.getAddress() : null,
                    doctor.getAvgConsultMinutes(),
                    doctor.isAvailable()
            );
        }
    }
}

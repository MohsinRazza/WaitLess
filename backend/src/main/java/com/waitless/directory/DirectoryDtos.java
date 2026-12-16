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

    public record DepartmentDto(
            UUID id,
            String name,
            String description,
            long doctorCount
    ) {
        public static DepartmentDto from(Department department, long doctorCount) {
            return new DepartmentDto(
                    department.getId(),
                    department.getName(),
                    department.getDescription(),
                    doctorCount
            );
        }
    }

    public record DoctorDto(
            UUID id,
            String name,
            String specialization,
            UUID departmentId,
            String departmentName,
            boolean solo,
            UUID hospitalId,
            String hospitalName,
            String hospitalAddress,
            double avgConsultMinutes,
            boolean available
    ) {
        public static DoctorDto from(DoctorProfile doctor) {
            Hospital hospital = doctor.getHospital();
            Department department = doctor.getDepartment();
            return new DoctorDto(
                    doctor.getUser().getId(),
                    doctor.getUser().getName(),
                    doctor.getSpecialization(),
                    department != null ? department.getId() : null,
                    department != null ? department.getName() : null,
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

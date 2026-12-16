package com.waitless.auth;

import java.util.UUID;

import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import com.waitless.auth.AuthDtos.AdminRegisterRequest;
import com.waitless.auth.AuthDtos.AuthResponse;
import com.waitless.auth.AuthDtos.DoctorRegisterRequest;
import com.waitless.auth.AuthDtos.LoginRequest;
import com.waitless.auth.AuthDtos.PatientRegisterRequest;
import com.waitless.auth.AuthDtos.UpdateProfileRequest;
import com.waitless.auth.AuthDtos.UserSummary;
import com.waitless.common.exception.ApiException;
import com.waitless.directory.Department;
import com.waitless.directory.DepartmentRepository;
import com.waitless.directory.Hospital;
import com.waitless.directory.HospitalRepository;
import com.waitless.security.JwtService;
import com.waitless.user.AdminProfile;
import com.waitless.user.AdminProfileRepository;
import com.waitless.user.DoctorProfile;
import com.waitless.user.DoctorProfileRepository;
import com.waitless.user.PatientProfile;
import com.waitless.user.PatientProfileRepository;
import com.waitless.user.Role;
import com.waitless.user.User;
import com.waitless.user.UserRepository;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

@Slf4j
@Service
@RequiredArgsConstructor
public class AuthenticationService {

    private final UserRepository userRepository;
    private final PatientProfileRepository patientProfileRepository;
    private final DoctorProfileRepository doctorProfileRepository;
    private final AdminProfileRepository adminProfileRepository;
    private final HospitalRepository hospitalRepository;
    private final DepartmentRepository departmentRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtService jwtService;

    @Transactional
    public AuthResponse registerPatient(PatientRegisterRequest req) {
        ensureUniqueCredentials(req.email(), req.phone());

        User user = userRepository.save(User.builder()
                .name(req.name().trim())
                .email(req.email().trim().toLowerCase())
                .phone(req.phone().trim())
                .passwordHash(passwordEncoder.encode(req.password()))
                .role(Role.PATIENT)
                .build());

        PatientProfile profile = patientProfileRepository.save(PatientProfile.builder()
                .user(user)
                .dateOfBirth(req.dateOfBirth())
                .build());

        log.info("Registered PATIENT id={} email={}", user.getId(), user.getEmail());
        return buildAuthResponse(user, new UserSummary(
                user.getId(), user.getName(), user.getEmail(), user.getPhone(),
                user.getRole(), profile.getDateOfBirth(), null, null, null, null, null, null
        ));
    }

    @Transactional
    public AuthResponse registerDoctor(DoctorRegisterRequest req) {
        ensureUniqueCredentials(req.email(), req.phone());

        Department department = null;
        if (req.departmentId() != null) {
            department = departmentRepository.findById(req.departmentId())
                    .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Selected department not found"));
        }

        Hospital hospital = null;
        if (!req.solo()) {
            if (department != null) {
                hospital = department.getHospital();
            } else if (req.hospitalId() != null) {
                hospital = hospitalRepository.findById(req.hospitalId())
                        .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "Selected hospital not found"));
            } else {
                // Single-hospital fallback: attach to the primary hospital if one exists
                hospital = hospitalRepository.findAllByOrderByNameAsc().stream()
                        .findFirst()
                        .orElseThrow(() -> new ApiException(
                                HttpStatus.BAD_REQUEST,
                                "Please select a department or hospital"
                        ));
            }
        }

        User user = userRepository.save(User.builder()
                .name(req.name().trim())
                .email(req.email().trim().toLowerCase())
                .phone(req.phone().trim())
                .passwordHash(passwordEncoder.encode(req.password()))
                .role(Role.DOCTOR)
                .build());

        DoctorProfile profile = doctorProfileRepository.save(DoctorProfile.builder()
                .user(user)
                .hospital(hospital)
                .department(department)
                .specialization(req.specialization().trim())
                .solo(req.solo())
                .avgConsultMinutes(9.0)
                .available(true)
                .build());

        log.info("Registered DOCTOR id={} email={} department={} hospital={}",
                user.getId(), user.getEmail(),
                department != null ? department.getName() : "N/A",
                hospital != null ? hospital.getName() : "Solo");
        return buildAuthResponse(user, new UserSummary(
                user.getId(), user.getName(), user.getEmail(), user.getPhone(),
                user.getRole(), null, profile.getSpecialization(), profile.isSolo(),
                hospital != null ? hospital.getId() : null,
                hospital != null ? hospital.getName() : null,
                department != null ? department.getId() : null,
                department != null ? department.getName() : null
        ));
    }

    @Transactional
    public AuthResponse registerAdmin(AdminRegisterRequest req) {
        ensureUniqueCredentials(req.email(), req.phone());

        Hospital hospital = hospitalRepository.save(Hospital.builder()
                .name(req.hospitalName().trim())
                .address(req.hospitalAddress().trim())
                .build());

        User user = userRepository.save(User.builder()
                .name(req.name().trim())
                .email(req.email().trim().toLowerCase())
                .phone(req.phone().trim())
                .passwordHash(passwordEncoder.encode(req.password()))
                .role(Role.ADMIN)
                .build());

        adminProfileRepository.save(AdminProfile.builder()
                .user(user)
                .hospital(hospital)
                .build());

        log.info("Registered ADMIN id={} email={} hospital={} (id={})",
                user.getId(), user.getEmail(), hospital.getName(), hospital.getId());
        return buildAuthResponse(user, new UserSummary(
                user.getId(), user.getName(), user.getEmail(), user.getPhone(),
                user.getRole(), null, null, null,
                hospital.getId(), hospital.getName(), null, null
        ));
    }

    @Transactional(readOnly = true)
    public AuthResponse login(LoginRequest req) {
        String id = req.identifier().trim();
        User user = userRepository.findByEmailIgnoreCase(id)
                .or(() -> userRepository.findByPhone(id))
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "Invalid email/phone or password"));

        if (!passwordEncoder.matches(req.password(), user.getPasswordHash())) {
            log.warn("Failed login attempt for identifier={}", id);
            throw new ApiException(HttpStatus.UNAUTHORIZED, "Invalid email/phone or password");
        }

        log.info("Login succeeded for {} id={} email={}", user.getRole(), user.getId(), user.getEmail());
        return buildAuthResponse(user);
    }

    @Transactional(readOnly = true)
    public UserSummary getCurrentUser(UUID userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "User not found"));
        return buildUserSummary(user);
    }

    @Transactional
    public UserSummary updateProfile(UUID userId, UpdateProfileRequest req) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "User not found"));

        String newPhone = req.phone().trim();
        if (!user.getPhone().equals(newPhone) && userRepository.existsByPhone(newPhone)) {
            throw new ApiException(HttpStatus.CONFLICT, "Phone number is already registered");
        }

        user.setName(req.name().trim());
        user.setPhone(newPhone);
        userRepository.save(user);

        if (user.getRole() == Role.PATIENT) {
            patientProfileRepository.findById(userId).ifPresent(profile -> {
                profile.setDateOfBirth(req.dateOfBirth());
                patientProfileRepository.save(profile);
            });
        }
        return buildUserSummary(user);
    }

    private void ensureUniqueCredentials(String email, String phone) {
        if (userRepository.existsByEmailIgnoreCase(email.trim())) {
            throw new ApiException(HttpStatus.CONFLICT, "Email is already registered");
        }
        if (userRepository.existsByPhone(phone.trim())) {
            throw new ApiException(HttpStatus.CONFLICT, "Phone number is already registered");
        }
    }

    private AuthResponse buildAuthResponse(User user) {
        return buildAuthResponse(user, buildUserSummary(user));
    }

    private AuthResponse buildAuthResponse(User user, UserSummary summary) {
        String token = jwtService.generateToken(user);
        return new AuthResponse(token, summary);
    }

    private UserSummary buildUserSummary(User user) {
        return switch (user.getRole()) {
            case PATIENT -> {
                var dob = patientProfileRepository.findById(user.getId())
                        .map(PatientProfile::getDateOfBirth)
                        .orElse(null);
                yield new UserSummary(
                        user.getId(), user.getName(), user.getEmail(), user.getPhone(),
                        user.getRole(), dob, null, null, null, null, null, null
                );
            }
            case DOCTOR -> {
                var doc = doctorProfileRepository.findById(user.getId()).orElse(null);
                Hospital h = doc != null ? doc.getHospital() : null;
                Department dep = doc != null ? doc.getDepartment() : null;
                yield new UserSummary(
                        user.getId(), user.getName(), user.getEmail(), user.getPhone(),
                        user.getRole(), null,
                        doc != null ? doc.getSpecialization() : null,
                        doc != null ? doc.isSolo() : null,
                        h != null ? h.getId() : null,
                        h != null ? h.getName() : null,
                        dep != null ? dep.getId() : null,
                        dep != null ? dep.getName() : null
                );
            }
            case ADMIN -> {
                var adm = adminProfileRepository.findById(user.getId()).orElse(null);
                Hospital h = adm != null ? adm.getHospital() : null;
                yield new UserSummary(
                        user.getId(), user.getName(), user.getEmail(), user.getPhone(),
                        user.getRole(), null, null, null,
                        h != null ? h.getId() : null,
                        h != null ? h.getName() : null,
                        null, null
                );
            }
        };
    }
}

package com.waitless.config;

import java.time.LocalDate;
import java.util.UUID;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

import com.waitless.auth.AuthDtos.AdminRegisterRequest;
import com.waitless.auth.AuthDtos.DoctorRegisterRequest;
import com.waitless.auth.AuthDtos.PatientRegisterRequest;
import com.waitless.auth.AuthenticationService;
import com.waitless.directory.Hospital;
import com.waitless.directory.HospitalRepository;
import com.waitless.user.UserRepository;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

@Slf4j
@Component
@RequiredArgsConstructor
@ConditionalOnProperty(name = "waitless.seed.enabled", havingValue = "true", matchIfMissing = true)
public class DevDataSeeder implements ApplicationRunner {

    private static final String DEFAULT_HOSPITAL_NAME = "Aziz Bhatti Shaheed Hospital";
    private static final String DEFAULT_HOSPITAL_ADDRESS = "Bhimber Road, Gujrat";
    private static final String DEFAULT_PASSWORD = "password123";

    private static final String ADMIN_EMAIL = "admin@waitless.com";
    private static final String ADMIN_PHONE = "+923001111111";

    private static final String DOCTOR_EMAIL = "doctor@waitless.com";
    private static final String DOCTOR_PHONE = "+923002222222";

    private static final String PATIENT_EMAIL = "patient@waitless.com";
    private static final String PATIENT_PHONE = "+923003333333";

    private final AuthenticationService authenticationService;
    private final UserRepository userRepository;
    private final HospitalRepository hospitalRepository;

    @Override
    public void run(ApplicationArguments args) {
        UUID hospitalId = seedAdminAndHospital();
        seedDoctor(hospitalId);
        seedPatient();
    }

    private UUID seedAdminAndHospital() {
        if (!userExists(ADMIN_EMAIL, ADMIN_PHONE)) {
            var response = authenticationService.registerAdmin(new AdminRegisterRequest(
                    "Hospital Admin",
                    ADMIN_EMAIL,
                    ADMIN_PHONE,
                    DEFAULT_PASSWORD,
                    DEFAULT_HOSPITAL_NAME,
                    DEFAULT_HOSPITAL_ADDRESS
            ));
            log.info("Seeded default ADMIN test account ({})", ADMIN_EMAIL);
            return response.user().hospitalId();
        }
        return hospitalRepository.findByNameContainingIgnoreCaseOrderByNameAsc(DEFAULT_HOSPITAL_NAME)
                .stream()
                .findFirst()
                .map(Hospital::getId)
                .orElse(null);
    }

    private void seedDoctor(UUID hospitalId) {
        if (!userExists(DOCTOR_EMAIL, DOCTOR_PHONE)) {
            boolean solo = hospitalId == null;
            authenticationService.registerDoctor(new DoctorRegisterRequest(
                    "Dr. Usman Tariq",
                    DOCTOR_EMAIL,
                    DOCTOR_PHONE,
                    DEFAULT_PASSWORD,
                    "Cardiology",
                    solo,
                    hospitalId
            ));
            log.info("Seeded default DOCTOR test account ({})", DOCTOR_EMAIL);
        }
    }

    private void seedPatient() {
        if (!userExists(PATIENT_EMAIL, PATIENT_PHONE)) {
            authenticationService.registerPatient(new PatientRegisterRequest(
                    "Ali Raza",
                    PATIENT_EMAIL,
                    PATIENT_PHONE,
                    DEFAULT_PASSWORD,
                    LocalDate.of(1998, 5, 14)
            ));
            log.info("Seeded default PATIENT test account ({})", PATIENT_EMAIL);
        }
    }

    private boolean userExists(String email, String phone) {
        return userRepository.existsByEmailIgnoreCase(email) || userRepository.existsByPhone(phone);
    }
}

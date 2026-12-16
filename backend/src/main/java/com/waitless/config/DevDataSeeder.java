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

    private static final String HOSPITAL_1_NAME = "Aziz Bhatti Shaheed Hospital";
    private static final String HOSPITAL_1_ADDRESS = "Bhimber Road, Gujrat";

    private static final String HOSPITAL_2_NAME = "District Headquarter Hospital";
    private static final String HOSPITAL_2_ADDRESS = "Circular Road, Gujrat";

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
        UUID hospital1Id = seedPrimaryAdminAndHospital();
        UUID hospital2Id = ensureHospital(HOSPITAL_2_NAME, HOSPITAL_2_ADDRESS);

        // Primary test doctor & patient
        seedDoctor("Dr. Usman Tariq", DOCTOR_EMAIL, DOCTOR_PHONE, "Heart Specialist", hospital1Id);
        seedPatient();

        // Additional sample doctors across hospitals + solo clinic for directory browsing
        seedDoctor("Dr. Ayesha Siddiqui", "ayesha.doctor@waitless.com", "+923002222223", "Children Specialist", hospital1Id);
        seedDoctor("Dr. Kamran Ahmed", "kamran.doctor@waitless.com", "+923002222224", "General Doctor", hospital1Id);
        seedDoctor("Dr. Bilal Mahmood", "bilal.doctor@waitless.com", "+923002222225", "Bone & Joint", hospital2Id);
        seedDoctor("Dr. Hina Malik", "hina.doctor@waitless.com", "+923002222226", "Heart Specialist", hospital2Id);
        seedDoctor("Dr. Sana Nawaz", "sana.doctor@waitless.com", "+923002222227", "Skin Specialist", null);
    }

    private UUID seedPrimaryAdminAndHospital() {
        if (!userExists(ADMIN_EMAIL, ADMIN_PHONE)) {
            var response = authenticationService.registerAdmin(new AdminRegisterRequest(
                    "Hospital Admin",
                    ADMIN_EMAIL,
                    ADMIN_PHONE,
                    DEFAULT_PASSWORD,
                    HOSPITAL_1_NAME,
                    HOSPITAL_1_ADDRESS
            ));
            log.info("Seeded default ADMIN test account ({})", ADMIN_EMAIL);
            return response.user().hospitalId();
        }
        return ensureHospital(HOSPITAL_1_NAME, HOSPITAL_1_ADDRESS);
    }

    private UUID ensureHospital(String name, String address) {
        return hospitalRepository.findByNameContainingIgnoreCaseOrderByNameAsc(name)
                .stream()
                .filter(h -> h.getName().equalsIgnoreCase(name))
                .findFirst()
                .map(Hospital::getId)
                .orElseGet(() -> hospitalRepository.save(Hospital.builder()
                        .name(name)
                        .address(address)
                        .build()).getId());
    }

    private void seedDoctor(String name, String email, String phone, String specialization, UUID hospitalId) {
        if (!userExists(email, phone)) {
            boolean solo = hospitalId == null;
            authenticationService.registerDoctor(new DoctorRegisterRequest(
                    name,
                    email,
                    phone,
                    DEFAULT_PASSWORD,
                    specialization,
                    solo,
                    hospitalId
            ));
            log.info("Seeded DOCTOR account ({}, solo={})", email, solo);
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

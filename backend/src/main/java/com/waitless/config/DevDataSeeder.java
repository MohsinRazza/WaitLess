package com.waitless.config;

import java.time.LocalDate;

import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

import com.waitless.auth.AuthDtos.AdminRegisterRequest;
import com.waitless.auth.AuthDtos.DoctorRegisterRequest;
import com.waitless.auth.AuthDtos.PatientRegisterRequest;
import com.waitless.auth.AuthenticationService;
import com.waitless.directory.Department;
import com.waitless.directory.DepartmentRepository;
import com.waitless.directory.Hospital;
import com.waitless.directory.HospitalRepository;
import com.waitless.user.DoctorProfileRepository;
import com.waitless.user.UserRepository;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

@Slf4j
@Component
@RequiredArgsConstructor
@ConditionalOnProperty(name = "waitless.seed.enabled", havingValue = "true", matchIfMissing = true)
public class DevDataSeeder implements ApplicationRunner {

    private static final String HOSPITAL_NAME = "Aziz Bhatti Shaheed Hospital";
    private static final String HOSPITAL_ADDRESS = "Bhimber Road, Gujrat";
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
    private final DepartmentRepository departmentRepository;
    private final DoctorProfileRepository doctorProfileRepository;

    @Override
    @Transactional
    public void run(ApplicationArguments args) {
        Hospital hospital = seedPrimaryAdminAndHospital();
        seedPatient();

        // 7 OPD departments within the single hospital
        Department general = ensureDepartment(hospital, "General Medicine", "Fever, flu, checkups & everyday health");
        Department cardiology = ensureDepartment(hospital, "Cardiology", "Heart & blood pressure care");
        Department pediatrics = ensureDepartment(hospital, "Pediatrics", "Babies, children & teenagers");
        Department orthopedics = ensureDepartment(hospital, "Orthopedics", "Bones, joints & back pain");
        Department dermatology = ensureDepartment(hospital, "Dermatology", "Skin, hair & allergy care");
        Department ent = ensureDepartment(hospital, "ENT", "Ear, nose & throat care");
        Department gynecology = ensureDepartment(hospital, "Gynecology", "Women's health & maternity");

        // 14 doctors (2 per department) so every department has multiple doctors to choose from
        // General Medicine
        seedDoctor("Dr. Kamran Ahmed", "kamran.doctor@waitless.com", "+923002222224", "General Physician", hospital, general, 7.0, true);
        seedDoctor("Dr. Nadia Zafar", "nadia.doctor@waitless.com", "+923002222228", "Internal Medicine", hospital, general, 8.0, true);

        // Cardiology (includes the primary doctor@waitless.com test login)
        seedDoctor("Dr. Usman Tariq", DOCTOR_EMAIL, DOCTOR_PHONE, "Heart Specialist", hospital, cardiology, 9.0, true);
        seedDoctor("Dr. Hina Malik", "hina.doctor@waitless.com", "+923002222226", "Senior Cardiologist", hospital, cardiology, 11.0, true);

        // Pediatrics
        seedDoctor("Dr. Ayesha Siddiqui", "ayesha.doctor@waitless.com", "+923002222223", "Children Specialist", hospital, pediatrics, 8.0, true);
        seedDoctor("Dr. Salman Haider", "salman.doctor@waitless.com", "+923002222229", "Child Health Specialist", hospital, pediatrics, 9.0, true);

        // Orthopedics
        seedDoctor("Dr. Bilal Mahmood", "bilal.doctor@waitless.com", "+923002222225", "Bone & Joint Specialist", hospital, orthopedics, 10.0, true);
        seedDoctor("Dr. Omar Farooq", "omar.doctor@waitless.com", "+923002222230", "Joint & Spine Specialist", hospital, orthopedics, 12.0, false);

        // Dermatology
        seedDoctor("Dr. Sana Nawaz", "sana.doctor@waitless.com", "+923002222227", "Skin Specialist", hospital, dermatology, 7.0, true);
        seedDoctor("Dr. Maham Tariq", "maham.doctor@waitless.com", "+923002222231", "Skin & Allergy Doctor", hospital, dermatology, 8.5, true);

        // ENT
        seedDoctor("Dr. Faisal Qureshi", "faisal.doctor@waitless.com", "+923002222232", "Ear, Nose & Throat Specialist", hospital, ent, 8.0, true);
        seedDoctor("Dr. Imran Butt", "imran.doctor@waitless.com", "+923002222233", "ENT Surgeon", hospital, ent, 10.0, true);

        // Gynecology
        seedDoctor("Dr. Farah Jabeen", "farah.doctor@waitless.com", "+923002222234", "Gynecologist", hospital, gynecology, 11.0, true);
        seedDoctor("Dr. Rabia Kashif", "rabia.doctor@waitless.com", "+923002222235", "Maternity Specialist", hospital, gynecology, 10.0, true);
    }

    private Hospital seedPrimaryAdminAndHospital() {
        if (!userExists(ADMIN_EMAIL, ADMIN_PHONE)) {
            var response = authenticationService.registerAdmin(new AdminRegisterRequest(
                    "Hospital Admin",
                    ADMIN_EMAIL,
                    ADMIN_PHONE,
                    DEFAULT_PASSWORD,
                    HOSPITAL_NAME,
                    HOSPITAL_ADDRESS
            ));
            log.info("Seeded default ADMIN test account ({})", ADMIN_EMAIL);
            return hospitalRepository.findById(response.user().hospitalId()).orElseThrow();
        }
        return hospitalRepository.findByNameContainingIgnoreCaseOrderByNameAsc(HOSPITAL_NAME)
                .stream()
                .filter(h -> h.getName().equalsIgnoreCase(HOSPITAL_NAME))
                .findFirst()
                .orElseGet(() -> hospitalRepository.save(Hospital.builder()
                        .name(HOSPITAL_NAME)
                        .address(HOSPITAL_ADDRESS)
                        .build()));
    }

    private Department ensureDepartment(Hospital hospital, String name, String description) {
        return departmentRepository.findByHospitalIdAndNameIgnoreCase(hospital.getId(), name)
                .orElseGet(() -> {
                    Department saved = departmentRepository.save(Department.builder()
                            .hospital(hospital)
                            .name(name)
                            .description(description)
                            .build());
                    log.info("Seeded DEPARTMENT '{}'", name);
                    return saved;
                });
    }

    private void seedDoctor(
            String name,
            String email,
            String phone,
            String specialization,
            Hospital hospital,
            Department department,
            double avgConsultMinutes,
            boolean available
    ) {
        var existingUser = userRepository.findByEmailIgnoreCase(email);
        if (existingUser.isPresent()) {
            // Backfill hospital & department for doctors seeded in earlier versions
            doctorProfileRepository.findById(existingUser.get().getId()).ifPresent(doc -> {
                boolean changed = false;
                if (doc.getDepartment() == null) {
                    doc.setDepartment(department);
                    changed = true;
                }
                if (doc.getHospital() == null || !doc.getHospital().getId().equals(hospital.getId())) {
                    doc.setHospital(hospital);
                    doc.setSolo(false);
                    changed = true;
                }
                if (changed) {
                    doctorProfileRepository.save(doc);
                }
            });
            return;
        }
        if (userRepository.existsByPhone(phone)) {
            return;
        }

        var response = authenticationService.registerDoctor(new DoctorRegisterRequest(
                name,
                email,
                phone,
                DEFAULT_PASSWORD,
                specialization,
                false,
                hospital.getId(),
                department.getId()
        ));
        doctorProfileRepository.findById(response.user().id()).ifPresent(doc -> {
            doc.setAvgConsultMinutes(avgConsultMinutes);
            doc.setAvailable(available);
            doctorProfileRepository.save(doc);
        });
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

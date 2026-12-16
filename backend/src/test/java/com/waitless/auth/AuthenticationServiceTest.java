package com.waitless.auth;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDate;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;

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

@ExtendWith(MockitoExtension.class)
class AuthenticationServiceTest {

    @Mock
    private UserRepository userRepository;
    @Mock
    private PatientProfileRepository patientProfileRepository;
    @Mock
    private DoctorProfileRepository doctorProfileRepository;
    @Mock
    private AdminProfileRepository adminProfileRepository;
    @Mock
    private HospitalRepository hospitalRepository;
    @Mock
    private DepartmentRepository departmentRepository;

    private PasswordEncoder passwordEncoder;
    private JwtService jwtService;
    private AuthenticationService authenticationService;

    @BeforeEach
    void setUp() {
        passwordEncoder = new BCryptPasswordEncoder();
        jwtService = new JwtService("test-secret-key-at-least-32-characters-long-12345", 60);
        authenticationService = new AuthenticationService(
                userRepository,
                patientProfileRepository,
                doctorProfileRepository,
                adminProfileRepository,
                hospitalRepository,
                departmentRepository,
                passwordEncoder,
                jwtService
        );
    }

    @Test
    void registerPatientCreatesUserAndProfileAndReturnsJwt() {
        LocalDate dob = LocalDate.of(1998, 5, 14);
        PatientRegisterRequest req = new PatientRegisterRequest(
                "  Ali Raza ", " Ali.Raza@Example.COM ", " +923001234567 ", "secret123", dob
        );

        when(userRepository.existsByEmailIgnoreCase("Ali.Raza@Example.COM")).thenReturn(false);
        when(userRepository.existsByPhone("+923001234567")).thenReturn(false);
        when(userRepository.save(any(User.class))).thenAnswer(inv -> {
            User u = inv.getArgument(0);
            u.setId(UUID.randomUUID());
            return u;
        });
        when(patientProfileRepository.save(any(PatientProfile.class))).thenAnswer(inv -> inv.getArgument(0));

        AuthResponse response = authenticationService.registerPatient(req);

        assertThat(response.token()).isNotBlank();
        assertThat(response.user().name()).isEqualTo("Ali Raza");
        assertThat(response.user().email()).isEqualTo("ali.raza@example.com");
        assertThat(response.user().phone()).isEqualTo("+923001234567");
        assertThat(response.user().role()).isEqualTo(Role.PATIENT);
        assertThat(response.user().dateOfBirth()).isEqualTo(dob);
        verify(patientProfileRepository).save(any(PatientProfile.class));
    }

    @Test
    void registerPatientThrowsConflictOnDuplicateEmail() {
        PatientRegisterRequest req = new PatientRegisterRequest(
                "Ali", "ali@example.com", "+923001234567", "secret123", null
        );
        when(userRepository.existsByEmailIgnoreCase("ali@example.com")).thenReturn(true);

        assertThatThrownBy(() -> authenticationService.registerPatient(req))
                .isInstanceOf(ApiException.class)
                .satisfies(ex -> assertThat(((ApiException) ex).getStatus()).isEqualTo(HttpStatus.CONFLICT));
    }

    @Test
    void registerDoctorAttachesDepartmentAndHospital() {
        UUID hospitalId = UUID.randomUUID();
        UUID deptId = UUID.randomUUID();
        Hospital hospital = Hospital.builder().id(hospitalId).name("Aziz Bhatti Hospital").address("Gujrat").build();
        Department dept = Department.builder().id(deptId).hospital(hospital).name("Cardiology").build();

        DoctorRegisterRequest req = new DoctorRegisterRequest(
                "Dr. Usman", "usman@example.com", "+923001112233", "secret123", "Heart Specialist", false, null, deptId
        );
        when(userRepository.existsByEmailIgnoreCase("usman@example.com")).thenReturn(false);
        when(userRepository.existsByPhone("+923001112233")).thenReturn(false);
        when(departmentRepository.findById(deptId)).thenReturn(Optional.of(dept));
        when(userRepository.save(any(User.class))).thenAnswer(inv -> {
            User u = inv.getArgument(0);
            u.setId(UUID.randomUUID());
            return u;
        });
        when(doctorProfileRepository.save(any(DoctorProfile.class))).thenAnswer(inv -> inv.getArgument(0));

        AuthResponse response = authenticationService.registerDoctor(req);

        assertThat(response.user().role()).isEqualTo(Role.DOCTOR);
        assertThat(response.user().departmentId()).isEqualTo(deptId);
        assertThat(response.user().departmentName()).isEqualTo("Cardiology");
        assertThat(response.user().hospitalId()).isEqualTo(hospitalId);
    }

    @Test
    void registerDoctorFallsBackToPrimaryHospitalWhenNoDepartmentSelected() {
        UUID hospitalId = UUID.randomUUID();
        Hospital hospital = Hospital.builder().id(hospitalId).name("Aziz Bhatti Hospital").address("Gujrat").build();
        DoctorRegisterRequest req = new DoctorRegisterRequest(
                "Dr. Sana", "sana@example.com", "+923004445566", "secret123", "Dermatology", false, null, null
        );
        when(userRepository.existsByEmailIgnoreCase("sana@example.com")).thenReturn(false);
        when(userRepository.existsByPhone("+923004445566")).thenReturn(false);
        when(hospitalRepository.findAllByOrderByNameAsc()).thenReturn(List.of(hospital));
        when(userRepository.save(any(User.class))).thenAnswer(inv -> {
            User u = inv.getArgument(0);
            u.setId(UUID.randomUUID());
            return u;
        });
        when(doctorProfileRepository.save(any(DoctorProfile.class))).thenAnswer(inv -> inv.getArgument(0));

        AuthResponse response = authenticationService.registerDoctor(req);

        assertThat(response.user().role()).isEqualTo(Role.DOCTOR);
        assertThat(response.user().hospitalId()).isEqualTo(hospitalId);
    }

    @Test
    void registerAdminCreatesHospitalAndAdminProfile() {
        AdminRegisterRequest req = new AdminRegisterRequest(
                "Admin Khan", "admin@hospital.org", "+923008889900", "secret123",
                "Aziz Bhatti Hospital", "Bhimber Road, Gujrat"
        );
        when(userRepository.existsByEmailIgnoreCase("admin@hospital.org")).thenReturn(false);
        when(userRepository.existsByPhone("+923008889900")).thenReturn(false);
        when(hospitalRepository.save(any(Hospital.class))).thenAnswer(inv -> {
            Hospital h = inv.getArgument(0);
            h.setId(UUID.randomUUID());
            return h;
        });
        when(userRepository.save(any(User.class))).thenAnswer(inv -> {
            User u = inv.getArgument(0);
            u.setId(UUID.randomUUID());
            return u;
        });
        when(adminProfileRepository.save(any(AdminProfile.class))).thenAnswer(inv -> inv.getArgument(0));

        AuthResponse response = authenticationService.registerAdmin(req);

        assertThat(response.user().role()).isEqualTo(Role.ADMIN);
        assertThat(response.user().hospitalName()).isEqualTo("Aziz Bhatti Hospital");
        assertThat(response.user().hospitalId()).isNotNull();
    }

    @Test
    void loginSupportsPhoneAndRejectsInvalidPassword() {
        UUID userId = UUID.randomUUID();
        User user = User.builder()
                .id(userId)
                .name("Ali Raza")
                .email("ali@example.com")
                .phone("+923001234567")
                .passwordHash(passwordEncoder.encode("secret123"))
                .role(Role.PATIENT)
                .build();

        when(userRepository.findByEmailIgnoreCase("+923001234567")).thenReturn(Optional.empty());
        when(userRepository.findByPhone("+923001234567")).thenReturn(Optional.of(user));
        when(patientProfileRepository.findById(userId)).thenReturn(Optional.empty());

        AuthResponse response = authenticationService.login(new LoginRequest("+923001234567", "secret123"));
        assertThat(response.token()).isNotBlank();
        assertThat(response.user().id()).isEqualTo(userId);

        assertThatThrownBy(() -> authenticationService.login(new LoginRequest("+923001234567", "wrongpass")))
                .isInstanceOf(ApiException.class)
                .satisfies(ex -> assertThat(((ApiException) ex).getStatus()).isEqualTo(HttpStatus.UNAUTHORIZED));
    }

    @Test
    void updateProfileUpdatesPatientFields() {
        UUID userId = UUID.randomUUID();
        User user = User.builder()
                .id(userId)
                .name("Old Name")
                .email("ali@example.com")
                .phone("+923001234567")
                .passwordHash("hash")
                .role(Role.PATIENT)
                .build();
        PatientProfile profile = PatientProfile.builder()
                .userId(userId)
                .user(user)
                .dateOfBirth(LocalDate.of(1995, 1, 1))
                .build();

        when(userRepository.findById(userId)).thenReturn(Optional.of(user));
        when(userRepository.existsByPhone("+923009999999")).thenReturn(false);
        when(userRepository.save(any(User.class))).thenAnswer(inv -> inv.getArgument(0));
        when(patientProfileRepository.findById(userId)).thenReturn(Optional.of(profile));
        when(patientProfileRepository.save(any(PatientProfile.class))).thenAnswer(inv -> inv.getArgument(0));

        LocalDate newDob = LocalDate.of(1998, 5, 14);
        UserSummary updated = authenticationService.updateProfile(
                userId, new UpdateProfileRequest("New Name", "+923009999999", newDob)
        );

        assertThat(updated.name()).isEqualTo("New Name");
        assertThat(updated.phone()).isEqualTo("+923009999999");
        assertThat(updated.dateOfBirth()).isEqualTo(newDob);
    }
}

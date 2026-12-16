import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';
import '../../core/network/api_client.dart';
import '../../core/storage/session_storage.dart';
import '../../features/auth/data/models/patient_user.dart';
import '../../features/auth/data/repositories/auth_repository.dart';
import '../../features/booking/data/models/hospital_models.dart';
import '../../features/notifications/data/models/app_notification.dart';
import '../../features/prescriptions/data/models/prescription_model.dart';
import '../../features/queue/data/models/queue_token_model.dart';

class WaitLessState extends ChangeNotifier {
  WaitLessState({
    SessionStorage? storage,
    ApiClient? apiClient,
    AuthRepository? authRepository,
  }) : _storage = storage ?? SessionStorage(),
       _apiClient = apiClient ?? ApiClient() {
    _authRepository = authRepository ?? AuthRepository(_apiClient);
  }

  final SessionStorage _storage;
  final ApiClient _apiClient;
  late final AuthRepository _authRepository;

  PatientUser? _user;
  bool _initialized = false;
  bool _loading = false;

  late List<Hospital> _hospitals;
  late List<Department> _departments;
  late List<Doctor> _doctors;
  final List<Appointment> _appointments = [];
  final List<AppNotification> _notifications = [];
  final List<Prescription> _prescriptions = [];
  QueueToken? _activeToken;

  PatientUser? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isInitialized => _initialized;
  bool get isLoading => _loading;

  List<Hospital> get hospitals => List.unmodifiable(_hospitals);
  List<Department> departmentsForHospital(String hospitalId) =>
      _departments.where((d) => d.hospitalId == hospitalId).toList();
  List<Doctor> doctorsForDepartment(String departmentId) =>
      _doctors.where((d) => d.departmentId == departmentId).toList();

  List<Appointment> get appointments => List.unmodifiable(_appointments);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationsCount =>
      _notifications.where((n) => !n.read).length;
  List<Prescription> get prescriptions => List.unmodifiable(_prescriptions);
  QueueToken? get activeToken => _activeToken;

  Future<void> init() async {
    _seedDirectoryAndDemoData();
    final savedToken = await _storage.getToken();
    final savedUser = await _storage.getUser();
    if (savedToken != null && savedToken.isNotEmpty) {
      _apiClient.setAuthToken(savedToken);
      if (!AppConfig.useMockAuth) {
        try {
          final freshUser = await _authRepository.getCurrentUser();
          _user = freshUser;
          await _storage.saveSession(savedToken, freshUser.toJson());
        } on ApiException catch (e) {
          if (e.statusCode == 401 || e.statusCode == 403) {
            _apiClient.setAuthToken(null);
            await _storage.clear();
          } else if (savedUser != null) {
            _user = PatientUser.fromJson(savedUser);
          }
        }
      } else if (savedUser != null) {
        _user = PatientUser.fromJson(savedUser);
      }
    }
    _initialized = true;
    notifyListeners();
  }

  Future<List<HospitalOption>> fetchRegisteredHospitals({String? query}) async {
    if (AppConfig.useMockAuth) {
      final q = query?.trim().toLowerCase() ?? '';
      return _hospitals
          .where((h) => q.isEmpty || h.name.toLowerCase().contains(q))
          .map(
            (h) => HospitalOption(id: h.id, name: h.name, address: h.address),
          )
          .toList();
    }
    return _authRepository.fetchHospitals(query: query);
  }

  Future<void> login(String identifier, String password) async {
    _loading = true;
    notifyListeners();
    try {
      if (!AppConfig.useMockAuth) {
        final session = await _authRepository.login(
          identifier: identifier,
          password: password,
        );
        _apiClient.setAuthToken(session.token);
        _user = session.user;
        await _storage.saveSession(session.token, session.user.toJson());
        return;
      }

      await Future.delayed(const Duration(milliseconds: 500));
      final isEmail = identifier.contains('@');
      final user = PatientUser(
        id: 'pat-001',
        name: 'Ali Raza',
        email: isEmail ? identifier.trim() : 'ali.raza@example.com',
        phone: isEmail ? '+92 300 1234567' : identifier.trim(),
        role: UserRole.patient,
        dateOfBirth: '1998-05-14',
      );
      _user = user;
      await _storage.saveSession('demo-jwt-token', user.toJson());
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    String? dateOfBirth,
  }) async {
    _loading = true;
    notifyListeners();
    try {
      if (!AppConfig.useMockAuth) {
        final session = await _authRepository.registerPatient(
          name: name,
          email: email,
          phone: phone,
          password: password,
          dateOfBirth: dateOfBirth,
        );
        _apiClient.setAuthToken(session.token);
        _user = session.user;
        await _storage.saveSession(session.token, session.user.toJson());
        return;
      }

      await Future.delayed(const Duration(milliseconds: 500));
      final user = PatientUser(
        id: 'pat-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: UserRole.patient,
        dateOfBirth: dateOfBirth,
      );
      _user = user;
      await _storage.saveSession('demo-jwt-token', user.toJson());
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> registerDoctor({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String specialization,
    required bool solo,
    HospitalOption? hospital,
  }) async {
    _loading = true;
    notifyListeners();
    try {
      if (!AppConfig.useMockAuth) {
        final session = await _authRepository.registerDoctor(
          name: name,
          email: email,
          phone: phone,
          password: password,
          specialization: specialization,
          solo: solo,
          hospitalId: hospital?.id,
        );
        _apiClient.setAuthToken(session.token);
        _user = session.user;
        await _storage.saveSession(session.token, session.user.toJson());
        return;
      }

      await Future.delayed(const Duration(milliseconds: 500));
      final user = PatientUser(
        id: 'doc-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: UserRole.doctor,
        specialization: specialization.trim(),
        solo: solo,
        hospitalId: solo ? null : hospital?.id,
        hospitalName: solo ? null : hospital?.name,
      );
      _user = user;
      await _storage.saveSession('demo-jwt-token', user.toJson());
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> registerAdmin({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String hospitalName,
    required String hospitalAddress,
  }) async {
    _loading = true;
    notifyListeners();
    try {
      if (!AppConfig.useMockAuth) {
        final session = await _authRepository.registerAdmin(
          name: name,
          email: email,
          phone: phone,
          password: password,
          hospitalName: hospitalName,
          hospitalAddress: hospitalAddress,
        );
        _apiClient.setAuthToken(session.token);
        _user = session.user;
        await _storage.saveSession(session.token, session.user.toJson());
        return;
      }

      await Future.delayed(const Duration(milliseconds: 500));
      final hospId = 'hosp-${DateTime.now().millisecondsSinceEpoch}';
      final user = PatientUser(
        id: 'adm-${DateTime.now().millisecondsSinceEpoch}',
        name: name.trim(),
        email: email.trim(),
        phone: phone.trim(),
        role: UserRole.admin,
        hospitalId: hospId,
        hospitalName: hospitalName.trim(),
      );
      _user = user;
      await _storage.saveSession('demo-jwt-token', user.toJson());
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _user = null;
    _apiClient.setAuthToken(null);
    await _storage.clear();
    notifyListeners();
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
    String? dateOfBirth,
  }) async {
    if (_user == null) return;
    if (!AppConfig.useMockAuth) {
      final updated = await _authRepository.updateProfile(
        name: name,
        phone: phone,
        dateOfBirth: dateOfBirth,
      );
      _user = updated;
      final token = await _storage.getToken();
      if (token != null) {
        await _storage.saveSession(token, updated.toJson());
      }
      notifyListeners();
      return;
    }

    _user = _user!.copyWith(
      name: name.trim(),
      phone: phone.trim(),
      dateOfBirth: dateOfBirth,
    );
    await _storage.saveSession('demo-jwt-token', _user!.toJson());
    notifyListeners();
  }

  /// Predicts waiting time before booking is confirmed (FR-06).
  ({int patientsAhead, int waitMinutes, DateTime predictedStart}) estimateWait(
    Doctor doctor,
  ) {
    final ahead = doctor.currentQueueLength;
    final wait = (ahead * doctor.avgConsultMinutes).round();
    return (
      patientsAhead: ahead,
      waitMinutes: wait,
      predictedStart: DateTime.now().add(Duration(minutes: wait)),
    );
  }

  Future<QueueToken> bookAppointmentAndGetToken({
    required Hospital hospital,
    required Department department,
    required Doctor doctor,
    required DateTime scheduledAt,
  }) async {
    _loading = true;
    notifyListeners();
    await Future.delayed(const Duration(milliseconds: 450));

    final now = DateTime.now();
    final isToday = scheduledAt.year == now.year &&
        scheduledAt.month == now.month &&
        scheduledAt.day == now.day;

    final tokenNum = 'A-${13 + doctor.currentQueueLength}';
    final apptId = 'appt-${now.millisecondsSinceEpoch}';
    final estimate = estimateWait(doctor);

    final appointment = Appointment(
      id: apptId,
      hospitalName: hospital.name,
      departmentName: department.name,
      doctorName: doctor.name,
      doctorId: doctor.id,
      scheduledAt: scheduledAt,
      status: isToday ? AppointmentStatus.waiting : AppointmentStatus.confirmed,
      tokenNumber: tokenNum,
    );
    _appointments.insert(0, appointment);

    final token = QueueToken(
      tokenId: 'tok-${now.millisecondsSinceEpoch}',
      appointmentId: apptId,
      tokenNumber: tokenNum,
      nowServing: 'A-12',
      hospitalName: hospital.name,
      departmentName: department.name,
      doctorName: doctor.name,
      status: isToday ? TokenStatus.waiting : TokenStatus.generated,
      patientsAhead: estimate.patientsAhead,
      consultMinutes: doctor.avgConsultMinutes,
      waitMinutes: estimate.waitMinutes,
      predictedStart: estimate.predictedStart,
      issuedAt: now,
      changeReason: 'Initial AI prediction based on ${doctor.name}\'s recent consultations',
    );
    _activeToken = token;

    _notifications.insert(
      0,
      AppNotification(
        id: 'notif-${now.millisecondsSinceEpoch}',
        type: NotificationType.reminder,
        title: 'Token $tokenNum Confirmed',
        message:
            '${doctor.name} (${department.name}). ${estimate.patientsAhead} patients ahead — est. wait ${estimate.waitMinutes} min.',
        sentAt: now,
      ),
    );

    _loading = false;
    notifyListeners();
    return token;
  }

  void cancelActiveToken() {
    if (_activeToken == null) return;
    final apptId = _activeToken!.appointmentId;
    final idx = _appointments.indexWhere((a) => a.id == apptId);
    if (idx != -1) {
      _appointments[idx] =
          _appointments[idx].copyWith(status: AppointmentStatus.cancelled);
    }
    _activeToken = null;
    notifyListeners();
  }

  /// Simulates live queue progression for evaluation demo (FR-12, FR-17).
  void simulateNextPatientCompleted() {
    final current = _activeToken;
    if (current == null || current.patientsAhead <= 0) return;

    final nextAhead = current.patientsAhead - 1;
    final currentServingNum =
        int.tryParse(current.nowServing.split('-').last) ?? 12;
    final nextServing = 'A-${currentServingNum + 1}';
    final nextWait = (nextAhead * current.consultMinutes).round();
    final now = DateTime.now();

    final status = nextAhead == 0 ? TokenStatus.called : TokenStatus.waiting;
    _activeToken = current.copyWith(
      nowServing: nextServing,
      patientsAhead: nextAhead,
      waitMinutes: nextWait,
      predictedStart: now.add(Duration(minutes: nextWait)),
      status: status,
      changeReason:
          'Consultation completed early (-${(current.consultMinutes * 0.2).round()} min)',
    );

    if (nextAhead == 3) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif-3ahead-${now.millisecondsSinceEpoch}',
          type: NotificationType.milestone,
          title: '3 Patients Ahead',
          message:
              'Token ${current.tokenNumber}: Only 3 patients ahead. Please reach ${current.hospitalName} soon.',
          sentAt: now,
        ),
      );
    } else if (nextAhead == 1) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif-reach-${now.millisecondsSinceEpoch}',
          type: NotificationType.milestone,
          title: 'Please Reach the Hospital',
          message:
              'Your turn with ${current.doctorName} is next (~${current.consultMinutes.round()} min).',
          sentAt: now,
        ),
      );
    } else if (nextAhead == 0) {
      _notifications.insert(
        0,
        AppNotification(
          id: 'notif-called-${now.millisecondsSinceEpoch}',
          type: NotificationType.milestone,
          title: 'Token ${current.tokenNumber} Called!',
          message: 'Please proceed to ${current.doctorName}\'s room now.',
          sentAt: now,
        ),
      );
    }

    notifyListeners();
  }

  /// Simulates an emergency insertion by staff (FR-16, FR-12).
  void simulateEmergencyInserted() {
    final current = _activeToken;
    if (current == null) return;

    final nextAhead = current.patientsAhead + 1;
    final nextWait = current.waitMinutes + 12;
    final now = DateTime.now();

    _activeToken = current.copyWith(
      patientsAhead: nextAhead,
      waitMinutes: nextWait,
      predictedStart: now.add(Duration(minutes: nextWait)),
      changeReason: 'Emergency priority patient added by reception (+12 min)',
    );

    _notifications.insert(
      0,
      AppNotification(
        id: 'notif-emerg-${now.millisecondsSinceEpoch}',
        type: NotificationType.etaUpdate,
        title: 'Queue ETA Updated',
        message:
            'An emergency patient was prioritized. Your new wait is ~$nextWait min.',
        sentAt: now,
      ),
    );
    notifyListeners();
  }

  void markNotificationRead(String id) {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx != -1 && !_notifications[idx].read) {
      _notifications[idx] = _notifications[idx].copyWith(read: true);
      notifyListeners();
    }
  }

  void markAllNotificationsRead() {
    for (var i = 0; i < _notifications.length; i++) {
      _notifications[i] = _notifications[i].copyWith(read: true);
    }
    notifyListeners();
  }

  void sendFollowUpRequest(String prescriptionId, String message) {
    final idx = _prescriptions.indexWhere((p) => p.id == prescriptionId);
    if (idx == -1) return;
    final rx = _prescriptions[idx];
    final updated = [
      FollowUpRequest(
        id: 'fu-${DateTime.now().millisecondsSinceEpoch}',
        message: message.trim(),
        status: 'PENDING',
        sentAt: DateTime.now(),
      ),
      ...rx.followUps,
    ];
    _prescriptions[idx] = rx.copyWith(followUps: updated);
    notifyListeners();
  }

  void _seedDirectoryAndDemoData() {
    _hospitals = const [
      Hospital(
        id: 'hosp-1',
        name: 'Aziz Bhatti Shaheed Hospital',
        address: 'Bhimber Road, Gujrat',
        activeDoctors: 8,
      ),
      Hospital(
        id: 'hosp-2',
        name: 'District Headquarter Hospital',
        address: 'Circular Road, Gujrat',
        activeDoctors: 6,
      ),
      Hospital(
        id: 'hosp-3',
        name: 'Doctors Hospital OPD',
        address: 'G.T. Road, Gujrat',
        activeDoctors: 5,
      ),
    ];

    // 6+ departments per FR-08
    _departments = const [
      Department(
        id: 'dept-1',
        hospitalId: 'hosp-1',
        name: 'Cardiology',
        description: 'Heart & cardiovascular OPD',
      ),
      Department(
        id: 'dept-2',
        hospitalId: 'hosp-1',
        name: 'General Medicine',
        description: 'Primary care & internal medicine',
      ),
      Department(
        id: 'dept-3',
        hospitalId: 'hosp-1',
        name: 'Pediatrics',
        description: 'Child & adolescent health',
      ),
      Department(
        id: 'dept-4',
        hospitalId: 'hosp-1',
        name: 'Orthopedics',
        description: 'Bone, joint & trauma care',
      ),
      Department(
        id: 'dept-5',
        hospitalId: 'hosp-1',
        name: 'Dermatology',
        description: 'Skin & allergy clinic',
      ),
      Department(
        id: 'dept-6',
        hospitalId: 'hosp-1',
        name: 'ENT',
        description: 'Ear, nose & throat specialist',
      ),
      Department(
        id: 'dept-7',
        hospitalId: 'hosp-2',
        name: 'General Medicine',
        description: 'Primary care & fever clinic',
      ),
      Department(
        id: 'dept-8',
        hospitalId: 'hosp-2',
        name: 'Cardiology',
        description: 'Cardiac outpatient unit',
      ),
      Department(
        id: 'dept-9',
        hospitalId: 'hosp-3',
        name: 'Orthopedics',
        description: 'Sports & joint clinic',
      ),
    ];

    _doctors = const [
      Doctor(
        id: 'doc-1',
        departmentId: 'dept-1',
        name: 'Dr. Usman Tariq',
        specialization: 'Consultant Cardiologist',
        avgConsultMinutes: 9.0,
        available: true,
        currentQueueLength: 4,
      ),
      Doctor(
        id: 'doc-2',
        departmentId: 'dept-1',
        name: 'Dr. Hina Malik',
        specialization: 'Interventional Cardiology',
        avgConsultMinutes: 11.0,
        available: true,
        currentQueueLength: 2,
      ),
      Doctor(
        id: 'doc-3',
        departmentId: 'dept-2',
        name: 'Dr. Kamran Ahmed',
        specialization: 'Medical Specialist',
        avgConsultMinutes: 7.0,
        available: true,
        currentQueueLength: 5,
      ),
      Doctor(
        id: 'doc-4',
        departmentId: 'dept-3',
        name: 'Dr. Ayesha Siddiqui',
        specialization: 'Pediatrician',
        avgConsultMinutes: 8.0,
        available: true,
        currentQueueLength: 3,
      ),
      Doctor(
        id: 'doc-5',
        departmentId: 'dept-4',
        name: 'Dr. Bilal Mahmood',
        specialization: 'Orthopedic Surgeon',
        avgConsultMinutes: 10.0,
        available: true,
        currentQueueLength: 2,
      ),
      Doctor(
        id: 'doc-6',
        departmentId: 'dept-5',
        name: 'Dr. Sana Nawaz',
        specialization: 'Dermatologist',
        avgConsultMinutes: 6.5,
        available: true,
        currentQueueLength: 4,
      ),
      Doctor(
        id: 'doc-7',
        departmentId: 'dept-6',
        name: 'Dr. Faisal Qureshi',
        specialization: 'ENT Specialist',
        avgConsultMinutes: 8.0,
        available: true,
        currentQueueLength: 1,
      ),
      Doctor(
        id: 'doc-8',
        departmentId: 'dept-7',
        name: 'Dr. Nadia Zafar',
        specialization: 'General Physician',
        avgConsultMinutes: 7.5,
        available: true,
        currentQueueLength: 3,
      ),
      Doctor(
        id: 'doc-9',
        departmentId: 'dept-8',
        name: 'Dr. Tariq Mehmood',
        specialization: 'Cardiologist',
        avgConsultMinutes: 10.0,
        available: true,
        currentQueueLength: 2,
      ),
      Doctor(
        id: 'doc-10',
        departmentId: 'dept-9',
        name: 'Dr. Omar Farooq',
        specialization: 'Orthopedic Specialist',
        avgConsultMinutes: 9.5,
        available: true,
        currentQueueLength: 2,
      ),
    ];

    final now = DateTime.now();
    _activeToken = QueueToken(
      tokenId: 'tok-demo-1',
      appointmentId: 'appt-demo-1',
      tokenNumber: 'A-17',
      nowServing: 'A-13',
      hospitalName: 'Aziz Bhatti Shaheed Hospital',
      departmentName: 'Cardiology',
      doctorName: 'Dr. Usman Tariq',
      status: TokenStatus.waiting,
      patientsAhead: 4,
      consultMinutes: 9.0,
      waitMinutes: 36,
      predictedStart: now.add(const Duration(minutes: 36)),
      issuedAt: now.subtract(const Duration(minutes: 15)),
      changeReason: 'On schedule based on Dr. Usman Tariq\'s recent pace',
    );

    _appointments.addAll([
      Appointment(
        id: 'appt-demo-1',
        hospitalName: 'Aziz Bhatti Shaheed Hospital',
        departmentName: 'Cardiology',
        doctorName: 'Dr. Usman Tariq',
        doctorId: 'doc-1',
        scheduledAt: now,
        status: AppointmentStatus.waiting,
        tokenNumber: 'A-17',
      ),
      Appointment(
        id: 'appt-demo-2',
        hospitalName: 'Aziz Bhatti Shaheed Hospital',
        departmentName: 'General Medicine',
        doctorName: 'Dr. Kamran Ahmed',
        doctorId: 'doc-3',
        scheduledAt: now.subtract(const Duration(days: 12)),
        status: AppointmentStatus.completed,
        tokenNumber: 'B-09',
      ),
    ]);

    _notifications.addAll([
      AppNotification(
        id: 'notif-1',
        type: NotificationType.milestone,
        title: '10 Patients Ahead',
        message:
            'Your queue for Dr. Usman Tariq is moving. 4 patients ahead now.',
        sentAt: now.subtract(const Duration(minutes: 12)),
      ),
      AppNotification(
        id: 'notif-2',
        type: NotificationType.prescription,
        title: 'Prescription v2 Updated',
        message:
            'Dr. Kamran Ahmed revised your General Medicine prescription.',
        sentAt: now.subtract(const Duration(days: 5)),
        read: true,
      ),
    ]);

    _prescriptions.addAll([
      Prescription(
        id: 'rx-2',
        doctorName: 'Dr. Kamran Ahmed',
        departmentName: 'General Medicine',
        version: 2,
        status: 'CURRENT',
        createdAt: now.subtract(const Duration(days: 5)),
        notes: 'Take after meals. Drink plenty of water.',
        items: const [
          PrescriptionItem(
            medicine: 'Panadol Extra',
            dosage: '500mg',
            frequency: 'Twice daily',
            duration: '5 days',
          ),
          PrescriptionItem(
            medicine: 'Risek (Omeprazole)',
            dosage: '20mg',
            frequency: 'Once before breakfast',
            duration: '14 days',
          ),
        ],
      ),
      Prescription(
        id: 'rx-1',
        doctorName: 'Dr. Kamran Ahmed',
        departmentName: 'General Medicine',
        version: 1,
        status: 'REPLACED',
        createdAt: now.subtract(const Duration(days: 12)),
        notes: 'Initial prescription after consultation.',
        items: const [
          PrescriptionItem(
            medicine: 'Panadol',
            dosage: '500mg',
            frequency: 'As needed',
            duration: '3 days',
          ),
        ],
      ),
    ]);
  }
}

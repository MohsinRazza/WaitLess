import 'package:flutter/material.dart';

import 'app/router/doctor_shell.dart';
import 'app/router/patient_shell.dart';
import 'app/state/waitless_state.dart';
import 'app/theme/app_theme.dart';
import 'core/config/app_config.dart';
import 'features/auth/data/models/patient_user.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/role_placeholder_screen.dart';
import 'features/auth/presentation/screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const WaitLessApp());
}

class WaitLessApp extends StatefulWidget {
  const WaitLessApp({super.key});

  @override
  State<WaitLessApp> createState() => _WaitLessAppState();
}

class _WaitLessAppState extends State<WaitLessApp> {
  final WaitLessState _state = WaitLessState();

  @override
  void initState() {
    super.initState();
    _state.init();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        Widget home;
        if (!_state.isInitialized) {
          home = const SplashScreen();
        } else if (!_state.isAuthenticated) {
          home = LoginScreen(state: _state);
        } else if (_state.user!.role == UserRole.patient) {
          home = PatientShell(state: _state);
        } else if (_state.user!.role == UserRole.doctor) {
          home = DoctorShell(state: _state);
        } else {
          home = RolePlaceholderScreen(state: _state);
        }

        return MaterialApp(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: home,
        );
      },
    );
  }
}

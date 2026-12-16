class AppConfig {
  AppConfig._();

  static const String appName = 'WaitLess';
  static const String appTagline = 'AI-Assisted Hospital Queue & Appointments';
  static const String logoAsset = 'assets/images/logo.png';

  /// Defaults to localhost (127.0.0.1) for physical Android devices over USB
  /// debugging with `adb reverse tcp:8080 tcp:8080`.
  /// Override at build/run time when using an emulator or Wi-Fi LAN IP:
  /// flutter run --dart-define=API_URL=http://10.0.2.2:8080/api
  /// flutter run --dart-define=API_URL=http://192.168.1.10:8080/api
  static const String apiBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://127.0.0.1:8080/api',
  );

  static const String wsBaseUrl = String.fromEnvironment(
    'WS_URL',
    defaultValue: 'ws://127.0.0.1:8080/ws',
  );

  /// Auth hits the live Spring Boot backend by default.
  /// Pass --dart-define=USE_MOCK_AUTH=true to test auth offline without backend.
  static const bool useMockAuth = bool.fromEnvironment(
    'USE_MOCK_AUTH',
    defaultValue: false,
  );
}

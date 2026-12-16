class AppConfig {
  AppConfig._();

  static const String appName = 'WaitLess';
  static const String appTagline = 'AI-Assisted Hospital Queue & Appointments';
  static const String logoAsset = 'assets/images/logo.png';

  /// Override at build/run time with:
  /// flutter run --dart-define=API_URL=http://192.168.1.10:8080/api
  static const String apiBaseUrl = String.fromEnvironment(
    'API_URL',
    defaultValue: 'http://10.0.2.2:8080/api',
  );

  static const String wsBaseUrl = String.fromEnvironment(
    'WS_URL',
    defaultValue: 'ws://10.0.2.2:8080/ws',
  );

  /// Auth hits the live Spring Boot backend by default.
  /// Pass --dart-define=USE_MOCK_AUTH=true to test auth offline without backend.
  static const bool useMockAuth = bool.fromEnvironment(
    'USE_MOCK_AUTH',
    defaultValue: false,
  );

  /// Non-auth modules (booking, queue, prescriptions) stay mocked until wired.
  static const bool useMockData = bool.fromEnvironment(
    'USE_MOCK_DATA',
    defaultValue: true,
  );
}

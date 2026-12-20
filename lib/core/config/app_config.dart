enum AppEnvironment { development, staging, production }

class AppConfig {
  const AppConfig({required this.environment, required this.baseUrl});

  final AppEnvironment environment;
  final String baseUrl;

  static const development = AppConfig(
    environment: AppEnvironment.development,
    baseUrl: String.fromEnvironment('TMDEALER_API_BASE_URL', defaultValue: 'https://tmdealer.nstruebel.com/api'),
  );
}

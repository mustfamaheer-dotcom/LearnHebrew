/// Build flavor for the Engrew mobile application.
enum AppFlavor { dev, staging, prod }

/// Immutable environment configuration injected at bootstrap.
///
/// Only public non-secret values belong here; never embed credentials,
/// JWT secrets, or database connection strings in the mobile binary.
final class AppEnvironment {
  const AppEnvironment({
    required this.flavor,
    required this.apiBaseUrl,
    required this.apiOrigin,
    required this.enableNetworkLogs,
    this.whatsappSupportNumber = '',
  });

  final AppFlavor flavor;

  /// Full `/api/v1` base URL for Dio requests.
  final String apiBaseUrl;

  /// Origin used to resolve relative `/uploads/*` image paths.
  final String apiOrigin;

  /// Enables sanitized request/response logging in non-release builds.
  final bool enableNetworkLogs;

  /// Optional academic advisor WhatsApp number (E.164 without `+`).
  final String whatsappSupportNumber;

  bool get isProduction => flavor == AppFlavor.prod;

  static const AppEnvironment dev = AppEnvironment(
    flavor: AppFlavor.dev,
    apiBaseUrl: String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'http://localhost:3000/api/v1',
    ),
    apiOrigin: String.fromEnvironment(
      'API_ORIGIN',
      defaultValue: 'http://localhost:3000',
    ),
    enableNetworkLogs: true,
  );

  static const AppEnvironment staging = AppEnvironment(
    flavor: AppFlavor.staging,
    apiBaseUrl: String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://backend-red-xi-76.vercel.app/api/v1',
    ),
    apiOrigin: String.fromEnvironment(
      'API_ORIGIN',
      defaultValue: 'https://backend-red-xi-76.vercel.app',
    ),
    enableNetworkLogs: true,
  );

  static const AppEnvironment prod = AppEnvironment(
    flavor: AppFlavor.prod,
    apiBaseUrl: String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://backend-red-xi-76.vercel.app/api/v1',
    ),
    apiOrigin: String.fromEnvironment(
      'API_ORIGIN',
      defaultValue: 'https://backend-red-xi-76.vercel.app',
    ),
    enableNetworkLogs: false,
  );
}

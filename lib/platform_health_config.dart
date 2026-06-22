/// Product copy for the app's Android Health Connect integration.
class PlatformHealthConfig {
  // Private constructor prevents accidental instantiation of a utility class.
  const PlatformHealthConfig._();

  static const String serviceName = 'Health Connect';

  static const String accessRequiredTitle = '$serviceName Access Required';

  static const String accessDeniedTitle = '$serviceName Access Denied';

  static const String unavailableTitle = '$serviceName Unavailable';

  static const String permissionDescription =
      'This app needs Health Connect access to display your step count and sleep information.';

  static const String deniedDescription =
      'You denied Health Connect access. Open Health Connect → App permissions and grant this app read access to Steps and Sleep.';

  static const String unavailableDescription =
      'Health Connect is unavailable on this device. On Android 13 and below, install it from the Play Store. You can also run with --dart-define=DEMO_MODE=true for sample data.';
}

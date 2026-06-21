import 'package:flutter/foundation.dart';

/// Platform-specific labels for HealthKit (iOS) and Health Connect (Android).
class PlatformHealthConfig {
  static String get serviceName =>
      defaultTargetPlatform == TargetPlatform.android
          ? 'Health Connect'
          : 'HealthKit';

  static String get accessRequiredTitle => '$serviceName Access Required';

  static String get accessDeniedTitle => '$serviceName Access Denied';

  static String get unavailableTitle => '$serviceName Unavailable';

  static String get permissionDescription =>
      defaultTargetPlatform == TargetPlatform.android
          ? 'This app needs Health Connect access to display your step count and sleep information.'
          : 'This app needs access to your health data to display your step count and sleep information.';

  static String get deniedDescription =>
      defaultTargetPlatform == TargetPlatform.android
          ? 'You denied Health Connect access. Open Health Connect → App permissions and grant this app read access to Steps and Sleep.'
          : 'You denied access to your health data. Go to Settings → Health → Data Access & Devices and grant this app permission.';

  static String get unavailableDescription =>
      defaultTargetPlatform == TargetPlatform.android
          ? 'Health Connect is not installed on this device. Install it from the Play Store, or run with --dart-define=DEMO_MODE=true for sample data.'
          : 'HealthKit is not available on this device. Test on a physical iPhone, or run with --dart-define=DEMO_MODE=true for sample data.';
}

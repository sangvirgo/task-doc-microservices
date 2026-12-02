// lib/core/config/app_config.dart

import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

/// API Gateway configuration.
/// All API calls go through the Gateway only — never call service ports directly.
class AppConfig {
  AppConfig._();

  /// Dynamically resolved base URL based on running platform:
  /// - Web (Chrome/Edge): http://localhost:3000
  /// - Mobile/Desktop apps: http://13.229.104.126:3000
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000';
    }
    try {
      if (Platform.isAndroid ||
          Platform.isIOS ||
          Platform.isMacOS ||
          Platform.isWindows ||
          Platform.isLinux) {
        return 'http://13.229.104.126:3000';
      }
    } catch (_) {
      // Platform fallback
    }
    return 'http://13.229.104.126:3000';
  }

  /// Connection timeout in milliseconds.
  static const int connectTimeoutMs = 10000;

  /// Receive timeout in milliseconds.
  static const int receiveTimeoutMs = 30000;

  /// Send timeout for uploads in milliseconds.
  static const int sendTimeoutMs = 60000;

  /// App name displayed in the UI.
  static const String appName = 'C17 Platform';

  /// App version.
  static const String appVersion = '1.0.0';

  /// Maximum upload file size in bytes (10 MB default).
  static const int maxUploadBytes = 10 * 1024 * 1024;
}

import 'package:flutter/material.dart';

/// Supported data source modes for the application.
enum DataSourceMode { mock, live }

/// Central Design System & Configuration.
/// Colors, typography scale, spacing, and defaults.
class AppConfig {
  AppConfig._();

  // Application Identity
  static const String appName = 'Smart Health Monitor';
  static const String appSubtitle = 'Wearable Cloud Telemetry';
  static const String appVersion = '3.0.0';
  static const IconData appLogoIcon = Icons.monitor_heart_rounded;
  static const String appLogoAsset = 'assets/icons/app_logo.png';
  static const String medicalDisclaimer =
      'Medical Disclaimer: This app is for informational and wellness tracking purposes only and is not intended to diagnose, treat, cure, or prevent any disease. Always consult a qualified healthcare professional for medical advice.';

  // Data Source & API Defaults
  static const DataSourceMode defaultDataSource = DataSourceMode.mock;
  static const String defaultApiBaseUrl = 'https://api.example.com/v1';
  static const String defaultReadingsEndpoint = '/health/readings';
  static const String defaultDeviceId = 'WATCH-WEAR-001';
  static const Duration defaultRefreshInterval = Duration(seconds: 30);
  static const bool demoModeEnabledByDefault = true;

  // Spacing Scale (4 / 8 / 12 / 16 / 24 / 32)
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space16 = 16.0;
  static const double space24 = 24.0;
  static const double space32 = 32.0;

  // Layout & Geometry
  static const double borderRadius = 18.0;
  static const double smallBorderRadius = 12.0;
  static const double cardElevation = 0.0;
  static const double pagePadding = 16.0;
  static const double cardPadding = 16.0;
  static const double itemSpacing = 12.0;

  // Brand Colors
  static const Color primaryTeal = Color(0xFF0EA5A4);
  static const Color primaryTealDark = Color(0xFF0F766E);
  static const Color accentIndigo = Color(0xFF6366F1);

  // Light Theme Palette
  static const Color lightBackground = Color(0xFFF6F8FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightPrimary = primaryTeal;
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightSecondaryText = Color(0xFF64748B);
  static const Color lightBorder = Color(0xFFE5E9F0);

  // Dark Theme Palette
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF131C2E);
  static const Color darkPrimary = primaryTeal;
  static const Color darkText = Color(0xFFE6EDF7);
  static const Color darkSecondaryText = Color(0xFF8EA0BD);
  static const Color darkBorder = Color(0xFF22304A);

  // Status Colors
  static const Color statusNormal = Color(0xFF10B981);
  static const Color statusWarning = Color(0xFFF59E0B);
  static const Color statusCritical = Color(0xFFEF4444);
  static const Color statusInfo = Color(0xFF3B82F6);

  // Semantic & Chart Colors
  static const Color heartColor = Color(0xFFEF4444);
  static const Color pulseColor = primaryTeal;
  static const Color oxygenColor = statusNormal;
  static const Color warningColor = statusWarning;
  static const Color bpColor = accentIndigo;
  static const Color temperatureColor = Color(0xFFF59E0B);
}

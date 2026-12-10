import 'package:flutter/material.dart';

/// Supported data source modes for the application.
enum DataSourceMode { mock, live }

/// Central customization configuration.
/// Edit values here to rebrand, restyle, or reconfigure the entire app.
class AppConfig {
  AppConfig._();

  // Application Identity
  static const String appName = 'Smart Health Monitor';
  static const String appSubtitle = 'Wearable Cloud Telemetry';
  static const String appVersion = '2.0.0';
  static const IconData appLogoIcon = Icons.monitor_heart_rounded;
  static const String appLogoAsset = 'assets/icons/app_logo.png';

  // Data Source & API Defaults
  static const DataSourceMode defaultDataSource = DataSourceMode.mock;
  static const String defaultApiBaseUrl = 'https://api.example.com/v1';
  static const String defaultReadingsEndpoint = '/health/readings';
  static const String defaultDeviceId = 'WATCH-WEAR-001';
  static const Duration defaultRefreshInterval = Duration(seconds: 30);
  static const bool demoModeEnabledByDefault = true;

  // Layout & Geometry
  static const double borderRadius = 20.0;
  static const double smallBorderRadius = 12.0;
  static const double cardElevation = 0.0;
  static const double pagePadding = 16.0;
  static const double cardPadding = 18.0;
  static const double itemSpacing = 14.0;

  // Dark Theme Palette (Default)
  static const Color darkBackground = Color(0xFF0B1220);
  static const Color darkSurface = Color(0xFF151F30);
  static const Color darkPrimary = Color(0xFF38BDF8);
  static const Color darkText = Color(0xFFF8FAFC);
  static const Color darkSecondaryText = Color(0xFF94A3B8);
  static const Color darkBorder = Color(0xFF23324D);

  // Light Theme Palette
  static const Color lightBackground = Color(0xFFF4F7FB);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF0284C7);
  static const Color lightText = Color(0xFF0F172A);
  static const Color lightSecondaryText = Color(0xFF64748B);
  static const Color lightBorder = Color(0xFFE2E8F0);

  // Semantic & Chart Colors
  static const Color heartColor = Color(0xFFFF647C);
  static const Color pulseColor = Color(0xFF38BDF8);
  static const Color oxygenColor = Color(0xFF34D399);
  static const Color warningColor = Color(0xFFFBBF24);
  static const Color bpColor = Color(0xFFA78BFA);
  static const Color temperatureColor = Color(0xFFFB923C);
}

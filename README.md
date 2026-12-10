# Smart Health Monitor Pro

Native Java/XML Android health-monitoring demo app (`com.mrk.healthmonitor`). The current build includes a dashboard, demo readings, analytics, history, alerts, settings, and configurable REST cloud setup/sync.

## Features

- Clearly labeled local demo data (180 sample readings); demo data is not live sensor data.
- Dashboard cards, trends, history search, and analytics charts.
- Warning thresholds and notification settings.
- Configurable JSON field mapping and REST endpoint setup, connection testing, and synchronization.
- Local SQLite storage with transactional inserts and duplicate detection.
- Encrypted storage for cloud credentials.
- Light/dark color palettes, shared typography/spacing tokens, and reusable metric, header, badge, and empty-state components.
- Adaptive heart-and-pulse launcher icon.

Cloud sync requires a user-configured compatible endpoint. The app does not claim to receive live wearable readings.

## Build

From the project root, run:

```powershell
.\build_apk.ps1
```

The script runs `android\gradlew.bat assembleDebug` and copies the APK to `apk\smart_health_monitor.apk`. The Gradle output is `build\app\outputs\apk\debug\app-debug.apk`.

## Project status

The native app and core demo functionality are implemented. The current UI work completes Batch 1 of the visual refresh: design tokens, theme resources, and reusable components. Further visual redesign work is paused pending approval.

## Android configuration

- Java/XML, package `com.mrk.healthmonitor`
- Material Components and MPAndroidChart
- Compile/target SDK 34; minimum SDK 23

package com.mrk.healthmonitor;

import android.content.Context;
import android.content.SharedPreferences;

import java.util.HashSet;
import java.util.Set;

public final class AppPreferences {
    private static final String PREFERENCES = "health_monitor_preferences";
    private static final String KEY_DEMO_MODE = "demo_mode";
    private static final String KEY_THEME = "theme";
    private static final String KEY_MAX_HEART_RATE = "max_heart_rate";
    private static final String KEY_MIN_SPO2 = "min_spo2";
    private static final String KEY_NOTIFICATIONS_ENABLED = "notifications_enabled";
    private static final String KEY_ACKNOWLEDGED_ALERTS = "acknowledged_alerts";
    private static final String KEY_NOTIFIED_ALERTS = "notified_alerts";

    private AppPreferences() {
    }

    public static boolean isDemoModeEnabled(Context context) {
        return preferences(context).getBoolean(KEY_DEMO_MODE, true);
    }

    public static void setDemoModeEnabled(Context context, boolean enabled) {
        preferences(context).edit().putBoolean(KEY_DEMO_MODE, enabled).apply();
    }

    public static String getTheme(Context context) {
        return preferences(context).getString(KEY_THEME, "dark");
    }

    public static void setTheme(Context context, String theme) {
        preferences(context).edit().putString(KEY_THEME, theme).apply();
    }

    public static int getMaxHeartRate(Context context) {
        return preferences(context).getInt(KEY_MAX_HEART_RATE, 100);
    }

    public static void setMaxHeartRate(Context context, int value) {
        preferences(context).edit().putInt(KEY_MAX_HEART_RATE, value).apply();
    }

    public static int getMinSpo2(Context context) {
        return preferences(context).getInt(KEY_MIN_SPO2, 92);
    }

    public static void setMinSpo2(Context context, int value) {
        preferences(context).edit().putInt(KEY_MIN_SPO2, value).apply();
    }

    public static boolean areNotificationsEnabled(Context context) {
        return preferences(context).getBoolean(KEY_NOTIFICATIONS_ENABLED, false);
    }

    public static void setNotificationsEnabled(Context context, boolean enabled) {
        preferences(context).edit().putBoolean(KEY_NOTIFICATIONS_ENABLED, enabled).apply();
    }

    public static boolean isAlertAcknowledged(Context context, String alertKey) {
        return preferences(context).getStringSet(
                KEY_ACKNOWLEDGED_ALERTS,
                new HashSet<>()).contains(alertKey);
    }

    public static void acknowledgeAlert(Context context, String alertKey) {
        SharedPreferences preferences = preferences(context);
        Set<String> acknowledged = new HashSet<>(preferences.getStringSet(
                KEY_ACKNOWLEDGED_ALERTS,
                new HashSet<>()));
        acknowledged.add(alertKey);
        preferences.edit().putStringSet(KEY_ACKNOWLEDGED_ALERTS, acknowledged).apply();
    }

    public static boolean wasAlertNotified(Context context, String alertKey) {
        return preferences(context).getStringSet(
                KEY_NOTIFIED_ALERTS,
                new HashSet<>()).contains(alertKey);
    }

    public static void markAlertNotified(Context context, String alertKey) {
        SharedPreferences preferences = preferences(context);
        Set<String> notified = new HashSet<>(preferences.getStringSet(
                KEY_NOTIFIED_ALERTS,
                new HashSet<>()));
        notified.add(alertKey);
        preferences.edit().putStringSet(KEY_NOTIFIED_ALERTS, notified).apply();
    }

    private static SharedPreferences preferences(Context context) {
        return context.getApplicationContext().getSharedPreferences(
                PREFERENCES,
                Context.MODE_PRIVATE);
    }
}

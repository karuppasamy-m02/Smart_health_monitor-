package com.mrk.healthmonitor;

import android.content.Context;

import com.mrk.healthmonitor.data.HealthRecord;

import java.util.ArrayList;
import java.util.List;

public final class AlertEvaluator {
    private static final long STALE_AFTER_MILLIS = 4L * 60L * 60L * 1_000L;

    private AlertEvaluator() {
    }

    public static List<HealthAlert> evaluate(Context context, HealthRecord record, long now) {
        List<HealthAlert> alerts = new ArrayList<>();
        if (record == null || record.getTimestampMillis() == null) {
            alerts.add(new HealthAlert(
                    "No reading available",
                    "No data",
                    "A timestamped record is not available.",
                    "Check the data source.",
                    now,
                    HealthAlert.Severity.SYSTEM));
            return alerts;
        }

        long timestamp = record.getTimestampMillis();
        if (now - timestamp > STALE_AFTER_MILLIS) {
            alerts.add(new HealthAlert(
                    "Outdated reading",
                    "Last reading " + formatAge(now - timestamp),
                    "The latest reading is older than four hours.",
                    "Refresh the data source.",
                    timestamp,
                    HealthAlert.Severity.ATTENTION));
        }

        Double heartRate = record.getHeartRate();
        int maxHeartRate = AppPreferences.getMaxHeartRate(context);
        if (heartRate != null && heartRate > maxHeartRate) {
            alerts.add(new HealthAlert(
                    "Heart-rate threshold exceeded",
                    Math.round(heartRate) + " bpm",
                    "Above your configured limit of " + maxHeartRate + " bpm.",
                    "Review your configured limit. This app does not provide a diagnosis.",
                    timestamp,
                    HealthAlert.Severity.WARNING));
        }

        Double spo2 = record.getSpo2();
        int minSpo2 = AppPreferences.getMinSpo2(context);
        if (spo2 != null && spo2 < minSpo2) {
            alerts.add(new HealthAlert(
                    "Blood oxygen threshold crossed",
                    Math.round(spo2) + "%",
                    "Below your configured limit of " + minSpo2 + "%.",
                    "Review the reading and your configured limit.",
                    timestamp,
                    HealthAlert.Severity.WARNING));
        }
        return alerts;
    }

    private static String formatAge(long ageMillis) {
        long hours = ageMillis / (60L * 60L * 1_000L);
        return hours < 1 ? "less than an hour ago" : hours + "h ago";
    }
}

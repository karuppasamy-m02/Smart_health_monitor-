package com.mrk.healthmonitor;

import android.content.Context;

import com.mrk.healthmonitor.data.HealthRecord;
import com.mrk.healthmonitor.data.HealthRecordStore;

import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

public final class DemoDataRepository {
    private static final int RECORD_COUNT = 180;
    private static final long SAMPLE_INTERVAL_MILLIS = 4L * 60L * 60L * 1_000L;

    private DemoDataRepository() {
    }

    public static void seedIfEmpty(Context context, HealthRecordStore store) {
        if (!AppPreferences.isDemoModeEnabled(context) || store.getRecordCount() > 0) {
            return;
        }

        long now = System.currentTimeMillis();
        List<HealthRecord> records = new ArrayList<>(RECORD_COUNT);
        for (int index = 0; index < RECORD_COUNT; index++) {
            long timestamp = now - (RECORD_COUNT - index - 1L) * SAMPLE_INTERVAL_MILLIS;
            double heartRate = 62 + (index * 7 % 27);
            if (index == RECORD_COUNT - 9) {
                heartRate = 112;
            }
            double spo2 = 95 + (index % 5);
            double systolic = 108 + (index * 3 % 24);
            double diastolic = 66 + (index * 5 % 17);
            double temperature = 36.3 + (index % 8) * 0.1;
            double pulseRate = heartRate + (index % 3);

            String json = String.format(
                    Locale.US,
                    "{\"userId\":\"demo-user\",\"deviceId\":\"demo-watch\","
                            + "\"timestamp\":%d,\"heartRate\":%.1f,\"pulseRate\":%.1f,"
                            + "\"spo2\":%.1f,\"systolicBP\":%.1f,\"diastolicBP\":%.1f,"
                            + "\"temperature\":%.1f,\"source\":\"DEMO\"}",
                    timestamp,
                    heartRate,
                    pulseRate,
                    spo2,
                    systolic,
                    diastolic,
                    temperature);

            records.add(new HealthRecord(
                    null,
                    "demo-user",
                    "demo-watch",
                    timestamp,
                    heartRate,
                    pulseRate,
                    spo2,
                    systolic,
                    diastolic,
                    temperature,
                    "demo",
                    json));
        }
        store.insertRecords(records);
    }
}

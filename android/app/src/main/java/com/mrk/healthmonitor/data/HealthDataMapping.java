package com.mrk.healthmonitor.data;

import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.Map;

public final class HealthDataMapping {
    public static final String USER_ID = "userId";
    public static final String DEVICE_ID = "deviceId";
    public static final String TIMESTAMP = "timestamp";
    public static final String HEART_RATE = "heartRate";
    public static final String PULSE_RATE = "pulseRate";
    public static final String SPO2 = "spo2";
    public static final String SYSTOLIC_BP = "systolicBP";
    public static final String DIASTOLIC_BP = "diastolicBP";
    public static final String TEMPERATURE = "temperature";

    private final String responsePath;
    private final String recordPath;
    private final Map<String, String> fieldPaths;

    public HealthDataMapping(
            String responsePath,
            String recordPath,
            Map<String, String> fieldPaths) {
        this.responsePath = responsePath == null ? "" : responsePath.trim();
        this.recordPath = recordPath == null ? "" : recordPath.trim();
        this.fieldPaths = Collections.unmodifiableMap(new LinkedHashMap<>(fieldPaths));
    }

    public static HealthDataMapping defaults() {
        Map<String, String> paths = new LinkedHashMap<>();
        paths.put(USER_ID, "userId");
        paths.put(DEVICE_ID, "deviceId");
        paths.put(TIMESTAMP, "timestamp");
        paths.put(HEART_RATE, "heartRate");
        paths.put(PULSE_RATE, "pulseRate");
        paths.put(SPO2, "spo2");
        paths.put(SYSTOLIC_BP, "systolicBP");
        paths.put(DIASTOLIC_BP, "diastolicBP");
        paths.put(TEMPERATURE, "temperature");
        return new HealthDataMapping("", "", paths);
    }

    public String getResponsePath() {
        return responsePath;
    }

    public String getRecordPath() {
        return recordPath;
    }

    public String getFieldPath(String field) {
        return fieldPaths.get(field);
    }

    public Map<String, String> getFieldPaths() {
        return fieldPaths;
    }
}

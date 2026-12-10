package com.mrk.healthmonitor.data;

public final class HealthRecord {
    private final Long id;
    private final String userId;
    private final String deviceId;
    private final Long timestampMillis;
    private final Double heartRate;
    private final Double pulseRate;
    private final Double spo2;
    private final Double systolicBp;
    private final Double diastolicBp;
    private final Double temperature;
    private final String source;
    private final String rawJson;

    public HealthRecord(
            Long id,
            String userId,
            String deviceId,
            Long timestampMillis,
            Double heartRate,
            Double pulseRate,
            Double spo2,
            Double systolicBp,
            Double diastolicBp,
            Double temperature,
            String source,
            String rawJson) {
        this.id = id;
        this.userId = userId;
        this.deviceId = deviceId;
        this.timestampMillis = timestampMillis;
        this.heartRate = heartRate;
        this.pulseRate = pulseRate;
        this.spo2 = spo2;
        this.systolicBp = systolicBp;
        this.diastolicBp = diastolicBp;
        this.temperature = temperature;
        this.source = source;
        this.rawJson = rawJson;
    }

    public Long getId() {
        return id;
    }

    public String getUserId() {
        return userId;
    }

    public String getDeviceId() {
        return deviceId;
    }

    public Long getTimestampMillis() {
        return timestampMillis;
    }

    public Double getHeartRate() {
        return heartRate;
    }

    public Double getPulseRate() {
        return pulseRate;
    }

    public Double getSpo2() {
        return spo2;
    }

    public Double getSystolicBp() {
        return systolicBp;
    }

    public Double getDiastolicBp() {
        return diastolicBp;
    }

    public Double getTemperature() {
        return temperature;
    }

    public String getSource() {
        return source;
    }

    public String getRawJson() {
        return rawJson;
    }
}

package com.mrk.healthmonitor;

public final class HealthAlert {
    public enum Severity {
        ATTENTION,
        WARNING,
        CRITICAL,
        SYSTEM
    }

    private final String title;
    private final String value;
    private final String reason;
    private final String nextStep;
    private final long timestamp;
    private final Severity severity;

    public HealthAlert(
            String title,
            String value,
            String reason,
            String nextStep,
            long timestamp,
            Severity severity) {
        this.title = title;
        this.value = value;
        this.reason = reason;
        this.nextStep = nextStep;
        this.timestamp = timestamp;
        this.severity = severity;
    }

    public String getTitle() {
        return title;
    }

    public String getValue() {
        return value;
    }

    public String getReason() {
        return reason;
    }

    public String getNextStep() {
        return nextStep;
    }

    public long getTimestamp() {
        return timestamp;
    }

    public Severity getSeverity() {
        return severity;
    }
}

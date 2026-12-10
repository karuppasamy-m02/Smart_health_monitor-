package com.mrk.healthmonitor.data;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertThrows;

import org.junit.Test;

import java.util.LinkedHashMap;
import java.util.Map;

public final class HealthRecordMapperTest {
    private final HealthRecordMapper mapper = new HealthRecordMapper();

    @Test
    public void mapsNestedValuesAndIsoTimestamp() throws Exception {
        Map<String, String> paths = new LinkedHashMap<>();
        paths.put(HealthDataMapping.USER_ID, "owner.id");
        paths.put(HealthDataMapping.DEVICE_ID, "device.id");
        paths.put(HealthDataMapping.TIMESTAMP, "recorded_at");
        paths.put(HealthDataMapping.HEART_RATE, "vitals.heart_rate");
        paths.put(HealthDataMapping.SPO2, "vitals.oxygen");
        HealthDataMapping mapping = new HealthDataMapping("$.data.records", "", paths);

        HealthRecord record = mapper.parseResponse(
                "{\"data\":{\"records\":[{\"owner\":{\"id\":\"u-7\"},"
                        + "\"device\":{\"id\":\"watch-2\"},"
                        + "\"recorded_at\":\"2025-02-03T04:05:06Z\","
                        + "\"vitals\":{\"heart_rate\":\"72\",\"oxygen\":98}}]}}",
                mapping).get(0);

        assertEquals("u-7", record.getUserId());
        assertEquals("watch-2", record.getDeviceId());
        assertEquals(1_738_555_506_000L, (long) record.getTimestampMillis());
        assertEquals(72.0, record.getHeartRate(), 0.0);
        assertEquals(98.0, record.getSpo2(), 0.0);
        assertNull(record.getPulseRate());
        assertEquals("cloud", record.getSource());
    }

    @Test
    public void supportsUnixSecondsAndArrayIndexes() throws Exception {
        Map<String, String> paths = new LinkedHashMap<>();
        paths.put(HealthDataMapping.TIMESTAMP, "times[0]");
        paths.put(HealthDataMapping.HEART_RATE, "measurements[0].value");
        HealthDataMapping mapping = new HealthDataMapping("", "", paths);

        HealthRecord record = mapper.parseResponse(
                "{\"times\":[1700000000],\"measurements\":[{\"value\":67}]}",
                mapping).get(0);

        assertEquals(1_700_000_000_000L, (long) record.getTimestampMillis());
        assertEquals(67.0, record.getHeartRate(), 0.0);
    }

    @Test
    public void preservesMissingFieldsAsNull() throws Exception {
        HealthRecord record = mapper.parseResponse("{}", HealthDataMapping.defaults()).get(0);

        assertNull(record.getTimestampMillis());
        assertNull(record.getHeartRate());
        assertNull(record.getDeviceId());
    }

    @Test
    public void rejectsMalformedJsonAndInvalidMappedNumbers() {
        assertThrows(
                HealthRecordMapper.MappingException.class,
                () -> mapper.parseResponse("{not-json", HealthDataMapping.defaults()));

        Map<String, String> paths = new LinkedHashMap<>();
        paths.put(HealthDataMapping.HEART_RATE, "rate");
        assertThrows(
                HealthRecordMapper.MappingException.class,
                () -> mapper.parseResponse("{\"rate\":\"high\"}", new HealthDataMapping("", "", paths)));
    }
}

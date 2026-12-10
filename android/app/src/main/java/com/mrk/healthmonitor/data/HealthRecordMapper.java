package com.mrk.healthmonitor.data;

import com.google.gson.Gson;
import com.google.gson.JsonArray;
import com.google.gson.JsonElement;
import com.google.gson.JsonObject;
import com.google.gson.JsonParseException;
import com.google.gson.JsonParser;
import com.google.gson.JsonPrimitive;

import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.time.format.DateTimeParseException;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public final class HealthRecordMapper {
    private static final Pattern PATH_SEGMENT =
            Pattern.compile("^([^\\[\\]]+)?(?:\\[(\\d+)\\])?$");
    private static final long UNIX_MILLIS_THRESHOLD = 100_000_000_000L;

    private final Gson gson = new Gson();

    public List<HealthRecord> parseResponse(String json, HealthDataMapping mapping)
            throws MappingException {
        if (json == null || json.trim().isEmpty()) {
            throw new MappingException("The response is empty.");
        }
        if (mapping == null) {
            throw new MappingException("A data mapping is required.");
        }

        final JsonElement response;
        try {
            response = JsonParser.parseString(json);
        } catch (JsonParseException exception) {
            throw new MappingException("The response is not valid JSON.", exception);
        }

        JsonElement selected = resolvePath(response, mapping.getResponsePath());
        if (selected == null || selected.isJsonNull()) {
            throw new MappingException("The configured response path was not found.");
        }

        List<JsonElement> recordElements = new ArrayList<>();
        if (selected.isJsonArray()) {
            JsonArray array = selected.getAsJsonArray();
            for (JsonElement element : array) {
                if (!element.isJsonObject()) {
                    throw new MappingException("Each record must be a JSON object.");
                }
                recordElements.add(element);
            }
        } else if (selected.isJsonObject()) {
            recordElements.add(selected);
        } else {
            throw new MappingException("The configured response path must select an object or array.");
        }

        List<HealthRecord> records = new ArrayList<>(recordElements.size());
        for (JsonElement element : recordElements) {
            records.add(parseRecord(element, mapping));
        }
        return records;
    }

    private HealthRecord parseRecord(JsonElement record, HealthDataMapping mapping)
            throws MappingException {
        JsonElement root = resolvePath(record, mapping.getRecordPath());
        if (root == null || !root.isJsonObject()) {
            throw new MappingException("The configured record path must select a JSON object.");
        }

        Long timestamp = readTimestamp(root, mapping);
        return new HealthRecord(
                null,
                readString(root, mapping, HealthDataMapping.USER_ID),
                readString(root, mapping, HealthDataMapping.DEVICE_ID),
                timestamp,
                readNumber(root, mapping, HealthDataMapping.HEART_RATE),
                readNumber(root, mapping, HealthDataMapping.PULSE_RATE),
                readNumber(root, mapping, HealthDataMapping.SPO2),
                readNumber(root, mapping, HealthDataMapping.SYSTOLIC_BP),
                readNumber(root, mapping, HealthDataMapping.DIASTOLIC_BP),
                readNumber(root, mapping, HealthDataMapping.TEMPERATURE),
                "cloud",
                gson.toJson(record));
    }

    private String readString(JsonElement root, HealthDataMapping mapping, String field)
            throws MappingException {
        JsonElement value = readValue(root, mapping, field);
        if (value == null || value.isJsonNull()) {
            return null;
        }
        if (!value.isJsonPrimitive()) {
            throw new MappingException("Mapped field '" + field + "' must be a string or number.");
        }
        return value.getAsString();
    }

    private Double readNumber(JsonElement root, HealthDataMapping mapping, String field)
            throws MappingException {
        JsonElement value = readValue(root, mapping, field);
        if (value == null || value.isJsonNull()) {
            return null;
        }
        if (!value.isJsonPrimitive()) {
            throw new MappingException("Mapped field '" + field + "' must be numeric.");
        }

        JsonPrimitive primitive = value.getAsJsonPrimitive();
        if (!primitive.isNumber() && !primitive.isString()) {
            throw new MappingException("Mapped field '" + field + "' must be numeric.");
        }
        try {
            double number = Double.parseDouble(primitive.getAsString());
            if (Double.isFinite(number)) {
                return number;
            }
        } catch (NumberFormatException ignored) {
            throw new MappingException("Mapped field '" + field + "' is not a valid number.");
        }
        throw new MappingException("Mapped field '" + field + "' is not a finite number.");
    }

    private Long readTimestamp(JsonElement root, HealthDataMapping mapping)
            throws MappingException {
        JsonElement value = readValue(root, mapping, HealthDataMapping.TIMESTAMP);
        if (value == null || value.isJsonNull()) {
            return null;
        }
        if (!value.isJsonPrimitive()) {
            throw new MappingException("Mapped field 'timestamp' must be a date or Unix timestamp.");
        }

        String text = value.getAsString().trim();
        try {
            long numeric = Long.parseLong(text);
            return numeric > -UNIX_MILLIS_THRESHOLD && numeric < UNIX_MILLIS_THRESHOLD
                    ? Math.multiplyExact(numeric, 1_000L)
                    : numeric;
        } catch (NumberFormatException ignored) {
            return parseDateTime(text);
        } catch (ArithmeticException exception) {
            throw new MappingException("Mapped field 'timestamp' is outside the supported range.", exception);
        }
    }

    private Long parseDateTime(String value) throws MappingException {
        try {
            return Instant.parse(value).toEpochMilli();
        } catch (DateTimeParseException ignored) {
            try {
                return OffsetDateTime.parse(value).toInstant().toEpochMilli();
            } catch (DateTimeParseException ignoredOffset) {
                try {
                    return LocalDateTime.parse(value).toInstant(ZoneOffset.UTC).toEpochMilli();
                } catch (DateTimeParseException ignoredLocal) {
                    try {
                        return LocalDate.parse(value).atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli();
                    } catch (DateTimeParseException exception) {
                        throw new MappingException(
                                "Mapped field 'timestamp' is not a supported ISO date or Unix timestamp.",
                                exception);
                    }
                }
            }
        }
    }

    private JsonElement readValue(JsonElement root, HealthDataMapping mapping, String field)
            throws MappingException {
        String path = mapping.getFieldPath(field);
        return path == null || path.trim().isEmpty() ? null : resolvePath(root, path);
    }

    private JsonElement resolvePath(JsonElement start, String path) throws MappingException {
        if (path == null || path.trim().isEmpty() || "$".equals(path.trim())) {
            return start;
        }

        String normalized = path.trim();
        if (normalized.startsWith("$.")) {
            normalized = normalized.substring(2);
        }

        JsonElement current = start;
        for (String segment : normalized.split("\\.")) {
            Matcher matcher = PATH_SEGMENT.matcher(segment);
            if (!matcher.matches() || (matcher.group(1) == null && matcher.group(2) == null)) {
                throw new MappingException("Invalid JSON path: " + path);
            }

            String key = matcher.group(1);
            if (key != null) {
                if (current == null || !current.isJsonObject()) {
                    return null;
                }
                JsonObject object = current.getAsJsonObject();
                current = object.get(key);
            }

            String indexText = matcher.group(2);
            if (indexText != null) {
                if (current == null || !current.isJsonArray()) {
                    return null;
                }
                JsonArray array = current.getAsJsonArray();
                int index = Integer.parseInt(indexText);
                if (index >= array.size()) {
                    return null;
                }
                current = array.get(index);
            }
        }
        return current;
    }

    public static final class MappingException extends Exception {
        private static final long serialVersionUID = 1L;

        public MappingException(String message) {
            super(message);
        }

        public MappingException(String message, Throwable cause) {
            super(message, cause);
        }
    }
}

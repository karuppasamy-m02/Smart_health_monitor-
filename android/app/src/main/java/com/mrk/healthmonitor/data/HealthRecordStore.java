package com.mrk.healthmonitor.data;

import android.content.ContentValues;
import android.database.Cursor;
import android.database.sqlite.SQLiteDatabase;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.Objects;

public final class HealthRecordStore {
    private static final int MAX_PAGE_SIZE = 500;
    private static final String[] RECORD_COLUMNS = {
            "id", "user_id", "device_id", "recorded_at", "heart_rate", "pulse_rate",
            "spo2", "systolic_bp", "diastolic_bp", "temperature", "source", "raw_json"
    };

    private final HealthDatabase databaseHelper;

    public HealthRecordStore(HealthDatabase databaseHelper) {
        this.databaseHelper = Objects.requireNonNull(databaseHelper, "databaseHelper");
    }

    public int insertRecords(List<HealthRecord> records) {
        Objects.requireNonNull(records, "records");
        if (records.isEmpty()) {
            return 0;
        }

        SQLiteDatabase database = databaseHelper.getWritableDatabase();
        int inserted = 0;
        database.beginTransaction();
        try {
            for (HealthRecord record : records) {
                Objects.requireNonNull(record, "record");
                long rowId = database.insertWithOnConflict(
                        HealthDatabase.TABLE_HEALTH_RECORDS,
                        null,
                        toContentValues(record),
                        SQLiteDatabase.CONFLICT_IGNORE);
                if (rowId != -1) {
                    inserted++;
                }
            }
            database.setTransactionSuccessful();
            return inserted;
        } finally {
            database.endTransaction();
        }
    }

    public List<HealthRecord> queryRecords(
            Long startInclusive,
            Long endExclusive,
            String deviceId,
            String userId,
            String searchText,
            int limit,
            int offset) {
        if (limit < 1 || limit > MAX_PAGE_SIZE) {
            throw new IllegalArgumentException("limit must be between 1 and " + MAX_PAGE_SIZE + ".");
        }
        if (offset < 0) {
            throw new IllegalArgumentException("offset cannot be negative.");
        }

        StringBuilder selection = new StringBuilder();
        List<String> selectionArgs = new ArrayList<>();
        addCondition(selection, selectionArgs, "recorded_at >= ?", startInclusive);
        addCondition(selection, selectionArgs, "recorded_at < ?", endExclusive);
        addCondition(selection, selectionArgs, "device_id = ?", deviceId);
        addCondition(selection, selectionArgs, "user_id = ?", userId);

        if (searchText != null && !searchText.trim().isEmpty()) {
            appendAnd(selection);
            selection.append("(COALESCE(raw_json, '') LIKE ? OR COALESCE(device_id, '') LIKE ? "
                    + "OR COALESCE(user_id, '') LIKE ?)");
            String search = "%" + searchText.trim() + "%";
            selectionArgs.add(search);
            selectionArgs.add(search);
            selectionArgs.add(search);
        }

        List<HealthRecord> records = new ArrayList<>();
        try (Cursor cursor = databaseHelper.getReadableDatabase().query(
                HealthDatabase.TABLE_HEALTH_RECORDS,
                RECORD_COLUMNS,
                selection.length() == 0 ? null : selection.toString(),
                selectionArgs.toArray(new String[0]),
                null,
                null,
                "recorded_at DESC, id DESC",
                limit + " OFFSET " + offset)) {
            while (cursor.moveToNext()) {
                records.add(fromCursor(cursor));
            }
        }
        return records;
    }

    public long getRecordCount() {
        try (Cursor cursor = databaseHelper.getReadableDatabase().rawQuery(
                "SELECT COUNT(*) FROM " + HealthDatabase.TABLE_HEALTH_RECORDS,
                null)) {
            return cursor.moveToFirst() ? cursor.getLong(0) : 0L;
        }
    }

    private static void addCondition(
            StringBuilder selection,
            List<String> selectionArgs,
            String condition,
            Object value) {
        if (value == null || (value instanceof String && ((String) value).trim().isEmpty())) {
            return;
        }
        appendAnd(selection);
        selection.append(condition);
        selectionArgs.add(String.valueOf(value));
    }

    private static void appendAnd(StringBuilder selection) {
        if (selection.length() > 0) {
            selection.append(" AND ");
        }
    }

    private static ContentValues toContentValues(HealthRecord record) {
        ContentValues values = new ContentValues();
        values.put("record_hash", createRecordHash(record));
        putNullable(values, "user_id", record.getUserId());
        putNullable(values, "device_id", record.getDeviceId());
        putNullable(values, "recorded_at", record.getTimestampMillis());
        putNullable(values, "heart_rate", record.getHeartRate());
        putNullable(values, "pulse_rate", record.getPulseRate());
        putNullable(values, "spo2", record.getSpo2());
        putNullable(values, "systolic_bp", record.getSystolicBp());
        putNullable(values, "diastolic_bp", record.getDiastolicBp());
        putNullable(values, "temperature", record.getTemperature());
        values.put("source", record.getSource() == null ? "unknown" : record.getSource());
        putNullable(values, "raw_json", record.getRawJson());
        values.put("cached_at", System.currentTimeMillis());
        return values;
    }

    private static void putNullable(ContentValues values, String key, String value) {
        if (value == null) {
            values.putNull(key);
        } else {
            values.put(key, value);
        }
    }

    private static void putNullable(ContentValues values, String key, Long value) {
        if (value == null) {
            values.putNull(key);
        } else {
            values.put(key, value);
        }
    }

    private static void putNullable(ContentValues values, String key, Double value) {
        if (value == null) {
            values.putNull(key);
        } else {
            values.put(key, value);
        }
    }

    private static String createRecordHash(HealthRecord record) {
        String normalized = String.join(
                "\u001f",
                value(record.getUserId()),
                value(record.getDeviceId()),
                value(record.getTimestampMillis()),
                value(record.getHeartRate()),
                value(record.getPulseRate()),
                value(record.getSpo2()),
                value(record.getSystolicBp()),
                value(record.getDiastolicBp()),
                value(record.getTemperature()));
        try {
            byte[] digest = MessageDigest.getInstance("SHA-256")
                    .digest(normalized.getBytes(StandardCharsets.UTF_8));
            StringBuilder hash = new StringBuilder(digest.length * 2);
            for (byte item : digest) {
                hash.append(String.format(Locale.ROOT, "%02x", item & 0xff));
            }
            return hash.toString();
        } catch (NoSuchAlgorithmException exception) {
            throw new IllegalStateException("SHA-256 is unavailable.", exception);
        }
    }

    private static String value(Object value) {
        return value == null ? "<null>" : value.toString();
    }

    private static HealthRecord fromCursor(Cursor cursor) {
        return new HealthRecord(
                cursor.getLong(cursor.getColumnIndexOrThrow("id")),
                getString(cursor, "user_id"),
                getString(cursor, "device_id"),
                getLong(cursor, "recorded_at"),
                getDouble(cursor, "heart_rate"),
                getDouble(cursor, "pulse_rate"),
                getDouble(cursor, "spo2"),
                getDouble(cursor, "systolic_bp"),
                getDouble(cursor, "diastolic_bp"),
                getDouble(cursor, "temperature"),
                cursor.getString(cursor.getColumnIndexOrThrow("source")),
                getString(cursor, "raw_json"));
    }

    private static String getString(Cursor cursor, String column) {
        int index = cursor.getColumnIndexOrThrow(column);
        return cursor.isNull(index) ? null : cursor.getString(index);
    }

    private static Long getLong(Cursor cursor, String column) {
        int index = cursor.getColumnIndexOrThrow(column);
        return cursor.isNull(index) ? null : cursor.getLong(index);
    }

    private static Double getDouble(Cursor cursor, String column) {
        int index = cursor.getColumnIndexOrThrow(column);
        return cursor.isNull(index) ? null : cursor.getDouble(index);
    }
}

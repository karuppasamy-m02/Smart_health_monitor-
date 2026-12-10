package com.mrk.healthmonitor.data;

import android.content.Context;
import android.database.sqlite.SQLiteDatabase;
import android.database.sqlite.SQLiteOpenHelper;

public final class HealthDatabase extends SQLiteOpenHelper {
    public static final String DATABASE_NAME = "health_monitor.db";
    public static final int DATABASE_VERSION = 1;

    static final String TABLE_HEALTH_RECORDS = "health_records";

    public HealthDatabase(Context context) {
        super(context.getApplicationContext(), DATABASE_NAME, null, DATABASE_VERSION);
    }

    @Override
    public void onConfigure(SQLiteDatabase database) {
        super.onConfigure(database);
        database.setForeignKeyConstraintsEnabled(true);
    }

    @Override
    public void onCreate(SQLiteDatabase database) {
        database.execSQL(
                "CREATE TABLE health_records ("
                        + "id INTEGER PRIMARY KEY AUTOINCREMENT,"
                        + "record_hash TEXT NOT NULL UNIQUE,"
                        + "user_id TEXT,"
                        + "device_id TEXT,"
                        + "recorded_at INTEGER,"
                        + "heart_rate REAL,"
                        + "pulse_rate REAL,"
                        + "spo2 REAL,"
                        + "systolic_bp REAL,"
                        + "diastolic_bp REAL,"
                        + "temperature REAL,"
                        + "source TEXT NOT NULL,"
                        + "raw_json TEXT,"
                        + "cached_at INTEGER NOT NULL"
                        + ")");
        database.execSQL("CREATE INDEX health_records_timestamp_idx ON health_records(recorded_at)");
        database.execSQL("CREATE INDEX health_records_device_idx ON health_records(device_id)");
        database.execSQL("CREATE INDEX health_records_user_idx ON health_records(user_id)");

        database.execSQL(
                "CREATE TABLE sync_history ("
                        + "id INTEGER PRIMARY KEY AUTOINCREMENT,"
                        + "profile_id TEXT,"
                        + "started_at INTEGER NOT NULL,"
                        + "finished_at INTEGER,"
                        + "status TEXT NOT NULL,"
                        + "records_received INTEGER NOT NULL DEFAULT 0,"
                        + "records_inserted INTEGER NOT NULL DEFAULT 0,"
                        + "error_message TEXT"
                        + ")");
        database.execSQL(
                "CREATE TABLE cloud_profiles ("
                        + "id TEXT PRIMARY KEY,"
                        + "profile_name TEXT NOT NULL,"
                        + "provider TEXT NOT NULL,"
                        + "base_url TEXT NOT NULL,"
                        + "endpoint_path TEXT,"
                        + "http_method TEXT NOT NULL,"
                        + "auth_type TEXT NOT NULL,"
                        + "encrypted_secrets BLOB,"
                        + "request_config TEXT,"
                        + "created_at INTEGER NOT NULL,"
                        + "updated_at INTEGER NOT NULL"
                        + ")");
        database.execSQL(
                "CREATE TABLE data_mappings ("
                        + "id TEXT PRIMARY KEY,"
                        + "profile_id TEXT,"
                        + "mapping_json TEXT NOT NULL,"
                        + "sample_json TEXT,"
                        + "updated_at INTEGER NOT NULL,"
                        + "FOREIGN KEY(profile_id) REFERENCES cloud_profiles(id) ON DELETE CASCADE"
                        + ")");
    }

    @Override
    public void onUpgrade(SQLiteDatabase database, int oldVersion, int newVersion) {
    }
}

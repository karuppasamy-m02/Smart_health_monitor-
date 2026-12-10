package com.mrk.healthmonitor;

import android.app.Application;

import androidx.appcompat.app.AppCompatDelegate;

import com.mrk.healthmonitor.data.HealthDatabase;
import com.mrk.healthmonitor.data.HealthRecordStore;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

public final class HealthMonitorApplication extends Application {
    private ExecutorService ioExecutor;
    private HealthDatabase database;
    private HealthRecordStore recordStore;

    @Override
    public void onCreate() {
        super.onCreate();
        ioExecutor = Executors.newFixedThreadPool(2);
        database = new HealthDatabase(this);
        recordStore = new HealthRecordStore(database);
        applySavedTheme();
    }

    public ExecutorService getIoExecutor() {
        return ioExecutor;
    }

    public HealthRecordStore getRecordStore() {
        return recordStore;
    }

    private void applySavedTheme() {
        String theme = AppPreferences.getTheme(this);
        if ("light".equals(theme)) {
            AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_NO);
        } else if ("system".equals(theme)) {
            AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_FOLLOW_SYSTEM);
        } else {
            AppCompatDelegate.setDefaultNightMode(AppCompatDelegate.MODE_NIGHT_YES);
        }
    }
}

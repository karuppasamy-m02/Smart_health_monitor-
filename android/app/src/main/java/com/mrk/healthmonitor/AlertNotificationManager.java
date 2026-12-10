package com.mrk.healthmonitor;

import android.Manifest;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;

import androidx.core.app.NotificationCompat;
import androidx.core.app.NotificationManagerCompat;
import androidx.core.content.ContextCompat;

import java.util.List;

public final class AlertNotificationManager {
    private static final String CHANNEL_ID = "health_alerts";
    private static final String CHANNEL_NAME = "Health alerts";

    private AlertNotificationManager() {
    }

    public static void notifyOnce(Context context, List<HealthAlert> alerts) {
        if (!AppPreferences.areNotificationsEnabled(context)
                || !hasNotificationPermission(context)) {
            return;
        }

        createChannel(context);
        for (HealthAlert alert : alerts) {
            String alertKey = key(alert);
            if (AppPreferences.isAlertAcknowledged(context, alertKey)
                    || AppPreferences.wasAlertNotified(context, alertKey)) {
                continue;
            }
            int notificationId = alertKey.hashCode();
            NotificationCompat.Builder notification = new NotificationCompat.Builder(context, CHANNEL_ID)
                    .setSmallIcon(R.mipmap.ic_launcher)
                    .setContentTitle("Health Monitor alert")
                    .setContentText(alert.getTitle() + " needs review.")
                    .setStyle(new NotificationCompat.BigTextStyle()
                            .bigText(alert.getTitle() + ". " + alert.getReason()))
                    .setPriority(NotificationCompat.PRIORITY_DEFAULT)
                    .setAutoCancel(true);
            NotificationManagerCompat.from(context).notify(notificationId, notification.build());
            AppPreferences.markAlertNotified(context, alertKey);
        }
    }

    public static String key(HealthAlert alert) {
        return alert.getTitle() + ":" + alert.getTimestamp();
    }

    private static boolean hasNotificationPermission(Context context) {
        return Build.VERSION.SDK_INT < 33
                || ContextCompat.checkSelfPermission(
                        context,
                        Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED;
    }

    private static void createChannel(Context context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return;
        }
        NotificationManager manager = context.getSystemService(NotificationManager.class);
        if (manager.getNotificationChannel(CHANNEL_ID) != null) {
            return;
        }
        NotificationChannel channel = new NotificationChannel(
                CHANNEL_ID,
                CHANNEL_NAME,
                NotificationManager.IMPORTANCE_DEFAULT);
        channel.setDescription("General app alerts based on your configured thresholds.");
        channel.enableVibration(true);
        manager.createNotificationChannel(channel);
    }
}

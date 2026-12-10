package com.mrk.healthmonitor;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.ScrollView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;

import com.mrk.healthmonitor.data.HealthRecord;

import java.util.ArrayList;
import java.util.List;

public final class WarningCenterFragment extends Fragment {
    private boolean showAcknowledged;
    private LinearLayout alertList;

    @Nullable
    @Override
    public View onCreateView(
            @NonNull LayoutInflater inflater,
            @Nullable ViewGroup container,
            @Nullable Bundle savedInstanceState) {
        ScrollView scroll = ScreenUi.scroll(requireContext());
        LinearLayout content = (LinearLayout) scroll.getChildAt(0);
        ScreenUi.addTitle(requireContext(), content, "Warning Center", "Configured reading limits and app status.");
        content.addView(ScreenUi.text(
                requireContext(),
                "Thresholds are personal app settings, not medical limits or a diagnosis.",
                13,
                R.color.text_secondary,
                false));
        content.addView(ScreenUi.button(requireContext(), "Show acknowledged", view -> {
            showAcknowledged = !showAcknowledged;
            ((android.widget.Button) view).setText(
                    showAcknowledged ? "Show active alerts" : "Show acknowledged");
            loadAlerts();
        }));
        alertList = ScreenUi.column(requireContext());
        alertList.setPadding(0, ScreenUi.dp(requireContext(), 12), 0, 0);
        content.addView(alertList);
        loadAlerts();
        return scroll;
    }

    private void loadAlerts() {
        if (!isAdded() || alertList == null) {
            return;
        }
        HealthMonitorApplication application =
                (HealthMonitorApplication) requireActivity().getApplication();
        android.content.Context appContext = requireContext().getApplicationContext();
        boolean demoEnabled = AppPreferences.isDemoModeEnabled(appContext);
        application.getIoExecutor().execute(() -> {
            List<HealthRecord> records = application.getRecordStore().queryRecords(
                    null, null, null, null, null, 500, 0);
            HealthRecord latest = null;
            for (HealthRecord record : records) {
                if (demoEnabled || !"demo".equals(record.getSource())) {
                    latest = record;
                    break;
                }
            }
            List<HealthAlert> alerts = latest == null
                    ? AlertEvaluator.evaluate(appContext, null, System.currentTimeMillis())
                    : AlertEvaluator.evaluate(appContext, latest, System.currentTimeMillis());
            AlertNotificationManager.notifyOnce(appContext, alerts);
            List<HealthAlert> visible = new ArrayList<>();
            for (HealthAlert alert : alerts) {
                boolean acknowledged = AppPreferences.isAlertAcknowledged(
                        appContext, AlertNotificationManager.key(alert));
                if (showAcknowledged == acknowledged) {
                    visible.add(alert);
                }
            }
            if (isAdded()) {
                requireActivity().runOnUiThread(() -> renderAlerts(visible));
            }
        });
    }

    private void renderAlerts(List<HealthAlert> alerts) {
        if (!isAdded() || alertList == null) {
            return;
        }
        alertList.removeAllViews();
        if (alerts.isEmpty()) {
            alertList.addView(ScreenUi.emptyState(
                    requireContext(),
                    showAcknowledged ? "No acknowledged alerts" : "No active warnings",
                    "New alerts appear when a reading crosses your configured thresholds."));
        }
        for (HealthAlert alert : alerts) {
            LinearLayout card = ScreenUi.card(requireContext(), alertList);
            int color = alert.getSeverity() == HealthAlert.Severity.CRITICAL
                    ? R.color.brand_critical
                    : alert.getSeverity() == HealthAlert.Severity.ATTENTION
                    ? R.color.brand_warning
                    : R.color.brand_heart;
            card.addView(ScreenUi.text(
                    requireContext(), alert.getTitle(), 16, color, true));
            card.addView(ScreenUi.text(
                    requireContext(), alert.getValue(), 20, R.color.text_primary, true));
            card.addView(ScreenUi.text(
                    requireContext(),
                    alert.getReason() + "\n" + alert.getNextStep(),
                    13,
                    R.color.text_secondary,
                    false));
            card.addView(ScreenUi.text(
                    requireContext(),
                    ScreenUi.formatTimestamp(alert.getTimestamp()),
                    12,
                    R.color.text_secondary,
                    false));
            String key = AlertNotificationManager.key(alert);
            boolean acknowledged = AppPreferences.isAlertAcknowledged(requireContext(), key);
            card.addView(ScreenUi.button(
                    requireContext(),
                    acknowledged ? "Acknowledged" : "Acknowledge",
                    view -> {
                        if (!acknowledged) {
                            AppPreferences.acknowledgeAlert(requireContext(), key);
                            loadAlerts();
                        }
                    }));
        }
        if (!showAcknowledged) {
            LinearLayout cloudCard = ScreenUi.card(requireContext(), alertList);
            cloudCard.addView(ScreenUi.text(
                    requireContext(), "Cloud not connected", 16, R.color.brand_warning, true));
            cloudCard.addView(ScreenUi.text(
                    requireContext(),
                    "No cloud profile is configured. Demo readings remain local.",
                    13,
                    R.color.text_secondary,
                    false));
            cloudCard.addView(ScreenUi.button(
                    requireContext(),
                    "Configure Cloud",
                    view -> ((MainActivity) requireActivity()).showCloudSetup()));
        }
    }
}

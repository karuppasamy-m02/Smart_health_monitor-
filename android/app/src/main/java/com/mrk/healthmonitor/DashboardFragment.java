package com.mrk.healthmonitor;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.ImageView;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;

import com.google.android.material.button.MaterialButton;
import com.mrk.healthmonitor.data.HealthRecord;

import java.util.List;

public final class DashboardFragment extends Fragment {
    @Nullable
    @Override
    public View onCreateView(
            @NonNull LayoutInflater inflater,
            @Nullable ViewGroup container,
            @Nullable Bundle savedInstanceState) {
        ScrollView scroll = ScreenUi.scroll(requireContext());
        LinearLayout content = (LinearLayout) scroll.getChildAt(0);
        boolean demoEnabled = AppPreferences.isDemoModeEnabled(requireContext());
        LinearLayout header = ScreenUi.row(requireContext());
        ImageView logo = new ImageView(requireContext());
        logo.setImageResource(R.drawable.ic_launcher_foreground);
        logo.setContentDescription("Smart Health Monitor logo");
        header.addView(logo, new LinearLayout.LayoutParams(
                ScreenUi.dp(requireContext(), 42),
                ScreenUi.dp(requireContext(), 42)));
        LinearLayout brand = new LinearLayout(requireContext());
        brand.setOrientation(LinearLayout.VERTICAL);
        brand.setPadding(ScreenUi.dp(requireContext(), 10), 0, 0, 0);
        brand.addView(ScreenUi.text(
                requireContext(), "Smart Health Monitor", 17, R.color.text_primary, true));
        brand.addView(ScreenUi.text(
                requireContext(),
                demoEnabled ? "DEMO MODE · Not live data" : "Cloud data",
                11,
                R.color.text_secondary,
                false));
        header.addView(brand, new LinearLayout.LayoutParams(0, -2, 1));
        MaterialButton alertsButton = ScreenUi.button(
                requireContext(),
                "Alerts",
                view -> ((MainActivity) requireActivity()).showWarnings());
        alertsButton.setIconResource(android.R.drawable.ic_dialog_alert);
        alertsButton.setTextSize(11);
        header.addView(alertsButton);
        content.addView(header);
        ScreenUi.addSpace(requireContext(), content, 18);

        LinearLayout status = ScreenUi.card(requireContext(), content);
        LinearLayout connectionRow = ScreenUi.row(requireContext());
        View connectionDot = new View(requireContext());
        android.graphics.drawable.GradientDrawable dot = new android.graphics.drawable.GradientDrawable();
        dot.setColor(requireContext().getColor(demoEnabled ? R.color.brand_oxygen : R.color.brand_warning));
        dot.setShape(android.graphics.drawable.GradientDrawable.OVAL);
        connectionDot.setBackground(dot);
        connectionRow.addView(connectionDot, new LinearLayout.LayoutParams(
                ScreenUi.dp(requireContext(), 9), ScreenUi.dp(requireContext(), 9)));
        TextView connection = ScreenUi.text(
                requireContext(),
                demoEnabled ? "Demo device · Connected locally" : "Cloud · Not connected",
                13,
                R.color.text_primary,
                true);
        LinearLayout.LayoutParams connectionParams = new LinearLayout.LayoutParams(0, -2, 1);
        connectionParams.leftMargin = ScreenUi.dp(requireContext(), 8);
        connectionRow.addView(connection, connectionParams);
        status.addView(connectionRow);
        status.addView(ScreenUi.text(
                requireContext(),
                demoEnabled
                        ? "Sample readings are clearly marked DEMO DATA."
                        : "Connect a REST source in Settings.",
                11,
                R.color.text_secondary,
                false));
        LinearLayout metrics = ScreenUi.column(requireContext());
        metrics.setPadding(0, ScreenUi.dp(requireContext(), 10), 0, 0);
        content.addView(metrics);

        HealthMonitorApplication application =
                (HealthMonitorApplication) requireActivity().getApplication();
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
            HealthRecord finalLatest = latest;
            if (isAdded()) {
                requireActivity().runOnUiThread(() -> renderMetrics(metrics, finalLatest));
            }
        });

        LinearLayout actions = ScreenUi.row(requireContext());
        content.addView(actions);
        MaterialButton liveData = ScreenUi.button(
                requireContext(),
                "Live Data",
                view -> ((MainActivity) requireActivity()).selectTab(R.id.nav_live_data));
        actions.addView(liveData, new LinearLayout.LayoutParams(0, -2, 1));
        MaterialButton history = ScreenUi.button(
                requireContext(), "History",
                view -> ((MainActivity) requireActivity()).selectTab(R.id.nav_history));
        LinearLayout.LayoutParams historyParams = new LinearLayout.LayoutParams(0, -2, 1);
        historyParams.leftMargin = ScreenUi.dp(requireContext(), 8);
        actions.addView(history, historyParams);

        return scroll;
    }

    private void renderMetrics(LinearLayout metrics, HealthRecord record) {
        if (!isAdded()) {
            return;
        }
        metrics.removeAllViews();
        if (record == null) {
            metrics.addView(ScreenUi.emptyState(
                    requireContext(),
                    "No records found",
                    AppPreferences.isDemoModeEnabled(requireContext())
                            ? "Demo readings are being prepared."
                            : "Enable Demo Mode or configure a cloud source."));
            return;
        }

        ScreenUi.addSectionHeader(requireContext(), metrics, "Health overview", "Latest stored reading");
        addMetricRow(metrics,
                ScreenUi.metricCard(requireContext(), "Heart Rate",
                        format(record.getHeartRate()), "bpm", record, R.color.brand_heart,
                        view -> ((MainActivity) requireActivity()).selectTab(R.id.nav_analytics)),
                ScreenUi.metricCard(requireContext(), "Pulse Rate",
                        format(record.getPulseRate()), "bpm", record, R.color.brand_primary,
                        view -> ((MainActivity) requireActivity()).selectTab(R.id.nav_analytics)));
        addMetricRow(metrics,
                ScreenUi.metricCard(requireContext(), "Blood Oxygen",
                        format(record.getSpo2()), "%", record, R.color.brand_oxygen,
                        view -> ((MainActivity) requireActivity()).selectTab(R.id.nav_analytics)),
                ScreenUi.metricCard(requireContext(), "Blood Pressure",
                        format(record.getSystolicBp()) + "/" + format(record.getDiastolicBp()),
                        "mmHg", record, R.color.brand_warning,
                        view -> ((MainActivity) requireActivity()).selectTab(R.id.nav_analytics)));
        addMetricRow(metrics,
                ScreenUi.metricCard(requireContext(), "Temperature",
                        format(record.getTemperature()), "°C", record, R.color.brand_primary,
                        view -> ((MainActivity) requireActivity()).selectTab(R.id.nav_analytics)));

        List<HealthAlert> alerts = AlertEvaluator.evaluate(
                requireContext(), record, System.currentTimeMillis());
        if (!alerts.isEmpty()) {
            LinearLayout alertCard = ScreenUi.card(requireContext(), metrics);
            alertCard.addView(ScreenUi.text(
                    requireContext(),
                    alerts.size() + " alert" + (alerts.size() == 1 ? "" : "s") + " to review",
                    16,
                    R.color.brand_warning,
                    true));
            alertCard.addView(ScreenUi.button(
                    requireContext(),
                    "Review alerts",
                    view -> ((MainActivity) requireActivity()).showWarnings()));
        }
    }

    private static String format(Double value) {
        return value == null ? "—" : String.format(java.util.Locale.getDefault(), "%.1f", value);
    }

    private void addMetricRow(LinearLayout parent, View first, View second) {
        LinearLayout row = ScreenUi.row(requireContext());
        row.setGravity(android.view.Gravity.TOP);
        parent.addView(row, new LinearLayout.LayoutParams(-1, -2));
        LinearLayout.LayoutParams firstParams = new LinearLayout.LayoutParams(0, -2, 1);
        firstParams.rightMargin = ScreenUi.dp(requireContext(), 7);
        row.addView(first, firstParams);
        LinearLayout.LayoutParams secondParams = new LinearLayout.LayoutParams(0, -2, 1);
        secondParams.leftMargin = ScreenUi.dp(requireContext(), 7);
        row.addView(second, secondParams);
    }

    private void addMetricRow(LinearLayout parent, View first) {
        LinearLayout row = ScreenUi.row(requireContext());
        row.setGravity(android.view.Gravity.TOP);
        parent.addView(row, new LinearLayout.LayoutParams(-1, -2));
        row.addView(first, new LinearLayout.LayoutParams(0, -2, 1));
    }
}

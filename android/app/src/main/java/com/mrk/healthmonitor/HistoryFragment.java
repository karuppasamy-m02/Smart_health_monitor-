package com.mrk.healthmonitor;

import android.app.AlertDialog;
import android.os.Bundle;
import android.text.Editable;
import android.text.TextWatcher;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;

import com.google.android.material.textfield.TextInputLayout;
import com.mrk.healthmonitor.data.HealthRecord;

import java.util.ArrayList;
import java.util.List;

public final class HistoryFragment extends Fragment {
    private LinearLayout recordsContainer;
    private String searchText = "";

    @Nullable
    @Override
    public View onCreateView(
            @NonNull LayoutInflater inflater,
            @Nullable ViewGroup container,
            @Nullable Bundle savedInstanceState) {
        ScrollView scroll = ScreenUi.scroll(requireContext());
        LinearLayout content = (LinearLayout) scroll.getChildAt(0);
        ScreenUi.addTitle(requireContext(), content, "History", "Stored readings · newest first");

        TextInputLayout inputLayout = new TextInputLayout(
                requireContext(),
                null,
                com.google.android.material.R.attr.textInputOutlinedStyle);
        inputLayout.setHint("Search records");
        EditText search = new EditText(requireContext());
        search.setSingleLine(true);
        inputLayout.addView(search);
        content.addView(inputLayout);
        recordsContainer = ScreenUi.column(requireContext());
        recordsContainer.setPadding(0, ScreenUi.dp(requireContext(), 12), 0, 0);
        content.addView(recordsContainer);

        search.addTextChangedListener(new TextWatcher() {
            @Override
            public void beforeTextChanged(CharSequence value, int start, int count, int after) {
            }

            @Override
            public void onTextChanged(CharSequence value, int start, int before, int count) {
                searchText = value.toString();
                loadRecords();
            }

            @Override
            public void afterTextChanged(Editable value) {
            }
        });
        loadRecords();
        return scroll;
    }

    private void loadRecords() {
        if (!isAdded() || recordsContainer == null) {
            return;
        }
        HealthMonitorApplication application =
                (HealthMonitorApplication) requireActivity().getApplication();
        android.content.Context appContext = requireContext().getApplicationContext();
        String query = searchText;
        boolean demoEnabled = AppPreferences.isDemoModeEnabled(appContext);
        application.getIoExecutor().execute(() -> {
            List<HealthRecord> records = application.getRecordStore().queryRecords(
                    null, null, null, null, query, 50, 0);
            List<HealthRecord> visibleRecords = new ArrayList<>();
            for (HealthRecord record : records) {
                if (demoEnabled || !"demo".equals(record.getSource())) {
                    visibleRecords.add(record);
                }
            }
            if (isAdded()) {
                requireActivity().runOnUiThread(() -> renderRecords(visibleRecords));
            }
        });
    }

    private void renderRecords(List<HealthRecord> records) {
        if (!isAdded() || recordsContainer == null) {
            return;
        }
        recordsContainer.removeAllViews();
        if (records.isEmpty()) {
            recordsContainer.addView(ScreenUi.emptyState(
                    requireContext(),
                    "No records found",
                    "Readings appear here after a local demo or cloud sync."));
            return;
        }
        for (HealthRecord record : records) {
            LinearLayout card = ScreenUi.card(requireContext(), recordsContainer);
            card.addView(ScreenUi.text(
                    requireContext(),
                    "Heart rate  " + value(record.getHeartRate()) + " bpm",
                    16,
                    R.color.text_primary,
                    true));
            card.addView(ScreenUi.text(
                    requireContext(),
                    "SpO₂  " + value(record.getSpo2()) + "%  ·  "
                            + ScreenUi.sourceLabel(record),
                    13,
                    R.color.text_secondary,
                    false));
            card.addView(ScreenUi.text(
                    requireContext(),
                    ScreenUi.formatTimestamp(record.getTimestampMillis()),
                    12,
                    R.color.text_secondary,
                    false));
            card.setClickable(true);
            card.setFocusable(true);
            card.setOnClickListener(view -> showDetails(record));
        }
    }

    private void showDetails(HealthRecord record) {
        String details = "Source: " + ScreenUi.sourceLabel(record)
                + "\nUser ID: " + value(record.getUserId())
                + "\nDevice ID: " + value(record.getDeviceId())
                + "\nTime: " + ScreenUi.formatTimestamp(record.getTimestampMillis())
                + "\nHeart rate: " + value(record.getHeartRate()) + " bpm"
                + "\nPulse rate: " + value(record.getPulseRate()) + " bpm"
                + "\nSpO₂: " + value(record.getSpo2()) + "%"
                + "\nBlood pressure: " + value(record.getSystolicBp()) + " / "
                + value(record.getDiastolicBp()) + " mmHg"
                + "\nTemperature: " + value(record.getTemperature()) + " °C";
        new AlertDialog.Builder(requireContext())
                .setTitle("Reading details")
                .setMessage(details)
                .setPositiveButton("Close", null)
                .show();
    }

    private static String value(Object value) {
        return value == null ? "Missing" : String.valueOf(value);
    }
}

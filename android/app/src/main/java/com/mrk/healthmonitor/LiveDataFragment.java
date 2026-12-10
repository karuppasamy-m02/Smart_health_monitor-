package com.mrk.healthmonitor;

import android.content.ClipData;
import android.content.ClipboardManager;
import android.content.Context;
import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.fragment.app.Fragment;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import com.google.gson.JsonParseException;
import com.mrk.healthmonitor.data.HealthRecord;

import java.util.List;

public final class LiveDataFragment extends Fragment {
    private static final Gson PRETTY_GSON = new GsonBuilder().setPrettyPrinting().create();

    @Nullable
    @Override
    public View onCreateView(
            @NonNull LayoutInflater inflater,
            @Nullable ViewGroup container,
            @Nullable Bundle savedInstanceState) {
        ScrollView scroll = ScreenUi.scroll(requireContext());
        LinearLayout content = (LinearLayout) scroll.getChildAt(0);
        ScreenUi.addTitle(
                requireContext(),
                content,
                "Live Data Center",
                "Raw response, parsed values, and locally stored records.");

        LinearLayout connection = ScreenUi.card(requireContext(), content);
        connection.addView(ScreenUi.text(requireContext(), "CLOUD", 12, R.color.text_secondary, true));
        connection.addView(ScreenUi.text(
                requireContext(),
                "Not connected",
                18,
                R.color.brand_warning,
                true));
        connection.addView(ScreenUi.text(
                requireContext(),
                "Demo records are local sample data, not a cloud response.",
                13,
                R.color.text_secondary,
                false));
        connection.addView(ScreenUi.button(
                requireContext(),
                "Cloud Settings",
                view -> ((MainActivity) requireActivity()).showCloudSetup()));

        LinearLayout parsed = ScreenUi.card(requireContext(), content);
        parsed.addView(ScreenUi.text(requireContext(), "Parsed health data", 17, R.color.text_primary, true));
        TextView values = ScreenUi.text(requireContext(), "Loading...", 14, R.color.text_secondary, false);
        parsed.addView(values);

        LinearLayout raw = ScreenUi.card(requireContext(), content);
        raw.addView(ScreenUi.text(requireContext(), "Raw stored record", 17, R.color.text_primary, true));
        TextView rawJson = ScreenUi.text(requireContext(), "Loading...", 12, R.color.text_secondary, false);
        rawJson.setTextIsSelectable(true);
        raw.addView(rawJson);
        raw.addView(ScreenUi.button(requireContext(), "Copy JSON", view -> {
            CharSequence text = rawJson.getText();
            if (text == null || text.length() == 0 || "No data available".contentEquals(text)) {
                Toast.makeText(requireContext(), "No JSON to copy.", Toast.LENGTH_SHORT).show();
                return;
            }
            ClipboardManager clipboard = (ClipboardManager)
                    requireContext().getSystemService(Context.CLIPBOARD_SERVICE);
            clipboard.setPrimaryClip(ClipData.newPlainText("Health record JSON", text));
            Toast.makeText(requireContext(), "JSON copied.", Toast.LENGTH_SHORT).show();
        }));

        HealthMonitorApplication application =
                (HealthMonitorApplication) requireActivity().getApplication();
        android.content.Context appContext = requireContext().getApplicationContext();
        boolean demoEnabled = AppPreferences.isDemoModeEnabled(appContext);
        application.getIoExecutor().execute(() -> {
            List<HealthRecord> records = application.getRecordStore().queryRecords(
                    null, null, null, null, null, 500, 0);
            HealthRecord latest = findVisibleRecord(records, demoEnabled);
            String formatted = latest == null ? "No data available" : prettyJson(latest.getRawJson());
            String details = formatFields(latest);
            if (isAdded()) {
                requireActivity().runOnUiThread(() -> {
                    values.setText(details);
                    rawJson.setText(formatted);
                });
            }
        });
        return scroll;
    }

    private static HealthRecord findVisibleRecord(List<HealthRecord> records, boolean demoEnabled) {
        for (HealthRecord record : records) {
            if (demoEnabled || !"demo".equals(record.getSource())) {
                return record;
            }
        }
        return null;
    }

    private static String prettyJson(String json) {
        try {
            return PRETTY_GSON.toJson(com.google.gson.JsonParser.parseString(json));
        } catch (JsonParseException exception) {
            return "Stored response could not be formatted.";
        }
    }

    private static String formatFields(HealthRecord record) {
        if (record == null) {
            return "No data available";
        }
        return "Source: " + ScreenUi.sourceLabel(record)
                + "\nUser ID: " + value(record.getUserId())
                + "\nDevice ID: " + value(record.getDeviceId())
                + "\nTimestamp: " + ScreenUi.formatTimestamp(record.getTimestampMillis())
                + "\nHeart rate: " + value(record.getHeartRate()) + " bpm"
                + "\nPulse rate: " + value(record.getPulseRate()) + " bpm"
                + "\nSpO₂: " + value(record.getSpo2()) + "%"
                + "\nBlood pressure: " + value(record.getSystolicBp()) + " / "
                + value(record.getDiastolicBp()) + " mmHg"
                + "\nTemperature: " + value(record.getTemperature()) + " °C";
    }

    private static String value(Object value) {
        return value == null ? "Missing" : value.toString();
    }
}

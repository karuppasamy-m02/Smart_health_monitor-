package com.mrk.healthmonitor;

import android.Manifest;
import android.app.AlertDialog;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;
import android.text.InputType;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.RadioButton;
import android.widget.RadioGroup;
import android.widget.ScrollView;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.appcompat.app.AppCompatDelegate;
import androidx.core.content.ContextCompat;
import androidx.fragment.app.Fragment;

import com.google.android.material.materialswitch.MaterialSwitch;

public final class SettingsFragment extends Fragment {
    private static final int REQUEST_NOTIFICATIONS = 28;
    private TextView recordCount;

    @Nullable
    @Override
    public View onCreateView(
            @NonNull LayoutInflater inflater,
            @Nullable ViewGroup container,
            @Nullable Bundle savedInstanceState) {
        ScrollView scroll = ScreenUi.scroll(requireContext());
        LinearLayout content = (LinearLayout) scroll.getChildAt(0);
        ScreenUi.addTitle(requireContext(), content, "Settings", "App preferences and data controls.");

        LinearLayout appearance = ScreenUi.card(requireContext(), content);
        appearance.addView(ScreenUi.text(requireContext(), "Appearance", 17, R.color.text_primary, true));
        RadioGroup themeGroup = new RadioGroup(requireContext());
        themeGroup.setOrientation(RadioGroup.VERTICAL);
        String currentTheme = AppPreferences.getTheme(requireContext());
        addThemeOption(themeGroup, "Dark", "dark", currentTheme);
        addThemeOption(themeGroup, "Light", "light", currentTheme);
        addThemeOption(themeGroup, "System", "system", currentTheme);
        appearance.addView(themeGroup);
        themeGroup.setOnCheckedChangeListener((group, checkedId) -> {
            RadioButton selected = group.findViewById(checkedId);
            if (selected == null) {
                return;
            }
            String theme = String.valueOf(selected.getTag());
            AppPreferences.setTheme(requireContext(), theme);
            AppCompatDelegate.setDefaultNightMode(
                    "light".equals(theme) ? AppCompatDelegate.MODE_NIGHT_NO
                            : "system".equals(theme) ? AppCompatDelegate.MODE_NIGHT_FOLLOW_SYSTEM
                            : AppCompatDelegate.MODE_NIGHT_YES);
        });

        LinearLayout demo = ScreenUi.card(requireContext(), content);
        demo.addView(ScreenUi.text(requireContext(), "Demo data", 17, R.color.text_primary, true));
        demo.addView(ScreenUi.text(
                requireContext(),
                "Synthetic readings stay labeled DEMO DATA and are never shown as live.",
                13,
                R.color.text_secondary,
                false));
        MaterialSwitch demoSwitch = new MaterialSwitch(requireContext());
        demoSwitch.setText("Show demo readings");
        demoSwitch.setChecked(AppPreferences.isDemoModeEnabled(requireContext()));
        demoSwitch.setOnCheckedChangeListener((button, checked) -> {
            AppPreferences.setDemoModeEnabled(requireContext(), checked);
            if (checked) {
                HealthMonitorApplication application =
                        (HealthMonitorApplication) requireActivity().getApplication();
                android.content.Context appContext = requireContext().getApplicationContext();
                application.getIoExecutor().execute(() ->
                        DemoDataRepository.seedIfEmpty(appContext, application.getRecordStore()));
            }
        });
        demo.addView(demoSwitch);

        LinearLayout alerts = ScreenUi.card(requireContext(), content);
        alerts.addView(ScreenUi.text(requireContext(), "Health alerts", 17, R.color.text_primary, true));
        alerts.addView(ScreenUi.text(
                requireContext(),
                "Personal reading thresholds. These are not medical guidelines.",
                13,
                R.color.text_secondary,
                false));
        alerts.addView(ScreenUi.button(
                requireContext(),
                "Set heart-rate limit",
                view -> editThreshold("Maximum heart rate (bpm)",
                        AppPreferences.getMaxHeartRate(requireContext()),
                        value -> AppPreferences.setMaxHeartRate(requireContext(), value))));
        alerts.addView(ScreenUi.button(
                requireContext(),
                "Set blood-oxygen limit",
                view -> editThreshold("Minimum SpO₂ (%)",
                        AppPreferences.getMinSpo2(requireContext()),
                        value -> AppPreferences.setMinSpo2(requireContext(), value))));

        MaterialSwitch notifications = new MaterialSwitch(requireContext());
        notifications.setText("Allow notifications");
        notifications.setChecked(AppPreferences.areNotificationsEnabled(requireContext()));
        notifications.setOnCheckedChangeListener((button, checked) -> {
            if (checked && Build.VERSION.SDK_INT >= 33
                    && ContextCompat.checkSelfPermission(
                    requireContext(), Manifest.permission.POST_NOTIFICATIONS)
                    != PackageManager.PERMISSION_GRANTED) {
                notifications.setChecked(false);
                requestPermissions(
                        new String[]{Manifest.permission.POST_NOTIFICATIONS},
                        REQUEST_NOTIFICATIONS);
                return;
            }
            AppPreferences.setNotificationsEnabled(requireContext(), checked);
        });
        alerts.addView(notifications);

        LinearLayout cloud = ScreenUi.card(requireContext(), content);
        cloud.addView(ScreenUi.text(requireContext(), "Cloud", 17, R.color.text_primary, true));
        cloud.addView(ScreenUi.button(
                requireContext(),
                "Cloud Settings",
                view -> ((MainActivity) requireActivity()).showCloudSetup()));

        LinearLayout database = ScreenUi.card(requireContext(), content);
        database.addView(ScreenUi.text(requireContext(), "Local database", 17, R.color.text_primary, true));
        recordCount = ScreenUi.text(requireContext(), "Records: Loading...", 14, R.color.text_secondary, false);
        database.addView(recordCount);
        database.addView(ScreenUi.text(
                requireContext(),
                "Database: health_monitor.db",
                12,
                R.color.text_secondary,
                false));
        loadRecordCount();
        return scroll;
    }

    private void addThemeOption(RadioGroup group, String label, String key, String selected) {
        RadioButton option = new RadioButton(requireContext());
        option.setText(label);
        option.setTag(key);
        option.setId(View.generateViewId());
        option.setChecked(key.equals(selected));
        group.addView(option);
    }

    private void editThreshold(String title, int current, ThresholdSaver saver) {
        EditText input = new EditText(requireContext());
        input.setInputType(InputType.TYPE_CLASS_NUMBER);
        input.setText(String.valueOf(current));
        input.setSelection(input.length());
        new AlertDialog.Builder(requireContext())
                .setTitle(title)
                .setView(input)
                .setNegativeButton("Cancel", null)
                .setPositiveButton("Save", (dialog, which) -> {
                    try {
                        int value = Integer.parseInt(input.getText().toString().trim());
                        if (value < 1 || value > 300) {
                            input.setError("Enter a value between 1 and 300.");
                            return;
                        }
                        saver.save(value);
                    } catch (NumberFormatException exception) {
                        input.setError("Enter a whole number.");
                    }
                })
                .show();
    }

    private void loadRecordCount() {
        HealthMonitorApplication application =
                (HealthMonitorApplication) requireActivity().getApplication();
        application.getIoExecutor().execute(() -> {
            long count = application.getRecordStore().getRecordCount();
            if (isAdded()) {
                requireActivity().runOnUiThread(() -> {
                    if (recordCount != null) {
                        recordCount.setText("Records: " + count);
                    }
                });
            }
        });
    }

    @Override
    public void onRequestPermissionsResult(
            int requestCode,
            @NonNull String[] permissions,
            @NonNull int[] grantResults) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults);
        if (requestCode == REQUEST_NOTIFICATIONS && grantResults.length > 0) {
            boolean granted = grantResults[0] == PackageManager.PERMISSION_GRANTED;
            AppPreferences.setNotificationsEnabled(requireContext(), granted);
        }
    }

    private interface ThresholdSaver {
        void save(int value);
    }
}

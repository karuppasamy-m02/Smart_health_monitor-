package com.mrk.healthmonitor;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.AdapterView;
import android.widget.ArrayAdapter;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.Spinner;
import android.widget.TextView;

import androidx.annotation.NonNull;
import androidx.annotation.Nullable;
import androidx.core.content.ContextCompat;
import androidx.fragment.app.Fragment;

import com.github.mikephil.charting.charts.LineChart;
import com.github.mikephil.charting.components.XAxis;
import com.github.mikephil.charting.data.Entry;
import com.github.mikephil.charting.data.LineData;
import com.github.mikephil.charting.data.LineDataSet;
import com.github.mikephil.charting.formatter.ValueFormatter;
import com.google.android.material.card.MaterialCardView;
import com.mrk.healthmonitor.data.HealthRecord;

import java.text.SimpleDateFormat;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Date;
import java.util.List;
import java.util.Locale;

public final class AnalyticsFragment extends Fragment {
    private Spinner metricSpinner;
    private Spinner rangeSpinner;
    private LineChart chart;
    private TextView summary;
    private String selectedMetric = "Heart Rate";
    private int selectedDays = 7;

    @Nullable
    @Override
    public View onCreateView(
            @NonNull LayoutInflater inflater,
            @Nullable ViewGroup container,
            @Nullable Bundle savedInstanceState) {
        ScrollView scroll = ScreenUi.scroll(requireContext());
        LinearLayout content = (LinearLayout) scroll.getChildAt(0);
        ScreenUi.addTitle(requireContext(), content, "Analytics", "Trends from records stored on this device.");
        content.addView(ScreenUi.text(
                requireContext(), "DEMO DATA is not a live health measurement.", 12,
                R.color.brand_primary, true));

        metricSpinner = createSpinner(content, R.array.analytics_metrics);
        rangeSpinner = createSpinner(content, R.array.analytics_ranges);

        chart = new LineChart(requireContext());
        chart.setNoDataText("No data available for this range.");
        chart.getDescription().setEnabled(false);
        chart.setTouchEnabled(true);
        chart.setPinchZoom(true);
        chart.setDrawGridBackground(false);
        chart.setDrawBorders(false);
        chart.getAxisRight().setEnabled(false);
        chart.getXAxis().setPosition(XAxis.XAxisPosition.BOTTOM);
        chart.getXAxis().setGranularity(1f);
        chart.getXAxis().setDrawGridLines(false);
        chart.getAxisLeft().setDrawGridLines(true);
        int axisColor = ContextCompat.getColor(requireContext(), R.color.text_secondary);
        chart.getXAxis().setTextColor(axisColor);
        chart.getAxisLeft().setTextColor(axisColor);
        chart.getAxisLeft().setGridColor(ContextCompat.getColor(requireContext(), R.color.brand_border));
        chart.getLegend().setTextColor(axisColor);
        MaterialCardView chartCard = new MaterialCardView(requireContext());
        chartCard.setCardBackgroundColor(
                ContextCompat.getColor(requireContext(), R.color.brand_card));
        chartCard.setStrokeColor(ContextCompat.getColor(requireContext(), R.color.brand_border));
        chartCard.setStrokeWidth(ScreenUi.dp(requireContext(), 1));
        chartCard.setRadius(ScreenUi.dp(requireContext(), 18));
        LinearLayout.LayoutParams chartParams = new LinearLayout.LayoutParams(-1, -2);
        chartParams.topMargin = ScreenUi.dp(requireContext(), 12);
        chart.setLayoutParams(new MaterialCardView.LayoutParams(
                -1,
                ScreenUi.dp(requireContext(), 260)));
        chartCard.addView(chart);
        content.addView(chartCard, chartParams);

        summary = ScreenUi.text(requireContext(), "Loading...", 14, R.color.text_secondary, false);
        LinearLayout.LayoutParams summaryParams = new LinearLayout.LayoutParams(-1, -2);
        summaryParams.topMargin = ScreenUi.dp(requireContext(), 12);
        content.addView(summary, summaryParams);

        AdapterView.OnItemSelectedListener listener = new AdapterView.OnItemSelectedListener() {
            @Override
            public void onItemSelected(AdapterView<?> parent, View view, int position, long id) {
                selectedMetric = metricSpinner.getSelectedItem().toString();
                selectedDays = rangeSpinner.getSelectedItemPosition() == 0 ? 1
                        : rangeSpinner.getSelectedItemPosition() == 1 ? 7 : 30;
                loadData();
            }

            @Override
            public void onNothingSelected(AdapterView<?> parent) {
            }
        };
        metricSpinner.setOnItemSelectedListener(listener);
        rangeSpinner.setOnItemSelectedListener(listener);
        loadData();
        return scroll;
    }

    private Spinner createSpinner(LinearLayout parent, int arrayResource) {
        Spinner spinner = new Spinner(requireContext());
        ArrayAdapter<CharSequence> adapter = ArrayAdapter.createFromResource(
                requireContext(),
                arrayResource,
                android.R.layout.simple_spinner_item);
        adapter.setDropDownViewResource(android.R.layout.simple_spinner_dropdown_item);
        spinner.setAdapter(adapter);
        LinearLayout.LayoutParams params = new LinearLayout.LayoutParams(-1, -2);
        params.topMargin = ScreenUi.dp(requireContext(), 8);
        parent.addView(spinner, params);
        return spinner;
    }

    private void loadData() {
        if (!isAdded() || chart == null || metricSpinner == null || rangeSpinner == null) {
            return;
        }
        long end = System.currentTimeMillis();
        long start = end - selectedDays * 24L * 60L * 60L * 1_000L;
        boolean demoEnabled = AppPreferences.isDemoModeEnabled(requireContext());
        HealthMonitorApplication application =
                (HealthMonitorApplication) requireActivity().getApplication();
        application.getIoExecutor().execute(() -> {
            List<HealthRecord> all = application.getRecordStore().queryRecords(
                    start, end + 1, null, null, null, 500, 0);
            List<HealthRecord> records = new ArrayList<>();
            for (HealthRecord record : all) {
                if (demoEnabled || !"demo".equals(record.getSource())) {
                    records.add(record);
                }
            }
            Collections.reverse(records);
            if (isAdded()) {
                requireActivity().runOnUiThread(() -> render(records, start, end));
            }
        });
    }

    private void render(List<HealthRecord> records, long start, long end) {
        if (!isAdded() || chart == null) {
            return;
        }
        List<Entry> entries = new ArrayList<>();
        List<Long> timestamps = new ArrayList<>();
        double min = Double.POSITIVE_INFINITY;
        double max = Double.NEGATIVE_INFINITY;
        double sum = 0;
        for (int index = 0; index < records.size(); index++) {
            HealthRecord record = records.get(index);
            Double value = metricValue(record);
            if (value == null) {
                continue;
            }
            entries.add(new Entry(entries.size(), value.floatValue()));
            timestamps.add(record.getTimestampMillis());
            min = Math.min(min, value);
            max = Math.max(max, value);
            sum += value;
        }

        if (entries.isEmpty()) {
            chart.clear();
            chart.setNoDataText(AppPreferences.isDemoModeEnabled(requireContext())
                    ? "No demo readings in this range." : "No cloud records in this range.");
            summary.setText("No statistics available.");
            return;
        }

        LineDataSet dataSet = new LineDataSet(entries, selectedMetric);
        dataSet.setColor(getResources().getColor(R.color.brand_primary, requireContext().getTheme()));
        dataSet.setCircleColor(getResources().getColor(R.color.brand_primary, requireContext().getTheme()));
        dataSet.setLineWidth(2.5f);
        dataSet.setCircleRadius(3f);
        dataSet.setDrawCircleHole(false);
        dataSet.setHighLightColor(ContextCompat.getColor(requireContext(), R.color.brand_primary));
        dataSet.setDrawValues(false);
        dataSet.setMode(LineDataSet.Mode.CUBIC_BEZIER);
        chart.setData(new LineData(dataSet));
        chart.getXAxis().setLabelCount(Math.min(5, timestamps.size()), true);
        chart.getXAxis().setValueFormatter(new ValueFormatter() {
            private final SimpleDateFormat format = new SimpleDateFormat(
                    selectedDays == 1 ? "HH:mm" : "MM/dd",
                    Locale.getDefault());

            @Override
            public String getFormattedValue(float value) {
                int index = Math.round(value);
                if (index < 0 || index >= timestamps.size()) {
                    return "";
                }
                Long timestamp = timestamps.get(index);
                return timestamp == null ? "" : format.format(new Date(timestamp));
            }
        });
        chart.invalidate();
        summary.setText(String.format(
                Locale.getDefault(),
                "Min %.1f  ·  Max %.1f  ·  Avg %.1f  ·  %d readings\n%s – %s",
                min,
                max,
                sum / entries.size(),
                entries.size(),
                ScreenUi.formatTimestamp(start),
                ScreenUi.formatTimestamp(end)));
    }

    private Double metricValue(HealthRecord record) {
        switch (selectedMetric) {
            case "Pulse Rate":
                return record.getPulseRate();
            case "Blood Oxygen":
                return record.getSpo2();
            case "Systolic BP":
                return record.getSystolicBp();
            case "Diastolic BP":
                return record.getDiastolicBp();
            case "Temperature":
                return record.getTemperature();
            default:
                return record.getHeartRate();
        }
    }
}

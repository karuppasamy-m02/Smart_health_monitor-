package com.mrk.healthmonitor;

import android.content.Context;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.LayoutInflater;
import android.view.View;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import androidx.core.content.ContextCompat;
import androidx.core.widget.TextViewCompat;

import com.google.android.material.button.MaterialButton;
import com.google.android.material.card.MaterialCardView;
import com.mrk.healthmonitor.data.HealthRecord;

import java.text.DateFormat;
import java.util.Date;

public final class ScreenUi {
    private ScreenUi() {
    }

    public static ScrollView scroll(Context context) {
        ScrollView scroll = new ScrollView(context);
        scroll.setFillViewport(true);
        scroll.setBackgroundColor(color(context, R.color.brand_background));
        scroll.addView(column(context));
        return scroll;
    }

    public static LinearLayout column(Context context) {
        LinearLayout column = new LinearLayout(context);
        column.setOrientation(LinearLayout.VERTICAL);
        int horizontal = dimension(context, R.dimen.space_20);
        column.setPadding(
                horizontal,
                dimension(context, R.dimen.space_16),
                horizontal,
                dimension(context, R.dimen.space_24));
        return column;
    }

    public static LinearLayout row(Context context) {
        LinearLayout row = new LinearLayout(context);
        row.setOrientation(LinearLayout.HORIZONTAL);
        row.setGravity(Gravity.CENTER_VERTICAL);
        return row;
    }

    public static TextView text(Context context, String value, float size, int color, boolean bold) {
        TextView text = new TextView(context);
        text.setText(value);
        text.setTextSize(size);
        text.setTextColor(color(context, color));
        text.setTypeface(Typeface.create(
                "sans-serif",
                bold ? Typeface.BOLD : Typeface.NORMAL));
        text.setLineSpacing(dp(context, 2), 1.0f);
        return text;
    }

    public static void addTitle(Context context, LinearLayout parent, String title, String subtitle) {
        addHeader(context, parent, title, subtitle, R.style.TextAppearance_SmartHealth_ScreenTitle);
    }

    public static void addSectionHeader(Context context, LinearLayout parent, String title, String subtitle) {
        addHeader(context, parent, title, subtitle, R.style.TextAppearance_SmartHealth_SectionTitle);
    }

    private static void addHeader(
            Context context,
            LinearLayout parent,
            String title,
            String subtitle,
            int titleStyle) {
        View header = LayoutInflater.from(context).inflate(R.layout.view_section_header, parent, false);
        TextView heading = header.findViewById(R.id.section_title);
        TextView detail = header.findViewById(R.id.section_subtitle);
        heading.setTextAppearance(context, titleStyle);
        heading.setText(title);
        if (subtitle == null || subtitle.isEmpty()) {
            detail.setVisibility(View.GONE);
        } else {
            detail.setText(subtitle);
            detail.setVisibility(View.VISIBLE);
        }
        parent.addView(header, matchWrap(context));
        addSpace(context, parent, dimension(context, R.dimen.space_24));
    }

    public static LinearLayout card(Context context, LinearLayout parent) {
        MaterialCardView card = new MaterialCardView(context);
        card.setCardBackgroundColor(color(context, R.color.brand_card));
        card.setStrokeColor(color(context, R.color.brand_border));
        card.setStrokeWidth(dimension(context, R.dimen.border_width));
        card.setRadius(dimension(context, R.dimen.radius_card));
        card.setCardElevation(dimension(context, R.dimen.elevation_card));
        LinearLayout content = column(context);
        int cardPadding = dimension(context, R.dimen.space_16);
        content.setPadding(cardPadding, cardPadding, cardPadding, cardPadding);
        card.addView(content);
        LinearLayout.LayoutParams params = matchWrap(context);
        params.bottomMargin = dimension(context, R.dimen.space_12);
        parent.addView(card, params);
        return content;
    }

    public static MaterialCardView metricCard(
            Context context,
            String title,
            String value,
            String unit,
            HealthRecord record,
            int accentColor,
            View.OnClickListener listener) {
        MaterialCardView card = (MaterialCardView) LayoutInflater.from(context)
                .inflate(R.layout.item_health_metric_card, null, false);
        ((TextView) card.findViewById(R.id.metric_title)).setText(title);
        TextView valueView = card.findViewById(R.id.metric_value);
        valueView.setText(value);
        TextViewCompat.setAutoSizeTextTypeUniformWithConfiguration(
                valueView,
                18,
                30,
                1,
                TypedValue.COMPLEX_UNIT_SP);
        TextView unitView = card.findViewById(R.id.metric_unit);
        unitView.setText(unit);
        TextView sourceView = card.findViewById(R.id.data_source_badge);
        String source = record == null ? "NO DATA" : sourceLabel(record);
        sourceView.setText(source);
        View indicator = card.findViewById(R.id.metric_status_dot);
        GradientDrawable dot = new GradientDrawable();
        dot.setColor(color(context, accentColor));
        dot.setShape(GradientDrawable.OVAL);
        indicator.setBackground(dot);
        TextView timestamp = card.findViewById(R.id.metric_timestamp);
        if (record != null && record.getTimestampMillis() != null) {
            timestamp.setText(formatTimestamp(record.getTimestampMillis()));
        } else {
            timestamp.setText("No data available");
        }
        if (listener != null) {
            card.setOnClickListener(listener);
            card.setFocusable(true);
            card.setContentDescription(
                    title + ": " + value + " " + unit + ". " + source);
        }
        return card;
    }

    public static MaterialButton button(
            Context context,
            String label,
            View.OnClickListener listener) {
        MaterialButton button = new MaterialButton(context);
        button.setText(label);
        button.setOnClickListener(listener);
        return button;
    }

    public static void addSpace(Context context, LinearLayout parent, int heightDp) {
        View space = new View(context);
        parent.addView(space, new LinearLayout.LayoutParams(1, dp(context, heightDp)));
    }

    public static View emptyState(Context context, String title, String detail) {
        View state = LayoutInflater.from(context).inflate(R.layout.view_empty_state, null, false);
        ((TextView) state.findViewById(R.id.empty_state_title)).setText(title);
        ((TextView) state.findViewById(R.id.empty_state_message)).setText(detail);
        return state;
    }

    public static String sourceLabel(HealthRecord record) {
        return "demo".equals(record.getSource()) ? "DEMO DATA" : "CLOUD DATA";
    }

    public static String formatTimestamp(Long timestamp) {
        if (timestamp == null) {
            return "Time unavailable";
        }
        return DateFormat.getDateTimeInstance(DateFormat.MEDIUM, DateFormat.SHORT)
                .format(new Date(timestamp));
    }

    public static int dp(Context context, int value) {
        return Math.round(value * context.getResources().getDisplayMetrics().density);
    }

    public static int dimension(Context context, int resourceId) {
        return context.getResources().getDimensionPixelSize(resourceId);
    }

    private static int color(Context context, int resourceId) {
        return ContextCompat.getColor(context, resourceId);
    }

    private static LinearLayout.LayoutParams matchWrap(Context context) {
        return new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT);
    }
}

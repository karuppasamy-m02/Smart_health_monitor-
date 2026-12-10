import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Data point for [HealthChart].
class HealthChartPoint {
  final DateTime timestamp;
  final double value;
  final double? secondaryValue;

  const HealthChartPoint({
    required this.timestamp,
    required this.value,
    this.secondaryValue,
  });
}

/// Interactive line chart powered by fl_chart with tooltips and optional secondary series.
class HealthChart extends StatelessWidget {
  final List<HealthChartPoint> points;
  final Color color;
  final Color? secondaryColor;
  final String unit;
  final double height;
  final bool showGrid;
  final bool showLabels;

  const HealthChart({
    super.key,
    required this.points,
    required this.color,
    this.secondaryColor,
    required this.unit,
    this.height = 190,
    this.showGrid = true,
    this.showLabels = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (points.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text('No chart data available', style: theme.textTheme.bodyMedium),
        ),
      );
    }

    final sorted = [...points]..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    final secondaryLineColor = secondaryColor;
    final primarySpots = <FlSpot>[];
    final secondarySpots = <FlSpot>[];

    double minY = double.infinity;
    double maxY = double.negativeInfinity;

    for (int i = 0; i < sorted.length; i++) {
      final p = sorted[i];
      primarySpots.add(FlSpot(i.toDouble(), p.value));
      if (p.value < minY) minY = p.value;
      if (p.value > maxY) maxY = p.value;

      if (p.secondaryValue != null) {
        secondarySpots.add(FlSpot(i.toDouble(), p.secondaryValue!));
        if (p.secondaryValue! < minY) minY = p.secondaryValue!;
        if (p.secondaryValue! > maxY) maxY = p.secondaryValue!;
      }
    }

    final padding = ((maxY - minY) * 0.18).clamp(2.0, 20.0);
    minY = (minY - padding).floorToDouble();
    maxY = (maxY + padding).ceilToDouble();

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          gridData: FlGridData(
            show: showGrid,
            drawVerticalLine: false,
            getDrawingHorizontalLine: (value) => FlLine(
              color: theme.dividerColor.withValues(alpha: 0.4),
              strokeWidth: 1,
            ),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: showLabels,
                reservedSize: 38,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: showLabels && sorted.length > 1,
                reservedSize: 24,
                interval: (sorted.length / 4).clamp(1, 999).toDouble(),
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= sorted.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      DateFormat('MM/dd').format(sorted[idx].timestamp),
                      style: theme.textTheme.bodyMedium?.copyWith(fontSize: 10),
                    ),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => theme.cardColor,
              getTooltipItems: (touchedSpots) {
                return touchedSpots.map((spot) {
                  final idx = spot.x.toInt().clamp(0, sorted.length - 1);
                  final ts = DateFormat('MMM d, HH:mm').format(sorted[idx].timestamp);
                  return LineTooltipItem(
                    '${spot.y.toStringAsFixed(1)} $unit\n$ts',
                    TextStyle(
                      color: spot.bar.color ?? color,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  );
                }).toList();
              },
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: primarySpots,
              isCurved: true,
              color: color,
              barWidth: 2.8,
              dotData: FlDotData(show: sorted.length <= 15),
              belowBarData: BarAreaData(
                show: true,
                color: color.withValues(alpha: 0.14),
              ),
            ),
            if (secondarySpots.isNotEmpty && secondaryLineColor != null)
              LineChartBarData(
                spots: secondarySpots,
                isCurved: true,
                color: secondaryLineColor,
                barWidth: 2.5,
                dotData: FlDotData(show: sorted.length <= 15),
                belowBarData: BarAreaData(
                  show: true,
                  color: secondaryLineColor.withValues(alpha: 0.08),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/app_config.dart';
import '../models/health_data.dart';
import '../services/health_service.dart';

class HistoryScreen extends StatefulWidget {
  final HealthService service;

  const HistoryScreen({super.key, required this.service});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _searchQuery = '';
  DateTime? _selectedDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _applyFilters(widget.service.readings);

    return Scaffold(
      appBar: AppBar(
        title: const Text('History'),
        actions: [
          IconButton(
            tooltip: 'Filter by date',
            icon: Icon(
              _selectedDate == null
                  ? Icons.calendar_today_outlined
                  : Icons.event_available_rounded,
            ),
            onPressed: _pickDate,
          ),
          if (_selectedDate != null)
            IconButton(
              tooltip: 'Clear date filter',
              icon: const Icon(Icons.clear_rounded),
              onPressed: () => setState(() => _selectedDate = null),
            ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConfig.pagePadding,
              8,
              AppConfig.pagePadding,
              12,
            ),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Search by HR, SpO2, BP, or date...',
                prefixIcon: Icon(Icons.search_rounded),
              ),
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.history_toggle_off_rounded,
                          size: 48,
                          color: AppConfig.darkSecondaryText,
                        ),
                        const SizedBox(height: 10),
                        Text('No matching records', style: theme.textTheme.titleMedium),
                        const SizedBox(height: 4),
                        Text(
                          'Try clearing filters or syncing new readings.',
                          style: theme.textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConfig.pagePadding,
                      0,
                      AppConfig.pagePadding,
                      AppConfig.pagePadding,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      final isLatest = widget.service.readings.isNotEmpty &&
                          identical(item, widget.service.readings.first);
                      return _HistoryTile(item: item, isLatest: isLatest);
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  List<HealthData> _applyFilters(List<HealthData> all) {
    return all.where((item) {
      if (_selectedDate != null) {
        final d = item.timestamp;
        if (d.year != _selectedDate!.year ||
            d.month != _selectedDate!.month ||
            d.day != _selectedDate!.day) {
          return false;
        }
      }
      if (_searchQuery.isNotEmpty) {
        final dateStr = DateFormat('yyyy-MM-dd MMM d HH:mm').format(item.timestamp).toLowerCase();
        final summary =
            '$dateStr ${item.heartRate ?? ''} ${item.pulseRate ?? ''} ${item.spo2 ?? ''} ${item.systolicBP ?? ''} ${item.diastolicBP ?? ''}';
        if (!summary.contains(_searchQuery)) return false;
      }
      return true;
    }).toList();
  }
}

class _HistoryTile extends StatelessWidget {
  final HealthData item;
  final bool isLatest;

  const _HistoryTile({required this.item, required this.isLatest});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  DateFormat('EEE, MMM d • HH:mm').format(item.timestamp),
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                ),
                const Spacer(),
                if (isLatest)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'LATEST',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                if (item.isDemo) ...[
                  const SizedBox(width: 6),
                  const Text(
                    'DEMO',
                    style: TextStyle(
                      color: AppConfig.warningColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _MetricPill(
                  label: 'HR',
                  value: '${item.heartRate ?? '--'} bpm',
                  color: AppConfig.heartColor,
                ),
                _MetricPill(
                  label: 'Pulse',
                  value: '${item.pulseRate ?? '--'} bpm',
                  color: AppConfig.pulseColor,
                ),
                _MetricPill(
                  label: 'SpO2',
                  value: item.spo2 != null ? '${item.spo2!.toStringAsFixed(1)}%' : '--',
                  color: AppConfig.oxygenColor,
                ),
                if (item.hasBloodPressure)
                  _MetricPill(
                    label: 'BP',
                    value: '${item.systolicBP}/${item.diastolicBP}',
                    color: AppConfig.bpColor,
                  ),
                if (item.hasTemperature)
                  _MetricPill(
                    label: 'Temp',
                    value: '${item.temperature!.toStringAsFixed(1)}°C',
                    color: AppConfig.temperatureColor,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MetricPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _MetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$label: ',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 12),
        ),
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .bodyLarge
              ?.copyWith(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../core/app_config.dart';
import '../services/health_service.dart';

class SettingsScreen extends StatefulWidget {
  final HealthService service;

  const SettingsScreen({super.key, required this.service});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _apiController;
  late final TextEditingController _deviceController;

  @override
  void initState() {
    super.initState();
    _apiController = TextEditingController(text: widget.service.apiBaseUrl);
    _deviceController = TextEditingController(text: widget.service.deviceId);
  }

  @override
  void dispose() {
    _apiController.dispose();
    _deviceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppConfig.pagePadding),
        children: [
          Card(
            child: SwitchListTile(
              title: const Text('Dark Mode'),
              subtitle: const Text('Switch between Dark and Light medical themes'),
              value: service.isDarkMode,
              onChanged: service.setDarkMode,
            ),
          ),
          const SizedBox(height: AppConfig.itemSpacing),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConfig.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Data Source Mode', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  SegmentedButton<DataSourceMode>(
                    segments: const [
                      ButtonSegment(
                        value: DataSourceMode.mock,
                        label: Text('Mock (Demo)'),
                        icon: Icon(Icons.science_outlined),
                      ),
                      ButtonSegment(
                        value: DataSourceMode.live,
                        label: Text('Live Cloud API'),
                        icon: Icon(Icons.cloud_outlined),
                      ),
                    ],
                    selected: {service.dataSource},
                    onSelectionChanged: (selection) {
                      service.setDataSource(selection.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConfig.itemSpacing),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConfig.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Cloud & Wearable Configuration', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _apiController,
                    decoration: const InputDecoration(
                      labelText: 'API Base URL',
                      hintText: 'https://api.example.com/v1',
                    ),
                    keyboardType: TextInputType.url,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _deviceController,
                    decoration: const InputDecoration(
                      labelText: 'Wearable Device ID',
                      hintText: 'WATCH-WEAR-001',
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await service.setApiBaseUrl(_apiController.text);
                        await service.setDeviceId(_deviceController.text);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Configuration saved')),
                          );
                        }
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save Configuration'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConfig.itemSpacing),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConfig.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Synchronization', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  _InfoRow(
                    label: 'Status',
                    value: service.isMockMode
                        ? 'Demo Mode Active'
                        : (service.isConnected ? 'Connected' : 'Disconnected'),
                  ),
                  const SizedBox(height: 6),
                  _InfoRow(
                    label: 'Last Sync',
                    value: service.lastSyncTime != null
                        ? DateFormat('MMM d, yyyy • HH:mm:ss').format(service.lastSyncTime!)
                        : 'Never',
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: service.isLoading ? null : service.refreshData,
                      icon: const Icon(Icons.sync_rounded),
                      label: Text(service.isLoading ? 'Syncing...' : 'Manual Sync Now'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConfig.itemSpacing),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConfig.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Application Info', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 10),
                  const _InfoRow(label: 'App Name', value: AppConfig.appName),
                  const SizedBox(height: 6),
                  const _InfoRow(label: 'Version', value: AppConfig.appVersion),
                  const SizedBox(height: 6),
                  const _InfoRow(label: 'Subtitle', value: AppConfig.appSubtitle),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppConfig.itemSpacing),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppConfig.cardPadding),
              child: Text(
                AppConfig.medicalDisclaimer,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodyMedium),
        Text(
          value,
          style: Theme.of(context)
              .textTheme
              .bodyLarge
              ?.copyWith(fontWeight: FontWeight.w600, fontSize: 13),
        ),
      ],
    );
  }
}

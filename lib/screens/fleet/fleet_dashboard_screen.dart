import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../services/fleet_api.dart';
import '../../widgets/responsive.dart';

class FleetDashboardScreen extends StatefulWidget {
  const FleetDashboardScreen({super.key});
  @override
  State<FleetDashboardScreen> createState() => _FleetDashboardScreenState();
}

enum _View { map, vehicles, alerts }

class _FleetDashboardScreenState extends State<FleetDashboardScreen> {
  late final FleetApi _api;
  List<FleetVehicle> _vehicles = const [];
  List<FleetAlert> _alerts = const [];
  bool _loading = true;
  String? _error;
  _View _view = _View.map;

  @override
  void initState() {
    super.initState();
    _api = FleetApi(context.read<AuthState>().api);
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final results = await Future.wait([_api.listVehicles(), _api.listAlerts()]);
      if (mounted) {
        setState(() {
          _vehicles = results[0] as List<FleetVehicle>;
          _alerts = results[1] as List<FleetAlert>;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Could not load fleet data: $e';
          _loading = false;
        });
      }
    }
  }

  Future<void> _ack(FleetAlert a) async {
    try {
      await _api.ackAlert(a.id);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not acknowledge alert: $e')),
      );
    }
  }

  static Color _statusColor(String s) => switch (s) {
        'moving' => Colors.green,
        'idle' => Colors.blue,
        'alert' => Colors.red,
        'online' => Colors.teal,
        _ => Colors.grey,
      };

  static Color _severityColor(String s) => switch (s) {
        'critical' => Colors.red,
        'warn' => Colors.orange,
        _ => Colors.blue,
      };

  @override
  Widget build(BuildContext context) {
    final desktop = context.isDesktop;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fleet Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loading ? null : _load,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _errorView()
              : Column(
                  children: [
                    if (!_vehicles.isEmpty)
                      _StatusSummary(vehicles: _vehicles, alerts: _alerts),
                    Expanded(
                      child: desktop
                          ? _desktopView()
                          : IndexedStack(index: _view.index, children: [
                              _mapView(),
                              _vehiclesView(),
                              _alertsView(),
                            ]),
                    ),
                  ],
                ),
      bottomNavigationBar: desktop
          ? null
          : NavigationBar(
              selectedIndex: _view.index,
              onDestinationSelected: (i) => setState(() => _view = _View.values[i]),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.map), label: 'Map'),
                NavigationDestination(icon: Icon(Icons.directions_car), label: 'Vehicles'),
                NavigationDestination(icon: Icon(Icons.warning_amber), label: 'Alerts'),
              ],
            ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, size: 48),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(onPressed: _load, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }

  Widget _desktopView() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _mapView()),
        const SizedBox(width: 16),
        SizedBox(
          width: 420,
          child: Column(
            children: [
              _vehiclesPanel(),
              const SizedBox(height: 12),
              _alertsPanel(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _StatusSummary({
    required List<FleetVehicle> vehicles,
    required List<FleetAlert> alerts,
  }) {
    final active = alerts.where((a) => !a.acked).length;
    final alerting = vehicles.where((v) => v.status == 'alert').length;
    final stats = [
      _stat('Vehicles', '${vehicles.length}', Icons.directions_car),
      _stat('Alerting', '$alerting', Icons.error),
      _stat('Active alerts', '$active', Icons.notifications_active),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(children: [
        for (final s in stats) ...[
          _statCard(s.$1, s.$2, s.$3),
          if (s != stats.last) const SizedBox(width: 8),
        ],
      ]),
    );
  }

  (String, String, IconData) _stat(String label, String value, IconData icon) => (label, value, icon);

  Widget _statCard(String label, String value, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(value, style: Theme.of(context).textTheme.titleMedium),
              Text(label, style: Theme.of(context).textTheme.labelSmall),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mapView() {
    final pts = _vehicles.where((v) => v.lat != null && v.lng != null).toList();
    final center = pts.isEmpty
        ? const LatLng(0, 0)
        : LatLng(pts.first.lat!, pts.first.lng!);
    return FlutterMap(
      options: MapOptions(
        initialCenter: center,
        initialZoom: pts.isEmpty ? 2 : 12,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.autobrain.app',
        ),
        MarkerLayer(
          markers: [
            for (final v in pts)
              Marker(
                point: LatLng(v.lat!, v.lng!),
                width: 36,
                height: 36,
                child: Icon(Icons.directions_car,
                    color: _statusColor(v.status), size: 32),
              ),
          ],
        ),
      ],
    );
  }

  Widget _vehiclesView() {
    return ListView.separated(
      itemCount: _vehicles.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final v = _vehicles[i];
        return ListTile(
          leading: Icon(Icons.directions_car, color: _statusColor(v.status)),
          title: Text(v.name),
          subtitle: Text(
            '${v.status} · ${v.speedKph?.toStringAsFixed(0) ?? '--'} km/h'
            '${v.driver != null ? ' · ${v.driver}' : ''}'
            '${v.lastSeen == null ? '' : ' · seen ${_ago(v.lastSeen!)}'}',
          ),
          trailing: v.status == 'alert'
              ? const Icon(Icons.error, color: Colors.red)
              : null,
        );
      },
    );
  }

  Widget _vehiclesPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Text('Vehicles',
              style: Theme.of(context).textTheme.titleSmall),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: _vehicles.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final v = _vehicles[i];
              return ListTile(
                dense: true,
                leading: Icon(Icons.directions_car, color: _statusColor(v.status)),
                title: Text(v.name, style: const TextStyle(fontSize: 14)),
                subtitle: Text(
                  '${v.status} · ${v.speedKph?.toStringAsFixed(0) ?? '--'} km/h',
                  style: const TextStyle(fontSize: 12),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _alertsView() {
    return ListView.separated(
      itemCount: _alerts.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (_, i) {
        final a = _alerts[i];
        return ListTile(
          leading: Icon(Icons.warning_amber,
              color: _severityColor(a.severity)),
          title: Text(a.message),
          subtitle: Text('${a.vehicleName ?? a.vehicleId}'
              '${a.createdAt == null ? '' : ' · ${_ago(a.createdAt!)}'}'),
          trailing: a.acked
              ? const Icon(Icons.check_circle, color: Colors.green)
              : TextButton(onPressed: () => _ack(a), child: const Text('Ack')),
        );
      },
    );
  }

  Widget _alertsPanel() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Text('Alerts', style: Theme.of(context).textTheme.titleSmall),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: _alerts.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) {
              final a = _alerts[i];
              return ListTile(
                dense: true,
                leading: Icon(Icons.warning_amber,
                    color: _severityColor(a.severity), size: 20),
                title: Text(a.message, style: const TextStyle(fontSize: 14)),
                subtitle: Text(a.vehicleName ?? a.vehicleId,
                    style: const TextStyle(fontSize: 12)),
                trailing: a.acked
                    ? const Icon(Icons.check_circle, color: Colors.green, size: 18)
                    : TextButton(
                        onPressed: () => _ack(a),
                        child: const Text('Ack', style: TextStyle(fontSize: 12)),
                      ),
              );
            },
          ),
        ),
      ],
    );
  }

  static String _ago(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inSeconds < 60) return '${d.inSeconds}s ago';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }
}

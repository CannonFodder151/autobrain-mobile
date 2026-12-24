import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/models.dart';
import '../../widgets/responsive.dart';

/// Per-vehicle rego + service alerts for one or more vehicles (PRD AUT-404
/// §6). Shows rego expiry status and upcoming/overdue service due dates per
/// vehicle. Accessed via the household dashboard alerts banner; gated behind
/// `householdsEnabled` like the rest of the household feature.
class VehicleAlertsScreen extends StatefulWidget {
  const VehicleAlertsScreen({super.key, required this.vehicles});
  final List<Vehicle> vehicles;

  @override
  State<VehicleAlertsScreen> createState() => _VehicleAlertsScreenState();
}

class _VehicleAlertsScreenState extends State<VehicleAlertsScreen> {
  final Map<String, List<ServiceRecord>> _services = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<AuthState>().api;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await Future.forEach(widget.vehicles, (v) async {
        final data = await api.get(
          '/vehicles/${v.id}/services',
        ) as List;
        final services = data
            .map((e) => ServiceRecord.fromJson(
                Map<String, dynamic>.from(e as Map)))
            .toList();
        if (!mounted) return;
        setState(() => _services[v.id] = services);
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load service records: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load service records: $e';
      });
    }
    if (mounted) setState(() => _loading = false);
  }

  bool _hasAnyAlerts(Vehicle v, List<ServiceRecord> services) {
    final rego = _regoAlert(v) != null;
    final service = services.any((s) => s.isScheduled ||
        (s.nextDueDate != null &&
            s.nextDueDate!.isNotEmpty &&
            DateTime.tryParse(s.nextDueDate!)!.isBefore(
                DateTime.now().add(const Duration(days: 30)))));
    return rego || service;
  }

  String? _regoAlert(Vehicle v) {
    if (!v.hasRegoData) return 'No rego data';
    final expiry = DateTime.tryParse(v.regoExpiryDate!);
    if (expiry == null) return null;
    final now = DateTime.now();
    if (expiry.isBefore(now)) return 'Expired';
    if (expiry.isBefore(now.add(const Duration(days: 30)))) {
      return 'Expiring ${v.formattedRegoExpiry}';
    }
    return null;
  }

  ServiceRecord? _nextService(Vehicle v, List<ServiceRecord> services) {
    final upcoming = services.where((s) => s.isScheduled).toList()
      ..sort((a, b) => (a.nextDueDate ?? a.serviceDate)
          .compareTo(b.nextDueDate ?? b.serviceDate));
    return upcoming.isNotEmpty ? upcoming.first : null;
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktop;
    final List<Vehicle> alertVehicles = widget.vehicles
        .where((v) => _hasAnyAlerts(v, _services[v.id] ?? const []))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle alerts')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.error_outline,
                          size: 48, color: Theme.of(context).colorScheme.error),
                      const SizedBox(height: 12),
                      Text(_error!),
                      const SizedBox(height: 16),
                      FilledButton.tonal(
                          onPressed: _load, child: const Text('Retry')),
                    ],
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: EdgeInsets.all(isDesktop ? 12 : 16),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 700),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Alerts for ${widget.vehicles.length} vehicle'
                                '${widget.vehicles.length == 1 ? '' : 's'}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 8),
                              if (alertVehicles.isEmpty)
                                const Text('No active alerts — all vehicles '
                                    'are up to date on rego and service.')
                              else
                                for (final v in alertVehicles)
                                  _VehicleAlertCard(
                                    vehicle: v,
                                    services: _services[v.id] ?? const [],
                                    regoAlert: _regoAlert(v),
                                    nextService:
                                        _nextService(v, _services[v.id] ?? const []),
                                  ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _VehicleAlertCard extends StatelessWidget {
  const _VehicleAlertCard({
    required this.vehicle,
    required this.services,
    required this.regoAlert,
    required this.nextService,
  });
  final Vehicle vehicle;
  final List<ServiceRecord> services;
  final String? regoAlert;
  final ServiceRecord? nextService;

  static Color _alertColor(String? a) {
    if (a == null || a == 'No rego data') return Colors.grey;
    if (a == 'Expired') return Colors.red;
    if (a.startsWith('Expiring')) return Colors.amber;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.directions_car, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(vehicle.displayName,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                if (regoAlert != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: _alertColor(regoAlert).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(regoAlert!,
                        style: TextStyle(
                          color: _alertColor(regoAlert),
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        )),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (regoAlert != null && regoAlert != 'No rego data') ...[
              Row(
                children: [
                  const Icon(Icons.event, size: 16, color: Colors.grey),
                  const SizedBox(width: 6),
                  Text('Rego: ${vRegoLabel()}',
                      style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
              const SizedBox(height: 10),
            ],
            const Row(
              children: [
                Icon(Icons.build, size: 16, color: Colors.grey),
                SizedBox(width: 6),
                Text('Service', style: TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 6),
            if (nextService != null) ...[
              Text(
                '${nextService!.serviceType} due ${nextService!.nextDueDate ?? 'date unknown'}',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (nextService!.workshop != null)
                Text('at ${nextService!.workshop}',
                    style: Theme.of(context).textTheme.bodySmall),
            ] else ...[
              Text('No upcoming service scheduled.',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }

  String vRegoLabel() => vehicle.formattedRegoExpiry ?? 'unknown';
}
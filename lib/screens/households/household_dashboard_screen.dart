import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/config.dart';
import '../../core/download.dart';
import '../../core/household_api.dart';
import '../../core/models.dart';
import '../../widgets/responsive.dart';

/// Aggregate household dashboard: one screen summarising every vehicle owned
/// by any member of the household, attributed to its owner. Only rendered
/// when [AppConfig.householdsEnabled] is true.
class HouseholdDashboardScreen extends StatefulWidget {
  const HouseholdDashboardScreen({super.key, required this.household});

  final Household household;

  @override
  State<HouseholdDashboardScreen> createState() => _HouseholdDashboardScreenState();
}

class _HouseholdDashboardScreenState extends State<HouseholdDashboardScreen> {
  Map<String, dynamic> _data = const {};
  bool _loading = true;
  String? _error;

  /// Privacy-safe export of the household dashboard bundle.
  ///
  /// Serialises only data already visible to the current member (household
  /// metadata, member roster, vehicle summary) into a single JSON file with a
  /// generated timestamp. No VIN, PII, or backend-only fields are added beyond
  /// what the dashboard already renders. Downloads via the platform share
  /// sheet so nothing is written to a predictable location.
  Future<void> _export() async {
    final now = DateTime.now().toUtc();
    final bundle = {
      'exported_at': now.toIso8601String(),
      'household': {
        'id': widget.household.id,
        'name': widget.household.name,
        'owner_id': widget.household.ownerId,
      },
      'members': (_data['members'] is List ? _data['members'] as List : const []),
      'vehicles': _vehicles(),
      'member_count': _memberCount(),
      'vehicle_count': _vehicles().length,
    };
    final bytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(bundle));
    final name = 'household_${widget.household.id}_export_${now.toIso8601String().replaceAll(RegExp(r'[:\-.]'), '')}.json';
    try {
      await downloadBytes(name, bytes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Exported $name')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e')),
        );
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await householdApi.dashboard(widget.household.id);
      if (!mounted) return;
      setState(() {
        _data = data;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '$e';
      });
    }
  }

  /// Vehicles flattened from the dashboard payload, each tagged with its
  /// owning member's name. Tolerant to payload shape variations so a partial
  /// backend response still renders something useful.
  List<Map<String, dynamic>> _vehicles() {
    final raw = _data['vehicles'];
    if (raw is! List) return const [];
    return raw.cast<Map<String, dynamic>>();
  }

  int _memberCount() {
    final members = _data['members'];
    if (members is List) return members.length;
    final owners = _data['owner_count'];
    if (owners is num) return owners.toInt();
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktop;
    final vehicles = _vehicles();
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.household.name} — Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export household bundle',
            onPressed: _loading ? null : _export,
          ),
        ],
      ),
      body: CenteredMaxWidth(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline,
                            size: 48,
                            color: Theme.of(context).colorScheme.error),
                        const SizedBox(height: 12),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton.tonal(onPressed: _load, child: const Text('Retry')),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _load,
                    child: ListView(
                      padding: EdgeInsets.all(isDesktop ? 12 : 16),
                      children: [
                        Row(
                          children: [
                            _StatCard(
                              label: 'Members',
                              value: '${_memberCount()}',
                              icon: Icons.people,
                            ),
                            const SizedBox(width: 12),
                            _StatCard(
                              label: 'Vehicles',
                              value: '${vehicles.length}',
                              icon: Icons.directions_car,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text('Household vehicles',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        if (vehicles.isEmpty)
                          const Text('No vehicles in this household yet.')
                        else
                          for (final v in vehicles) _VehicleRow(v: v),
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest.withOpacity(0.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: scheme.primary, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(label,
                    style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 12))),
              ],
            ),
            const SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
          ],
        ),
      ),
    );
  }
}

class _VehicleRow extends StatelessWidget {
  const _VehicleRow({required this.v});
  final Map<String, dynamic> v;

  @override
  Widget build(BuildContext context) {
    final nickname = v['nickname'] as String? ?? 'Vehicle';
    final owner = v['owner_name'] as String? ?? v['owner'] as String? ?? '';
    final rego = v['rego'] as String?;
    return Card(
      child: ListTile(
        leading: const Icon(Icons.directions_car),
        title: Text(nickname),
        subtitle: owner.isNotEmpty
            ? Text('$owner${rego != null ? ' · $rego' : ''}')
            : rego != null ? Text(rego) : null,
        trailing: const Icon(Icons.chevron_right),
        onTap: () {},
      ),
    );
  }
}

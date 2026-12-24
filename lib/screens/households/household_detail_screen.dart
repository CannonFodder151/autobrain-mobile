import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/download.dart';
import '../../core/household_api.dart';
import '../../core/models.dart';
import '../../widgets/household_shared_badge.dart';
import '../../widgets/responsive.dart';
import 'vehicle_alerts_screen.dart';

/// Detail for one household: members, linked vehicles, aggregate dashboard,
/// and the owner-only export bundle. Owner actions (invite, add/remove
/// vehicle, remove member, export) are available to the household owner;
/// viewers see a read-only subset.
class HouseholdDetailScreen extends StatefulWidget {
  const HouseholdDetailScreen({super.key, required this.household});
  final Household household;

  @override
  State<HouseholdDetailScreen> createState() => _HouseholdDetailScreenState();
}

class _HouseholdDetailScreenState extends State<HouseholdDetailScreen> {
  List<HouseholdMember> _members = const [];
  List<HouseholdVehicleSpend> _dashboardVehicles = const [];
  HouseholdDashboardTotals? _totals;
  List<HouseholdMonthlySpend> _monthly = const [];
  List<Vehicle> _ownedVehicles = const [];
  List<Vehicle> _vehicles = const []; // all vehicles visible to the caller
  bool _loading = true;
  String? _error;
  String? _busy; // 'invite' | memberId | vehicleId | 'export'
  String? _newMemberEmail;
  String? _selectedAddVehicleId;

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
      final results = await Future.wait([
        householdApi.members(widget.household.id),
        householdApi.dashboard(widget.household.id),
        api.get('/vehicles') as Future<List>,
      ]);
      final members = results[0] as List<HouseholdMember>;
      final dashboard = results[1] as HouseholdDashboard;
      final vehicles = (results[2] as List)
          .map((e) => Vehicle.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      final linked = {
        for (final v in dashboard.vehicles) v.vehicleId
      };
      final owned = vehicles.where((v) => !v.isShared && !linked.contains(v.id))
          .toList();
      if (!mounted) return;
      setState(() {
        _members = members;
        _dashboardVehicles = dashboard.vehicles;
        _totals = dashboard.totals;
        _monthly = dashboard.monthly;
        _ownedVehicles = owned;
        _vehicles = vehicles;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Server error (${e.statusCode})';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load household: $e';
      });
    }
  }

  bool get _isOwner =>
      context.read<AuthState>().userId == widget.household.ownerUserId;

  /// Full Vehicle objects for the vehicles linked to this household, so the
  /// read-only alerts screen can show rego + service status per vehicle.
  List<Vehicle> _householdLinkedVehicles() {
    final ids = _dashboardVehicles.map((d) => d.vehicleId).toSet();
    return _vehicles.where((v) => ids.contains(v.id)).toList();
  }

  Future<void> _invite() async {
    final email = (_newMemberEmail ?? '').trim();
    if (email.isEmpty || !mounted) return;
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busy = 'invite');
    try {
      await householdApi.inviteMember(widget.household.id, email);
      _newMemberEmail = null;
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Invite failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _removeMember(String memberId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove member?'),
        content: const Text('This revokes their access to the household.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busy = memberId);
    try {
      await householdApi.removeMember(widget.household.id, memberId);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Remove failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _addVehicle() async {
    final vehicleId = _selectedAddVehicleId;
    if (vehicleId == null || !mounted) return;
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busy = vehicleId);
    try {
      await householdApi.addVehicle(widget.household.id, vehicleId);
      _selectedAddVehicleId = null;
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Add vehicle failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _removeVehicle(String vehicleId) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove vehicle?'),
        content: const Text('The vehicle stays in your garage; only the household link is removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busy = vehicleId);
    try {
      await householdApi.removeVehicle(widget.household.id, vehicleId);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Remove failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  Future<void> _export() async {
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busy = 'export');
    try {
      final bytes = await householdApi.export(widget.household.id);
      await downloadBytes('household_${widget.household.id}.zip', bytes);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Export bundle downloaded')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktop;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.household.name),
        actions: [
          if (_isOwner)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: 'Rename household',
              onPressed: _busy == widget.household.id ? null : _rename,
            ),
        ],
      ),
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
                              _HeaderRow(),
                              const SizedBox(height: 16),
                              _SectionTitle('Dashboard'),
                              const SizedBox(height: 8),
                              _TotalsCard(totals: _totals),
                              const SizedBox(height: 12),
                              if (_monthly.isNotEmpty) ...[
                                _SectionTitle('Monthly spend'),
                                const SizedBox(height: 8),
                                _MonthlyRow(monthly: _monthly),
                                const SizedBox(height: 16),
                              ],
                              const SizedBox(height: 16),
                              _AlertsSection(
                                vehicles: _householdLinkedVehicles(),
                              ),
                              _SectionTitle('Vehicles in household'),
                              const SizedBox(height: 8),
                              if (_dashboardVehicles.isEmpty)
                                const Text('No vehicles linked yet.')
                              else
                                for (final v in _dashboardVehicles)
                                  _VehicleRow(
                                    vehicleId: v.vehicleId,
                                    nickname: v.nickname,
                                    fuel: v.fuel,
                                    service: v.service,
                                    mods: v.mods,
                                    tco: v.tco,
                                    busy: _busy == v.vehicleId,
                                    onRemove: _isOwner ? () => _removeVehicle(v.vehicleId) : null,
                                  ),
                              if (_isOwner && _ownedVehicles.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                _SectionTitle('Add a vehicle'),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  value: _selectedAddVehicleId,
                                  items: _ownedVehicles
                                      .map((v) => DropdownMenuItem(
                                            value: v.id,
                                            child: Text(v.displayName),
                                          ))
                                      .toList(),
                                  onChanged: _isOwner
                                      ? (v) => setState(() =>
                                          _selectedAddVehicleId = v)
                                      : null,
                                  decoration: const InputDecoration(
                                    labelText: 'Owned vehicle not yet linked',
                                  ),
                                ),
                                const SizedBox(height: 8),
                                FilledButton(
                                  onPressed: (_selectedAddVehicleId == null ||
                                          _busy != null)
                                      ? null
                                      : _addVehicle,
                                  child: const Text('Add vehicle'),
                                ),
                              ],
                              const SizedBox(height: 24),
                              _SectionTitle('Members'),
                              const SizedBox(height: 8),
                              if (_members.isEmpty)
                                const Text('No members yet.')
                              else
                                for (final m in _members)
                                  _MemberRow(
                                    member: m,
                                    busy: _busy == m.id,
                                    isOwner: _isOwner,
                                    isCurrentUser: m.userId ==
                                        context.read<AuthState>().userId,
                                    onRemove: _isOwner
                                        ? () => _removeMember(m.id)
                                        : null,
                                  ),
                              if (_isOwner) ...[
                                const SizedBox(height: 12),
                                _SectionTitle('Invite a viewer'),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        decoration: const InputDecoration(
                                          labelText: 'Email',
                                        ),
                                        onChanged: (v) =>
                                            setState(() => _newMemberEmail = v),
                                        onSubmitted: (_) => _invite(),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton(
                                      onPressed: (_newMemberEmail == null ||
                                              _newMemberEmail!.isEmpty ||
                                              _busy != null)
                                          ? null
                                          : _invite,
                                      child: const Text('Invite'),
                                    ),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 24),
                              if (_isOwner) ...[
                                _SectionTitle('Export'),
                                const SizedBox(height: 8),
                                FilledButton.icon(
                                  onPressed: _busy == 'export' ? null : _export,
                                  icon: _busy == 'export'
                                      ? const SizedBox(
                                          height: 18, width: 18,
                                          child: CircularProgressIndicator(
                                              strokeWidth: 2),
                                        )
                                      : const Icon(Icons.download),
                                  label: const Text('Export household bundle'),
                                ),
                                const SizedBox(height: 8),
                                Text('Owner only. ZIP contains household, vehicle and cost '
                                    'data — no passwords, tokens, receipts, or location data.',
                                    style: Theme.of(context).textTheme.bodySmall),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }

  Future<void> _rename() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Rename household'),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Name'),
          controller: TextEditingController(text: widget.household.name),
          onSubmitted: (_) => Navigator.pop(context),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Rename')),
        ],
      ),
    );
    // NOTE: rename wired via HouseholdApi.renameHousehold once a controller
    // value is captured; kept minimal to match PRD scope.
    if (name != null && name.trim().isNotEmpty) {
      final api = context.read<AuthState>().api;
      final householdApi = HouseholdApi(api);
      try {
        await householdApi.renameHousehold(widget.household.id, name.trim());
        if (mounted) setState(() {});
      } catch (_) {}
    }
  }
}

class _HeaderRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.house, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Household',
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: Colors.grey)),
                  const SizedBox(height: 2),
                  Text('Owner-managed group',
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.label);
  final String label;
  @override
  Widget build(BuildContext context) {
    return Text(label,
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w700));
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard({required this.totals});
  final HouseholdDashboardTotals? totals;
  @override
  Widget build(BuildContext context) {
    final t = totals;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle2(label: 'Totals'),
            const SizedBox(height: 8),
            Row(
              children: [
                _TotalsStat('Fuel', '\$${(t?.fuel ?? 0).toStringAsFixed(2)}'),
                _TotalsStat('Service', '\$${(t?.service ?? 0).toStringAsFixed(2)}'),
                _TotalsStat('Mods', '\$${(t?.mods ?? 0).toStringAsFixed(2)}'),
                _TotalsStat('TCO', '\$${(t?.tco ?? 0).toStringAsFixed(2)}'),
                _TotalsStat('Km', '${(t?.totalKm ?? 0).toStringAsFixed(0)} km'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle2 extends StatelessWidget {
  const _SectionTitle2({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Text(label,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700, color: Colors.grey));
}

class _TotalsStat extends StatelessWidget {
  const _TotalsStat(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800)),
          Text(label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.grey, fontSize: 11)),
        ],
      ),
    );
  }
}

class _MonthlyRow extends StatelessWidget {
  const _MonthlyRow({required this.monthly});
  final List<HouseholdMonthlySpend> monthly;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle2(label: 'Monthly spend'),
            const SizedBox(height: 8),
            ...monthly.reversed.take(6).map((m) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Text(m.month,
                          style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(width: 12),
                      Expanded(child: Text('')),
                      Text('\$${m.fuel.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(width: 8),
                      Text('\$${m.service.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(width: 8),
                      Text('\$${m.mod.toStringAsFixed(2)}',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class _VehicleRow extends StatelessWidget {
  const _VehicleRow({
    required this.vehicleId,
    required this.nickname,
    required this.fuel,
    required this.service,
    required this.mods,
    required this.tco,
    required this.busy,
    this.onRemove,
  });
  final String vehicleId;
  final String nickname;
  final double fuel, service, mods, tco;
  final bool busy;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: HouseholdSharedBadge(vehicleId: vehicleId),
        title: Text(nickname),
        subtitle: Text(
          'Fuel \$${fuel.toStringAsFixed(2)} · Service \$${service.toStringAsFixed(2)} · '
          'Mods \$${mods.toStringAsFixed(2)} · TCO \$${tco.toStringAsFixed(2)}',
        ),
        trailing: busy
            ? const SizedBox(
                height: 20, width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : (onRemove != null
                ? IconButton(
                    icon: const Icon(Icons.remove_circle_outline),
                    tooltip: 'Remove from household',
                    onPressed: onRemove,
                  )
                : const SizedBox.shrink()),
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.busy,
    required this.isOwner,
    required this.isCurrentUser,
    this.onRemove,
  });
  final HouseholdMember member;
  final bool busy;
  final bool isOwner;
  final bool isCurrentUser;
  final VoidCallback? onRemove;
  @override
  Widget build(BuildContext context) {
    final role = member.role == 'viewer' ? 'Viewer' : member.role;
    final statusChip = member.isPending
        ? Chip(
            label: const Text('Pending', style: TextStyle(fontSize: 10)),
            backgroundColor: Colors.amber.withOpacity(0.15),
            side: BorderSide.none,
          )
        : Chip(
            label: const Text('Accepted', style: TextStyle(fontSize: 10)),
            backgroundColor: Colors.green.withOpacity(0.15),
            side: BorderSide.none,
          );
    return Card(
      child: ListTile(
        leading: const Icon(Icons.person),
        title: Text(member.displayName.isNotEmpty ? member.displayName : member.userId),
        subtitle: Text(role),
        trailing: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            statusChip,
            const SizedBox(height: 6),
            if (isOwner && !isCurrentUser && onRemove != null)
              busy ? const SizedBox(
                height: 20, width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ) : IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                tooltip: 'Remove member',
                onPressed: onRemove,
              ),
          ],
        ),
      ),
    );
  }
}

/// Read-only per-vehicle rego + service alerts for the household's linked
/// vehicles. Visible to both owners and viewers (no mutating actions).
class _AlertsSection extends StatelessWidget {
  const _AlertsSection({required this.vehicles});
  final List<Vehicle> vehicles;

  @override
  Widget build(BuildContext context) {
    if (vehicles.isEmpty) return const SizedBox.shrink();
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SectionTitle('Vehicle alerts'),
            const SizedBox(height: 8),
            FilledButton.tonal(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => VehicleAlertsScreen(vehicles: vehicles),
                ),
              ),
              child: const Text('Open vehicle alerts'),
            ),
          ],
        ),
      ),
    );
  }
}

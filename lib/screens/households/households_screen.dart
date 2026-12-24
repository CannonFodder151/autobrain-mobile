import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/connectivity_service.dart';
import '../../core/household_api.dart';
import '../../core/models.dart';
import '../../widgets/responsive.dart';
import '../../widgets/stale_hint.dart';
import 'household_detail_screen.dart';

/// Household hub: list owned households, create a new one, and respond to
/// pending household invites. Hidden when `householdsEnabled` is false
/// (PRD §A8 flag gating).
class HouseholdsScreen extends StatefulWidget {
  const HouseholdsScreen({super.key});

  @override
  State<HouseholdsScreen> createState() => _HouseholdsScreenState();
}

class _HouseholdsScreenState extends State<HouseholdsScreen> {
  List<Household> _households = const [];
  List<HouseholdInvite> _invites = const [];
  bool _loading = true;
  bool _stale = false;
  String? _busyHousehold;
  String? _busyInvite;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    final cached = await api.getCachedDecoded('/households', null);
    if (cached != null) {
      _households = (cached as List)
          .map((e) => Household.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
      _stale = true;
      if (!mounted) return;
      setState(() => _loading = false);
    }
    if (!mounted) return;
    if (!ConnectivityService.instance.isOnline) return;
    try {
      final data = await householdApi.households();
      if (!mounted) return;
      setState(() {
        _households = data;
        _stale = false;
      });
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        // Households feature flag off — treat as empty, not an error.
        if (!mounted) return;
        setState(() {
          _households = const [];
          _stale = false;
        });
      } else if (_households.isEmpty) {
        _stale = true;
      }
    } catch (_) {
      if (_households.isEmpty) _stale = true;
    }
    try {
      final invites = await householdApi.invites();
      if (!mounted) return;
      setState(() => _invites = invites);
    } catch (_) {}
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _create() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _CreateDialog(),
    );
    if (name == null || name.trim().isEmpty || !mounted) return;
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busyHousehold = 'create');
    try {
      await householdApi.createHousehold(name.trim());
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not create household: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyHousehold = null);
    }
  }

  Future<void> _delete(Household h) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete household?'),
        content: Text(
            '${h.name} and its member/vehicle links will be removed. Vehicles stay in your garage.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busyHousehold = h.id);
    try {
      await householdApi.deleteHousehold(h.id);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not delete household: $e')));
      }
    } finally {
      if (mounted) setState(() => _busyHousehold = null);
    }
  }

  Future<void> _respond(String inviteId, String action) async {
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busyInvite = inviteId);
    try {
      if (action == 'accept') {
        await householdApi.acceptInvite(inviteId);
      } else {
        await householdApi.denyInvite(inviteId);
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not $action invite: $e')));
      }
    } finally {
      if (mounted) setState(() => _busyInvite = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final isDesktop = context.isDesktop;
    return Scaffold(
      appBar: AppBar(title: const Text('Households')),
      floatingActionButton: auth.householdsEnabled
          ? FloatingActionButton.extended(
              onPressed: _busyHousehold == 'create' ? null : _create,
              icon: const Icon(Icons.add),
              label: const Text('New household'),
            )
          : null,
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.all(isDesktop ? 12 : 16),
                children: [
                  StaleHint(
                    isStale: _stale,
                    isOffline: !ConnectivityService.instance.isOnline,
                  ),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 700),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Your households',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          if (_households.isEmpty)
                            const Text('No households yet. Create one to group '
                                'your vehicles and invite read-only viewers.')
                          else
                            for (final h in _households)
                              _HouseholdCard(
                                household: h,
                                busy: _busyHousehold == h.id,
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        HouseholdDetailScreen(household: h),
                                  ),
                                ),
                                onDelete: () => _delete(h),
                              ),
                          const SizedBox(height: 24),
                          if (_invites.isNotEmpty) ...[
                            Text('Pending invitations',
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            for (final inv in _invites)
                              _InviteCard(
                                invite: inv,
                                busy: _busyInvite == inv.id,
                                onAccept: () => _respond(inv.id, 'accept'),
                                onDeny: () => _respond(inv.id, 'deny'),
                              ),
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
}

class _CreateDialog extends StatefulWidget {
  @override
  State<_CreateDialog> createState() => _CreateDialogState();
}

class _CreateDialogState extends State<_CreateDialog> {
  final _name = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New household'),
      content: TextField(
        controller: _name,
        autofocus: true,
        decoration: const InputDecoration(labelText: 'Household name'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Cancel')),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: const Text('Create'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    Navigator.pop(context, _name.text.trim());
  }
}

class _HouseholdCard extends StatelessWidget {
  const _HouseholdCard({
    required this.household,
    required this.busy,
    required this.onTap,
    required this.onDelete,
  });
  final Household household;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.house),
        title: Text(household.name),
        subtitle: Text(
          '${household.vehicleCount} vehicle'
          '${household.vehicleCount == 1 ? '' : 's'} · '
          '${household.memberCount} member'
          '${household.memberCount == 1 ? '' : 's'}',
        ),
        trailing: busy
            ? const SizedBox(
                height: 20, width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Delete household',
                    onPressed: onDelete,
                  ),
                ],
              ),
        onTap: onTap,
      ),
    );
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.invite,
    required this.busy,
    required this.onAccept,
    required this.onDeny,
  });
  final HouseholdInvite invite;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDeny;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.person_add_alt_1),
        title: Text('${invite.householdName}'),
        subtitle: Text('Invited by ${invite.invitedBy ?? 'Unknown'} · ${invite.email}'),
        trailing: busy
            ? const SizedBox(
                height: 20, width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(onPressed: onDeny, child: const Text('Deny')),
                  FilledButton(onPressed: onAccept, child: const Text('Accept')),
                ],
              ),
      ),
    );
  }
}

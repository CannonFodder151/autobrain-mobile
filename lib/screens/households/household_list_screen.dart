import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/config.dart';
import '../../core/household_api.dart';
import '../../core/models.dart';
import '../../widgets/responsive.dart';
import 'household_detail_screen.dart';

/// Household list: the households the current user belongs to, plus the
/// ability to create a new household and accept pending invites. Only rendered
/// when [AppConfig.householdsEnabled] is true.
class HouseholdListScreen extends StatefulWidget {
  const HouseholdListScreen({super.key});

  @override
  State<HouseholdListScreen> createState() => _HouseholdListScreenState();
}

class _HouseholdListScreenState extends State<HouseholdListScreen> {
  List<Household> _households = const [];
  List<HouseholdInvite> _invites = const [];
  bool _loading = true;
  String? _error;
  bool _creating = false;
  final _name = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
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
        householdApi.list(),
        householdApi.invites(),
      ]) as List;
      final households = results[0] as List<Household>;
      final invites = results[1] as List<HouseholdInvite>;
      if (!mounted) return;
      setState(() {
        _households = households;
        _invites = invites;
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

  Future<void> _create() async {
    final name = _name.text.trim();
    if (name.isEmpty) return;
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _creating = true);
    try {
      await householdApi.create(name: name);
      _name.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Household created')),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktop;
    return Scaffold(
      appBar: AppBar(title: const Text('Households')),
      body: CenteredMaxWidth(
        child: RefreshIndicator(
          onRefresh: _load,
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
                  : ListView(
                      padding: EdgeInsets.all(isDesktop ? 12 : 16),
                      children: [
                        if (_invites.isNotEmpty) ...[
                          Text('Household invites',
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 6),
                          for (final inv in _invites) _InviteCard(
                            invite: inv,
                            onAccept: () => _accept(inv),
                            onDeny: () => _deny(inv),
                          ),
                          SizedBox(height: isDesktop ? 12 : 16),
                        ],
                        Text('Your households',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        if (_households.isEmpty)
                          const Text('No households yet. Create one below.')
                        else
                          for (final h in _households)
                            Card(
                              child: ListTile(
                                leading: const Icon(Icons.group),
                                title: Text(h.name),
                                subtitle: h.ownerId == context.read<AuthState>().userId
                                    ? const Text('You are the owner')
                                    : const Text('Member'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => HouseholdDetailScreen(household: h),
                                  ),
                                ),
                              ),
                            ),
                        SizedBox(height: isDesktop ? 12 : 16),
                        _CreateHouseholdCard(
                          name: _name,
                          creating: _creating,
                          onCreate: _create,
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Future<void> _accept(HouseholdInvite inv) async {
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    try {
      await householdApi.accept(inv.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invite accepted')),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  Future<void> _deny(HouseholdInvite inv) async {
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    try {
      await householdApi.deny(inv.id);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }
}

class _InviteCard extends StatelessWidget {
  const _InviteCard({
    required this.invite,
    required this.onAccept,
    required this.onDeny,
  });

  final HouseholdInvite invite;
  final VoidCallback onAccept;
  final VoidCallback onDeny;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const Icon(Icons.person_add_alt_1),
        title: Text(invite.householdName),
        subtitle: Text('${invite.email} invited you as ${invite.role} to '
            '${invite.householdName}'),
        trailing: Row(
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

class _CreateHouseholdCard extends StatelessWidget {
  const _CreateHouseholdCard({
    super.key,
    required this.name,
    required this.creating,
    required this.onCreate,
  });

  final TextEditingController name;
  final bool creating;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Create household',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Household name'),
              onSubmitted: (_) => onCreate(),
            ),
            const SizedBox(height: 12),
            FilledButton(onPressed: creating ? null : onCreate,
                child: creating
                    ? SizedBox(
                        height: 20, width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Create household')),
          ],
        ),
      ),
    );
  }
}

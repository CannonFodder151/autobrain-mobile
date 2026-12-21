import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/household_api.dart';
import '../../core/models.dart';
import '../../widgets/responsive.dart';

/// Household detail: member roster with owner/viewer roles, invite new
/// members, and remove members. Owners can manage members; viewers cannot.
class HouseholdDetailScreen extends StatefulWidget {
  const HouseholdDetailScreen({super.key, required this.household});

  final Household household;

  @override
  State<HouseholdDetailScreen> createState() => _HouseholdDetailScreenState();
}

class _HouseholdDetailScreenState extends State<HouseholdDetailScreen> {
  List<HouseholdMember> _members = const [];
  bool _loading = true;
  String? _error;
  bool _busy = false;
  final _email = TextEditingController();
  String _role = 'viewer';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _email.dispose();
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
      final members = await householdApi.members(widget.household.id);
      if (!mounted) return;
      setState(() {
        _members = members;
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

  Future<void> _invite() async {
    final email = _email.text.trim();
    if (email.isEmpty) return;
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busy = true);
    try {
      await householdApi.invite(
        householdId: widget.household.id,
        email: email,
        role: _role,
      );
      _email.clear();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invite sent')),
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove(HouseholdMember member) async {
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Remove member?'),
        content: Text('${member.userEmail ?? member.userDisplayName} will lose '
            'access to this household.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await householdApi.removeMember(widget.household.id, member.id);
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthState>();
    final isOwner = _members.any((m) => m.userId == auth.userId && m.isOwner);
    final isBusy = _busy;
    return Scaffold(
      appBar: AppBar(title: Text(widget.household.name)),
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
                      padding: EdgeInsets.all(16),
                      children: [
                        if (!isOwner)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'You have viewer access. '
                              'You can view this household but not invite or remove members.',
                              style: TextStyle(
                                  color: Theme.of(context).colorScheme.secondary),
                            ),
                          ),
                        Text('Members (${ _members.length })',
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 6),
                        for (final m in _members)
                          Card(
                            child: ListTile(
                              leading: Icon(m.isOwner ? Icons.verified_user : Icons.person),
                              title: Text(m.userDisplayName ?? m.userEmail ?? 'Unknown'),
                              subtitle: Text('${m.userEmail ?? ''}\n'
                                  '${m.isOwner ? 'Owner' : 'Viewer'}'),
                              trailing: (isOwner && !m.isOwner)
                                  ? IconButton(
                                      tooltip: 'Remove access',
                                      icon: const Icon(Icons.remove_circle_outline),
                                      onPressed: isBusy ? null : () => _remove(m),
                                    )
                                  : null,
                            ),
                          ),
                        if (isOwner) ...[
                          const SizedBox(height: 16),
                          _InviteMemberCard(
                            email: _email,
                            role: _role,
                            busy: isBusy,
                            onChangeRole: (v) => setState(() => _role = v),
                            onInvite: _invite,
                          ),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }
}

class _InviteMemberCard extends StatelessWidget {
  const _InviteMemberCard({
    super.key,
    required this.email,
    required this.role,
    required this.busy,
    required this.onChangeRole,
    required this.onInvite,
  });

  final TextEditingController email;
  final String role;
  final bool busy;
  final ValueChanged<String> onChangeRole;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Invite member',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email of the person to invite'),
              onSubmitted: (_) => onInvite(),
            ),
            const SizedBox(height: 12),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'owner', label: Text('Owner')),
                ButtonSegment(value: 'viewer', label: Text('Viewer')),
              ],
              selected: {role},
              onSelectionChanged: (s) => onChangeRole(s.first),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: busy ? null : onInvite,
              child: busy
                  ? SizedBox(
                      height: 20, width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Invite'),
            ),
          ],
        ),
      ),
    );
  }
}

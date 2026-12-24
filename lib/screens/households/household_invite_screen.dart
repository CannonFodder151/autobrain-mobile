import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/household_api.dart';
import '../../core/models.dart';
import '../../widgets/responsive.dart';

/// Deep-link accept/decline screen for household invites.
///
/// Invites arrive via email as `/household-invites/{id}/accept|deny`. When the
/// user lands logged in, [app.dart] routes them here; this screen resolves the
/// invite from the current inbox and lets the owner act on it. Hidden when
/// `householdsEnabled` is false (PRD §A8).
class HouseholdInviteScreen extends StatefulWidget {
  const HouseholdInviteScreen({super.key, required this.inviteId});
  final String inviteId;

  @override
  State<HouseholdInviteScreen> createState() => _HouseholdInviteScreenState();
}

class _HouseholdInviteScreenState extends State<HouseholdInviteScreen> {
  HouseholdInvite? _invite;
  bool _loading = true;
  bool _busy = false;
  String? _error;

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
      final invites = await householdApi.invites();
      if (!mounted) return;
      setState(() {
        _invite = invites.where((i) => i.id == widget.inviteId).firstOrNull;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load invite: ${e.message}';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Could not load invite: $e';
      });
    }
  }

  Future<void> _act(bool accept) async {
    if (_busy || _invite == null || !mounted) return;
    final api = context.read<AuthState>().api;
    final householdApi = HouseholdApi(api);
    setState(() => _busy = true);
    try {
      await (accept ? householdApi.acceptInvite : householdApi.denyInvite)(
        widget.inviteId,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(accept ? 'Could not accept: $e' : 'Could not deny: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = context.isDesktop;
    return Scaffold(
      appBar: AppBar(title: const Text('Household invitation')),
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
              : _invite == null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.inbox_outlined, size: 48),
                            const SizedBox(height: 12),
                            const Text('This invitation is no longer pending.'),
                            const SizedBox(height: 16),
                            FilledButton.tonal(
                              onPressed: () => Navigator.of(context).pop(),
                              child: const Text('Back'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: EdgeInsets.all(isDesktop ? 12 : 16),
                        children: [
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  const SizedBox(height: 12),
                                  Card(
                                    child: Padding(
                                      padding: const EdgeInsets.all(20),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const Row(
                                            children: [
                                              Icon(Icons.mail_outline, size: 28),
                                              SizedBox(width: 12),
                                              Text(
                                                'You have been invited to a household',
                                                style: TextStyle(
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            'Household: ${_invite!.householdName}',
                                            style: Theme.of(context)
                                                .textTheme.titleMedium,
                                          ),
                                          if (_invite!.email.isNotEmpty)
                                            Text('Invited to: ${_invite!.email}',
                                                style: Theme.of(context)
                                                    .textTheme.bodySmall),
                                          const SizedBox(height: 8),
                                          Text(
                                            'Accepting joins your account as a viewer '
                                            'on the shared read-only dashboard.',
                                            style: Theme.of(context)
                                                .textTheme.bodySmall,
                                          ),
                                          const SizedBox(height: 20),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: OutlinedButton(
                                                  onPressed: _busy
                                                      ? null
                                                      : () => _act(false),
                                                  child: const Text('Deny'),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: FilledButton(
                                                  onPressed: _busy
                                                      ? null
                                                      : () => _act(true),
                                                  child: _busy
                                                      ? const SizedBox(
                                                          height: 18,
                                                          width: 18,
                                                          child:
                                                              CircularProgressIndicator(
                                                                  strokeWidth: 2),
                                                        )
                                                      : const Text('Accept'),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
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
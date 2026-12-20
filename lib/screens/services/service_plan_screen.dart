import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/models.dart';
import 'service_plan_copy.dart';
import 'service_prediction_screen.dart';

class ServicePlanScreen extends StatefulWidget {
  const ServicePlanScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  State<ServicePlanScreen> createState() => _ServicePlanScreenState();
}

class _ServicePlanScreenState extends State<ServicePlanScreen> {
  ServicePlan? _plan;
  bool _loading = true;
  bool _unavailable = false;
  String? _error;
  final Set<String> _scheduled = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _unavailable = false;
    });
    try {
      final api = context.read<AuthState>().api;
      final data =
          await api.get('/vehicles/${widget.vehicleId}/service-plan') as Map<String, dynamic>;
      if (!mounted) return;
      setState(() => _plan = ServicePlan.fromJson(data));
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 404) {
        setState(() => _unavailable = true);
      } else {
        setState(() => _error = '$e');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _schedule(ServicePlanSuggestion s) async {
    try {
      final api = context.read<AuthState>().api;
      List<dynamic> items = const [];
      try {
        final suggest = await api.post(
          '/vehicles/${widget.vehicleId}/parts/suggest-for-service',
          {'service_type': s.serviceType},
        ) as Map<String, dynamic>;
        items = (suggest['items'] as List? ?? []).toList();
      } catch (_) {
        items = const [];
      }
      await api.post(
        '/vehicles/${widget.vehicleId}/services',
        scheduledServicePayload(s, items: items),
      );
      if (!mounted) return;
      setState(() => _scheduled.add(s.serviceType));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Added to Upcoming services')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$e')));
      }
    }
  }

  void _openPrediction() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ServicePredictionScreen(vehicleId: widget.vehicleId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Service plan')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _Disclaimer(),
            const SizedBox(height: 12),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_unavailable) ...[
              Text(servicePlanUnavailableLabel,
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              const Text(servicePlanUnavailableCopy),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _openPrediction,
                icon: const Icon(Icons.smart_toy, size: 18),
                label: const Text('Open AI service prediction'),
              ),
            ] else if (_error != null) ...[
              Text(_error!, style: TextStyle(color: Colors.red.shade700)),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Try again'),
              ),
            ] else if (_plan == null || _plan!.suggestions.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text('No service suggestions yet.'),
              )
            else
              for (final s in _plan!.suggestions)
                _SuggestionCard(
                  suggestion: s,
                  scheduled: _scheduled.contains(s.serviceType),
                  onSchedule: () => _schedule(s),
                ),
          ],
        ),
      ),
    );
  }
}

class _Disclaimer extends StatelessWidget {
  const _Disclaimer();

  @override
  Widget build(BuildContext context) => Card(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Padding(
          padding: EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline, size: 18),
              SizedBox(width: 8),
              Expanded(child: Text(servicePlanDisclaimer)),
            ],
          ),
        ),
      );
}

class _SuggestionCard extends StatelessWidget {
  const _SuggestionCard({
    required this.suggestion,
    required this.scheduled,
    required this.onSchedule,
  });

  final ServicePlanSuggestion suggestion;
  final bool scheduled;
  final VoidCallback onSchedule;

  @override
  Widget build(BuildContext context) {
    final s = suggestion;
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(serviceTypeLabel(s.serviceType),
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                Chip(
                  label: Text(s.isSafety ? 'Safety' : 'Routine'),
                  visualDensity: VisualDensity.compact,
                  backgroundColor: s.isSafety
                      ? Colors.red.shade100
                      : theme.colorScheme.surfaceContainerHighest,
                ),
              ],
            ),
            if (s.isSafety) ...[
              const SizedBox(height: 4),
              Text(priorityLabel(s.priority),
                  style: TextStyle(
                      color: Colors.red.shade800, fontWeight: FontWeight.w600)),
            ],
            const SizedBox(height: 8),
            _Line('Due', '${dueInLabel(s.dueInKm)} · by ${s.nextDueDate}'),
            _Line('Next due', '${s.nextDueKm} km on ${s.nextDueDate}'),
            _Line('Confidence',
                confidenceLabel(s.confidence, s.confidenceBasis)),
            _Line('Source', sourceLabel(s.source)),
            if (s.diagnosticRefs.isNotEmpty)
              _Line(
                'Diagnostic',
                'Open diagnostic flagged (${s.diagnosticRefs.map((d) => d.severity).join(', ')}) — inspection/repair advised',
              ),
            if (s.rationale.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Rationale', style: theme.textTheme.labelLarge),
              const SizedBox(height: 2),
              Text(s.rationale, style: theme.textTheme.bodyMedium),
            ],
            if (s.basis.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Basis', style: theme.textTheme.labelLarge),
              const SizedBox(height: 2),
              for (final b in s.basis)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    b.value.isEmpty
                        ? '• ${basisLabel(b.signal)}: ${b.explanation}'
                        : '• ${basisLabel(b.signal)}: ${b.explanation} (${b.value})',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
            const SizedBox(height: 12),
            FilledButton.tonalIcon(
              onPressed: scheduled ? null : onSchedule,
              icon: const Icon(Icons.schedule, size: 18),
              label: Text(scheduled ? 'Added to schedule' : 'Add to schedule'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 2, child: Text(label)),
            const SizedBox(width: 8),
            Expanded(
              flex: 5,
              child: Text(value,
                  style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}

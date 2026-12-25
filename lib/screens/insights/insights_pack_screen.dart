library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/auth_state.dart';
import '../../core/api_client.dart';
import '../../core/models.dart';
import '../../core/download.dart';

/// Ownership Insights report screen (AUT-405 Phase 1).
///
/// Gated behind [AuthState.insightsPackEnabled]. Fetches the pack from
/// `GET /vehicles/{vehicleId}/insights-pack` and offers a PDF export via
/// `GET /vehicles/{vehicleId}/insights-pack/export?format=pdf`. Renders the
/// readiness score, valuation, trend and TCO sections, plus empty/insufficient
/// history states.
class InsightsPackScreen extends StatefulWidget {
  const InsightsPackScreen({super.key, required this.vehicleId});

  final String vehicleId;

  @override
  State<InsightsPackScreen> createState() => _InsightsPackScreenState();
}

class _InsightsPackScreenState extends State<InsightsPackScreen> {
  InsightsPack? _pack;
  bool _loading = true;
  String? _error;

  Future<void> _load() async {
    final api = context.read<AuthState>().api;
    setState(() {
      _loading = true;
      _error = null;
      _pack = null;
    });
    try {
      final pack = InsightsPack.fromJson(await api.insightsPack(widget.vehicleId));
      setState(() => _pack = pack);
    } on ApiException catch (e) {
      // 404/403 means the feature is off on this server: hide gracefully,
      // no error toast per AUT-405 deliverable 3.
      if (e.statusCode == 404 || e.statusCode == 403) {
        setState(() => _pack = null);
      } else {
        setState(() => _error = e.message);
      }
    } catch (e) {
      setState(() => _error = '$e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _exportPdf() async {
    final api = context.read<AuthState>().api;
    try {
      final bytes = await api.export(
          '/vehicles/${widget.vehicleId}/insights-pack/export?format=pdf');
      await downloadBytes(
          'ownership-report-${widget.vehicleId}.pdf', bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('PDF export failed: $e')));
      }
    }
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Ownership Insights')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      _pack?.vehicleId.isNotEmpty == true
                          ? _pack!.vehicleId
                          : 'Vehicle',
                      style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  if (_pack != null && _pack!.sample)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Chip(
                        label: const Text(
                            'Sample data — not real records'),
                        backgroundColor:
                            theme.colorScheme.secondaryContainer,
                        avatar: const Icon(Icons.info_outline,
                            size: 16, color: Colors.grey),
                      ),
                    ),
                  const SizedBox(height: 12),
                  if (_error != null)
                    Card(
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline,
                                color: Colors.red),
                            const SizedBox(width: 12),
                            Expanded(child: Text(_error!)),
                          ],
                        ),
                      ),
                    ),
                  if (_pack == null) ...[
                    const Text(
                        'Insights are not available on this server. '
                        'Ask your admin to enable the ownership insights pack.'),
                    const SizedBox(height: 16),
                    const Text(
                        'Keep logging service records, fuel and valuations so '
                        'the report has enough history to build.'),
                  ] else ...[
                    _ReadinessCard(readiness: _pack!.readiness),
                    const SizedBox(height: 12),
                    _FactorsCard(factors: _pack!.factors),
                    const SizedBox(height: 12),
                    _ValuationCard(valuation: _pack!.valuation),
                    const SizedBox(height: 12),
                    _TrendCard(trend: _pack!.trend),
                    const SizedBox(height: 12),
                    _TcoCard(tco: _pack!.tco),
                    const SizedBox(height: 12),
                    _DisclaimerCard(disclaimer: _pack!.disclaimer),
                    const SizedBox(height: 24),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: _exportPdf,
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text('Download PDF report'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({required this.readiness});
  final ReadinessScore readiness;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Readiness score',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(
                  readiness.hasScore ? readiness.score.toString() : '—',
                  style: theme.textTheme.displayMedium?.copyWith(
                      fontWeight: FontWeight.bold)),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Band',
                        style: theme.textTheme.bodySmall),
                    Text(readiness.band,
                        style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold)),
                  ],
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('Confidence',
                        style: theme.textTheme.bodySmall),
                    Text(readiness.confidence,
                        style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
            if (readiness.heuristicLabel != null) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.lightbulb_outline,
                      size: 16, color: Colors.amber),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      readiness.heuristicLabel!,
                      style: theme.textTheme.bodySmall?.copyWith(
                          color: Colors.amber[800]),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FactorsCard extends StatelessWidget {
  const _FactorsCard({required this.factors});
  final List<InsightFactor> factors;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Factors',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (factors.isEmpty)
              Text('No factor data available.',
                  style: theme.textTheme.bodySmall)
            else
              ...factors.map((f) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: Text(
                            '${f.label}${f.impact.isNotEmpty ? ' (${f.impact})' : ''}',
                            softWrap: true,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: Text(
                            f.explanation,
                            softWrap: true,
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}

class _ValuationCard extends StatelessWidget {
  const _ValuationCard({required this.valuation});
  final ValuationSection valuation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Valuation estimate',
                    style: theme.textTheme.titleMedium),
                const Spacer(),
                Text(valuation.label,
                    style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            if (valuation.hasValue)
              Text(
                '\$${valuation.estimatedValue!.toStringAsFixed(0)}',
                style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.bold),
              )
            else
              Text('No valuation available.',
                  style: theme.textTheme.bodyMedium),
            const SizedBox(height: 4),
            if (valuation.hasValue)
              Text(
                  'Range \$${valuation.low!.toStringAsFixed(0)} – '
                  '\$${valuation.high!.toStringAsFixed(0)}',
                  style: theme.textTheme.bodySmall),
            if (valuation.drivers.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Drivers',
                  style: theme.textTheme.bodySmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: valuation.drivers
                    .map((d) => Chip(label: Text(d)))
                    .toList(),
              ),
            ],
            const SizedBox(height: 8),
            Text(_marketNote(valuation.marketFreshness),
                style: theme.textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  String _marketNote(String freshness) {
    switch (freshness) {
      case 'fresh':
        return 'Market data fresh.';
      case 'stale':
        return 'Market data stale — treat estimate as indicative.';
      case 'unavailable':
        return 'Market data unavailable.';
      default:
        return 'Market note unavailable.';
    }
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.trend});
  final TrendSection trend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Valuation trend',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (!trend.enoughHistory)
              Text(
                'Not enough history yet — save at least two valuations to '
                'see a trend.',
                style: theme.textTheme.bodyMedium)
            else
              ...trend.snapshots
                  .take(12)
                  .map((s) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Text(s.date,
                                style: theme.textTheme.bodyMedium),
                            const Spacer(),
                            Text('\$${s.value.toStringAsFixed(0)}',
                                style: theme.textTheme.bodyMedium),
                          ],
                        ),
                      )),
          ],
        ),
      ),
    );
  }
}

class _TcoCard extends StatelessWidget {
  const _TcoCard({required this.tco});
  final TcoSection tco;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Total cost of ownership',
                    style: theme.textTheme.titleMedium),
                const Spacer(),
                Text(tco.forecast.label.isEmpty ? 'Forecast' : tco.forecast.label,
                    style: theme.textTheme.bodySmall),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(child: _Stat(label: 'Total', value: '\$${tco.total.toStringAsFixed(0)}')),
                Expanded(child: _Stat(label: 'Monthly spend', value: '\$${tco.monthlySpend.toStringAsFixed(0)}')),
              ],
            ),
            const SizedBox(height: 8),
            Text('12-month forecast',
                style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text('\$${tco.forecast.next12Months.toStringAsFixed(0)}',
                style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold)),
            if (tco.forecast.basis.isNotEmpty)
              Text('Basis: ${tco.forecast.basis}',
                  style: theme.textTheme.bodySmall),
            if (tco.forecast.heuristicLabel.isNotEmpty)
              Text(tco.forecast.heuristicLabel,
                  style: theme.textTheme.bodySmall),
            if (tco.insights.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Insights',
                  style: theme.textTheme.titleMedium),
              ...tco.insights.map((i) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text('• $i',
                        style: theme.textTheme.bodyMedium),
                  )),
            ],
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(value,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold)),
        ],
      );
}

class _DisclaimerCard extends StatelessWidget {
  const _DisclaimerCard({required this.disclaimer});
  final String? disclaimer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.5),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Text(
          disclaimer ??
              'This report is an indicative estimate only and is not financial '
              'or valuation advice.',
          style: theme.textTheme.bodySmall,
        ),
      ),
    );
  }
}

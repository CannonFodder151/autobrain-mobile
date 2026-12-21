import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/download.dart';
import '../../core/models.dart';
import '../../services/insights_pack_api.dart';

/// Persists a shared/exported PDF. Defaults to the system share sheet
/// (share_plus + path_provider via [downloadBytes]); injectable for tests.
typedef SharePdf = Future<void> Function(String filename, List<int> bytes);

/// Canonical disclaimer shown in every report.
const String kCanonicalDisclaimer =
    'This report is generated from the records you have logged and the '
    'valuation and cost models used by AutoBrain. It is an estimate, not a '
    'guaranteed sale price or financial advice. Figures can change as new '
    'records and market data become available.';

/// Ownership Insights report (AUT-1676). Reached from the vehicle dashboard
/// and the analytics screen. The entry is hidden automatically when the pack is
/// disabled server-side (`INSIGHTS_PACK_ENABLED` returns 404/403).
class OwnershipInsightsScreen extends StatefulWidget {
  const OwnershipInsightsScreen({
    super.key,
    required this.vehicleId,
    this.onSharePdf,
  });

  final String vehicleId;

  /// Test seam: receives exported PDF bytes instead of hitting the OS share sheet.
  final SharePdf? onSharePdf;

  @override
  State<OwnershipInsightsScreen> createState() => _OwnershipInsightsScreenState();
}

class _OwnershipInsightsScreenState extends State<OwnershipInsightsScreen> {
  late final InsightsPackApi _api;
  InsightsPack? _pack;
  bool _loading = true;
  Object? _error;
  bool _exporting = false;

  @override
  void initState() {
    super.initState();
    _api = InsightsPackApi(context.read<AuthState>().api);
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pack = await _api.getPack(widget.vehicleId);
      if (!mounted) return;
      setState(() {
        _pack = pack;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e;
        _loading = false;
      });
    }
  }

  Future<void> _exportPdf({required bool shareOnly}) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final bytes = await _api.exportPdf(widget.vehicleId);
      await (widget.onSharePdf ?? downloadBytes)('ownership_insights.pdf', bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(shareOnly ? 'Report shared' : 'PDF exported'),
      ));
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: ${e.message}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pack = _pack;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ownership Insights'),
        actions: [
          if (pack != null && !_exporting)
            IconButton(
              icon: const Icon(Icons.share),
              tooltip: 'Share report (PDF)',
              onPressed: () => _exportPdf(shareOnly: true),
            ),
          if (pack != null)
            IconButton(
              icon: const Icon(Icons.description),
              tooltip: 'Export PDF',
              onPressed: _exporting
                  ? null
                  : () => _exportPdf(shareOnly: false),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_pack == null) {
      if (_error != null && _isUnavailable(_error!)) {
        return _UnavailableView(
          message: 'Ownership Insights is not available for this vehicle. '
              'It may be turned off or you may not have access.',
          onRetry: _load,
        );
      }
      return _ErrorView(
        message: _error == null
            ? 'Could not load your ownership report.'
            : 'Could not load your ownership report: $_error',
        onRetry: _load,
      );
    }

    final pack = _pack!;
    final theme = Theme.of(context);
    final empty = pack.insufficientHistory || _isEmpty(pack);

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (pack.sample) ...[
            _SampleBanner(),
            const SizedBox(height: 12),
          ],
          if (empty) ...[
            _InsufficientView(pack: pack),
            const SizedBox(height: 12),
          ],
          _ReadinessCard(pack: pack),
          const SizedBox(height: 12),
          _ValuationCard(section: pack.valuation),
          const SizedBox(height: 12),
          _TrendCard(trend: pack.trend),
          const SizedBox(height: 12),
          _TcoCard(tco: pack.tco),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Disclaimer',
                      style: theme.textTheme.titleSmall),
                  const SizedBox(height: 8),
                  Text(pack.disclaimer ?? kCanonicalDisclaimer,
                      style: theme.textTheme.bodySmall),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isEmpty(InsightsPack pack) =>
      !pack.readiness.hasScore &&
      !pack.valuation.hasValue &&
      pack.trend.snapshots.isEmpty &&
      pack.tco.total == 0;

  static bool _isUnavailable(Object error) =>
      error is ApiException && (error.statusCode == 404 || error.statusCode == 403);
}

class _ReadinessCard extends StatelessWidget {
  const _ReadinessCard({required this.pack});
  final InsightsPack pack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final r = pack.readiness;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Readiness', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text('${r.score}',
                    style: theme.textTheme.displaySmall
                        ?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(r.band,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text('Confidence: ${r.confidence}',
                        style: theme.textTheme.bodySmall),
                    if (r.heuristicLabel != null && r.heuristicLabel!.isNotEmpty)
                      Text(r.heuristicLabel!,
                          style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text('Factors', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            if (pack.factors.isEmpty)
              Text('No factors available yet.',
                  style: theme.textTheme.bodySmall)
            else
              for (final f in pack.factors)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _ImpactBadge(impact: f.impact),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(f.label,
                                style: const TextStyle(fontWeight: FontWeight.w600)),
                            Text(f.explanation,
                                style: theme.textTheme.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _ImpactBadge extends StatelessWidget {
  const _ImpactBadge({required this.impact});
  final String impact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (color, icon) = switch (impact) {
      'positive' => (Colors.green, Icons.arrow_upward),
      'negative' => (scheme.error, Icons.arrow_downward),
      _ => (scheme.onSurfaceVariant, Icons.remove),
    };
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 16, color: color),
    );
  }
}

class _ValuationCard extends StatelessWidget {
  const _ValuationCard({required this.section});
  final ValuationSection section;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!section.hasValue) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Valuation', style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text('No valuation yet. Generate a valuation to see an estimate '
                  'range and drivers here.',
                  style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Valuation', style: theme.textTheme.titleMedium),
                const Spacer(),
                Text(section.label,
                    style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.primary)),
              ],
            ),
            const SizedBox(height: 8),
            Text('\$${section.estimatedValue!.round()}',
                style: theme.textTheme.displaySmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            if (section.low != null && section.high != null)
              Text('Range \$${section.low!.round()} – \$${section.high!.round()}',
                  style: theme.textTheme.bodySmall),
            const SizedBox(height: 8),
            Text('Drivers', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            if (section.drivers.isEmpty)
              Text('No drivers available yet.',
                  style: theme.textTheme.bodySmall)
            else
              for (final d in section.drivers)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('• $d', style: theme.textTheme.bodySmall),
                ),
            const SizedBox(height: 8),
            _MarketNote(freshness: section.marketFreshness),
          ],
        ),
      ),
    );
  }
}

class _MarketNote extends StatelessWidget {
  const _MarketNote({required this.freshness});
  final String freshness;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (text, color) = switch (freshness) {
      'fresh' => ('Market data is current.', theme.colorScheme.primary),
      'stale' => ('Market data is stale — this estimate may lag recent listings.',
          theme.colorScheme.secondary),
      _ => ('Market data is unavailable — using the built-in model.',
          theme.colorScheme.onSurfaceVariant),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 16, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text, style: theme.textTheme.bodySmall?.copyWith(color: color)),
        ),
      ],
    );
  }
}

class _TrendCard extends StatelessWidget {
  const _TrendCard({required this.trend});
  final TrendSection trend;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final enough = trend.enoughHistory && trend.snapshots.isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Valuation trend', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            if (enough)
              for (final s in trend.snapshots)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(s.date,
                            style: theme.textTheme.bodySmall),
                      ),
                      Text('\$${s.value.round()}',
                          style: theme.textTheme.bodySmall
                              ?.copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                )
            else
              Text(
                'Not enough history yet. Log more records or generate a '
                'valuation to start tracking trends.',
                style: theme.textTheme.bodySmall,
              ),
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
            Text('Cost of ownership', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Total \$${tco.total.toStringAsFixed(0)}'
                '  ·  Monthly \$${tco.monthlySpend.toStringAsFixed(0)}',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            if (tco.monthly.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Monthly spend', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              for (final m in tco.monthly)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(m.month,
                            style: theme.textTheme.bodySmall),
                      ),
                      Text(
                        'Fuel \$${m.fuel.toStringAsFixed(0)} · '
                        'Service \$${m.service.toStringAsFixed(0)} · '
                        'Mods \$${m.mod.toStringAsFixed(0)}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 8),
            Text('12-month forecast', style: theme.textTheme.titleSmall),
            Text('\$${tco.forecast.next12Months.toStringAsFixed(0)} '
                '(${tco.forecast.label})',
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
            Text('Basis: ${tco.forecast.basis}',
                style: theme.textTheme.bodySmall),
            Text('Heuristic: ${tco.forecast.heuristicLabel}',
                style: theme.textTheme.bodySmall),
            if (tco.insights.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('Insights', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              for (final i in tco.insights)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text('• $i', style: theme.textTheme.bodySmall),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InsufficientView extends StatelessWidget {
  const _InsufficientView({required this.pack});
  final InsightsPack pack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.history_edu, color: theme.colorScheme.onSecondaryContainer),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Not enough history yet',
                      style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSecondaryContainer)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Fresh accounts show this by default. Log more records or '
              'generate a valuation to build a meaningful insights report.',
              style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSecondaryContainer),
            ),
          ],
        ),
      ),
    );
  }
}

class _SampleBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final amber = const Color(0xFFF59E0B);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: amber.withOpacity(0.14),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sample data — not real records',
              style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700, color: amber),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: colorScheme.error),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

class _UnavailableView extends StatelessWidget {
  const _UnavailableView({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 48, color: colorScheme.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

/// A gated entry point that hides itself when the pack endpoint answers 404/403
/// (`INSIGHTS_PACK_ENABLED` off). [builder] renders the visible entry.
class InsightsEntry extends StatefulWidget {
  const InsightsEntry({
    super.key,
    required this.vehicleId,
    required this.builder,
  });

  final String vehicleId;
  final WidgetBuilder builder;

  @override
  State<InsightsEntry> createState() => _InsightsEntryState();
}

class _InsightsEntryState extends State<InsightsEntry> {
  bool? _enabled;

  @override
  void initState() {
    super.initState();
    _probe();
  }

  Future<void> _probe() async {
    final api = context.read<AuthState>().api;
    final enabled = await InsightsPackApi(api).isEnabled(widget.vehicleId);
    if (!mounted) return;
    setState(() => _enabled = enabled);
  }

  @override
  Widget build(BuildContext context) {
    if (_enabled != true) return const SizedBox.shrink();
    return widget.builder(context);
  }
}

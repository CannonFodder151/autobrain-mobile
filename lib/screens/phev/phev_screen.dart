import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/download.dart';
import '../../core/models.dart';

/// PHEV dual-source dashboard: combined efficiency/cost metrics, unified
/// charge + fuel timeline, AI mode-switch recommendations and CSV export.
///
/// Consumes the AUT-459 backend routes under `/vehicles/{id}/phev/`.
class PhevScreen extends StatefulWidget {
  const PhevScreen({super.key, required this.vehicleId});
  final String vehicleId;

  @override
  State<PhevScreen> createState() => _PhevScreenState();
}

class _PhevScreenState extends State<PhevScreen> {
  PhevMetrics? _metrics;
  PhevTimeline? _timeline;
  PhevRecommendations? _recommendations;
  bool _loading = true;
  String? _error;
  int _periodDays = 365; // 0 = all time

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
      final results = await Future.wait([
        api.get(
          '/vehicles/${widget.vehicleId}/phev/metrics',
          query: _periodDays > 0 ? {'period_days': '$_periodDays'} : null,
        ),
        api.get('/vehicles/${widget.vehicleId}/phev/timeline'),
        api.get('/vehicles/${widget.vehicleId}/phev/recommendations'),
      ]);
      if (!mounted) return;
      setState(() {
        _metrics = PhevMetrics.fromJson(results[0] as Map<String, dynamic>);
        _timeline = PhevTimeline.fromJson(results[1] as Map<String, dynamic>);
        _recommendations = PhevRecommendations.fromJson(
          results[2] as Map<String, dynamic>,
        );
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      final message = e is ApiException && e.statusCode == 404
          ? 'PHEV dual-source data is not available yet. It requires the backend dual-source API (AUT-459).'
          : 'Could not load PHEV data: $e';
      setState(() {
        _loading = false;
        if (_metrics == null) _error = message;
      });
      if (_metrics != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  Future<void> _export({required bool allTime}) async {
    final api = context.read<AuthState>().api;
    final now = DateTime.now();
    final fy = now.month >= 7 ? now.year + 1 : now.year;
    try {
      final bytes = await api.export(
        '/vehicles/${widget.vehicleId}/phev/export.csv'
        '${allTime ? '' : '?fy=$fy'}',
      );
      final name = 'phev${allTime ? '' : '-FY$fy'}.csv';
      await downloadBytes(name, bytes);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Exported $name')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('PHEV dual-source'),
          actions: [
            PopupMenuButton<bool>(
              tooltip: 'Export CSV',
              icon: const Icon(Icons.download_outlined),
              onSelected: (allTime) => _export(allTime: allTime),
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: false,
                  child: Text('Export CSV (this FY)'),
                ),
                PopupMenuItem(
                  value: true,
                  child: Text('Export CSV (all time)'),
                ),
              ],
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Metrics'),
              Tab(text: 'Timeline'),
              Tab(text: 'Advice'),
            ],
          ),
        ),
        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    final metrics = _metrics;
    if (metrics == null && _loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (metrics == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.electric_bolt, size: 40),
              const SizedBox(height: 12),
              Text(_error ?? 'No PHEV data yet', textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(onPressed: _load, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    return Column(
      children: [
        if (_loading) const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: TabBarView(
              children: [
                _metricsTab(metrics),
                _timelineTab(),
                _recommendationsTab(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _metricsTab(PhevMetrics m) {
    return ListView(
      padding: const EdgeInsets.all(16),
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Combined efficiency & cost',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            DropdownButton<int>(
              value: _periodDays,
              onChanged: (v) {
                if (v == null || v == _periodDays) return;
                setState(() => _periodDays = v);
                _load();
              },
              items: const [
                DropdownMenuItem(value: 30, child: Text('30 days')),
                DropdownMenuItem(value: 90, child: Text('90 days')),
                DropdownMenuItem(value: 365, child: Text('12 months')),
                DropdownMenuItem(value: 0, child: Text('All time')),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Unified running cost',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  _fmt(
                    m.costPer100km,
                    prefix: '\$',
                    suffix: ' / 100 km',
                    digits: 2,
                  ),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                Text(
                  '${_fmtNum(m.totalKm, digits: 0)} km tracked · '
                  '${_fmt(m.totalCost, prefix: '\$', digits: 2)} total',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'Electricity',
                value: _fmt(m.kwhPer100km, suffix: ' kWh/100km', digits: 1),
                icon: Icons.ev_station,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(
                label: 'Fuel',
                value: _fmt(m.lPer100km, suffix: ' L/100km', digits: 1),
                icon: Icons.local_gas_station,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                label: 'EV cost',
                value: _fmt(
                  m.evCostPer100km,
                  prefix: '\$',
                  suffix: '/100km',
                  digits: 2,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _MetricCard(
                label: 'Fuel cost',
                value: _fmt(
                  m.fuelCostPer100km,
                  prefix: '\$',
                  suffix: '/100km',
                  digits: 2,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Energy split',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                _row('EV distance', '${_fmtNum(m.evKm, digits: 0)} km'),
                _row('Fuel distance', '${_fmtNum(m.iceKm, digits: 0)} km'),
                _row('EV share', '${_fmtNum(m.evRatio * 100, digits: 0)}%'),
                _row('Charge energy', '${_fmtNum(m.chargeKwh, digits: 1)} kWh'),
                _row('Fuel used', '${_fmtNum(m.fuelLitres, digits: 1)} L'),
                _row(
                  'Electricity cost',
                  _fmt(m.electricityCost, prefix: '\$', digits: 2),
                ),
                _row('Fuel cost', _fmt(m.fuelCost, prefix: '\$', digits: 2)),
                _row('Charge events', '${m.chargeEvents}'),
                _row('Fuel events', '${m.fuelEvents}'),
                const Divider(height: 20),
                Text(
                  'Assumptions: \$${m.electricityPricePerKwh.toStringAsFixed(2)}/kWh, '
                  '\$${m.fuelPricePerLitre.toStringAsFixed(2)}/L',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _timelineTab() {
    final events = _timeline?.events ?? const <PhevTimelineEvent>[];
    if (events.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const [
          Center(child: Text('No charge, fuel or trip events yet.')),
        ],
      );
    }
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      itemCount: events.length,
      itemBuilder: (context, i) {
        final e = events[i];
        final (icon, color) = _eventStyle(e.eventType);
        final subtitle = _eventSubtitle(e);
        return Card(
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 20),
            ),
            title: Text(e.title),
            subtitle: subtitle.isEmpty ? null : Text(subtitle),
            trailing: e.amount != null
                ? Text(
                    _fmt(e.amount, prefix: '\$', digits: 2),
                    style: Theme.of(context).textTheme.titleSmall,
                  )
                : null,
          ),
        );
      },
    );
  }

  Widget _recommendationsTab() {
    final recs =
        _recommendations?.recommendations ?? const <PhevRecommendation>[];
    final source = _recommendations?.source ?? 'deterministic';
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Icon(source == 'ai' ? Icons.auto_awesome : Icons.rule, size: 18),
            const SizedBox(width: 6),
            Text(
              source == 'ai'
                  ? 'AI-enhanced recommendations'
                  : 'Rule-based recommendations',
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Mode-switch savings use your logged charge and fuel costs.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (recs.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: Text('No recommendations yet.')),
          ),
        for (final r in recs) _recommendationCard(r),
      ],
    );
  }

  Widget _recommendationCard(PhevRecommendation r) {
    final color = switch (r.priority) {
      'high' => const Color(0xFFDC2626),
      'medium' => const Color(0xFFD97706),
      _ => const Color(0xFF2563EB),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    r.title,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                if (r.recommendedMode != null)
                  Chip(
                    label: Text(r.recommendedMode!),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(r.detail),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text(
                  'Priority: ${r.priority}',
                  style: TextStyle(color: color, fontSize: 12),
                ),
                if (r.estimatedSavingsPer100km != null)
                  Text(
                    'Estimated saving: '
                    '\$${r.estimatedSavingsPer100km!.toStringAsFixed(2)}/100 km',
                    style: const TextStyle(fontSize: 12),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );

  (IconData, Color) _eventStyle(String type) => switch (type) {
    'charge' => (Icons.ev_station, const Color(0xFF059669)),
    'fuel' => (Icons.local_gas_station, const Color(0xFFEA580C)),
    'trip' => (Icons.route, const Color(0xFF2563EB)),
    _ => (Icons.event, const Color(0xFF6B7280)),
  };

  String _eventSubtitle(PhevTimelineEvent e) {
    final parts = <String>[];
    if (e.occurredOn != null && e.occurredOn!.isNotEmpty) {
      parts.add(e.occurredOn!);
    }
    if (e.odometerKm != null) parts.add('${e.odometerKm} km');
    if (e.eventType == 'fuel' && e.lPer100km != null) {
      parts.add('${e.lPer100km!.toStringAsFixed(1)} L/100km');
    } else if (e.eventType == 'charge' && e.kmPerKwh != null) {
      parts.add('${e.kmPerKwh!.toStringAsFixed(2)} km/kWh');
    } else if (e.eventType == 'trip') {
      if (e.distanceKm != null) {
        parts.add('${e.distanceKm!.toStringAsFixed(1)} km');
      }
      if (e.evDistanceKm != null) {
        parts.add('EV ${e.evDistanceKm!.toStringAsFixed(0)} km');
      }
    }
    if (e.costPerKm != null) {
      parts.add('\$${e.costPerKm!.toStringAsFixed(2)}/km');
    }
    return parts.join(' · ');
  }

  static String _fmt(
    double? v, {
    String prefix = '',
    String suffix = '',
    int digits = 1,
  }) {
    if (v == null) return '—';
    return '$prefix${v.toStringAsFixed(digits)}$suffix';
  }

  static String _fmtNum(double v, {int digits = 1}) =>
      digits == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(digits);
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.label, required this.value, this.icon});

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 15),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.labelMedium,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

part of models;

/// A single factor driving the ownership readiness score.
class InsightFactor {
  final String label;
  final String impact; // 'positive' | 'negative' | 'neutral'
  final String explanation;

  const InsightFactor({
    required this.label,
    required this.impact,
    required this.explanation,
  });

  factory InsightFactor.fromJson(Map<String, dynamic> j) => InsightFactor(
        label: j['label'] as String? ?? '',
        impact: j['impact'] as String? ?? 'neutral',
        explanation: j['explanation'] as String? ?? '',
      );
}

/// Readiness score, band and the confidence/heuristic label behind it.
class ReadinessScore {
  final int score;
  final String band;
  final String confidence;
  final String? heuristicLabel;

  const ReadinessScore({
    required this.score,
    required this.band,
    required this.confidence,
    this.heuristicLabel,
  });

  /// True when a score was actually reported (not the zero default).
  bool get hasScore => score > 0;

  factory ReadinessScore.fromJson(Map<String, dynamic> j) => ReadinessScore(
        score: (j['score'] as num?)?.toInt() ?? 0,
        band: j['band'] as String? ?? '—',
        confidence: j['confidence'] as String? ?? '—',
        heuristicLabel: j['heuristic_label'] as String?,
      );
}

/// Valuation estimate range + Estimate label + driver list + market note.
class ValuationSection {
  final double? estimatedValue;
  final double? low;
  final double? high;
  final String label;
  final List<String> drivers;
  final String marketFreshness; // 'fresh' | 'stale' | 'unavailable'

  const ValuationSection({
    this.estimatedValue,
    this.low,
    this.high,
    this.label = 'Estimate',
    this.drivers = const [],
    this.marketFreshness = 'unavailable',
  });

  bool get hasValue => estimatedValue != null;

  factory ValuationSection.fromJson(Map<String, dynamic> j) => ValuationSection(
        estimatedValue: (j['estimated_value'] as num?)?.toDouble(),
        low: (j['low'] as num?)?.toDouble(),
        high: (j['high'] as num?)?.toDouble(),
        label: j['label'] as String? ?? 'Estimate',
        drivers: ((j['drivers'] as List?) ?? [])
            .map((e) => e.toString())
            .toList(),
        marketFreshness: j['market_freshness'] as String? ?? 'unavailable',
      );
}

/// One point in the valuation trend history.
class TrendSnapshot {
  final String date;
  final double value;

  const TrendSnapshot({required this.date, required this.value});

  factory TrendSnapshot.fromJson(Map<String, dynamic> j) => TrendSnapshot(
        date: j['date'] as String? ?? '',
        value: (j['value'] as num?)?.toDouble() ?? 0,
      );
}

/// Trend chart/table from real snapshots, or an explicit not-enough-history state.
class TrendSection {
  final bool enoughHistory;
  final List<TrendSnapshot> snapshots;

  const TrendSection({this.enoughHistory = false, this.snapshots = const []});

  factory TrendSection.fromJson(Map<String, dynamic> j) => TrendSection(
        enoughHistory: j['enough_history'] as bool? ?? false,
        snapshots: ((j['snapshots'] as List?) ?? [])
            .map((e) => TrendSnapshot.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
      );
}

/// 12-month TCO forecast with basis + heuristic label.
class TcoForecast {
  final double next12Months;
  final String basis;
  final String heuristicLabel;
  final String label;

  const TcoForecast({
    this.next12Months = 0,
    this.basis = '',
    this.heuristicLabel = '—',
    this.label = 'Forecast',
  });

  factory TcoForecast.fromJson(Map<String, dynamic> j) => TcoForecast(
        next12Months: (j['next_12_months'] as num?)?.toDouble() ?? 0,
        basis: j['basis'] as String? ?? '',
        heuristicLabel: j['heuristic_label'] as String? ?? '—',
        label: j['label'] as String? ?? 'Forecast',
      );
}

/// TCO totals, monthly spend, forecast and insights.
class TcoSection {
  final double total;
  final double monthlySpend;
  final List<MonthlySpend> monthly;
  final TcoForecast forecast;
  final List<String> insights;

  const TcoSection({
    this.total = 0,
    this.monthlySpend = 0,
    this.monthly = const [],
    required this.forecast,
    this.insights = const [],
  });

  factory TcoSection.fromJson(Map<String, dynamic> j) => TcoSection(
        total: (j['total'] as num?)?.toDouble() ?? 0,
        monthlySpend: (j['monthly_spend'] as num?)?.toDouble() ?? 0,
        monthly: ((j['monthly'] as List?) ?? [])
            .map((e) => MonthlySpend.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        forecast: TcoForecast.fromJson(
            (j['forecast'] as Map<String, dynamic>?) ?? {}),
        insights: ((j['insights'] as List?) ?? [])
            .map((e) => e.toString())
            .toList(),
      );
}

/// The full ownership insights pack for a vehicle.
class InsightsPack {
  final String vehicleId;
  /// True when the pack is generated from demo/sample records, not real data.
  final bool sample;
  /// True when there is insufficient history to produce a meaningful report.
  final bool insufficientHistory;
  final String? disclaimer;
  final ReadinessScore readiness;
  final List<InsightFactor> factors;
  final ValuationSection valuation;
  final TrendSection trend;
  final TcoSection tco;

  const InsightsPack({
    required this.vehicleId,
    this.sample = false,
    this.insufficientHistory = false,
    this.disclaimer,
    required this.readiness,
    this.factors = const [],
    required this.valuation,
    required this.trend,
    required this.tco,
  });

  factory InsightsPack.fromJson(Map<String, dynamic> j) => InsightsPack(
        vehicleId: j['vehicle_id'] as String? ?? '',
        sample: j['sample'] as bool? ?? false,
        insufficientHistory: j['insufficient_history'] as bool? ?? false,
        disclaimer: j['disclaimer'] as String?,
        readiness: ReadinessScore.fromJson(
            (j['readiness'] as Map<String, dynamic>?) ?? {}),
        factors: ((j['factors'] as List?) ?? [])
            .map((e) => InsightFactor.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        valuation: ValuationSection.fromJson(
            (j['valuation'] as Map<String, dynamic>?) ?? {}),
        trend: TrendSection.fromJson((j['trend'] as Map<String, dynamic>?) ?? {}),
        tco: TcoSection.fromJson((j['tco'] as Map<String, dynamic>?) ?? {}),
      );
}

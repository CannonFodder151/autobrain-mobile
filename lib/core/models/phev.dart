part of models;

/// Combined PHEV dual-source metrics (AUT-421.3 / AUT-459 API).
class PhevMetrics {
  final String vehicleId;
  final String powertrain;
  final int? periodDays;
  final double? kwhPer100km;
  final double? lPer100km;
  final double? costPer100km;
  final double? costPerKm;
  final double? evCostPerKm;
  final double? fuelCostPerKm;
  final double? evCostPer100km;
  final double? fuelCostPer100km;
  final double totalKm;
  final double evKm;
  final double iceKm;
  final double evRatio;
  final double fuelLitres;
  final double chargeKwh;
  final double fuelCost;
  final double electricityCost;
  final double totalCost;
  final double electricityPricePerKwh;
  final double fuelPricePerLitre;
  final int fuelEvents;
  final int chargeEvents;

  const PhevMetrics({
    required this.vehicleId,
    required this.powertrain,
    this.periodDays,
    this.kwhPer100km,
    this.lPer100km,
    this.costPer100km,
    this.costPerKm,
    this.evCostPerKm,
    this.fuelCostPerKm,
    this.evCostPer100km,
    this.fuelCostPer100km,
    this.totalKm = 0,
    this.evKm = 0,
    this.iceKm = 0,
    this.evRatio = 0,
    this.fuelLitres = 0,
    this.chargeKwh = 0,
    this.fuelCost = 0,
    this.electricityCost = 0,
    this.totalCost = 0,
    this.electricityPricePerKwh = 0,
    this.fuelPricePerLitre = 0,
    this.fuelEvents = 0,
    this.chargeEvents = 0,
  });

  factory PhevMetrics.fromJson(Map<String, dynamic> j) => PhevMetrics(
    vehicleId: j['vehicle_id'] as String? ?? '',
    powertrain: j['powertrain'] as String? ?? 'ICE',
    periodDays: j['period_days'] as int?,
    kwhPer100km: (j['kwh_per_100km'] as num?)?.toDouble(),
    lPer100km: (j['l_per_100km'] as num?)?.toDouble(),
    costPer100km: (j['cost_per_100km'] as num?)?.toDouble(),
    costPerKm: (j['cost_per_km'] as num?)?.toDouble(),
    evCostPerKm: (j['ev_cost_per_km'] as num?)?.toDouble(),
    fuelCostPerKm: (j['fuel_cost_per_km'] as num?)?.toDouble(),
    evCostPer100km: (j['ev_cost_per_100km'] as num?)?.toDouble(),
    fuelCostPer100km: (j['fuel_cost_per_100km'] as num?)?.toDouble(),
    totalKm: (j['total_km'] as num?)?.toDouble() ?? 0,
    evKm: (j['ev_km'] as num?)?.toDouble() ?? 0,
    iceKm: (j['ice_km'] as num?)?.toDouble() ?? 0,
    evRatio: (j['ev_ratio'] as num?)?.toDouble() ?? 0,
    fuelLitres: (j['fuel_litres'] as num?)?.toDouble() ?? 0,
    chargeKwh: (j['charge_kwh'] as num?)?.toDouble() ?? 0,
    fuelCost: (j['fuel_cost'] as num?)?.toDouble() ?? 0,
    electricityCost: (j['electricity_cost'] as num?)?.toDouble() ?? 0,
    totalCost: (j['total_cost'] as num?)?.toDouble() ?? 0,
    electricityPricePerKwh:
        (j['electricity_price_per_kwh'] as num?)?.toDouble() ?? 0,
    fuelPricePerLitre: (j['fuel_price_per_litre'] as num?)?.toDouble() ?? 0,
    fuelEvents: j['fuel_events'] as int? ?? 0,
    chargeEvents: j['charge_events'] as int? ?? 0,
  );
}

/// One entry in the unified charge + fuel + trip timeline.
class PhevTimelineEvent {
  final String id;
  final String eventType;
  final String title;
  final String? occurredOn;
  final int? odometerKm;
  final double? amount;
  final String? sourceId;
  final double? litres;
  final double? kwh;
  final double? distanceKm;
  final double? lPer100km;
  final double? kmPerKwh;
  final double? costPerKm;
  final double? evDistanceKm;
  final double? iceDistanceKm;
  final double? chargeAddedKwh;
  final String? notes;

  const PhevTimelineEvent({
    required this.id,
    required this.eventType,
    required this.title,
    this.occurredOn,
    this.odometerKm,
    this.amount,
    this.sourceId,
    this.litres,
    this.kwh,
    this.distanceKm,
    this.lPer100km,
    this.kmPerKwh,
    this.costPerKm,
    this.evDistanceKm,
    this.iceDistanceKm,
    this.chargeAddedKwh,
    this.notes,
  });

  factory PhevTimelineEvent.fromJson(Map<String, dynamic> j) =>
      PhevTimelineEvent(
        id: j['id'] as String,
        eventType: j['event_type'] as String? ?? 'event',
        title: j['title'] as String? ?? '',
        occurredOn: j['occurred_on'] as String?,
        odometerKm: j['odometer_km'] as int?,
        amount: (j['amount'] as num?)?.toDouble(),
        sourceId: j['source_id'] as String?,
        litres: (j['litres'] as num?)?.toDouble(),
        kwh: (j['kwh'] as num?)?.toDouble(),
        distanceKm: (j['distance_km'] as num?)?.toDouble(),
        lPer100km: (j['l_per_100km'] as num?)?.toDouble(),
        kmPerKwh: (j['km_per_kwh'] as num?)?.toDouble(),
        costPerKm: (j['cost_per_km'] as num?)?.toDouble(),
        evDistanceKm: (j['ev_distance_km'] as num?)?.toDouble(),
        iceDistanceKm: (j['ice_distance_km'] as num?)?.toDouble(),
        chargeAddedKwh: (j['charge_added_kwh'] as num?)?.toDouble(),
        notes: j['notes'] as String?,
      );
}

class PhevTimeline {
  final String vehicleId;
  final List<PhevTimelineEvent> events;

  const PhevTimeline({required this.vehicleId, this.events = const []});

  factory PhevTimeline.fromJson(Map<String, dynamic> j) => PhevTimeline(
    vehicleId: j['vehicle_id'] as String? ?? '',
    events: ((j['events'] as List?) ?? [])
        .map((e) => PhevTimelineEvent.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class PhevRecommendation {
  final String type;
  final String title;
  final String detail;
  final String priority;
  final String? recommendedMode;
  final double? estimatedSavingsPer100km;

  const PhevRecommendation({
    required this.type,
    required this.title,
    required this.detail,
    this.priority = 'medium',
    this.recommendedMode,
    this.estimatedSavingsPer100km,
  });

  factory PhevRecommendation.fromJson(Map<String, dynamic> j) =>
      PhevRecommendation(
        type: j['type'] as String? ?? 'mode_switch',
        title: j['title'] as String? ?? '',
        detail: j['detail'] as String? ?? '',
        priority: j['priority'] as String? ?? 'medium',
        recommendedMode: j['recommended_mode'] as String?,
        estimatedSavingsPer100km: (j['estimated_savings_per_100km'] as num?)
            ?.toDouble(),
      );
}

class PhevRecommendations {
  final String vehicleId;
  final String source;
  final List<PhevRecommendation> recommendations;
  final PhevMetrics metrics;

  const PhevRecommendations({
    required this.vehicleId,
    required this.source,
    this.recommendations = const [],
    required this.metrics,
  });

  factory PhevRecommendations.fromJson(Map<String, dynamic> j) =>
      PhevRecommendations(
        vehicleId: j['vehicle_id'] as String? ?? '',
        source: j['source'] as String? ?? 'deterministic',
        recommendations: ((j['recommendations'] as List?) ?? [])
            .map((e) => PhevRecommendation.fromJson(e as Map<String, dynamic>))
            .toList(),
        metrics: PhevMetrics.fromJson(
          (j['metrics'] as Map<String, dynamic>?) ?? const {},
        ),
      );
}

part of models;

class PlanBasisItem {
  final String signal;
  final String explanation;
  final String value;

  const PlanBasisItem({
    required this.signal,
    required this.explanation,
    this.value = '',
  });

  factory PlanBasisItem.fromJson(Map<String, dynamic> j) => PlanBasisItem(
        signal: j['signal'] as String? ?? '',
        explanation: j['explanation'] as String? ?? '',
        value: '${j['value'] ?? ''}',
      );
}

class PlanDiagnosticRef {
  final String id;
  final String severity;

  const PlanDiagnosticRef({required this.id, required this.severity});

  factory PlanDiagnosticRef.fromJson(Map<String, dynamic> j) => PlanDiagnosticRef(
        id: j['id'] as String? ?? '',
        severity: j['severity'] as String? ?? '',
      );
}

class ServicePlanSuggestion {
  final String serviceType;
  final String priority; // normal | safety
  final int nextDueKm;
  final String nextDueDate;
  final int dueInKm;
  final int dueInDays;
  final double confidence;
  final String confidenceBasis;
  final String source; // ai | rule_fallback
  final String rationale;
  final List<PlanBasisItem> basis;
  final List<PlanDiagnosticRef> diagnosticRefs;

  const ServicePlanSuggestion({
    required this.serviceType,
    this.priority = 'normal',
    required this.nextDueKm,
    required this.nextDueDate,
    required this.dueInKm,
    required this.dueInDays,
    required this.confidence,
    this.confidenceBasis = 'heuristic',
    this.source = 'rule_fallback',
    required this.rationale,
    this.basis = const [],
    this.diagnosticRefs = const [],
  });

  bool get isSafety => priority == 'safety';

  factory ServicePlanSuggestion.fromJson(Map<String, dynamic> j) =>
      ServicePlanSuggestion(
        serviceType: j['service_type'] as String? ?? 'scheduled',
        priority: j['priority'] as String? ?? 'normal',
        nextDueKm: (j['next_due_km'] as num?)?.toInt() ?? 0,
        nextDueDate: j['next_due_date'] as String? ?? '',
        dueInKm: (j['due_in_km'] as num?)?.toInt() ?? 0,
        dueInDays: (j['due_in_days'] as num?)?.toInt() ?? 0,
        confidence: (j['confidence'] as num?)?.toDouble() ?? 0,
        confidenceBasis: j['confidence_basis'] as String? ?? 'heuristic',
        source: j['source'] as String? ?? 'rule_fallback',
        rationale: j['rationale'] as String? ?? '',
        basis: ((j['basis'] as List?) ?? [])
            .map((e) => PlanBasisItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        diagnosticRefs: ((j['diagnostic_refs'] as List?) ?? [])
            .map((e) => PlanDiagnosticRef.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class ServicePlan {
  final String vehicleId;
  final String generatedAt;
  final int odometerKm;
  final int planVersion;
  final List<ServicePlanSuggestion> suggestions;

  const ServicePlan({
    required this.vehicleId,
    this.generatedAt = '',
    this.odometerKm = 0,
    this.planVersion = 1,
    this.suggestions = const [],
  });

  factory ServicePlan.fromJson(Map<String, dynamic> j) => ServicePlan(
        vehicleId: j['vehicle_id'] as String? ?? '',
        generatedAt: j['generated_at'] as String? ?? '',
        odometerKm: (j['odometer_km'] as num?)?.toInt() ?? 0,
        planVersion: (j['plan_version'] as num?)?.toInt() ?? 1,
        suggestions: ((j['suggestions'] as List?) ?? [])
            .map((e) =>
                ServicePlanSuggestion.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

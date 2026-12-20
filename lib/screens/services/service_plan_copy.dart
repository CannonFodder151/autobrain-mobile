import '../../core/models.dart';

const servicePlanDisclaimer =
    'Diagnostic-driven suggestions are informational and do not replace professional inspection.';

const servicePlanUnavailableCopy =
    "Service plan isn't available right now. Use AI service prediction to estimate your next service.";

const servicePlanUnavailableLabel = 'Service plan unavailable';

String serviceTypeLabel(String type) {
  switch (type) {
    case 'scheduled':
      return 'Scheduled service';
    case 'tyre_rotation':
      return 'Tyre rotation';
    case 'air_filter':
      return 'Air filter';
    case 'brake_fluid':
      return 'Brake fluid';
    case 'coolant':
      return 'Coolant';
    case 'transmission':
      return 'Transmission';
    case 'spark_plugs':
      return 'Spark plugs';
    case 'timing_belt':
      return 'Timing belt';
    case 'brake_pads':
      return 'Brake pads';
    case 'battery':
      return 'Battery';
    case 'diagnostic_inspection':
      return 'Diagnostic inspection';
    default:
      final words = type.replaceAll('_', ' ').trim();
      return words.isEmpty ? 'Service' : '${words[0].toUpperCase()}${words.substring(1)}';
  }
}

String priorityLabel(String priority) =>
    priority == 'safety' ? 'Safety — inspection/repair advised' : 'Routine';

String sourceLabel(String source) =>
    source == 'ai' ? 'Source: AI-assisted' : 'Source: rule-based';

String confidenceLabel(double confidence, String basis) {
  final pct = (confidence * 100).round();
  final label = basis == 'heuristic' ? 'heuristic' : basis;
  return 'Estimate: $pct% ($label basis)';
}

String basisLabel(String signal) {
  switch (signal) {
    case 'mileage':
      return 'Mileage';
    case 'time':
      return 'Time';
    case 'service_history':
      return 'Service history';
    case 'make_interval':
      return 'Manufacturer-style interval';
    case 'diagnostic':
      return 'Diagnostic';
    default:
      final words = signal.replaceAll('_', ' ').trim();
      return words.isEmpty ? 'Signal' : '${words[0].toUpperCase()}${words.substring(1)}';
  }
}

String dueInLabel(int dueInKm) {
  if (dueInKm <= 0) return 'Due now';
  return 'Due in $dueInKm km';
}

Map<String, dynamic> scheduledServicePayload(
  ServicePlanSuggestion suggestion, {
  List<dynamic> items = const [],
}) =>
    {
      'service_date': suggestion.nextDueDate,
      'odometer_km': suggestion.nextDueKm,
      'service_type': suggestion.serviceType,
      'cost': 0.0,
      'status': 'scheduled',
      'description': suggestion.rationale,
      'steps': const <String>[],
      'items': items,
    };

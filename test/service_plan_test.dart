import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:autobrain/core/api_client.dart';
import 'package:autobrain/core/auth_state.dart';
import 'package:autobrain/core/models.dart';
import 'package:autobrain/screens/services/service_plan_copy.dart';
import 'package:autobrain/screens/services/service_plan_screen.dart';

const _planJson = {
  'vehicle_id': 'v1',
  'generated_at': '2026-12-20T00:00:00Z',
  'odometer_km': 42000,
  'plan_version': 1,
  'suggestions': [
    {
      'service_type': 'scheduled',
      'priority': 'normal',
      'next_due_km': 50000,
      'next_due_date': '2027-03-01',
      'due_in_km': 8000,
      'due_in_days': 71,
      'confidence': 0.72,
      'confidence_basis': 'heuristic',
      'source': 'rule_fallback',
      'rationale': 'Mileage and time interval suggest a scheduled service soon.',
      'basis': [
        {
          'signal': 'mileage',
          'explanation': 'Odometer is 42,000 km; next due at 50,000 km.',
          'value': '42000 km current / 50000 km next due',
        },
        {
          'signal': 'service_history',
          'explanation': 'No completed service history recorded.',
          'value': 'none',
        },
      ],
    },
    {
      'service_type': 'diagnostic_inspection',
      'priority': 'safety',
      'next_due_km': 42000,
      'next_due_date': '2026-12-21',
      'due_in_km': 0,
      'due_in_days': 1,
      'confidence': 0.9,
      'confidence_basis': 'heuristic',
      'source': 'ai',
      'rationale': 'Open high-severity diagnostic flagged; inspection/repair advised.',
      'basis': [
        {
          'signal': 'diagnostic',
          'explanation': 'High severity diagnostic is open.',
          'value': 'high',
        }
      ],
      'diagnostic_refs': [
        {'id': 'd1', 'severity': 'high'}
      ],
    }
  ],
};

class _FakeApi extends ApiClient {
  _FakeApi({this.notFound = false}) : super(null);
  final bool notFound;
  final List<MapEntry<String, Object?>> posts = [];

  @override
  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    if (path == '/vehicles/v1/service-plan') {
      if (notFound) throw ApiException(404, 'Not found');
      return Map<String, dynamic>.from(_planJson);
    }
    return null;
  }

  @override
  Future<dynamic> post(String path, [Object? body, Map<String, String>? headers]) async {
    posts.add(MapEntry(path, body));
    if (path.endsWith('/parts/suggest-for-service')) return {'items': <dynamic>[]};
    return {'id': 's1'};
  }
}

class _FakeAuth extends AuthState {
  _FakeAuth(this._api);
  final _FakeApi _api;
  @override
  ApiClient get api => _api;
}

Widget _app(_FakeApi api) => ChangeNotifierProvider<AuthState>(
      create: (_) => _FakeAuth(api),
      child: const MaterialApp(
        home: ServicePlanScreen(vehicleId: 'v1'),
      ),
    );

void main() {
  test('ServicePlan.fromJson parses basis, heuristic label facts and safety priority', () {
    final plan = ServicePlan.fromJson(Map<String, dynamic>.from(_planJson));
    expect(plan.planVersion, 1);
    expect(plan.suggestions, hasLength(2));
    final first = plan.suggestions.first;
    expect(first.serviceType, 'scheduled');
    expect(first.priority, 'normal');
    expect(first.confidenceBasis, 'heuristic');
    expect(first.basis, hasLength(2));
    expect(first.basis.first.signal, 'mileage');
    final safety = plan.suggestions.last;
    expect(safety.isSafety, isTrue);
    expect(safety.diagnosticRefs.single.severity, 'high');
  });

  test('copy and scheduled payload match the plan contract', () {
    final s = ServicePlan.fromJson(Map<String, dynamic>.from(_planJson))
        .suggestions
        .last;
    expect(confidenceLabel(s.confidence, s.confidenceBasis),
        'Estimate: 90% (heuristic basis)');
    expect(priorityLabel(s.priority), contains('inspection/repair'));
    expect(basisLabel('service_history'), 'Service history');
    expect(dueInLabel(0), 'Due now');

    final payload = scheduledServicePayload(s, items: const []);
    expect(payload['service_type'], 'diagnostic_inspection');
    expect(payload['service_date'], '2026-12-21');
    expect(payload['odometer_km'], 42000);
    expect(payload['status'], 'scheduled');
    expect(payload['description'], s.rationale);
    expect(payload['steps'], isEmpty);

    final copy = [
      servicePlanDisclaimer,
      servicePlanUnavailableCopy,
      priorityLabel('safety'),
      confidenceLabel(0.5, 'heuristic'),
    ].join(' ').toLowerCase();
    expect(copy, isNot(contains('predicted failure')));
    expect(copy, isNot(contains('safe to ignore')));
    expect(copy, isNot(contains('delay')));
  });

  testWidgets('plan view shows basis, rationale, heuristic label and disclaimer',
      (tester) async {
    await tester.pumpWidget(_app(_FakeApi()));
    await tester.pumpAndSettle();

    expect(find.text('Scheduled service'), findsOneWidget);
    expect(find.textContaining('heuristic basis'), findsNWidgets(2));
    expect(find.text('Rationale'), findsNWidgets(2));
    expect(find.text('Basis'), findsNWidgets(2));
    expect(find.textContaining('Mileage:'), findsOneWidget);
    expect(find.textContaining('Diagnostic:'), findsOneWidget);
    expect(find.text('Safety'), findsOneWidget);
    expect(find.text(servicePlanDisclaimer), findsOneWidget);
    expect(find.textContaining('predicted failure'), findsNothing);
    expect(find.textContaining('safe to ignore'), findsNothing);
    expect(find.textContaining('delay'), findsNothing);
  });

  testWidgets('add to schedule posts a scheduled service with next due and rationale',
      (tester) async {
    final api = _FakeApi();
    await tester.pumpWidget(_app(api));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add to schedule').first);
    await tester.pumpAndSettle();

    final servicePost = api.posts.firstWhere((p) => p.key.endsWith('/services'));
    final body = servicePost.value as Map<String, dynamic>;
    expect(body['status'], 'scheduled');
    expect(body['service_type'], 'scheduled');
    expect(body['service_date'], '2027-03-01');
    expect(body['odometer_km'], 50000);
    expect(body['description'], contains('Mileage and time interval'));
    expect(body['steps'], isEmpty);
    expect(find.text('Added to schedule'), findsOneWidget);
  });

  testWidgets('flag off 404 shows graceful unavailable state', (tester) async {
    await tester.pumpWidget(_app(_FakeApi(notFound: true)));
    await tester.pumpAndSettle();

    expect(find.text(servicePlanUnavailableLabel), findsOneWidget);
    expect(find.text(servicePlanUnavailableCopy), findsOneWidget);
    expect(find.text('Open AI service prediction'), findsOneWidget);
  });
}

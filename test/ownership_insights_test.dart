// Widget tests for the Ownership Insights report screen (AUT-1676).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:autobrain/core/api_client.dart';
import 'package:autobrain/core/auth_state.dart';
import 'package:autobrain/screens/insights/ownership_insights_screen.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(null);
  String? lastGetPath;
  List<String> exportPaths = <String>[];
  Map<String, dynamic>? packJson;
  List<int> exportBytes = <int>[0x25, 0x50, 0x44, 0x46]; // %PDF
  bool throw404 = false;

  @override
  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    lastGetPath = path;
    if (throw404) throw ApiException(404, 'not found');
    if (packJson == null) throw ApiException(404, 'not found');
    return packJson;
  }

  @override
  Future<List<int>> export(String path) async {
    exportPaths.add(path);
    return exportBytes;
  }
}

class _FakeAuth extends AuthState {
  _FakeAuth(this.api);
  @override
  final _FakeApi api;
}

Widget _app({required _FakeApi api, SharePdf? onSharePdf}) =>
    ChangeNotifierProvider<AuthState>(
      create: (_) => _FakeAuth(api),
      child: MaterialApp(
        home: OwnershipInsightsScreen(
          vehicleId: 'v1',
          onSharePdf: onSharePdf,
        ),
      ),
    );

/// The report is a long scrollable list; widen the test surface so every
/// section (incl. the disclaimer) is built and inspectable without scrolling.
Future<void> _pumpLarge(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(1200, 3200);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(child);
  await tester.pumpAndSettle();
}

Map<String, dynamic> _packJson({bool sample = false, bool insufficient = false}) {
  return <String, dynamic>{
    'vehicle_id': 'v1',
    'sample': sample,
    'insufficient_history': insufficient,
    'disclaimer': 'Custom disclaimer for this vehicle.',
    'readiness': <String, dynamic>{
      'score': 72,
      'band': 'Good',
      'confidence': 'high',
      'heuristic_label': 'Strong history',
    },
    'factors': <Map<String, dynamic>>[
      <String, dynamic>{
        'label': 'Service history',
        'impact': 'positive',
        'explanation': 'Regular servicing supports value.'
      },
      <String, dynamic>{
        'label': 'Odometer',
        'impact': 'negative',
        'explanation': 'High km reduces value.'
      }
    ],
    'valuation': <String, dynamic>{
      'estimated_value': 15000,
      'low': 13500,
      'high': 16500,
      'label': 'Estimate',
      'drivers': <String>['Low km', 'Good condition'],
      'market_freshness': 'fresh',
    },
    'trend': <String, dynamic>{
      'enough_history': true,
      'snapshots': <Map<String, dynamic>>[
        <String, dynamic>{'date': '2024-01', 'value': 14800},
        <String, dynamic>{'date': '2024-06', 'value': 15200}
      ]
    },
    'tco': <String, dynamic>{
      'total': 4500,
      'monthly_spend': 375,
      'monthly': <Map<String, dynamic>>[
        <String, dynamic>{'month': 'Jan', 'fuel': 120, 'service': 80, 'mod': 50}
      ],
      'forecast': <String, dynamic>{
        'next_12_months': 4500,
        'basis': 'trailing 12 months',
        'heuristic_label': 'Stable',
        'label': 'Forecast'
      },
      'insights': <String>['Costs are stable.']
    }
  };
}

void main() {
  testWidgets('populated report shows all sections + disclaimer',
      (WidgetTester tester) async {
    final api = _FakeApi()..packJson = _packJson();
    await _pumpLarge(tester, _app(api: api));

    expect(find.text('Ownership Insights'), findsOneWidget);
    expect(find.text('72'), findsOneWidget);
    expect(find.text('Good'), findsOneWidget);
    expect(find.textContaining('Confidence: high'), findsOneWidget);
    expect(find.text('Strong history'), findsOneWidget);
    expect(find.text('Service history'), findsOneWidget);
    expect(find.text('Regular servicing supports value.'), findsOneWidget);
    expect(find.text('Odometer'), findsOneWidget);
    expect(find.text('High km reduces value.'), findsOneWidget);
    expect(find.text('Estimate'), findsOneWidget);
    expect(find.text('\$15000'), findsOneWidget);
    expect(find.textContaining('\$13500 – \$16500'), findsOneWidget);
    expect(find.textContaining('Low km'), findsOneWidget);
    expect(find.textContaining('Good condition'), findsOneWidget);
    expect(find.text('Market data is current.'), findsOneWidget);
    expect(find.text('2024-01'), findsOneWidget);
    expect(find.text('\$14800'), findsOneWidget);
    expect(find.text('\$15200'), findsOneWidget);
    expect(find.textContaining('Total \$4500'), findsOneWidget);
    expect(find.textContaining('Monthly \$375'), findsOneWidget);
    expect(find.textContaining('\$4500 (Forecast)'), findsOneWidget);
    expect(find.text('Basis: trailing 12 months'), findsOneWidget);
    expect(find.text('Heuristic: Stable'), findsOneWidget);
    expect(find.textContaining('Costs are stable.'), findsOneWidget);
    expect(find.text('Custom disclaimer for this vehicle.'), findsOneWidget);
    expect(find.textContaining('Sample data'), findsNothing);
  });

  testWidgets('insufficient history shows guidance + not enough history',
      (WidgetTester tester) async {
    final api = _FakeApi()
      ..packJson = _packJson(insufficient: true)..packJson!['readiness'] = {
        'score': 0,
        'band': '—',
        'confidence': '—'
      }
      ..packJson!['valuation'] = <String, dynamic>{}
      ..packJson!['trend'] = <String, dynamic>{
        'enough_history': false,
        'snapshots': <dynamic>[]
      }
      ..packJson!['tco'] = <String, dynamic>{
        'total': 0,
        'monthly_spend': 0,
        'monthly': <dynamic>[],
        'forecast': <String, dynamic>{}
      };
    await _pumpLarge(tester, _app(api: api));

    expect(find.text('Not enough history yet'), findsOneWidget);
    expect(find.textContaining('Fresh accounts show this by default.'),
        findsOneWidget);
    expect(find.textContaining('No valuation yet.'), findsOneWidget);
    expect(find.text('Custom disclaimer for this vehicle.'), findsOneWidget);
  });

  testWidgets('sample pack shows not-real-records marker',
      (WidgetTester tester) async {
    final api = _FakeApi()..packJson = _packJson(sample: true);
    await _pumpLarge(tester, _app(api: api));

    expect(find.text('Sample data — not real records'), findsOneWidget);
  });

  testWidgets('404 hides content and reports unavailable without crashing',
      (WidgetTester tester) async {
    final api = _FakeApi()..throw404 = true;
    await _pumpLarge(tester, _app(api: api));

    expect(find.textContaining('not available for this vehicle'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('export PDF requests the pack export path and wires to share',
      (WidgetTester tester) async {
    final api = _FakeApi()..packJson = _packJson();
    String? capturedFilename;
    List<int>? capturedBytes;
    await _pumpLarge(tester, _app(api: api, onSharePdf: (filename, bytes) async {
      capturedFilename = filename;
      capturedBytes = bytes;
    }));

    await tester.tap(find.byTooltip('Export PDF'));
    await tester.pumpAndSettle();

    expect(api.exportPaths.length, 1);
    expect(api.exportPaths.single,
        contains('/vehicles/v1/insights-pack/export?format=pdf'));
    expect(capturedFilename, 'ownership_insights.pdf');
    expect(capturedBytes, <int>[0x25, 0x50, 0x44, 0x46]);
    expect(find.text('PDF exported'), findsOneWidget);
  });

  testWidgets('disclaimer always visible in-screen',
      (WidgetTester tester) async {
    final api = _FakeApi()..packJson = _packJson();
    await _pumpLarge(tester, _app(api: api));

    expect(find.text('Disclaimer'), findsOneWidget);
    expect(find.text('Custom disclaimer for this vehicle.'), findsOneWidget);
  });
}

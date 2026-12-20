import 'package:flutter_test/flutter_test.dart';

import 'package:autobrain/core/models.dart';

void main() {
  test('PhevMetrics.fromJson parses combined dual-source metrics', () {
    final m = PhevMetrics.fromJson(const {
      'vehicle_id': 'v1',
      'powertrain': 'PHEV',
      'period_days': 365,
      'kwh_per_100km': 18.5,
      'l_per_100km': 4.2,
      'cost_per_100km': 7.8,
      'cost_per_km': 0.078,
      'ev_cost_per_km': 0.055,
      'fuel_cost_per_km': 0.145,
      'ev_cost_per_100km': 5.5,
      'fuel_cost_per_100km': 14.5,
      'total_km': 1000.0,
      'ev_km': 600.0,
      'ice_km': 400.0,
      'ev_ratio': 0.6,
      'fuel_litres': 16.8,
      'charge_kwh': 111.0,
      'fuel_cost': 31.92,
      'electricity_cost': 33.3,
      'total_cost': 65.22,
      'electricity_price_per_kwh': 0.3,
      'fuel_price_per_litre': 1.9,
      'fuel_events': 2,
      'charge_events': 4,
    });
    expect(m.vehicleId, 'v1');
    expect(m.powertrain, 'PHEV');
    expect(m.kwhPer100km, 18.5);
    expect(m.lPer100km, 4.2);
    expect(m.costPer100km, 7.8);
    expect(m.evRatio, 0.6);
    expect(m.chargeEvents, 4);
    expect(m.fuelEvents, 2);
    expect(m.electricityPricePerKwh, 0.3);
  });

  test('PhevMetrics.fromJson tolerates missing optional fields', () {
    final m = PhevMetrics.fromJson(const {
      'vehicle_id': 'v2',
      'powertrain': 'PHEV',
    });
    expect(m.kwhPer100km, isNull);
    expect(m.costPer100km, isNull);
    expect(m.totalKm, 0);
    expect(m.fuelEvents, 0);
  });

  test('PhevTimeline.fromJson parses fuel, charge and trip events', () {
    final t = PhevTimeline.fromJson(const {
      'vehicle_id': 'v1',
      'events': [
        {
          'id': 'e1',
          'event_type': 'charge',
          'title': 'Charge 12.5 kWh @ 21,000 km',
          'occurred_on': '2026-11-01',
          'odometer_km': 21000,
          'amount': 3.75,
          'kwh': 12.5,
          'km_per_kwh': 5.2,
        },
        {
          'id': 'e2',
          'event_type': 'trip',
          'title': 'Trip 42.0 km',
          'occurred_on': '2026-11-02',
          'distance_km': 42,
          'ev_distance_km': 30,
          'ice_distance_km': 12,
        },
      ],
    });
    expect(t.events.length, 2);
    expect(t.events.first.eventType, 'charge');
    expect(t.events.first.kwh, 12.5);
    expect(t.events.first.kmPerKwh, 5.2);
    expect(t.events.last.evDistanceKm, 30);
  });

  test('PhevRecommendations.fromJson parses AI source and recommendations', () {
    final r = PhevRecommendations.fromJson(const {
      'vehicle_id': 'v1',
      'source': 'ai',
      'metrics': {'vehicle_id': 'v1', 'powertrain': 'PHEV'},
      'recommendations': [
        {
          'type': 'mode_switch',
          'title': 'Use EV mode where possible',
          'detail': 'Electric is cheaper per km.',
          'priority': 'high',
          'recommended_mode': 'EV',
          'estimated_savings_per_100km': 9.0,
        },
      ],
    });
    expect(r.source, 'ai');
    expect(r.recommendations.length, 1);
    expect(r.recommendations.first.recommendedMode, 'EV');
    expect(r.recommendations.first.estimatedSavingsPer100km, 9.0);
    expect(r.recommendations.first.priority, 'high');
  });
}

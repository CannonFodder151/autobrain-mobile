import 'package:flutter_test/flutter_test.dart';

import 'package:autobrain/core/api_client.dart';
import 'package:autobrain/services/fuel_prices_api.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(null);

  String? lastGetQueryState;
  Map<String, dynamic>? lastPostBody;
  String? lastDeleteId;
  bool throwOnWatchlist = false;

  @override
  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    lastGetQueryState = query?['state'];
    if (path == '/fuel-prices') return [
      {'state': 'NSW', 'station_code': 'S1', 'station_name': 'A',
       'brand': 'Shell', 'latitude': -33.8, 'longitude': 151.2,
       'fuel_type': 'U91', 'price': 1.60},
      {'state': 'NSW', 'station_code': 'S2', 'station_name': 'B',
       'brand': 'Ampol', 'latitude': -33.9, 'longitude': 151.1,
       'fuel_type': 'E10', 'price': 1.55},
    ];
    if (path == '/fuel-prices/watchlist') return [
      {'id': 'w1', 'state': 'NSW', 'station_code': 'S1',
       'station_name': 'A', 'brand': 'Shell', 'fuel_type': 'U91',
       'direction': 'both', 'threshold_pct': 5.0, 'created_at': '2026-01-01'},
    ];
    if (path == '/fuel/stations/S1/history') return {
      'station_id': 'S1',
      'series': [
        {'fuel_type': 'U91', 'price': 198.5, 'effective_at': '2026-08-01T00:00:00Z'},
        {'fuel_type': 'U91', 'price': 194.0, 'effective_at': '2026-08-02T00:00:00Z'},
      ],
    };
    throw ApiException(404, path);
  }

  @override
  Future<dynamic> post(String path,
      [Object? body, Map<String, String>? headers]) async {
    lastPostBody = body as Map<String, dynamic>?;
    return {'id': 'w2', ...?body};
  }

  @override
  Future<void> delete(String path, [Map<String, String>? headers]) async {
    lastDeleteId = path.split('/').last;
  }
}

void main() {
  test('listPrices maps FuelPrice list and passes state query', () async {
    final api = _FakeApi();
    final service = FuelPricesApi(api);

    final prices = await service.listPrices(state: 'NSW');

    expect(api.lastGetQueryState, 'NSW');
    expect(prices, hasLength(2));
    expect(prices.first.fuelType, 'U91');
    expect(prices.first.price, 1.60);
  });

  test('listWatchlist maps watchlist entries', () async {
    final api = _FakeApi();
    final service = FuelPricesApi(api);

    final watches = await service.listWatchlist();

    expect(watches, hasLength(1));
    expect(watches.first.stationCode, 'S1');
    expect(watches.first.direction, 'both');
    expect(watches.first.thresholdPct, 5.0);
  });

  test('addWatch posts documented upsert contract', () async {
    final api = _FakeApi();
    final service = FuelPricesApi(api);

    final watch = await service.addWatch(
      state: 'NSW',
      stationCode: 'S123',
      fuelType: 'U91',
      direction: 'down',
      thresholdPct: 10.0,
    );

    expect(api.lastPostBody!['state'], 'NSW');
    expect(api.lastPostBody!['station_code'], 'S123');
    expect(api.lastPostBody!['fuel_type'], 'U91');
    expect(api.lastPostBody!['direction'], 'down');
    expect(api.lastPostBody!['threshold_pct'], 10.0);
    expect(watch.stationCode, 'S123');
  });

  test('removeWatch calls DELETE with watch id', () async {
    final api = _FakeApi();
    final service = FuelPricesApi(api);

    await service.removeWatch('w1');

    expect(api.lastDeleteId, 'w1');
  });

  test('stationHistory groups series by fuel type', () async {
    final api = _FakeApi();
    final service = FuelPricesApi(api);

    final history = await service.stationHistory('S1');

    expect(history.stationId, 'S1');
    expect(history.series, hasLength(1));
    expect(history.series.first.points.first.priceCents, 198.5);
    expect(history.series.first.points.last.priceCents, 194.0);
  });
}

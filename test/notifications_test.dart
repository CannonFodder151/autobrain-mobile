import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:autobrain/core/api_client.dart';
import 'package:autobrain/core/auth_state.dart';
import 'package:autobrain/screens/notifications/notifications_screen.dart';

class _FakeApi extends ApiClient {
  _FakeApi() : super(null);

  Map<String, dynamic>? lastGet;
  String? lastPutPath;
  Map<String, dynamic>? lastPutBody;

  @override
  Future<dynamic> get(String path, {Map<String, String>? query}) async {
    lastGet = {'path': path, 'query': query};
    return {
      'push_enabled': true,
      'email_enabled': true,
      'discord_enabled': false,
      'service_due_days': 7,
      'service_due_km': 500,
      'service_reminder_repeat_days': 0,
      'fuel_gap_km': 0,
      'rego_expiry_days': 0,
      'discord_webhook_url': null,
    };
  }

  @override
  Future<dynamic> put(String path, [Object? body]) async {
    lastPutPath = path;
    lastPutBody = body as Map<String, dynamic>?;
    return {};
  }
}

class _Auth extends AuthState {
  _Auth(this._api);
  final _FakeApi _api;
  @override
  ApiClient get api => _api;
}

void main() {
  testWidgets('loads notification preferences and renders channels',
      (WidgetTester tester) async {
    final api = _FakeApi();
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthState>(
        create: (_) => _Auth(api),
        child: const MaterialApp(
          home: NotificationsScreen(vehicleId: 'v1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));

    expect(find.text('Push notifications'), findsOneWidget);
    expect(find.text('Service due alerts'), findsOneWidget);
    expect(api.lastGet!['path'], '/vehicles/v1/notifications');
  });
}

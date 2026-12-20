import 'dart:async';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

void main() {
  test('restoreSession keeps user logged in and preserves token on offline/network/5xx errors', () async {
    int mode = 0; // 0 = Socket-like failure, 1 = Timeout, 2 = HTTP 503
    final mockClient = MockClient((request) async {
      if (mode == 0) {
        throw http.ClientException('Network unreachable');
      } else if (mode == 1) {
        throw TimeoutException('Slow mobile connection');
      } else {
        return http.Response(jsonEncode({'detail': 'Service temporarily unavailable'}), 503);
      }
    });

    final api = RuvexiApiClient(httpClient: mockClient);
    await api.setToken('valid_saved_jwt');
    final state = RuvexiAppState(apiClient: api);
    addTearDown(state.dispose);

    for (final m in [0, 1, 2]) {
      mode = m;
      final restored = await state.restoreSession();
      expect(restored, isTrue, reason: 'mode $m must not log user out');
      expect(state.isAuthenticated, isTrue, reason: 'mode $m must keep authenticated state');
      expect(await api.getToken(), 'valid_saved_jwt', reason: 'mode $m must preserve stored JWT');
    }
  });

  test('restoreSession clears token and logs out on explicit HTTP 401', () async {
    final mockClient = MockClient((request) async {
      return http.Response(jsonEncode({'detail': 'Session expired'}), 401);
    });

    final api = RuvexiApiClient(httpClient: mockClient);
    await api.setToken('expired_jwt');
    final state = RuvexiAppState(apiClient: api);
    addTearDown(state.dispose);

    final restored = await state.restoreSession();
    expect(restored, isFalse);
    expect(state.isAuthenticated, isFalse);
    expect(await api.getToken(), isNull);
  });

  test('restoreSession refreshes sliding JWT via /auth/refresh and saves new token', () async {
    bool refreshed = false;
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/bootstrap')) {
        return http.Response(
          jsonEncode({
            'user': {
              'id': 'usr_1',
              'name': 'Sunil',
              'email': 'sunil@salon.com',
              'role': 'SALON_MANAGER',
            },
            'salon': {
              'id': 'sln_1',
              'name': 'Cream Salon',
              'slug': 'cream-salon',
            },
            'services': [],
            'customers': [],
            'staff': [],
            'inventory': [],
            'appointments': [],
            'invoices': [],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/auth/refresh')) {
        refreshed = true;
        return http.Response(
          jsonEncode({
            'success': true,
            'token': 'fresh_30d_jwt',
            'user': {
              'id': 'usr_1',
              'name': 'Sunil',
              'email': 'sunil@salon.com',
              'role': 'SALON_MANAGER',
            },
            'salon': {
              'id': 'sln_1',
              'name': 'Cream Salon',
              'slug': 'cream-salon',
            },
          }),
          200,
        );
      }
      return http.Response(jsonEncode([]), 200);
    });

    final api = RuvexiApiClient(httpClient: mockClient);
    await api.setToken('old_valid_jwt');
    final state = RuvexiAppState(apiClient: api);
    addTearDown(state.dispose);

    final restored = await state.restoreSession();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    expect(restored, isTrue);
    expect(state.isAuthenticated, isTrue);
    expect(refreshed, isTrue);
    expect(await api.getToken(), 'fresh_30d_jwt');
  });

  test('stale in-flight 401 from an old token does not clear a newer active token', () async {
    final completer = Completer<http.Response>();
    bool unauthorizedFired = false;

    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/branches')) {
        return completer.future;
      }
      return http.Response(jsonEncode({'ok': true}), 200);
    });

    final api = RuvexiApiClient(httpClient: mockClient);
    api.onUnauthorized = () => unauthorizedFired = true;

    await api.setToken('old_token');
    final oldFuture = api.fetchBranches();
    await Future<void>.delayed(const Duration(milliseconds: 10));
    await api.setToken('new_token');
    completer.complete(http.Response(jsonEncode({'detail': 'Expired'}), 401));
    await expectLater(oldFuture, throwsA(isA<RuvexiApiException>()));
    expect(unauthorizedFired, isFalse);
    expect(await api.getToken(), 'new_token');
  });
}

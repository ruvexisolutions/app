import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/business/screens/subscription_screen.dart';

void main() {
  const storageChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    final mem = <String, String>{};
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      storageChannel,
      (call) async {
        final args = (call.arguments as Map?)?.cast<String, dynamic>() ?? {};
        final key = args['key']?.toString() ?? '';
        switch (call.method) {
          case 'read':
            return mem[key];
          case 'write':
            mem[key] = args['value']?.toString() ?? '';
            return null;
          case 'delete':
            mem.remove(key);
            return null;
          case 'deleteAll':
            mem.clear();
            return null;
          default:
            return null;
        }
      },
    );
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      storageChannel,
      null,
    );
  });

  test('hasFeature respects Starter entitlements and outlookgood9@gmail.com full access override', () {
    final api = RuvexiApiClient(httpClient: MockClient((_) async => http.Response('{}', 200)));
    final state = RuvexiAppState(apiClient: api);

    state.entitlements = {
      'plan': 'starter',
      'planName': 'Starter Studio',
      'gatingEnabled': true,
      'fullAccessOverride': false,
      'features': {
        'staff_self_billing': true,
        'dual_billing_modes': false,
        'ai_suite': false,
        'staff_geofence': false,
      },
    };
    expect(state.hasFeature('staff_self_billing'), isTrue);
    expect(state.hasFeature('ai_suite'), isFalse);
    expect(state.hasFeature('dual_billing_modes'), isFalse);
    expect(state.hasFeature('staff_geofence'), isFalse);

    state.fullAccessOverride = true;
    expect(state.hasFeature('ai_suite'), isTrue);
    expect(state.hasFeature('style_studio'), isTrue);
    expect(state.hasFeature('dual_billing_modes'), isTrue);
  });

  testWidgets('SubscriptionScreen renders all 3 combined Web + App packages and full access badge', (tester) async {
    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/subscription/plans')) {
        return http.Response(
          jsonEncode({
            'plans': [
              {
                'id': 'starter',
                'name': 'Starter Studio',
                'badge': 'Web + App',
                'tagline': 'Staff self-billing for small studios.',
                'monthlyPriceInr': 1799,
                'annualMonthlyPriceInr': 1499,
                'limits': {'maxBranches': 1, 'maxChairs': 3, 'maxStaff': 6},
                'highlights': ['Staff Self-Billing & POS'],
              },
              {
                'id': 'growth',
                'name': 'Growth Studio',
                'badge': 'Most Popular',
                'tagline': 'AI + dual billing + geofence.',
                'monthlyPriceInr': 5999,
                'annualMonthlyPriceInr': 4799,
                'limits': {'maxBranches': 2, 'maxChairs': 10, 'maxStaff': 20},
                'highlights': ['AI Suite & Dual Billing'],
              },
              {
                'id': 'enterprise',
                'name': 'Multi-Branch Chain',
                'badge': 'Unlimited',
                'tagline': 'Unlimited branches & Style Studio.',
                'monthlyPriceInr': 12999,
                'annualMonthlyPriceInr': 10399,
                'limits': {'maxBranches': null, 'maxChairs': null, 'maxStaff': null},
                'highlights': ['Unlimited outlets'],
              },
            ],
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/subscription/status')) {
        return http.Response(
          jsonEncode({
            'status': 'active',
            'plan': 'enterprise',
            'effectivePlan': 'enterprise',
            'planName': 'Multi-Branch Chain',
            'fullAccessOverride': true,
            'entitlements': {
              'plan': 'enterprise',
              'planName': 'Multi-Branch Chain',
              'fullAccessOverride': true,
              'limits': {'maxBranches': null, 'maxChairs': null, 'maxStaff': null},
            },
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    final api = RuvexiApiClient(httpClient: mockClient);
    await api.setToken('test_jwt');
    final state = RuvexiAppState(apiClient: api);
    addTearDown(state.dispose);
    state.isAuthenticated = true;
    state.currentUserEmail = 'outlookgood9@gmail.com';
    state.salonName = 'VIP Studio';
    state.fullAccessOverride = true;
    state.effectivePlan = 'enterprise';
    state.planName = 'Multi-Branch Chain';

    await tester.pumpWidget(MaterialApp(home: SubscriptionScreen(appState: state)));
    await tester.pumpAndSettle();

    expect(find.text('FULL ACCESS ACTIVE'), findsOneWidget);
    expect(find.text('Starter Studio'), findsOneWidget);
    expect(find.text('Growth Studio'), findsOneWidget);
    expect(find.text('Multi-Branch Chain'), findsOneWidget);
    expect(find.text('₹1799'), findsOneWidget);
    expect(find.text('₹5999'), findsOneWidget);
    expect(find.text('₹12999'), findsOneWidget);

    await tester.tap(find.text('Annual'));
    await tester.pumpAndSettle();
    expect(find.text('₹1499'), findsOneWidget);
    expect(find.text('₹4799'), findsOneWidget);
    expect(find.text('₹10399'), findsOneWidget);
  });
}

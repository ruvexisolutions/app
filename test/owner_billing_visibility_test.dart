import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/features/overview/screens/overview_screen.dart';

void main() {
  test('parseBackendDate treats naive ISO timestamps as UTC and converts to local time', () {
    final parsedNaive = RuvexiAppState.parseBackendDate('2026-12-15T00:10:00');
    final parsedUtc = RuvexiAppState.parseBackendDate('2026-12-15T00:10:00Z');

    expect(parsedNaive, isNotNull);
    expect(parsedUtc, isNotNull);
    expect(parsedNaive, equals(parsedUtc));
    expect(parsedNaive!.isUtc, isFalse);

    final dayA = DateTime(2026, 12, 15, 23, 50);
    final dayB = DateTime(2026, 12, 15, 0, 5);
    final dayPrev = DateTime(2026, 12, 14, 23, 55);
    expect(RuvexiAppState.isSameLocalDay(dayA, dayB), isTrue);
    expect(RuvexiAppState.isSameLocalDay(dayA, dayPrev), isFalse);
  });

  test('Multi-branch owner metrics combine receptionist bills under All Branches and avoid old-day fallback', () {
    final state = RuvexiAppState()
      ..backendRole = 'SALON_MANAGER'
      ..userRole = 'Owner'
      ..salonName = 'Ruvexi Atelier';

    final b1 = SalonBranch(id: 'brn_1', name: 'Indiranagar');
    final b2 = SalonBranch(id: 'brn_2', name: 'Koramangala');
    state.branches.addAll([b1, b2]);
    state.activeBranch = null;

    final nowUtc = DateTime.now().toUtc();
    final todayNaiveUtc = nowUtc.toIso8601String().replaceFirst('Z', '');
    final oldNaiveUtc = nowUtc.subtract(const Duration(days: 4)).toIso8601String().replaceFirst('Z', '');

    state.invoices.addAll([
      {
        'id': 'inv_1',
        'invoiceNumber': 'RVX-2026-0001',
        'branchId': 'brn_1',
        'customerName': 'Aarav Sharma',
        'grandTotal': 1200,
        'paymentMethod': 'UPI',
        'status': 'paid',
        'paidAt': todayNaiveUtc,
      },
      {
        'id': 'inv_2',
        'invoiceNumber': 'RVX-2026-0002',
        'branchId': 'brn_2',
        'customerName': 'Meera Nair',
        'grandTotal': 2500,
        'paymentMethod': 'CASH',
        'status': 'paid',
        'paidAt': todayNaiveUtc,
      },
      {
        'id': 'inv_old',
        'invoiceNumber': 'RVX-2026-0000',
        'branchId': 'brn_2',
        'customerName': 'Old Client',
        'grandTotal': 9999,
        'paymentMethod': 'CASH',
        'status': 'paid',
        'paidAt': oldNaiveUtc,
      },
    ]);

    state.recalculateBranchMetrics();
    expect(state.activeBranchName, equals('All Branches'));
    expect(state.branchInvoices.length, equals(3));
    expect(state.todayRevenue, equals(3700.0));
    expect(state.staffCompletedCount, equals(2));

    // Switch to Koramangala branch
    state.setActiveBranch(b2);
    expect(state.activeBranchName, equals('Koramangala'));
    expect(state.branchInvoices.length, equals(2));
    expect(state.todayRevenue, equals(2500.0));
    expect(state.staffCompletedCount, equals(1));

    // Switch back to All Branches
    state.setActiveBranch(null);
    expect(state.activeBranchName, equals('All Branches'));
    expect(state.todayRevenue, equals(3700.0));

    // Remove today's bills leaving only the 4-day-old invoice: todayRevenue must be 0.0, not 9999.0
    state.invoices.removeWhere((inv) => inv['id'] != 'inv_old');
    state.recalculateBranchMetrics();
    expect(state.todayRevenue, equals(0.0));
    expect(state.staffCompletedCount, equals(0));
  });

  test('completePayment rethrows RuvexiApiException on 404 instead of saving phantom local bill, and resolves catalog IDs', () async {
    final rejectingApi = RuvexiApiClient(
      httpClient: MockClient((request) async {
        return http.Response(jsonEncode({'detail': 'Service not found'}), 404);
      }),
    );
    await rejectingApi.setToken('test_jwt');

    final failingState = RuvexiAppState(apiClient: rejectingApi)
      ..backendRole = 'SALON_RECEPTIONIST'
      ..salonSlug = 'atelier';
    failingState.catalog.add(
      ServiceItem(
        id: 'srv_real_1',
        name: 'Precision Haircut',
        category: 'Hair',
        price: 1200,
        durationMinutes: 45,
      ),
    );
    failingState.posCart.add(
      CartItem(
        service: ServiceItem(
          id: 'apt_fake_id',
          name: 'Unknown Custom Thing',
          category: 'Hair',
          price: 999,
          durationMinutes: 30,
        ),
        type: 'service',
      ),
    );

    await expectLater(
      () => failingState.completePayment(method: 'CASH', amount: 999),
      throwsA(isA<RuvexiApiException>()),
    );
    expect(failingState.invoices, isEmpty);

    Map<String, dynamic>? capturedInvoiceBody;
    final acceptingApi = RuvexiApiClient(
      httpClient: MockClient((request) async {
        if (request.url.path.endsWith('/invoices') && request.method == 'POST') {
          capturedInvoiceBody = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'id': 'inv_srv_1',
              'invoiceNumber': 'RVX-2026-9999',
              'customerName': 'Walk-in Guest',
              'grandTotal': 1200,
              'status': 'paid',
              'paidAt': DateTime.now().toUtc().toIso8601String(),
            }),
            200,
          );
        }
        if (request.url.path.endsWith('/bootstrap')) {
          return http.Response(jsonEncode({'salon': {'id': 'sal_1'}}), 200);
        }
        return http.Response(jsonEncode([]), 200);
      }),
    );
    await acceptingApi.setToken('test_jwt');

    final successState = RuvexiAppState(apiClient: acceptingApi)
      ..backendRole = 'SALON_RECEPTIONIST'
      ..salonSlug = 'atelier';
    successState.catalog.add(
      ServiceItem(
        id: 'srv_real_1',
        name: 'Precision Haircut',
        category: 'Hair',
        price: 1200,
        durationMinutes: 45,
      ),
    );
    // Simulate check-in item hydrated with appointment ID and different casing
    successState.posCart.add(
      CartItem(
        service: ServiceItem(
          id: 'apt_987',
          name: 'precision haircut',
          category: 'Hair',
          price: 1200,
          durationMinutes: 45,
        ),
        type: 'service',
      ),
    );

    await successState.completePayment(method: 'UPI', amount: 1200);
    expect(capturedInvoiceBody, isNotNull);
    final sentItems = capturedInvoiceBody!['items'] as List<dynamic>;
    expect((sentItems.first as Map<String, dynamic>)['serviceId'], equals('srv_real_1'));
    expect((sentItems.first as Map<String, dynamic>)['id'], equals('srv_real_1'));
    expect(successState.invoices.length, equals(1));
  });

  testWidgets('OverviewDashboardScreen & BranchTopDropdownPill reflect consolidated and branch-scoped receptionist bills', (WidgetTester tester) async {
    final state = RuvexiAppState()
      ..backendRole = 'SALON_MANAGER'
      ..userRole = 'Owner'
      ..salonName = 'Ruvexi Atelier';

    final b1 = SalonBranch(id: 'brn_1', name: 'Indiranagar');
    final b2 = SalonBranch(id: 'brn_2', name: 'Koramangala');
    state.branches.addAll([b1, b2]);
    state.activeBranch = null;

    final nowUtc = DateTime.now().toUtc().toIso8601String();
    state.invoices.addAll([
      {
        'id': 'inv_1',
        'invoiceNumber': 'RVX-2026-1001',
        'branchId': 'brn_1',
        'customerName': 'Aarav Sharma',
        'grandTotal': 1200,
        'paymentMethod': 'UPI',
        'verifiedByName': 'Priya Reception',
        'status': 'paid',
        'paidAt': nowUtc,
      },
      {
        'id': 'inv_2',
        'invoiceNumber': 'RVX-2026-1002',
        'branchId': 'brn_2',
        'customerName': 'Meera Nair',
        'grandTotal': 2500,
        'paymentMethod': 'CASH',
        'verifiedByName': 'Riya Desk',
        'status': 'paid',
        'paidAt': nowUtc,
      },
    ]);

    await tester.pumpWidget(
      MaterialApp(
        theme: RuvexiTheme.darkTheme,
        home: OverviewDashboardScreen(appState: state),
      ),
    );
    await tester.pump();

    expect(find.text('All Branches'), findsOneWidget);
    expect(find.text('Recent Bills & Receptionist Sales'), findsOneWidget);
    expect(find.text('Aarav Sharma'), findsOneWidget);
    expect(find.text('Meera Nair'), findsOneWidget);

    state.setActiveBranch(b2);
    await tester.pump();

    expect(find.text('Koramangala'), findsWidgets);
    expect(find.text('Aarav Sharma'), findsNothing);
    expect(find.text('Meera Nair'), findsOneWidget);
  });
}

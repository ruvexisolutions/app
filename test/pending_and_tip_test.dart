import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/pos/screens/checkout_screen.dart';
import 'package:ruvexi_mobile/features/pos/screens/payment_screen.dart';

void main() {
  test('completePayment sends tipAmount (excluded from serviceRevenue) and pending status (no side effects)', () async {
    final payloads = <Map<String, dynamic>>[];
    final mockClient = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/invoices')) {
        final body = Map<String, dynamic>.from(jsonDecode(request.body) as Map);
        payloads.add(body);
        return http.Response(
          jsonEncode({
            'id': 'inv_${payloads.length}',
            'invoiceNumber': body['invoiceNumber'],
            'grandTotal': (body['subtotal'] as num).toDouble() + ((body['tipAmount'] as num?)?.toDouble() ?? 0.0),
            'tipAmount': (body['tipAmount'] as num?)?.toDouble() ?? 0.0,
            'status': body['status'],
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/bootstrap')) {
        return http.Response(
          jsonEncode({
            'services': [
              {'id': 'srv_1', 'name': 'Haircut', 'category': 'Hair', 'price': 500, 'durationMinutes': 30}
            ],
            'staff': [
              {'id': 'stf_1', 'name': 'Aarav', 'role': 'Stylist', 'todayRevenue': 500, 'todayServicesCount': 1, 'totalServicesCompleted': 1}
            ],
            'customers': [],
            'inventory': [],
            'appointments': [],
            'invoices': [],
          }),
          200,
        );
      }
      return http.Response('[]', 200);
    });

    final state = RuvexiAppState(apiClient: RuvexiApiClient(httpClient: mockClient));
    addTearDown(state.dispose);
    state.staff.add(StaffMember(id: 'stf_1', name: 'Aarav', role: 'Stylist', serviceRevenue: 0, servicesCount: 0));
    state.catalog.add(ServiceItem(id: 'srv_1', name: 'Haircut', category: 'Hair', price: 500, durationMinutes: 30));

    // 1. Paid invoice with ₹100 stylist tip
    state.addServiceToCart(state.catalog.first, staffId: 'stf_1', staffName: 'Aarav');
    await state.completePayment(
      method: 'CASH',
      amount: 600,
      tipAmount: 100,
      staffName: 'Aarav',
    );
    expect(payloads.first['status'], 'paid');
    expect(payloads.first['tipAmount'], 100.0);
    expect(state.staff.first.serviceRevenue, closeTo(500.0, 0.01));
    expect(state.staff.first.servicesCount, 1);
    expect(state.tipAmount, 0.0);

    // 2. Pending invoice must not credit staff revenue or service count
    state.addServiceToCart(state.catalog.first, staffId: 'stf_1', staffName: 'Aarav');
    await state.completePayment(
      method: 'PENDING',
      amount: 550,
      tipAmount: 50,
      status: 'pending',
      notes: 'Will pay tomorrow via UPI',
      staffName: 'Aarav',
    );
    expect(payloads.last['status'], 'pending');
    expect(payloads.last['tipAmount'], 50.0);
    expect(payloads.last['notes'], 'Will pay tomorrow via UPI');
    expect(state.staff.first.serviceRevenue, closeTo(500.0, 0.01));
    expect(state.staff.first.servicesCount, 1);
    await Future<void>.delayed(const Duration(milliseconds: 20));
  });

  testWidgets('CheckoutScreen adds stylist tip and PaymentScreen shows Pending / Pay Later option', (tester) async {
    final mockClient = MockClient((request) async {
      if (request.method == 'POST' && request.url.path.endsWith('/invoices')) {
        final body = Map<String, dynamic>.from(jsonDecode(request.body) as Map);
        return http.Response(
          jsonEncode({
            'id': 'inv_pending',
            'invoiceNumber': body['invoiceNumber'],
            'grandTotal': 600.0,
            'tipAmount': 100.0,
            'status': 'pending',
          }),
          200,
        );
      }
      if (request.url.path.endsWith('/bootstrap')) {
        return http.Response(
          jsonEncode({
            'services': [
              {'id': 'srv_1', 'name': 'Haircut', 'category': 'Hair', 'price': 500, 'durationMinutes': 30}
            ],
            'staff': [
              {'id': 'stf_1', 'name': 'Aarav', 'role': 'Stylist', 'todayRevenue': 500, 'todayServicesCount': 1, 'totalServicesCompleted': 1}
            ],
            'customers': [],
            'inventory': [],
            'appointments': [],
            'invoices': [],
          }),
          200,
        );
      }
      return http.Response('[]', 200);
    });

    final state = RuvexiAppState(apiClient: RuvexiApiClient(httpClient: mockClient));
    addTearDown(state.dispose);
    state.catalog.add(ServiceItem(id: 'srv_1', name: 'Haircut', category: 'Hair', price: 500, durationMinutes: 30));
    state.addServiceToCart(state.catalog.first);

    await tester.pumpWidget(MaterialApp(home: CheckoutScreen(appState: state)));
    await tester.pumpAndSettle();

    expect(find.text('Tip for Stylists'), findsOneWidget);
    final tipChip = find.text('₹100');
    await tester.ensureVisible(tipChip);
    await tester.tap(tipChip);
    await tester.pumpAndSettle();
    expect(find.text('₹600'), findsOneWidget);

    final proceed = find.text('Proceed to Payment');
    await tester.ensureVisible(proceed);
    await tester.tap(proceed);
    await tester.pumpAndSettle();

    expect(find.byType(PaymentScreen), findsOneWidget);
    final pendingOpt = find.text('Pending / Pay Later');
    await tester.ensureVisible(pendingOpt);
    await tester.tap(pendingOpt);
    await tester.pumpAndSettle();

    expect(find.text('Pending Payment Note (Optional)'), findsOneWidget);
    expect(find.text('Save as Pending (₹600)'), findsOneWidget);
  });
}

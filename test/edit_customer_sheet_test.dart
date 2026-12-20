import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/crm/screens/customer_profile_screen.dart';

void main() {
  testWidgets('Owner sees Edit button on CustomerProfileScreen and saves updated customer details', (tester) async {
    Map<String, dynamic>? capturedBody;
    final mockClient = MockClient((request) async {
      if (request.method == 'PUT' && request.url.path.endsWith('/customers/cust_1')) {
        capturedBody = Map<String, dynamic>.from(jsonDecode(request.body) as Map);
        return http.Response(
          jsonEncode({
            'id': 'cust_1',
            'name': capturedBody!['name'],
            'phone': capturedBody!['phone'],
            'email': capturedBody!['email'],
            'gender': capturedBody!['gender'],
            'birthday': capturedBody!['birthday'],
            'vipTier': capturedBody!['vipTier'],
            'loyaltyPoints': capturedBody!['loyaltyPoints'],
            'formulaNotes': capturedBody!['formulaNotes'],
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    final state = RuvexiAppState(apiClient: RuvexiApiClient(httpClient: mockClient));
    addTearDown(state.dispose);
    state.backendRole = 'SALON_MANAGER';
    final customer = Customer(
      id: 'cust_1',
      name: 'Priya',
      phone: '+91 9811111111',
      email: 'priya@test.com',
      gender: 'Female',
      visitsCount: 2,
      totalSpent: 1500,
      loyaltyPoints: 50,
      membership: 'Standard',
    );
    state.customers.add(customer);

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerProfileScreen(appState: state, customer: customer),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Edit Customer Details'), findsOneWidget);
    await tester.tap(find.byTooltip('Edit Customer Details'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Customer Details'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Full Name *'), 'Priya Nair');
    await tester.enterText(find.widgetWithText(TextField, 'Phone Number *'), '+91 9833333333');
    final saveBtn = find.text('Save Customer Details');
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(capturedBody, isNotNull);
    expect(capturedBody!['name'], 'Priya Nair');
    expect(capturedBody!['phone'], '+91 9833333333');
    expect(state.customers.first.name, 'Priya Nair');
    expect(find.text('Priya Nair'), findsOneWidget);
  });

  testWidgets('Receptionist does not see owner Edit Customer button', (tester) async {
    final state = RuvexiAppState(
      apiClient: RuvexiApiClient(httpClient: MockClient((_) async => http.Response('{}', 200))),
    );
    addTearDown(state.dispose);
    state.backendRole = 'SALON_RECEPTIONIST';
    final customer = Customer(
      id: 'cust_1',
      name: 'Priya',
      phone: '+91 9811111111',
      email: 'priya@test.com',
      visitsCount: 1,
      totalSpent: 500,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerProfileScreen(appState: state, customer: customer),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Edit Customer Details'), findsNothing);
  });
}

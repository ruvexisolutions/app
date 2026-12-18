import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/pos/widgets/edit_invoice_sheet.dart';
import 'package:ruvexi_mobile/features/crm/widgets/loyalty_card_sheet.dart';
import 'package:ruvexi_mobile/features/offers/screens/memberships_loyalty_screen.dart';
import 'package:ruvexi_mobile/features/staff/screens/staff_payroll_screen.dart';

class _FakeApiClient extends RuvexiApiClient {
  _FakeApiClient({required super.httpClient});

  @override
  Future<String?> getToken() async => 'test_jwt_token';

  @override
  Future<void> setToken(String token) async {}
}

RuvexiAppState _makeMockedState() {
  final client = MockClient((request) async {
    final p = request.url.path;
    if (p.contains('/loyalty/customers/') && p.endsWith('/card')) {
      return http.Response(
        jsonEncode({
          'cardNumber': 'RVX-UI11-2233',
          'pointsBalance': 180,
          'stampsCount': 3,
          'config': {
            'cardTitle': 'Privilege Loyalty Card',
            'stampTarget': 10,
            'stampRewardTitle': 'Free Blowout',
          },
          'transactions': [],
        }),
        200,
      );
    }
    if (p.contains('/memberships/plans')) {
      return http.Response('[]', 200);
    }
    if (p.contains('/memberships')) {
      return http.Response('[]', 200);
    }
    if (p.contains('/loyalty/config')) {
      return http.Response(
        jsonEncode({'isEnabled': true, 'cardTitle': 'Privilege Loyalty Card'}),
        200,
      );
    }
    if (p.contains('/payroll/summary')) {
      return http.Response(
        jsonEncode({
          'periodMonth': '2026-12',
          'totals': {'totalNetPayable': 15000, 'totalPaid': 0, 'totalBalanceDue': 15000},
          'staffPayroll': [
            {
              'staffId': 'stf_1',
              'staffName': 'Karan Verma',
              'role': 'Stylist',
              'systemRole': 'SALON_STAFF',
              'effectiveWorkDays': 20,
              'daysPresent': 20,
              'halfDays': 0,
              'leaves': 0,
              'absents': 0,
              'baseSalaryEarned': 12000,
              'salesRevenue': 20000,
              'commissionRate': 15,
              'commissionEarned': 3000,
              'tipsEarned': 400,
              'bonusAmount': 0,
              'deductionAmount': 0,
              'advanceAmount': 0,
              'netPayable': 15400,
              'paidAmount': 0,
              'balanceDue': 15400,
            }
          ],
        }),
        200,
      );
    }
    return http.Response('{}', 200);
  });
  final api = _FakeApiClient(httpClient: client);
  final state = RuvexiAppState(apiClient: api);
  state.backendRole = 'SALON_MANAGER';
  return state;
}

void main() {
  test('Customer and StaffMember parse new CRM, Loyalty Card, and Payroll fields', () {
    final cust = Customer.fromJson({
      'id': 'cst_100',
      'name': 'Ananya Rao',
      'phone': '9845001122',
      'visitsCount': 4,
      'totalSpent': 7200.0,
      'loyaltyPoints': 360,
      'loyaltyCardNumber': 'RVX-A1B2-C3D4',
      'loyaltyStamps': 6,
      'loyaltyLifetimePoints': 920,
      'membershipPlanId': 'mpl_gold',
      'membershipExpiresAt': '2027-12-31T00:00:00',
      'vipTier': 'Gold Member',
    });

    expect(cust.loyaltyCardNumber, 'RVX-A1B2-C3D4');
    expect(cust.loyaltyStamps, 6);
    expect(cust.loyaltyLifetimePoints, 920);
    expect(cust.membershipPlanId, 'mpl_gold');

    final copied = cust.copyWith(loyaltyPoints: 400);
    expect(copied.loyaltyCardNumber, 'RVX-A1B2-C3D4');
    expect(copied.loyaltyPoints, 400);

    final st = StaffMember.fromJson({
      'id': 'stf_10',
      'name': 'Karan Verma',
      'role': 'Senior Stylist',
      'systemRole': 'SALON_RECEPTIONIST',
      'salaryType': 'base_plus_commission',
      'baseSalary': 18000,
      'payCycle': 'monthly',
      'payoutUpi': 'karan@okaxis',
      'commissionRate': 20,
    });
    expect(st.systemRole, 'SALON_RECEPTIONIST');
    expect(st.salaryType, 'base_plus_commission');
    expect(st.baseSalary, 18000.0);
    expect(st.payCycle, 'monthly');
    expect(st.payoutUpi, 'karan@okaxis');
    expect(st.commissionRate, closeTo(0.20, 0.0001));
  });

  test('RuvexiAppState enforces bill editing RBAC and active membership discount resolution', () {
    final state = _makeMockedState();
    state.backendRole = 'SALON_RECEPTIONIST';
    expect(state.canEditInvoiceRecord({'id': 'i1', 'status': 'pending'}), isTrue);
    expect(state.canEditInvoiceRecord({'id': 'i2', 'status': 'paid'}), isFalse);
    expect(state.canEditInvoiceRecord({'id': 'i3', 'status': 'refunded'}), isFalse);

    state.backendRole = 'SALON_MANAGER';
    expect(state.canEditInvoiceRecord({'id': 'i2', 'status': 'paid'}), isTrue);
    expect(state.canEditInvoiceRecord({'id': 'i3', 'status': 'refunded'}), isFalse);

    final cust = Customer(
      id: 'cst_vip',
      name: 'Priya',
      phone: '9988776655',
      email: '',
      visitsCount: 5,
      totalSpent: 10000,
      membership: 'Standard',
    );
    state.activeMemberships.add({
      'id': 'cm_1',
      'customerId': 'cst_vip',
      'planName': 'Platinum Club',
      'discountPercent': 22.0,
      'status': 'active',
    });
    expect(state.membershipDiscountPercentFor(cust), 22.0);
  });

  testWidgets('EditInvoiceSheet, LoyaltyCardSheet, MembershipsLoyaltyScreen, and StaffPayrollScreen build cleanly', (tester) async {
    final state = _makeMockedState();
    final cust = Customer(
      id: 'cst_ui',
      name: 'Meera Nair',
      phone: '9880011223',
      email: '',
      visitsCount: 2,
      totalSpent: 2400,
      loyaltyPoints: 180,
      loyaltyCardNumber: 'RVX-UI11-2233',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditInvoiceSheet(
            appState: state,
            invoice: const {
              'id': 'inv_ui',
              'invoiceNumber': 'RVX-2026-001',
              'customerName': 'Meera Nair',
              'status': 'pending',
              'paymentMethod': 'CASH',
              'items': [
                {'id': 's1', 'name': 'Haircut', 'type': 'service', 'quantity': 1, 'price': 600}
              ],
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Edit Bill RVX-2026-001'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoyaltyCardSheet(appState: state, customer: cust),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Loyalty Pass & Membership'), findsOneWidget);
    expect(find.text('RVX-UI11-2233'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: MembershipsLoyaltyScreen(appState: state),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Memberships & Loyalty'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: StaffPayrollScreen(appState: state),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Staff Roll & Payroll'), findsOneWidget);
    expect(find.text('Karan Verma'), findsOneWidget);
  });
}

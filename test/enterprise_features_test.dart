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
import 'package:ruvexi_mobile/features/staff/widgets/edit_staff_dialog.dart';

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
    expect(state.canEditInvoiceRecord({'id': 'i4', 'status': 'partially_refunded'}), isFalse);

    state.backendRole = 'SALON_MANAGER';
    expect(state.canEditInvoiceRecord({'id': 'i2', 'status': 'paid'}), isTrue);
    expect(state.canEditInvoiceRecord({'id': 'i3', 'status': 'refunded'}), isFalse);
    expect(state.canEditInvoiceRecord({'id': 'i4', 'status': 'partially_refunded'}), isFalse);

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

  test('editInvoice/refundInvoice unwrap envelopes, allow downward customer sync, and completePayment rethrows errors', () async {
    Map<String, dynamic>? capturedCreateBody;
    bool throwNetworkError = false;
    Map<String, dynamic> serverCustomer = {
      'id': 'cst_down',
      'name': 'Riya',
      'phone': '9811223344',
      'totalVisits': 3,
      'totalSpend': 3000.0,
      'loyaltyPoints': 200,
      'loyaltyStamps': 4,
      'loyaltyLifetimePoints': 250,
      'vipTier': 'Gold Member',
      'membershipPlanId': 'mpl_gold',
    };
    Map<String, dynamic> serverInvoice = {
      'id': 'inv_new_1',
      'invoiceNumber': 'RVX-2026-900',
      'grandTotal': 900.0,
      'status': 'paid',
    };
    final client = MockClient((request) async {
      final p = request.url.path;
      if (request.method == 'POST' && p.endsWith('/invoices')) {
        if (throwNetworkError) {
          throw http.ClientException('Network down');
        }
        capturedCreateBody = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(jsonEncode(serverInvoice), 200);
      }
      if (request.method == 'PUT' && p.endsWith('/invoices/inv_new_1')) {
        serverInvoice = {
          'id': 'inv_new_1',
          'invoiceNumber': 'RVX-2026-900',
          'grandTotal': 750.0,
          'status': 'paid',
          'editHistory': [
            {
              'editedByName': 'Owner',
              'reason': 'Adjusted price',
              'previousGrandTotal': 900.0,
              'newGrandTotal': 750.0,
            }
          ],
        };
        serverCustomer = {
          'id': 'cst_down',
          'name': 'Riya',
          'phone': '9811223344',
          'totalVisits': 1,
          'totalSpend': 750.0,
          'loyaltyPoints': 40,
          'loyaltyStamps': 1,
          'loyaltyLifetimePoints': 40,
          'vipTier': 'Standard',
        };
        return http.Response(
          jsonEncode({'invoice': serverInvoice, 'customer': serverCustomer}),
          200,
        );
      }
      if (request.method == 'POST' && p.endsWith('/invoices/inv_new_1/refund')) {
        serverInvoice = {
          'id': 'inv_new_1',
          'invoiceNumber': 'RVX-2026-900',
          'grandTotal': 750.0,
          'refundAmount': 750.0,
          'status': 'refunded',
        };
        serverCustomer = {
          'id': 'cst_down',
          'name': 'Riya',
          'phone': '9811223344',
          'totalVisits': 0,
          'totalSpend': 0.0,
          'loyaltyPoints': 0,
          'loyaltyStamps': 0,
          'loyaltyLifetimePoints': 0,
          'vipTier': 'Standard',
          'membershipPlanId': '',
        };
        return http.Response(
          jsonEncode({'invoice': serverInvoice, 'customer': serverCustomer}),
          200,
        );
      }
      if (p.endsWith('/bootstrap')) {
        return http.Response(
          jsonEncode({
            'user': {'role': 'SALON_MANAGER'},
            'customers': [serverCustomer],
            'invoices': [serverInvoice],
          }),
          200,
        );
      }
      return http.Response('[]', 200);
    });

    final state = RuvexiAppState(apiClient: _FakeApiClient(httpClient: client));
    state.backendRole = 'SALON_MANAGER';
    state.customers.add(Customer(
      id: 'cst_down',
      name: 'Riya',
      phone: '9811223344',
      email: '',
      visitsCount: 3,
      totalSpent: 3000,
      loyaltyPoints: 200,
      loyaltyStamps: 4,
      loyaltyLifetimePoints: 250,
      membership: 'Gold Member',
      membershipPlanId: 'mpl_gold',
    ));
    state.loyaltyConfig = {'isEnabled': true, 'pointValueInr': 2};
    state.activeBillingAppointmentId = 'apt_99';
    state.lastSyncError = 'old error';
    state.discountAmount = 100.0;

    final saved = await state.completePayment(
      method: 'CASH',
      amount: 900.0,
      applyMembershipDiscount: true,
    );
    expect(capturedCreateBody?['applyMembershipDiscount'], isTrue);
    expect(saved['id'], 'inv_new_1');

    final edited = await state.editInvoice('inv_new_1', {'reason': 'Adjusted price'});
    expect(edited['grandTotal'], 750.0);
    expect(state.invoices.first['invoice'], isNull);
    final afterEdit = state.customers.firstWhere((c) => c.id == 'cst_down');
    expect(afterEdit.visitsCount, 1);
    expect(afterEdit.totalSpent, 750.0);
    expect(afterEdit.loyaltyPoints, 40);
    expect(afterEdit.membership, 'Standard');

    final refunded = await state.refundInvoice('inv_new_1', reason: 'Full refund');
    expect(refunded['status'], 'refunded');
    final afterRefund = state.customers.firstWhere((c) => c.id == 'cst_down');
    expect(afterRefund.visitsCount, 0);
    expect(afterRefund.loyaltyPoints, 0);
    expect(afterRefund.loyaltyStamps, 0);

    // Network error must rethrow instead of creating a fake paid bill
    throwNetworkError = true;
    await expectLater(
      () => state.completePayment(method: 'CASH', amount: 500.0),
      throwsA(isA<RuvexiApiException>()),
    );

    // Logout must clear loyaltyConfig, activeBillingAppointmentId, and lastSyncError
    await state.logout();
    expect(state.loyaltyConfig, isEmpty);
    expect(state.activeBillingAppointmentId, isNull);
    expect(state.lastSyncError, isNull);
  });

  testWidgets('EditInvoiceSheet shows previousGrandTotal/newGrandTotal and EditStaffDialog preserves SALON_MANAGER role', (tester) async {
    final state = _makeMockedState();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EditInvoiceSheet(
            appState: state,
            invoice: const {
              'id': 'inv_audit',
              'invoiceNumber': 'RVX-2026-AUDIT',
              'customerName': 'Meera Nair',
              'status': 'paid',
              'paymentMethod': 'WALLET',
              'items': [
                {'id': 's1', 'name': 'Haircut', 'type': 'service', 'quantity': 1, 'price': 600}
              ],
              'editHistory': [
                {
                  'editedByName': 'Owner',
                  'reason': 'Corrected price',
                  'previousGrandTotal': 800,
                  'newGrandTotal': 600,
                }
              ],
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.textContaining('₹800 → ₹600'), findsOneWidget);

    final ownerMember = StaffMember(
      id: 'stf_owner',
      name: 'Atelier Owner',
      role: 'Manager',
      systemRole: 'SALON_MANAGER',
      phone: '9900112233',
      email: 'owner@salon.test',
      branchId: '',
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showEditStaffDialog(ctx, state, ownerMember),
              child: const Text('Open Edit'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open Edit'));
    await tester.pumpAndSettle();
    expect(find.text('OWNER / MANAGER'), findsOneWidget);
  });
}

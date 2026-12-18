import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/staff/widgets/invite_receptionist_sheet.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/staff_billing_screen.dart';

class _BillingModeFakeApiClient extends RuvexiApiClient {
  String? lastInviteEmail;
  String? lastInviteBranchId;
  String? lastInviteRole;

  @override
  Future<String?> getToken() async => 'test_token';

  @override
  Future<Map<String, dynamic>> createReceptionistInvitation({
    required String email,
    String? branchId,
    String role = 'SALON_RECEPTIONIST',
  }) async {
    lastInviteEmail = email;
    lastInviteBranchId = branchId;
    lastInviteRole = role;
    return {
      'invitation': {
        'id': 'inv_test_1',
        'email': email,
        'role': role,
        'branchId': branchId,
      },
      'inviteUrl': '/join/tok_test_123',
      'emailSent': false,
    };
  }

  @override
  Future<Map<String, dynamic>> fetchBootstrap({String? branchId}) =>
      Future.error('offline_test');

  @override
  Future<List<dynamic>> fetchExpenses({String? branchId}) =>
      Future.error('offline_test');

  @override
  Future<List<dynamic>> fetchBranches() => Future.error('offline_test');
}

RuvexiAppState _buildStaffState({
  required String billingMode,
  String? branchBillingModeOverride,
}) {
  final api = _BillingModeFakeApiClient();
  final state = RuvexiAppState(apiClient: api)
    ..salonName = 'Lumiere Studio'
    ..backendRole = 'SALON_STAFF'
    ..userRole = 'Staff'
    ..userBranchId = 'brn_1'
    ..userStaffId = 'stf_1'
    ..currentUserName = 'Ananya Stylist'
    ..currentUserEmail = 'ananya@lumiere.com'
    ..billingMode = billingMode;

  final br1 = SalonBranch(
    id: 'brn_1',
    name: 'Indiranagar',
    billingMode: branchBillingModeOverride,
    effectiveBillingMode: branchBillingModeOverride ?? billingMode,
  );
  final br2 = SalonBranch(
    id: 'brn_2',
    name: 'Koramangala',
    billingMode: 'receptionist',
    effectiveBillingMode: 'receptionist',
  );
  state.branches.addAll([br1, br2]);
  state.activeBranch = br1;

  final stSelf = StaffMember(
    id: 'stf_1',
    name: 'Ananya Stylist',
    email: 'ananya@lumiere.com',
    role: 'Stylist',
    branchId: 'brn_1',
  );
  final stOther = StaffMember(
    id: 'stf_2',
    name: 'Kabir Colorist',
    email: 'kabir@lumiere.com',
    role: 'Color Specialist',
    branchId: 'brn_1',
  );
  final stBranch2 = StaffMember(
    id: 'stf_3',
    name: 'Zoya Therapist',
    email: 'zoya@lumiere.com',
    role: 'Stylist',
    branchId: 'brn_2',
  );
  state.staff.addAll([stSelf, stOther, stBranch2]);

  final srvCut = ServiceItem(
    id: 'srv_1',
    name: 'Precision Haircut',
    category: 'Hair',
    price: 900,
    durationMinutes: 45,
  );
  state.catalog.add(srvCut);

  state.customers.addAll([
    Customer(
      id: 'cst_own',
      name: 'Ria OwnClient',
      phone: '+919811100001',
      email: 'ria@example.com',
      visitsCount: 2,
      totalSpent: 1800,
      branchId: 'brn_1',
      assignedStaffId: 'stf_1',
      preferredStaff: 'Ananya Stylist',
    ),
    Customer(
      id: 'cst_other_staff',
      name: 'Maya KabirClient',
      phone: '+919811100002',
      email: 'maya@example.com',
      visitsCount: 3,
      totalSpent: 3200,
      branchId: 'brn_1',
      assignedStaffId: 'stf_2',
      preferredStaff: 'Kabir Colorist',
    ),
    Customer(
      id: 'cst_branch_2',
      name: 'Sana Branch2Client',
      phone: '+919811100003',
      email: 'sana@example.com',
      visitsCount: 1,
      totalSpent: 900,
      branchId: 'brn_2',
      assignedStaffId: 'stf_3',
      preferredStaff: 'Zoya Therapist',
    ),
  ]);

  state.appointments.addAll([
    Appointment(
      id: 'apt_own',
      customerName: 'Ria OwnClient',
      customerPhone: '+919811100001',
      serviceId: 'srv_1',
      serviceName: 'Precision Haircut',
      staffId: 'stf_1',
      staffName: 'Ananya Stylist',
      time: DateTime.now(),
      price: 900,
      status: 'Confirmed',
      branchId: 'brn_1',
    ),
    Appointment(
      id: 'apt_other',
      customerName: 'Maya KabirClient',
      customerPhone: '+919811100002',
      serviceId: 'srv_1',
      serviceName: 'Precision Haircut',
      staffId: 'stf_2',
      staffName: 'Kabir Colorist',
      time: DateTime.now(),
      price: 900,
      status: 'Confirmed',
      branchId: 'brn_1',
    ),
    Appointment(
      id: 'apt_b2',
      customerName: 'Sana Branch2Client',
      customerPhone: '+919811100003',
      serviceId: 'srv_1',
      serviceName: 'Precision Haircut',
      staffId: 'stf_3',
      staffName: 'Zoya Therapist',
      time: DateTime.now(),
      price: 900,
      status: 'Confirmed',
      branchId: 'brn_2',
    ),
  ]);

  state.invoices.addAll([
    {
      'id': 'inv_own',
      'branchId': 'brn_1',
      'staffId': 'stf_1',
      'staffName': 'Ananya Stylist',
      'customerId': 'cst_own',
      'customerName': 'Ria OwnClient',
      'grandTotal': 900,
      'status': 'paid',
    },
    {
      'id': 'inv_other',
      'branchId': 'brn_1',
      'staffId': 'stf_2',
      'staffName': 'Kabir Colorist',
      'customerId': 'cst_other_staff',
      'customerName': 'Maya KabirClient',
      'grandTotal': 1500,
      'status': 'paid',
    },
    {
      'id': 'inv_b2',
      'branchId': 'brn_2',
      'staffId': 'stf_3',
      'staffName': 'Zoya Therapist',
      'customerId': 'cst_branch_2',
      'customerName': 'Sana Branch2Client',
      'grandTotal': 900,
      'status': 'paid',
    },
  ]);

  state.inSalonClients.addAll([
    InSalonClient(
      id: 'ins_own',
      customerName: 'Ria OwnClient',
      phone: '+919811100001',
      services: [srvCut],
      assignedStaff: 'Ananya Stylist',
      seatId: 'S-1',
      checkInTime: '11:00 AM',
      branchId: 'brn_1',
    ),
    InSalonClient(
      id: 'ins_other',
      customerName: 'Maya KabirClient',
      phone: '+919811100002',
      services: [srvCut],
      assignedStaff: 'Kabir Colorist',
      seatId: 'S-2',
      checkInTime: '11:30 AM',
      branchId: 'brn_1',
    ),
  ]);

  return state;
}

void main() {
  test('SALON_STAFF isolates customers, appointments, invoices, and locks cart attribution & billingMode', () {
    final deskState = _buildStaffState(billingMode: 'receptionist');
    expect(deskState.isSalonStaff, isTrue);
    expect(deskState.canSwitchRoles, isFalse);
    expect(deskState.canSwitchBranch, isFalse);
    expect(deskState.effectiveBillingMode, equals('receptionist'));
    expect(deskState.isStaffSelfBillingMode, isFalse);
    expect(deskState.canCurrentUserBill, isFalse);

    // Branch + stylist CRM/schedule/invoice isolation
    expect(deskState.branchStaff.map((s) => s.id).toList(), equals(['stf_1']));
    expect(deskState.visibleCustomers.map((c) => c.id).toList(), equals(['cst_own']));
    expect(deskState.branchAppointments.map((a) => a.id).toList(), equals(['apt_own']));
    expect(deskState.branchInvoices.map((i) => i['id']).toList(), equals(['inv_own']));
    expect(deskState.branchInSalonClients.map((c) => c.id).toList(), equals(['ins_own']));

    // Attempting to assign another stylist in POS cart still locks to self
    deskState.addServiceToCart(deskState.catalog.first, staffId: 'stf_2', staffName: 'Kabir Colorist');
    expect(deskState.posCart.single.staffId, equals('stf_1'));
    expect(deskState.posCart.single.staffName, equals('Ananya Stylist'));
    deskState.updateCartItemStylist(0, staffId: 'stf_2', staffName: 'Kabir Colorist');
    expect(deskState.posCart.single.staffId, equals('stf_1'));
    expect(deskState.posCart.single.staffName, equals('Ananya Stylist'));

    // Branch override to staff_self_billing unlocks billing for this branch
    final selfBillState = _buildStaffState(
      billingMode: 'receptionist',
      branchBillingModeOverride: 'staff_self_billing',
    );
    expect(selfBillState.effectiveBillingMode, equals('staff_self_billing'));
    expect(selfBillState.isStaffSelfBillingMode, isTrue);
    expect(selfBillState.canCurrentUserBill, isTrue);
  });

  testWidgets('StaffBillingScreen locks checkout under receptionist mode and enables self-billing under staff_self_billing', (tester) async {
    final deskState = _buildStaffState(billingMode: 'receptionist');
    deskState.addServiceToCart(deskState.catalog.first);

    await tester.pumpWidget(
      MaterialApp(
        home: StaffBillingScreen(appState: deskState),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stylist: Ananya Stylist (Self-Attributed)'), findsOneWidget);
    expect(find.text('Change'), findsNothing);
    expect(find.textContaining('Front Desk Receptionist handles checkout'), findsOneWidget);
    expect(find.text('Front Desk Handles Checkout'), findsOneWidget);

    final lockedBtn = tester.widget<ElevatedButton>(
      find.ancestor(of: find.text('Front Desk Handles Checkout'), matching: find.byType(ElevatedButton)),
    );
    expect(lockedBtn.onPressed, isNull);

    // Now test staff_self_billing mode
    final selfState = _buildStaffState(billingMode: 'staff_self_billing');
    selfState.addServiceToCart(selfState.catalog.first);

    await tester.pumpWidget(
      MaterialApp(
        home: StaffBillingScreen(appState: selfState),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Proceed to Payment'), findsOneWidget);
    final activeBtn = tester.widget<ElevatedButton>(
      find.ancestor(of: find.text('Proceed to Payment'), matching: find.byType(ElevatedButton)),
    );
    expect(activeBtn.onPressed, isNotNull);
  });

  testWidgets('InviteReceptionistSheet allows selecting Stylist / Staff role and submits SALON_STAFF', (tester) async {
    final fakeApi = _BillingModeFakeApiClient();
    final ownerState = RuvexiAppState(apiClient: fakeApi)
      ..salonName = 'Lumiere Studio'
      ..backendRole = 'SALON_MANAGER'
      ..userRole = 'Owner'
      ..billingMode = 'receptionist';
    final br1 = SalonBranch(id: 'brn_1', name: 'Indiranagar');
    ownerState.branches.add(br1);
    ownerState.activeBranch = br1;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InviteReceptionistSheet(appState: ownerState),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Front Desk Receptionist'), findsOneWidget);
    expect(find.text('Stylist / Staff'), findsOneWidget);

    await tester.tap(find.text('Stylist / Staff'));
    await tester.pumpAndSettle();

    expect(find.text('Invite Stylist / Staff Member'), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, '+919876500001');
    await tester.pumpAndSettle();

    final submitBtn = find.byType(ElevatedButton).last;
    await tester.ensureVisible(submitBtn);
    await tester.pumpAndSettle();
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(fakeApi.lastInviteEmail, equals('+919876500001'));
    expect(fakeApi.lastInviteBranchId, equals('brn_1'));
    expect(fakeApi.lastInviteRole, equals('SALON_STAFF'));
  });
}

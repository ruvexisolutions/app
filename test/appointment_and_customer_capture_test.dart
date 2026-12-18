import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/appointments/screens/new_appointment_screen.dart';

class _CaptureFakeApiClient extends RuvexiApiClient {
  int createCustomerCalls = 0;
  int createAppointmentCalls = 0;
  final List<Map<String, dynamic>> createdCustomerPayloads = [];
  final List<Map<String, dynamic>> createdAppointmentPayloads = [];
  final Map<String, Map<String, dynamic>> _customersByPhoneKey = {};

  void seedExistingCustomer(Customer c) {
    final key = RuvexiAppState.phoneMatchKey(c.phone);
    if (key.isEmpty) return;
    _customersByPhoneKey[key] = {
      'id': c.id,
      'name': c.name,
      'phone': c.phone,
      'email': c.email,
      'visitsCount': c.visitsCount,
      'totalSpent': c.totalSpent,
      'branchId': c.branchId,
    };
  }

  @override
  Future<String?> getToken() async => 'test_token';

  @override
  Future<Map<String, dynamic>> createCustomer(Map<String, dynamic> data) async {
    createCustomerCalls += 1;
    createdCustomerPayloads.add(Map<String, dynamic>.from(data));
    final key = RuvexiAppState.phoneMatchKey(data['phone']?.toString());
    final existing = key.isNotEmpty ? _customersByPhoneKey[key] : null;
    if (existing != null) {
      return existing;
    }
    final created = {
      'id': 'cst_srv_$createCustomerCalls',
      'name': data['name'] ?? 'Client',
      'phone': data['phone'] ?? '',
      'email': data['email'] ?? '',
      'gender': data['gender'] ?? 'Female',
      'visitsCount': 0,
      'totalSpent': 0.0,
      'loyaltyPoints': 50,
      'vipTier': 'Standard',
      'branchId': data['branchId'] ?? 'brn_1',
    };
    if (key.isNotEmpty) _customersByPhoneKey[key] = created;
    return created;
  }

  @override
  Future<Map<String, dynamic>> createAppointment(Map<String, dynamic> data) async {
    createAppointmentCalls += 1;
    createdAppointmentPayloads.add(Map<String, dynamic>.from(data));
    final key = RuvexiAppState.phoneMatchKey(data['customerPhone']?.toString());
    Map<String, dynamic>? cust = key.isNotEmpty ? _customersByPhoneKey[key] : null;
    if (cust == null && key.isNotEmpty && !RuvexiAppState.isPlaceholderCustomerName(data['customerName']?.toString())) {
      cust = {
        'id': 'cst_apt_$createAppointmentCalls',
        'name': data['customerName'],
        'phone': data['customerPhone'],
        'visitsCount': 0,
        'totalSpent': 0.0,
        'loyaltyPoints': 50,
        'branchId': data['branchId'] ?? 'brn_1',
      };
      _customersByPhoneKey[key] = cust;
    }
    return {
      'id': 'apt_srv_$createAppointmentCalls',
      'branchId': data['branchId'] ?? 'brn_1',
      'customerId': cust?['id'] ?? (data['customerId'] ?? 'cst_walkin'),
      'customerName': data['customerName'],
      'customerPhone': data['customerPhone'],
      'serviceName': data['serviceName'],
      'staffName': data['staffName'],
      'date': data['date'],
      'startTime': data['startTime'],
      'price': data['price'],
      'durationMinutes': data['durationMinutes'],
      'status': data['status'] ?? 'confirmed',
      if (cust != null) 'customer': cust,
    };
  }
}

RuvexiAppState _buildSeededState(_CaptureFakeApiClient api) {
  final state = RuvexiAppState(apiClient: api)
    ..salonName = 'Ruvexi Atelier'
    ..salonSlug = 'ruvexi-atelier';
  final br = SalonBranch(id: 'brn_1', name: 'Main');
  state.branches.add(br);
  state.activeBranch = br;
  state.catalog.add(
    ServiceItem(
      id: 'srv_haircut',
      name: 'Haircut',
      category: 'Hair',
      price: 250,
      durationMinutes: 30,
    ),
  );
  state.staff.add(
    StaffMember(
      id: 'stf_chethan',
      name: 'chethan',
      role: 'Stylist',
      branchId: 'brn_1',
    ),
  );
  final existing = Customer(
    id: 'cst_existing_1',
    name: 'yshnav',
    phone: '+91 98765 43210',
    email: '',
    visitsCount: 3,
    totalSpent: 1500,
    branchId: 'brn_1',
  );
  state.customers.add(existing);
  api.seedExistingCustomer(existing);
  return state;
}

void main() {
  testWidgets('NewAppointmentScreen allows creating a new customer and stores once without duplicates', (tester) async {
    final fakeApi = _CaptureFakeApiClient();
    final state = _buildSeededState(fakeApi);

    await tester.pumpWidget(
      MaterialApp(
        home: NewAppointmentScreen(appState: state),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Existing Customer'), findsOneWidget);
    expect(find.text('New Customer'), findsOneWidget);
    expect(find.text('Select Existing Customer'), findsOneWidget);

    await tester.tap(find.text('New Customer'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Customer Full Name *'), 'Riya Sharma');
    await tester.enterText(find.widgetWithText(TextField, 'Mobile Number *'), '+91 91234 56789');
    await tester.pump();

    await tester.ensureVisible(find.text('Create Appointment'));
    await tester.tap(find.text('Create Appointment'));
    await tester.pumpAndSettle();

    expect(fakeApi.createCustomerCalls, 1);
    expect(fakeApi.createAppointmentCalls, 1);
    expect(state.customers.where((c) => c.name == 'Riya Sharma').length, 1);
    expect(state.customers.length, 2);

    // Re-adding / booking same phone in bare 10-digit format must not create duplicate customer
    await state.addAppointment(
      Appointment(
        id: 'apt_dup_check',
        customerName: 'Riya S',
        customerPhone: '9123456789',
        serviceName: 'Haircut',
        staffName: 'chethan',
        time: DateTime(2026, 12, 20, 14, 0),
        price: 250,
        status: 'Confirmed',
        branchId: 'brn_1',
      ),
    );
    expect(state.customers.length, 2);
  });

  testWidgets('NewAppointmentScreen lets user select existing customer and detects duplicate phones in New Customer mode', (tester) async {
    final fakeApi = _CaptureFakeApiClient();
    final state = _buildSeededState(fakeApi);

    await tester.pumpWidget(
      MaterialApp(
        home: NewAppointmentScreen(appState: state),
      ),
    );
    await tester.pumpAndSettle();

    // Open searchable existing customer picker sheet (also offers + New Customer)
    await tester.tap(find.text('Select Existing Customer'));
    await tester.pumpAndSettle();
    expect(find.text('Select Existing Customer'), findsWidgets);
    expect(find.text('yshnav'), findsOneWidget);

    await tester.tap(find.text('yshnav'));
    await tester.pumpAndSettle();
    expect(find.text('yshnav (+91 98765 43210)'), findsOneWidget);

    // Switch to New Customer and type existing client phone without +91/spaces -> sees match warning
    await tester.tap(find.text('New Customer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Customer Full Name *'), 'Vaishnav');
    await tester.enterText(find.widgetWithText(TextField, 'Mobile Number *'), '09876543210');
    await tester.pump();
    expect(find.textContaining("Existing client 'yshnav' matches this number"), findsOneWidget);
  });

  test('RuvexiAppState deduplicates formatted phones across addCustomer, checkInCustomer, and recordPublicAppointment', () async {
    final fakeApi = _CaptureFakeApiClient();
    final state = _buildSeededState(fakeApi);

    final linked = await state.addCustomer(
      Customer(
        id: 'cst_tmp_dup',
        name: 'Vaishnav Duplicate',
        phone: '9876543210',
        email: '',
        visitsCount: 1,
        totalSpent: 0,
        branchId: 'brn_1',
      ),
    );
    expect(linked.id, 'cst_existing_1');
    expect(state.customers.length, 1);

    await state.checkInCustomer(
      customerName: 'Nandini Rao',
      phone: '+91 99887 76655',
      services: [state.catalog.first],
      assignedStaff: 'chethan',
      seatId: 'Waiting',
    );
    expect(state.customers.length, 2);

    state.recordPublicAppointment(
      Appointment(
        id: 'apt_pub_dup',
        customerName: 'Nandini',
        customerPhone: '9988776655',
        serviceName: 'Haircut',
        staffName: 'chethan',
        time: DateTime(2026, 12, 22, 11, 0),
        price: 250,
        status: 'Confirmed',
        branchId: 'brn_1',
      ),
    );
    expect(state.customers.length, 2);
  });
}

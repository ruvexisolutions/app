import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/staff/screens/staff_profile_screen.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/in_salon_customer_details_screen.dart';

class _FakeApiClient extends RuvexiApiClient {
  @override
  Future<String?> getToken() async => 'test_token';

  @override
  Future<Map<String, dynamic>> createInvoice(Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(data)..['id'] = 'inv_test_1';

  @override
  Future<Map<String, dynamic>> updateAppointmentStatus(String id, String status) async =>
      {'id': id, 'status': status};

  @override
  Future<Map<String, dynamic>> appendAppointmentService(String id, Map<String, dynamic> data) async =>
      {'id': id, ...data};

  @override
  Future<Map<String, dynamic>> fetchBootstrap({String? branchId}) =>
      Future.error('offline_test');

  @override
  Future<List<dynamic>> fetchExpenses({String? branchId}) =>
      Future.error('offline_test');

  @override
  Future<List<dynamic>> fetchBranches() => Future.error('offline_test');
}

void main() {
  testWidgets(
    'Multi-stylist check-in combines into 1 bill and credits each stylist CRM accurately',
    (tester) async {
      final state = RuvexiAppState(apiClient: _FakeApiClient())
        ..userRole = 'Receptionist'
        ..backendRole = 'SALON_RECEPTIONIST';
      final branch = SalonBranch(id: 'brn_1', name: 'Flagship');
      state.branches.add(branch);
      state.activeBranch = branch;

      final stMeera = StaffMember(
        id: 'stf_meera',
        name: 'Meera Kapoor',
        role: 'Senior Stylist',
        branchId: 'brn_1',
        commissionRate: 0.20,
      );
      final stKabir = StaffMember(
        id: 'stf_kabir',
        name: 'Kabir Malhotra',
        role: 'Color Specialist',
        branchId: 'brn_1',
        commissionRate: 0.15,
      );
      state.staff.addAll([stMeera, stKabir]);

      final srvCut = ServiceItem(
        id: 'srv_cut',
        name: 'Classic Haircut',
        category: 'Hair',
        price: 800,
        durationMinutes: 30,
      );
      final srvColor = ServiceItem(
        id: 'srv_color',
        name: 'Global Color',
        category: 'Color',
        price: 2500,
        durationMinutes: 60,
      );
      state.catalog.addAll([srvCut, srvColor]);

      final client = InSalonClient(
        id: 'ins_visit_1',
        customerName: 'Nandini Rao',
        phone: '+919811199999',
        services: [srvCut],
        visitServices: [
          VisitServiceItem(
            service: srvCut,
            staffId: stMeera.id,
            staffName: stMeera.name,
            status: 'in_service',
          ),
        ],
        assignedStaff: stMeera.name,
        seatId: 'S-1',
        checkInTime: '11:00 AM',
        branchId: 'brn_1',
      );
      state.inSalonClients.add(client);

      await state.appendServiceToInSalonVisit(
        client,
        srvColor,
        staffId: stKabir.id,
        staffName: stKabir.name,
        markPreviousDone: true,
      );

      expect(client.visitServices.length, 2);
      expect(client.visitServices[0].status, 'done');
      expect(client.visitServices[0].staffName, 'Meera Kapoor');
      expect(client.visitServices[1].status, 'in_service');
      expect(client.visitServices[1].staffName, 'Kabir Malhotra');
      expect(client.totalServiceAmount, 3300);

      // Verify InSalonCustomerDetailsScreen shows itemized services & combined billing CTA
      await tester.pumpWidget(
        MaterialApp(
          home: InSalonCustomerDetailsScreen(appState: state, client: client),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Classic Haircut'), findsOneWidget);
      expect(find.text('Global Color'), findsOneWidget);
      expect(find.textContaining('Meera Kapoor'), findsWidgets);
      expect(find.textContaining('Kabir Malhotra'), findsOneWidget);
      expect(find.text('Bill (₹3300)'), findsOneWidget);

      // Move to combined billing and settle once
      state.moveClientToBilling(client);
      expect(state.posCart.length, 2);
      expect(state.posCart[0].staffId, stMeera.id);
      expect(state.posCart[1].staffId, stKabir.id);

      await state.completePayment(method: 'Cash', amount: 3300);

      // Single combined invoice with both services & individual stylists
      expect(state.invoices.length, 1);
      expect((state.invoices.first['items'] as List).length, 2);

      // Each stylist gets ONLY their performed service price & count
      expect(stMeera.serviceRevenue, 800);
      expect(stMeera.servicesCount, 1);
      expect(stKabir.serviceRevenue, 2500);
      expect(stKabir.servicesCount, 1);

      // Verify StaffProfileScreen CRM view for Kabir
      await tester.pumpWidget(
        MaterialApp(
          home: StaffProfileScreen(appState: state, staffMember: stKabir),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('₹2500'), findsWidgets);
      expect(find.textContaining('Global Color'), findsOneWidget);
      expect(find.textContaining('Classic Haircut'), findsNothing);

      // Verify adding same service for two different stylists keeps distinct cart rows
      state.addServiceToCart(srvCut, staffId: stMeera.id, staffName: stMeera.name);
      state.addServiceToCart(srvCut, staffId: stKabir.id, staffName: stKabir.name);
      expect(state.posCart.length, 2);
      expect(state.posCart[0].staffId, stMeera.id);
      expect(state.posCart[1].staffId, stKabir.id);

      // Verify multi-stylist appointment checkout transfers all visit services cleanly
      final appt = Appointment(
        id: 'apt_multi_1',
        customerName: 'Asha Menon',
        customerPhone: '+919822200001',
        serviceName: 'Classic Haircut + Global Color',
        staffId: stMeera.id,
        staffName: stMeera.name,
        time: DateTime.now(),
        durationMinutes: 90,
        price: 3300,
        status: 'In Service',
        branchId: 'brn_1',
        visitServices: [
          VisitServiceItem(service: srvCut, staffId: stMeera.id, staffName: stMeera.name, status: 'done'),
          VisitServiceItem(service: srvColor, staffId: stKabir.id, staffName: stKabir.name, status: 'in_service'),
        ],
      );
      state.appointments.add(appt);
      state.startAppointmentBilling(appt);
      expect(state.activeBillingAppointmentId, 'apt_multi_1');
      expect(state.posCart.length, 2);
      expect(state.posCart[0].staffName, 'Meera Kapoor');
      expect(state.posCart[1].staffName, 'Kabir Malhotra');
    },
  );
}

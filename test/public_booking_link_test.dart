import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/booking/screens/public_booking_screen.dart';

class _BookingFakeApiClient extends RuvexiApiClient {
  String? capturedSlug;
  Map<String, dynamic>? capturedPayload;

  @override
  Future<String?> getToken() async => 'test_token';

  @override
  Future<Map<String, dynamic>> createPublicBooking(
    String salonSlug,
    Map<String, dynamic> data,
  ) async {
    capturedSlug = salonSlug;
    capturedPayload = Map<String, dynamic>.from(data);
    return {
      'success': true,
      'bookingCode': 'RX-987654',
      'appointment': {
        'id': 'apt_pub_1',
        'branchId': data['branchId'] ?? 'brn_1',
        'customerName': data['customerName'],
        'customerPhone': data['customerPhone'],
        'serviceId': data['serviceId'],
        'serviceName': data['serviceName'],
        'staffName': data['staffName'],
        'date': data['date'],
        'time': data['time'],
        'price': data['price'],
        'durationMinutes': data['durationMinutes'],
        'status': 'Confirmed',
      },
    };
  }
}

void main() {
  test('publicBookingUrl includes salonSlug when available and falls back safely', () {
    final state = RuvexiAppState(apiClient: _BookingFakeApiClient());
    expect(state.publicBookingUrl, endsWith('/book'));

    state.salonSlug = 'lumiere-atelier-123';
    expect(state.publicBookingUrl, endsWith('/book/lumiere-atelier-123'));
  });

  testWidgets('PublicBookingScreen submits real public booking with salonSlug and displays pass code', (tester) async {
    final fakeApi = _BookingFakeApiClient();
    final state = RuvexiAppState(apiClient: fakeApi)
      ..salonName = 'Lumiere Studio'
      ..salonSlug = 'lumiere-studio-101';

    final branch = SalonBranch(id: 'brn_1', name: 'Indiranagar');
    state.branches.add(branch);
    state.activeBranch = branch;

    state.catalog.add(
      ServiceItem(
        id: 'srv_cut',
        name: 'Signature Haircut',
        category: 'Hair',
        price: 900,
        durationMinutes: 45,
      ),
    );
    state.staff.add(
      StaffMember(
        id: 'stf_1',
        name: 'Meera Kapoor',
        role: 'Stylist',
        branchId: 'brn_1',
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PublicBookingScreen(appState: state),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).at(0), 'Diya Nair');
    await tester.enterText(find.byType(TextField).at(1), '+919876543210');

    final slotChip = find.text('11:30 AM');
    await tester.ensureVisible(slotChip);
    await tester.tap(slotChip);
    await tester.pumpAndSettle();

    final submitBtn = find.text('Confirm & Reserve Slot');
    await tester.ensureVisible(submitBtn);
    await tester.tap(submitBtn);
    await tester.pumpAndSettle();

    expect(fakeApi.capturedSlug, equals('lumiere-studio-101'));
    expect(fakeApi.capturedPayload?['branchId'], equals('brn_1'));
    expect(fakeApi.capturedPayload?['customerName'], equals('Diya Nair'));
    expect(fakeApi.capturedPayload?['serviceId'], equals('srv_cut'));
    expect(find.text('Booking Confirmed!'), findsOneWidget);
    expect(find.textContaining('RX-987654'), findsOneWidget);
  });
}

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/services/location_service.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/staff_home_screen.dart';

void main() {
  tearDown(() {
    LocationService.overrideGetCurrentLocation = null;
  });

  test('StaffMember and SalonBranch parse geofence and live presence payloads', () {
    final staff = StaffMember.fromJson({
      'id': 'stf_1',
      'name': 'Aarav',
      'role': 'Stylist',
      'isClockedIn': true,
      'clockedInAt': '09:30 AM',
      'isOnline': false,
      'presenceStatus': 'offline',
      'outOfBounds': true,
      'signalLost': false,
      'isWithinGeofence': false,
      'lastDistanceMeters': 245.7,
      'leftGeofenceLabel': '11:15 AM',
      'geofenceActive': true,
      'geofenceRadiusMeters': 100,
      'canBillNow': false,
      'presenceReason': 'Outside salon radius since 11:15 AM.',
    });

    expect(staff.isOnline, isFalse);
    expect(staff.outOfBounds, isTrue);
    expect(staff.leftGeofenceLabel, '11:15 AM');
    expect(staff.lastDistanceMeters, closeTo(245.7, 0.01));
    expect(staff.canBillNow, isFalse);
    expect(staff.geofenceRadiusMeters, 100);

    final branch = SalonBranch.fromJson({
      'id': 'brn_1',
      'name': 'Flagship',
      'latitude': 12.9716,
      'longitude': 77.5946,
      'geofenceRadiusMeters': 150,
      'geofenceEnabled': true,
    });
    expect(branch.latitude, closeTo(12.9716, 0.0001));
    expect(branch.longitude, closeTo(77.5946, 0.0001));
    expect(branch.geofenceRadiusMeters, 150);
    expect(branch.geofenceEnabled, isTrue);
    expect(branch.toJson()['geofenceRadiusMeters'], 150);
  });

  test('Staff geofence flow enforces check-in, out-of-bounds lock, GPS billing, and check-out', () async {
    final recordedRequests = <Map<String, dynamic>>[];

    final mockClient = MockClient((request) async {
      final bodyMap = request.body.isNotEmpty
          ? Map<String, dynamic>.from(jsonDecode(request.body) as Map)
          : <String, dynamic>{};
      recordedRequests.add({
        'method': request.method,
        'path': request.url.path,
        'body': bodyMap,
      });

      if (request.url.path.endsWith('/staff/me/check-in')) {
        return http.Response(
          jsonEncode({
            'staff': {
              'id': 'stf_aarav',
              'name': 'Aarav',
              'role': 'Stylist',
              'isClockedIn': true,
              'clockedInAt': '10:00 AM',
              'isOnline': true,
              'outOfBounds': false,
              'lastDistanceMeters': 18.0,
              'geofenceActive': true,
              'geofenceRadiusMeters': 100,
              'canBillNow': true,
            },
            'geofence': {'active': true, 'radiusMeters': 100},
            'isOnline': true,
            'outOfBounds': false,
            'canBillNow': true,
            'lastDistanceMeters': 18.0,
          }),
          200,
        );
      }

      if (request.url.path.endsWith('/staff/me/location-ping')) {
        return http.Response(
          jsonEncode({
            'isInside': false,
            'distanceMeters': 312.4,
            'staff': {
              'id': 'stf_aarav',
              'name': 'Aarav',
              'role': 'Stylist',
              'isClockedIn': true,
              'clockedInAt': '10:00 AM',
              'isOnline': false,
              'outOfBounds': true,
              'leftGeofenceLabel': '11:05 AM',
              'lastDistanceMeters': 312.4,
              'geofenceActive': true,
              'geofenceRadiusMeters': 100,
              'canBillNow': false,
              'presenceReason': 'Outside salon radius since 11:05 AM.',
            },
            'geofence': {'active': true, 'radiusMeters': 100},
            'isOnline': false,
            'outOfBounds': true,
            'leftGeofenceLabel': '11:05 AM',
            'canBillNow': false,
            'presenceReason': 'Outside salon radius since 11:05 AM.',
          }),
          200,
        );
      }

      if (request.url.path.endsWith('/invoices')) {
        return http.Response(
          jsonEncode({'id': 'inv_1', 'invoiceNumber': 'RVX-1', 'grandTotal': 500.0}),
          200,
        );
      }

      if (request.url.path.endsWith('/staff/me/check-out')) {
        return http.Response(
          jsonEncode({
            'staff': {
              'id': 'stf_aarav',
              'name': 'Aarav',
              'role': 'Stylist',
              'isClockedIn': false,
              'clockedOutAt': '06:00 PM',
              'isOnline': false,
              'outOfBounds': false,
              'geofenceActive': true,
              'geofenceRadiusMeters': 100,
              'canBillNow': false,
            },
            'geofence': {'active': true, 'radiusMeters': 100},
            'isOnline': false,
            'outOfBounds': false,
            'canBillNow': false,
          }),
          200,
        );
      }

      return http.Response(jsonEncode({'ok': true}), 200);
    });

    final api = RuvexiApiClient(httpClient: mockClient);
    final state = RuvexiAppState(apiClient: api);
    addTearDown(state.dispose);

    state.backendRole = 'SALON_STAFF';
    state.billingMode = 'staff_self_billing';
    state.userStaffId = 'stf_aarav';
    state.salonLatitude = 12.9716;
    state.salonLongitude = 77.5946;
    state.geofenceRadiusMeters = 100;
    state.geofenceEnabled = true;
    state.staff.add(
      StaffMember(
        id: 'stf_aarav',
        name: 'Aarav',
        role: 'Stylist',
        isClockedIn: false,
        isOnline: false,
        geofenceActive: true,
        canBillNow: false,
      ),
    );

    // Before check-in: billing mode permits self-billing, geofence blocks billing now.
    expect(state.canCurrentUserBill, isTrue);
    expect(state.isStaffGeofenceBlocked, isTrue);
    expect(state.canCurrentUserBillNow, isFalse);

    LocationService.overrideGetCurrentLocation = () async => const LocationFix(
          latitude: 12.9717,
          longitude: 77.5946,
          accuracyMeters: 12.0,
        );

    // Check in inside radius -> unlocks billing.
    await state.checkInCurrentStaff();
    expect(state.isStaffCheckedIn, isTrue);
    expect(state.isStaffGeofenceBlocked, isFalse);
    expect(state.canCurrentUserBillNow, isTrue);

    // Invoice attaches GPS coordinates for server-side geofence verification.
    await state.completePayment(method: 'CASH', amount: 500, staffName: 'Aarav');
    final invReq = recordedRequests.lastWhere((r) => (r['path'] as String).endsWith('/invoices'));
    expect((invReq['body'] as Map)['latitude'], closeTo(12.9717, 0.0001));
    expect((invReq['body'] as Map)['longitude'], closeTo(77.5946, 0.0001));

    // Leaving bounds marks staff offline and blocks billing again.
    LocationService.overrideGetCurrentLocation = () async => const LocationFix(
          latitude: 12.9745,
          longitude: 77.5946,
          accuracyMeters: 15.0,
        );
    await state.pingCurrentStaffLocation(silent: false);
    expect(state.isStaffGeofenceBlocked, isTrue);
    expect(state.canCurrentUserBillNow, isFalse);
    expect(state.linkedStaffProfile?.outOfBounds, isTrue);
    expect(state.linkedStaffProfile?.leftGeofenceLabel, '11:05 AM');

    // Check out completes shift cleanly.
    await state.checkOutCurrentStaff();
    expect(state.isStaffCheckedIn, isFalse);
  });

  test('Owner refreshStaffPresence updates live online/offline status and exit events', () async {
    final mockClient = MockClient((request) async {
      if (request.url.path.endsWith('/staff/presence')) {
        return http.Response(
          jsonEncode({
            'staff': [
              {
                'id': 'stf_aarav',
                'name': 'Aarav',
                'role': 'Stylist',
                'isClockedIn': true,
                'isOnline': false,
                'outOfBounds': true,
                'leftGeofenceLabel': '02:40 PM',
                'lastDistanceMeters': 210,
              }
            ],
            'events': [
              {
                'eventType': 'out_of_bounds',
                'staffName': 'Aarav',
                'eventTimeLabel': '02:40 PM',
                'distanceMeters': 210,
              }
            ],
          }),
          200,
        );
      }
      return http.Response('{}', 200);
    });

    final state = RuvexiAppState(apiClient: RuvexiApiClient(httpClient: mockClient));
    addTearDown(state.dispose);
    state.backendRole = 'SALON_MANAGER';
    state.staff.add(StaffMember(id: 'stf_aarav', name: 'Aarav', role: 'Stylist', isOnline: true));

    await state.refreshStaffPresence();
    expect(state.onlineStaffCount, 0);
    expect(state.staff.first.outOfBounds, isTrue);
    expect(state.staff.first.leftGeofenceLabel, '02:40 PM');
    expect(state.staffPresenceEvents.length, 1);
  });

  testWidgets('StaffHomeScreen renders geofence check-in card and locks Billing when outside bounds', (tester) async {
    final state = RuvexiAppState(
      apiClient: RuvexiApiClient(httpClient: MockClient((_) async => http.Response('{}', 200))),
    );
    addTearDown(state.dispose);
    state.backendRole = 'SALON_STAFF';
    state.billingMode = 'staff_self_billing';
    state.userStaffId = 'stf_aarav';
    state.currentUserName = 'Aarav';
    state.salonLatitude = 12.9716;
    state.salonLongitude = 77.5946;
    state.geofenceRadiusMeters = 100;
    state.geofenceEnabled = true;
    state.staff.add(
      StaffMember(
        id: 'stf_aarav',
        name: 'Aarav',
        role: 'Stylist',
        isClockedIn: false,
        isOnline: false,
        geofenceActive: true,
        canBillNow: false,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: StaffHomeScreen(appState: state),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Offline • Not Checked In'), findsOneWidget);
    expect(find.text('Check In with GPS'), findsOneWidget);
    expect(find.text('Billing\n(Check In First)'), findsOneWidget);
  });
}

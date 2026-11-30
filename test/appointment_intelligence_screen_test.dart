import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/appointment_intelligence/screens/appointment_intelligence_screen.dart';

void main() {
  testWidgets(
      'Receptionist is denied Appointment Intelligence and never triggers loader',
      (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_RECEPTIONIST';
    var loaderCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: AppointmentIntelligenceScreen(
          appState: state,
          testLoader: ({
            required String period,
            String? startDate,
            String? endDate,
            String? branchId,
            int horizonDays = 7,
            bool forceRefresh = false,
          }) async {
            loaderCalled = true;
            return {};
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(loaderCalled, isFalse);
    expect(find.text('Permission Denied'), findsOneWidget);
  });

  testWidgets(
      'Owner sees appointment overview, peak hours, forecast, and AI recommendations',
      (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_MANAGER';
    state.salonName = 'Glow Studio';

    await tester.pumpWidget(
      MaterialApp(
        home: AppointmentIntelligenceScreen(
          appState: state,
          testLoader: ({
            required String period,
            String? startDate,
            String? endDate,
            String? branchId,
            int horizonDays = 7,
            bool forceRefresh = false,
          }) async {
            return {
              'salonId': 'sln_1',
              'branchId': null,
              'isBranchScoped': false,
              'overview': {
                'total_created_in_period': 18,
                'total_scheduled_in_period': 20,
                'active_scheduled_demand': 17,
                'completed_count': 12,
                'confirmed_count': 3,
                'pending_count': 1,
                'in_progress_count': 0,
                'cancelled_count': 2,
                'rescheduled_count': 1,
                'confirmed_no_show_count': 1,
                'unknown_outcome_count': 0,
                'future_booked_count': 4,
                'cancellation_rate_percent': 10.53,
                'no_show_rate_percent': 5.26,
              },
              'peakHours': ['11:00', '16:00'],
              'lowDemandHours': ['10:00', '20:00'],
              'weekdayDemand': [
                {'weekday_name': 'Monday', 'scheduled_count': 4},
                {'weekday_name': 'Saturday', 'scheduled_count': 7},
              ],
              'serviceTrends': [
                {
                  'service_name': 'Hair Spa',
                  'scheduled_count': 9,
                  'completed_count': 7,
                  'cancelled_count': 1,
                }
              ],
              'capacity': {
                'configured_chairs': 6,
                'booked_appointment_hours': 14.5,
                'chair_utilization_percent': 18.2,
                'staff_overlap_conflicts': 0,
                'limitations': [
                  'StaffModel does not store per-day shift schedules.'
                ],
              },
              'forecast': {
                'horizon_days': horizonDays,
                'status': 'available',
                'sufficient_data': true,
                'method_id': 'weekday_weighted_rolling_baseline',
                'predicted_total_appointments': 24.5,
                'backtest': {
                  'executed': true,
                  'mae': 1.15,
                  'wape_percent': 12.4,
                },
                'limitations': [],
              },
              'aiAvailable': true,
              'aiInsights': {
                'executive_summary':
                    'Saturday is your highest-demand day with 11:00 and 16:00 peak windows.',
                'recommendations': [
                  {
                    'action': 'Promote 10:00 morning slots',
                    'rationale': '10:00 has consistent unused chair capacity.',
                    'priority': 'medium',
                  }
                ],
              },
              'generatedAt': '2026-11-30T12:00:00Z',
            };
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Appointment Overview'), findsOneWidget);
    expect(find.text('17'), findsOneWidget);
    expect(find.text('Peak Hours: 11:00, 16:00'), findsOneWidget);

    final listScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('AI Scheduling Recommendations'),
      300,
      scrollable: listScrollable,
    );
    expect(find.text('AI Scheduling Recommendations'), findsOneWidget);
    expect(
      find.text(
          'Saturday is your highest-demand day with 11:00 and 16:00 peak windows.'),
      findsOneWidget,
    );
  });
}

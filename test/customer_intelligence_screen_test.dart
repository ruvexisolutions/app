import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/customer_intelligence/screens/customer_intelligence_screen.dart';

void main() {
  testWidgets('Receptionist is denied Customer Intelligence and never triggers loader', (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_RECEPTIONIST';
    var loaderCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerIntelligenceScreen(
          appState: state,
          testLoader: ({
            String? periodStart,
            String? periodEnd,
            String? branchId,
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
    expect(find.text('Available to salon owners and managers only.'), findsOneWidget);
  });

  testWidgets('Owner sees customer overview, segments, retention alerts, and AI summary', (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_MANAGER';
    state.salonName = 'Glow Studio';

    await tester.pumpWidget(
      MaterialApp(
        home: CustomerIntelligenceScreen(
          appState: state,
          testLoader: ({
            String? periodStart,
            String? periodEnd,
            String? branchId,
            bool forceRefresh = false,
          }) async {
            return {
              'salonId': 'sln_1',
              'branchId': null,
              'isBranchScoped': false,
              'overview': {
                'total_customers': 12,
                'total_with_paid_invoices': 10,
                'new_customers_period': 3,
                'returning_customers_period': 7,
                'high_value_threshold_net': 4500.0,
                'segments': [
                  {'segment': 'loyal', 'count': 4, 'percentage': 33.3},
                  {'segment': 'at_risk', 'count': 2, 'percentage': 16.7},
                  {'segment': 'inactive', 'count': 1, 'percentage': 8.3},
                ],
              },
              'retention': {
                'at_risk': [
                  {
                    'customer_id': 'cst_ar_1',
                    'segment': 'at_risk',
                    'recency_days': 52,
                    'paid_visit_count': 3,
                    'net_collected': 2400.0,
                    'top_services': ['Hair Spa'],
                  }
                ],
                'inactive': [
                  {
                    'customer_id': 'cst_in_1',
                    'segment': 'inactive',
                    'recency_days': 98,
                    'paid_visit_count': 1,
                    'net_collected': 800.0,
                    'top_services': ['Haircut'],
                  }
                ],
                'at_risk_count': 2,
                'inactive_count': 1,
              },
              'popularServices': [
                {
                  'service_name': 'Hair Spa',
                  'times_booked': 14,
                  'unique_customers': 8,
                  'gross_revenue': 14000.0,
                }
              ],
              'aiAvailable': true,
              'aiError': null,
              'aiInsights': {
                'executive_summary': 'Loyal clients represent a third of your customer base.',
                'retention_insight': 'Two at-risk clients have not visited in over 45 days.',
                'recommendations': [
                  {
                    'action': 'Follow up with at-risk Hair Spa clients',
                    'rationale': 'Hair Spa has the strongest repeat frequency.',
                    'priority': 'high',
                    'target_segment': 'at_risk',
                  }
                ],
                'disclaimer': 'AI-generated advisory commentary; no personal customer data was shared.',
              },
              'dataQuality': {'is_complete': true, 'warnings': []},
              'generatedAt': '2026-11-30T12:00:00Z',
            };
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Customer Overview'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.text('Segment Breakdown'), findsOneWidget);
    expect(find.text('Retention Alert'), findsOneWidget);

    final listScrollable = find.descendant(
      of: find.byType(ListView),
      matching: find.byType(Scrollable),
    ).first;
    await tester.scrollUntilVisible(
      find.text('AI Customer Insights'),
      300,
      scrollable: listScrollable,
    );
    expect(find.text('AI Customer Insights'), findsOneWidget);
    expect(find.text('Loyal clients represent a third of your customer base.'), findsOneWidget);
  });
}

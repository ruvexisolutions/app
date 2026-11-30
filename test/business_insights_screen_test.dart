import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/insights/screens/business_insights_screen.dart';

void main() {
  testWidgets('Receptionist is denied Business Insights and never triggers loader', (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_RECEPTIONIST';
    var loaderCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: BusinessInsightsScreen(
          appState: state,
          testLoader: ({
            required String period,
            String? startDate,
            String? endDate,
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
    expect(find.text('Permission Denied'), findsOneWidget);
  });

  testWidgets('Owner sees verified metrics, AI advisory summary, and trend/service sections', (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_MANAGER';
    state.salonName = 'Glow Studio';

    await tester.pumpWidget(
      MaterialApp(
        home: BusinessInsightsScreen(
          appState: state,
          testLoader: ({
            required String period,
            String? startDate,
            String? endDate,
            String? branchId,
            bool forceRefresh = false,
          }) async {
            return {
              'salonId': 'sln_1',
              'isBranchScopedManager': false,
              'period': {'type': period, 'comparison_label': '2026-11-01..2026-11-30 vs prior'},
              'metrics': {
                'net_collected': {'label': 'Net Collected', 'value': 2300.0, 'unit': 'INR', 'change_percent': 15.0, 'available': true},
                'gross_paid_sales': {'label': 'Gross Paid Sales', 'value': 2500.0, 'unit': 'INR', 'change_percent': 20.0, 'available': true},
                'total_refunds': {'label': 'Refunds', 'value': 200.0, 'unit': 'INR', 'change_percent': 0.0, 'available': true},
                'invoice_count': {'label': 'Paid Invoices', 'value': 2.0, 'unit': 'count', 'change_percent': null, 'available': true},
                'average_invoice_value': {'label': 'Avg Invoice Value', 'value': 1250.0, 'unit': 'INR', 'change_percent': null, 'available': true},
              },
              'aiStatus': 'available',
              'aiInsights': {
                'executive_summary': 'Revenue grew 15% over the prior period.',
                'observations': [
                  {'text': 'Net collected rose to 2,300.', 'sentiment': 'positive', 'metric_ids': ['net_collected']}
                ],
                'recommendations': [
                  {'action': 'Promote Hair Spa', 'rationale': 'Top revenue driver.', 'priority': 'high', 'metric_ids': ['gross_paid_sales']}
                ],
              },
              'dailyTrends': [
                {'date': '2026-11-30', 'net_collected': 2300.0, 'booking_count': 2}
              ],
              'servicePerformance': {
                'top_services': [
                  {'service_name': 'Hair Spa', 'quantity_sold': 2, 'sales_amount': 2000.0}
                ],
                'declining_services': [],
              },
              'branchComparisons': {
                'comparison_available': true,
                'branches': [
                  {'branch_id': 'b1', 'branch_name': 'Koramangala', 'net_collected': 2300.0, 'booking_count': 2}
                ],
              },
              'customerTrends': {'new_customers': 1, 'returning_customers': 1, 'total_visiting_customers': 2},
              'dataQuality': {'warnings': []},
              'generatedAt': '2026-11-30T12:00:00Z',
            };
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Net Collected'), findsOneWidget);
    expect(find.text('AI Executive Summary'), findsOneWidget);
    expect(find.text('Revenue grew 15% over the prior period.'), findsOneWidget);
    final listScrollable = find.descendant(
      of: find.byType(RefreshIndicator),
      matching: find.byType(Scrollable),
    ).first;
    await tester.scrollUntilVisible(find.text('Hair Spa'), 250, scrollable: listScrollable);
    expect(find.text('Hair Spa'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Koramangala').first, 250, scrollable: listScrollable);
    expect(find.text('Koramangala'), findsWidgets);
  });
}

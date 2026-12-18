import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/inventory_intelligence/screens/inventory_intelligence_screen.dart';

void main() {
  testWidgets(
      'Receptionist is denied Inventory Intelligence and never triggers loader',
      (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_RECEPTIONIST';
    var loaderCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: InventoryIntelligenceScreen(
          appState: state,
          testLoader: ({
            required String period,
            String? startDate,
            String? endDate,
            String? branchId,
            int horizonDays = 14,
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
      'Owner sees inventory overview, low-stock alerts, depletion forecast, and AI summary',
      (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_MANAGER';
    state.salonName = 'Glow Studio';

    await tester.pumpWidget(
      MaterialApp(
        home: InventoryIntelligenceScreen(
          appState: state,
          testLoader: ({
            required String period,
            String? startDate,
            String? endDate,
            String? branchId,
            int horizonDays = 14,
            bool forceRefresh = false,
          }) async {
            return {
              'salonId': 'sln_1',
              'scope': 'salon_wide',
              'branchStockSupported': false,
              'overview': {
                'scope': 'salon_wide',
                'branch_stock_supported': false,
                'scope_note': 'Physical inventory is salon-wide.',
                'total_items': 8,
                'out_of_stock_count': 1,
                'below_min_count': 2,
                'low_stock_count': 1,
                'slow_moving_count': 1,
                'overstock_count': 1,
                'estimated_cost_value_inr': 24500.0,
              },
              'lowStockItems': [
                {
                  'item_id': 'inv_1',
                  'name': 'Keratin Serum',
                  'unit': 'bottle',
                  'current_stock': 2,
                  'min_threshold': 5,
                  'threshold_source': 'configured',
                  'stock_status': 'below_min',
                }
              ],
              'forecasts': [
                {
                  'item_id': 'inv_1',
                  'name': 'Keratin Serum',
                  'unit': 'bottle',
                  'sufficient_data': true,
                  'current_stock': 2,
                  'avg_daily_consumption': 0.5,
                  'estimated_days_until_stockout': 4.0,
                  'estimated_stockout_date': '2026-12-05',
                }
              ],
              'reorderRecommendations': [
                {
                  'item_id': 'inv_1',
                  'name': 'Keratin Serum',
                  'unit': 'bottle',
                  'suggested_reorder_qty': 10,
                  'urgency': 'high',
                  'rationale': 'Below minimum threshold.',
                }
              ],
              'slowMovingItems': [
                {'name': 'Old Hair Gel'}
              ],
              'overstockItems': [],
              'aiAvailable': true,
              'aiInsights': {
                'executive_summary':
                    'Keratin Serum is below minimum threshold and projected to deplete in 4 days.',
                'recommendations': [
                  {
                    'action': 'Review Keratin Serum reorder quantity',
                    'rationale': 'Consistent 0.5/day consumption.',
                    'priority': 'high',
                  }
                ],
              },
              'generatedAt': '2026-12-01T00:00:00Z',
            };
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Salon Products Overview'), findsOneWidget);
    expect(find.text('Low-Stock Alerts'), findsOneWidget);
    expect(find.text('Keratin Serum'), findsWidgets);

    final listScrollable = find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('AI Salon Products Summary'),
      300,
      scrollable: listScrollable,
    );
    expect(find.text('AI Salon Products Summary'), findsOneWidget);
    expect(
      find.text(
          'Keratin Serum is below minimum threshold and projected to deplete in 4 days.'),
      findsOneWidget,
    );
  });
}

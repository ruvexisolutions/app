import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/ai_marketing/screens/marketing_campaign_dashboard_screen.dart';

void main() {
  testWidgets('MarketingCampaignDashboardScreen supports creation, audience preview, approval and analytics', (tester) async {
    String status = 'DRAFT';
    final camp = {
      'id': 'cmp_1',
      'name': '60-Day Winback',
      'category': 'reengagement',
      'status': status,
      'version': 1,
      'messageBody': 'We miss you at Luxe Salon!',
    };

    await tester.pumpWidget(
      MaterialApp(
        home: MarketingCampaignDashboardScreen(
          fetchOverviewOverride: ({String? branchId}) async => {
            'campaignsCreated': 1,
            'campaignsScheduled': 0,
            'campaignsCompleted': 0,
          },
          fetchCampaignsOverride: ({String? branchId}) async => {
            'campaigns': [{...camp, 'status': status}],
          },
          previewAudienceOverride: (id) async => {
            'summary': {'eligibleCount': 4, 'totalMatching': 6, 'suppressedCount': 2},
          },
          approveOverride: (id) async {
            status = 'APPROVED';
            return {...camp, 'status': 'APPROVED'};
          },
          analyticsOverride: (id) async => {
            'acceptedByProvider': 4,
            'delivered': 3,
            'failed': 0,
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('60-Day Winback'), findsOneWidget);
    await tester.tap(find.text('60-Day Winback'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preview Audience'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Eligible 4 / Matching 6'), findsOneWidget);

    await tester.tap(find.text('Approve Campaign'));
    await tester.pumpAndSettle();
    expect(find.text('Send Now'), findsOneWidget);

    await tester.tap(find.text('View Analytics'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Accepted 4, Delivered 3, Failed 0'), findsOneWidget);
  });

  testWidgets('MarketingCampaignDashboardScreen blocks receptionist role', (tester) async {
    final state = RuvexiAppState();
    await tester.pumpWidget(
      MaterialApp(
        home: MarketingCampaignDashboardScreen(appState: state),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Access restricted to salon owners and authorized managers.'), findsOneWidget);
  });
}

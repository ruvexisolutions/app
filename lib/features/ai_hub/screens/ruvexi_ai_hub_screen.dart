import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/features/ai_assistant/screens/ruvexi_ai_assistant_screen.dart';
import 'package:ruvexi_mobile/features/ai_marketing/screens/marketing_campaign_dashboard_screen.dart';
import 'package:ruvexi_mobile/features/ai_receptionist/screens/ai_receptionist_inbox_screen.dart';
import 'package:ruvexi_mobile/features/appointment_intelligence/screens/appointment_intelligence_screen.dart';
import 'package:ruvexi_mobile/features/customer_intelligence/screens/customer_intelligence_screen.dart';
import 'package:ruvexi_mobile/features/insights/screens/business_insights_screen.dart';
import 'package:ruvexi_mobile/features/inventory_intelligence/screens/inventory_intelligence_screen.dart';

class RuvexiAiHubScreen extends StatelessWidget {
  final RuvexiAppState appState;

  const RuvexiAiHubScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final aiTools = [
      {
        "title": "RUVEXI AI Assistant",
        "subtitle": "Ask live salon revenue, bookings, staff & inventory questions",
        "badge": "COPILOT",
        "icon": Icons.assistant_rounded,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => RuvexiAIAssistantScreen(appState: appState))),
      },
      {
        "title": "AI Receptionist",
        "subtitle": "WhatsApp & webchat autonomous booking inbox & handoffs",
        "badge": "INBOX",
        "icon": Icons.support_agent_rounded,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => AIReceptionistInboxScreen(appState: appState))),
      },
      {
        "title": "AI Marketing",
        "subtitle": "Automated win-back, VIP & festival campaigns",
        "badge": "GROWTH",
        "icon": Icons.campaign_rounded,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => MarketingCampaignDashboardScreen(appState: appState))),
      },
      {
        "title": "Business Insights",
        "subtitle": "Executive daily & weekly AI revenue briefs",
        "badge": "BRIEF",
        "icon": Icons.auto_awesome_rounded,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => BusinessInsightsScreen(appState: appState))),
      },
      {
        "title": "Customer Intelligence",
        "subtitle": "VIP retention, churn risk & visit frequency signals",
        "badge": "CRM",
        "icon": Icons.people_alt_outlined,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => CustomerIntelligenceScreen(appState: appState))),
      },
      {
        "title": "Appointment Intelligence",
        "subtitle": "Peak hours, chair utilization & no-show predictions",
        "badge": "OPS",
        "icon": Icons.event_available_rounded,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => AppointmentIntelligenceScreen(appState: appState))),
      },
      {
        "title": "Salon Products Intelligence",
        "subtitle": "Low-stock reorder alerts & salon product consumption trends",
        "badge": "STOCK",
        "icon": Icons.analytics_outlined,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => InventoryIntelligenceScreen(appState: appState))),
      },
    ];

    final branchLabel = appState.activeBranchName.isNotEmpty ? appState.activeBranchName : "All Locations";

    return Scaffold(
      backgroundColor: RuvexiTheme.background,
      appBar: AppBar(
        backgroundColor: RuvexiTheme.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: RuvexiTheme.primary),
        title: const Text(
          "RUVEXI AI Suite",
          style: TextStyle(color: RuvexiTheme.primary, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: RuvexiTheme.primary,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: RuvexiTheme.background,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(Icons.auto_awesome_rounded, color: RuvexiTheme.primary, size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "All AI Tools in One Place",
                          style: TextStyle(
                            color: RuvexiTheme.background,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Branch Scope: $branchLabel",
                          style: const TextStyle(
                            color: Color(0xFFD9C8B3),
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            ...aiTools.map((tool) {
              return GestureDetector(
                onTap: tool["onTap"] as VoidCallback,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: RuvexiTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: RuvexiTheme.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFE2D1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: RuvexiTheme.border),
                        ),
                        child: Icon(tool["icon"] as IconData, color: RuvexiTheme.primary, size: 22),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    tool["title"] as String,
                                    style: const TextStyle(
                                      color: RuvexiTheme.primary,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: RuvexiTheme.primary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    tool["badge"] as String,
                                    style: const TextStyle(
                                      color: RuvexiTheme.background,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tool["subtitle"] as String,
                              style: const TextStyle(
                                color: RuvexiTheme.textMuted,
                                fontSize: 12,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.chevron_right, color: RuvexiTheme.textSecondary, size: 20),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

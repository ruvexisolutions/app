import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/features/staff/screens/staff_management_screen.dart';
import 'package:ruvexi_mobile/features/services/screens/services_screen.dart';
import 'package:ruvexi_mobile/features/inventory/screens/inventory_screen.dart';
import 'package:ruvexi_mobile/features/reports/screens/reports_analytics_screen.dart';
import 'package:ruvexi_mobile/features/ai_hub/screens/ruvexi_ai_hub_screen.dart';
import 'package:ruvexi_mobile/features/offers/screens/offers_packages_screen.dart';
import 'package:ruvexi_mobile/features/expenses/screens/expenses_screen.dart';
import 'package:ruvexi_mobile/features/business/screens/business_settings_screen.dart';
import 'package:ruvexi_mobile/features/legal/screens/legal_and_support_screens.dart';
import 'package:ruvexi_mobile/features/auth/screens/login_screen.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';

class MoreScreen extends StatelessWidget {
  final RuvexiAppState appState;

  const MoreScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final opsModules = [
      {
        "title": "Staff",
        "icon": Icons.people_outline_rounded,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => StaffManagementScreen(appState: appState))),
      },
      {
        "title": "Services",
        "icon": Icons.content_cut_rounded,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => ServicesPricingScreen(appState: appState))),
      },
      {
        "title": "Salon Products",
        "icon": Icons.inventory_2_outlined,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => InventoryScreen(appState: appState))),
      },
      {
        "title": "Offers &\nCoupons",
        "icon": Icons.local_offer_outlined,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => OffersPackagesScreen(appState: appState))),
      },
      {
        "title": "Packages",
        "icon": Icons.card_giftcard_rounded,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => OffersPackagesScreen(appState: appState))),
      },
      {
        "title": "Expenses",
        "icon": Icons.receipt_long_outlined,
        "onTap": () => Navigator.push(context, MaterialPageRoute(builder: (_) => ExpensesScreen(appState: appState))),
      },
    ];

    final salonTitle = appState.salonName.isNotEmpty ? appState.salonName : "RUVEXI Studio";

    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final branchLabel = appState.activeBranchName.isNotEmpty ? appState.activeBranchName : "Main Branch";
        return Scaffold(
      backgroundColor: RuvexiTheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 88),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Bar
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Workspace Hub",
                        style: TextStyle(
                          color: RuvexiTheme.primary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        "Manage operations, AI tools & settings",
                        style: TextStyle(
                          color: RuvexiTheme.textMuted.withValues(alpha: 0.9),
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: RuvexiTheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: RuvexiTheme.border),
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.notifications_outlined, color: RuvexiTheme.primary, size: 20),
                      tooltip: "Salon Notifications",
                      onPressed: () => showSalonNotificationModal(context, appState),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Editorial Espresso Salon Identity Banner
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: RuvexiTheme.primary,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: RuvexiTheme.primary.withValues(alpha: 0.14),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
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
                      alignment: Alignment.center,
                      child: Text(
                        salonTitle.substring(0, 1).toUpperCase(),
                        style: const TextStyle(
                          color: RuvexiTheme.primary,
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            salonTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: RuvexiTheme.background,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.storefront_rounded, color: Color(0xFFD9C8B3), size: 13),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  branchLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Color(0xFFD9C8B3),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: RuvexiTheme.background.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: RuvexiTheme.background.withValues(alpha: 0.22)),
                      ),
                      child: Text(
                        appState.canSwitchBranch ? "OWNER" : "BRANCH",
                        style: const TextStyle(
                          color: RuvexiTheme.background,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // Section 1: Operations & Catalog
              _buildSectionHeader("OPERATIONS & CATALOG"),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: opsModules.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.96,
                ),
                itemBuilder: (context, index) {
                  final mod = opsModules[index];
                  return GestureDetector(
                    onTap: mod["onTap"] as VoidCallback,
                    child: Container(
                      decoration: BoxDecoration(
                        color: RuvexiTheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: RuvexiTheme.border),
                      ),
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFE2D1),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(mod["icon"] as IconData, color: RuvexiTheme.primary, size: 20),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            mod["title"] as String,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: RuvexiTheme.primary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),

              // Section 2: Unified RUVEXI AI Suite Entry
              _buildSectionHeader("RUVEXI AI SUITE"),
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => RuvexiAiHubScreen(appState: appState)),
                ),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFE2D1),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: RuvexiTheme.primary.withValues(alpha: 0.25)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: RuvexiTheme.primary,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.auto_awesome_rounded, color: RuvexiTheme.background, size: 22),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Open RUVEXI AI Suite",
                              style: TextStyle(
                                color: RuvexiTheme.primary,
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 3),
                            Text(
                              "Assistant, Receptionist, Marketing, Insights & Intelligence",
                              style: TextStyle(
                                color: RuvexiTheme.textMuted,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right, color: RuvexiTheme.primary, size: 22),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Section 3: Analytics & Configuration
              _buildSectionHeader("ANALYTICS & BUSINESS"),
              const SizedBox(height: 10),
              _buildMenuRow(
                icon: Icons.bar_chart_rounded,
                title: "Reports & Analytics",
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => ReportsAnalyticsScreen(appState: appState))),
              ),
              _buildMenuRow(
                icon: Icons.settings_outlined,
                title: "Business Settings",
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BusinessSettingsScreen(appState: appState))),
              ),
              const SizedBox(height: 14),

              // Section 4: Support & Legal
              _buildSectionHeader("SUPPORT & LEGAL"),
              const SizedBox(height: 10),
              _buildMenuRow(
                icon: Icons.help_outline_rounded,
                title: "Help & Support",
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen())),
              ),
              _buildMenuRow(
                icon: Icons.shield_outlined,
                title: "Privacy Policy",
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen())),
              ),
              _buildMenuRow(
                icon: Icons.description_outlined,
                title: "Terms & Conditions",
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsConditionsScreen())),
              ),
              const SizedBox(height: 16),

              // Log Out
              SizedBox(
                width: double.infinity,
                height: 50,
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await appState.logout();
                    if (!context.mounted) return;
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (_) => LoginScreen(appState: appState)),
                      (route) => false,
                    );
                  },
                  icon: const Icon(Icons.logout_rounded, color: Color(0xFFB91C1C), size: 18),
                  label: const Text(
                    "Log Out",
                    style: TextStyle(color: Color(0xFFB91C1C), fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: const Color(0xFFB91C1C).withValues(alpha: 0.35)),
                    backgroundColor: const Color(0xFFFDF2F2),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Footer branding
              Center(
                child: Column(
                  children: [
                    const Text(
                      "RUVEXI SOLUTIONS",
                      style: TextStyle(
                        color: RuvexiTheme.textSecondary,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "v1.0.0",
                      style: TextStyle(color: RuvexiTheme.primary.withValues(alpha: 0.35), fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
      },
    );
  }

  Widget _buildSectionHeader(String label) {
    return Text(
      label,
      style: const TextStyle(
        color: RuvexiTheme.textMuted,
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.4,
      ),
    );
  }

  Widget _buildMenuRow({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: RuvexiTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: RuvexiTheme.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: RuvexiTheme.primary, size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: RuvexiTheme.primary, fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            const Icon(Icons.chevron_right, color: RuvexiTheme.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}

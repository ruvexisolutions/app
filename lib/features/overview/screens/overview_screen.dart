import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/shared/widgets/ruvexi_logo.dart';
import 'package:ruvexi_mobile/features/appointments/screens/new_appointment_screen.dart';
import 'package:ruvexi_mobile/features/appointments/screens/appointment_details_screen.dart';
import 'package:ruvexi_mobile/features/business/screens/branches_management_screen.dart';
import 'package:ruvexi_mobile/shared/widgets/branch_switcher_sheet.dart';
import 'package:ruvexi_mobile/features/services/screens/services_screen.dart';
import 'package:ruvexi_mobile/features/inventory/screens/inventory_screen.dart';
import 'package:ruvexi_mobile/features/reports/screens/reports_analytics_screen.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_onboarding_sheet.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/staff_customers_screen.dart';
import 'package:ruvexi_mobile/features/staff/screens/staff_management_screen.dart';
import 'package:ruvexi_mobile/features/pos/widgets/edit_invoice_sheet.dart';

class OverviewDashboardScreen extends StatelessWidget {
  final RuvexiAppState appState;
  final void Function(int index)? onNavigateToTab;

  const OverviewDashboardScreen({
    super.key,
    required this.appState,
    this.onNavigateToTab,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5ECE0),
      body: Stack(
        children: [
          // Ambient Emerald Glow at top right corner
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF36251D).withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          SafeArea(
            child: ListenableBuilder(
              listenable: appState,
              builder: (context, _) {
                return RefreshIndicator(
                  color: const Color(0xFF36251D),
                  onRefresh: () => appState.syncWorkspace(),
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Top Header Bar: Brand Logo + Salon/Branch Dropdown + Notifications
                      _buildTopHeader(context),

                      const SizedBox(height: 22),

                      // 2. Greeting & Owner Role Badge
                      _buildGreetingAndRole(context),

                      if (appState.canSwitchRoles && (appState.catalog.isEmpty || appState.salonUpiId.isEmpty || appState.salonAddress.isEmpty)) ...[
                        const SizedBox(height: 18),
                        _buildOnboardingNoticeCard(context),
                      ],

                      const SizedBox(height: 22),

                      // 3. Primary 4 Navigation Tiles (Appointments, Billing POS, Customers, Inventory)
                      _buildPrimaryNavigationTiles(context),

                      const SizedBox(height: 22),

                      // 4. Today's Overview Card (Excluding Profit slide per user request)
                      _buildTodaysOverviewCard(context),

                      if (appState.canSwitchRoles && appState.branchStaff.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildLiveTeamPresenceCard(context),
                      ],

                      const SizedBox(height: 26),

                      // 5. Quick Actions Row
                      _buildQuickActions(context),

                      const SizedBox(height: 26),

                      // 6. Today's Appointments List
                      _buildTodaysAppointments(context),

                      const SizedBox(height: 24),

                      // 7. Recent Receptionist & POS Bills
                      _buildRecentBills(context),

                      const SizedBox(height: 20),
                    ],
                  ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // 1. Top Header Bar
  Widget _buildTopHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        // Left: Ruvexi Brand Logo
        const RuvexiLogoWidget(fontSize: 18, showSubtitle: true),

        // Center / Right: Branch selector & Notification Bell
        Row(
          children: [
            // Interactive Branch Selector Dropdown Pill
            BranchTopDropdownPill(appState: appState),

            const SizedBox(width: 10),

            // Notification Bell with Green Indicator Dot
            Stack(
              clipBehavior: Clip.none,
              children: [
                GestureDetector(
                  onTap: () => showSalonNotificationModal(context, appState),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8D8C4),
                      shape: BoxShape.circle,
                      border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.12)),
                    ),
                    child: const Icon(
                      Icons.notifications_none_rounded,
                      color: Color(0xFF36251D),
                      size: 20,
                    ),
                  ),
                ),
                Positioned(
                  top: 0,
                  right: 0,
                  child: appState.lowStockInventoryCount > 0
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          constraints: const BoxConstraints(minWidth: 15, minHeight: 15),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              appState.lowStockInventoryCount > 9 ? '9+' : '${appState.lowStockInventoryCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                                height: 1.1,
                              ),
                            ),
                          ),
                        )
                      : Container(
                          margin: const EdgeInsets.only(top: 2, right: 3),
                          width: 7.5,
                          height: 7.5,
                          decoration: const BoxDecoration(
                            color: Color(0xFF36251D),
                            shape: BoxShape.circle,
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  // 2. Greeting & Owner Role Badge
  Widget _buildGreetingAndRole(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              appState.getTimeBasedGreeting(),
              style: TextStyle(
                color: Color(0xFF36251D).withValues(alpha: 0.7),
                fontSize: 13,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Text(
                  appState.displayFirstName,
                  style: const TextStyle(
                    color: Color(0xFF36251D),
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.2,
                  ),
                ),
                const SizedBox(width: 6),
                const Text("👋", style: TextStyle(fontSize: 18)),
              ],
            ),
          ],
        ),

        // Owner Role Badge Pill
        GestureDetector(
          onTap: () {
            if (!appState.canSwitchRoles) return;
            showModalBottomSheet(
              context: context,
              backgroundColor: const Color(0xFFE8D8C4),
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
              ),
              builder: (ctx) => Padding(
                padding: const EdgeInsets.all(22),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Switch Workspace Role", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 14),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.workspace_premium_rounded, color: Color(0xFF36251D)),
                      title: const Text("Owner Dashboard", style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600)),
                      subtitle: const Text("Full financials, analytics, staff & settings", style: TextStyle(color: Color(0xFF9A8678), fontSize: 12)),
                      trailing: appState.userRole == "Owner" ? const Icon(Icons.check_circle, color: Color(0xFF36251D)) : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        appState.switchRole("Owner");
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.support_agent_rounded, color: Color(0xFF36251D)),
                      title: const Text("Receptionist / Staff Desk", style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600)),
                      subtitle: const Text("Check-in queue, seats, and rapid billing", style: TextStyle(color: Color(0xFF9A8678), fontSize: 12)),
                      trailing: appState.userRole == "Receptionist" ? const Icon(Icons.check_circle, color: Color(0xFF36251D)) : null,
                      onTap: () {
                        Navigator.pop(ctx);
                        appState.switchRole("Receptionist");
                      },
                    ),
                  ],
                ),
              ),
            );
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFEFE2D1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: const Color(0xFF36251D).withValues(alpha: 0.35),
                width: 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.workspace_premium_rounded, size: 16, color: Color(0xFF36251D)),
                SizedBox(width: 6),
                Text(
                  "Owner",
                  style: TextStyle(
                    color: Color(0xFF36251D),
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(width: 4),
                Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF36251D)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // 3. Primary 4 Navigation Tiles
  Widget _buildPrimaryNavigationTiles(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _buildNavTile(
            icon: Icons.calendar_month_outlined,
            label: "Appointments",
            onTap: () => onNavigateToTab?.call(1),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildNavTile(
            icon: Icons.point_of_sale_outlined,
            label: "Billing (POS)",
            onTap: () => onNavigateToTab?.call(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildNavTile(
            icon: Icons.people_outline_rounded,
            label: "Customers",
            onTap: () => onNavigateToTab?.call(3),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: _buildNavTile(
            icon: Icons.inventory_2_outlined,
            label: "Salon Products",
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => InventoryScreen(appState: appState)),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildNavTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 76,
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.12)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF36251D), size: 24),
            const SizedBox(height: 7),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF36251D),
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveTeamPresenceCard(BuildContext context) {
    final team = appState.branchStaff;
    final online = team.where((s) => s.isOnline).length;
    final outStaff = team.where((s) => s.outOfBounds).toList();
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => StaffManagementScreen(appState: appState)),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: outStaff.isNotEmpty
                ? const Color(0xFF9E3F35).withValues(alpha: 0.45)
                : const Color(0xFF36251D).withValues(alpha: 0.12),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on_outlined, color: Color(0xFF36251D), size: 17),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    "Live Staff Presence",
                    style: TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.bold),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF526B55).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    "$online/${team.length} Online",
                    style: const TextStyle(color: Color(0xFF526B55), fontSize: 10.5, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...team.take(4).map((m) {
              final Color dot = m.outOfBounds
                  ? const Color(0xFF9E3F35)
                  : (m.signalLost ? const Color(0xFFA97843) : (m.isOnline ? const Color(0xFF526B55) : const Color(0xFF9A8678)));
              final String subtitle = m.outOfBounds
                  ? "Offline • Left ${m.leftGeofenceLabel.isNotEmpty ? m.leftGeofenceLabel : 'radius'}"
                  : (m.signalLost ? "Offline • No GPS" : (m.isOnline ? "Online" : "Offline"));
              return Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Row(
                  children: [
                    Container(width: 7, height: 7, decoration: BoxDecoration(color: dot, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        m.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(color: dot, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  // 4. Today's Overview Card (WITHOUT Profit slide)
  Widget _buildTodaysOverviewCard(BuildContext context) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ReportsAnalyticsScreen(appState: appState)),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFEFE2D1),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.12)),
        ),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header: "Today's Overview" & Date, with "Today v" dropdown
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Today's Overview",
                      style: TextStyle(
                        color: Color(0xFF36251D),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      DateFormat('EEE, dd MMM yyyy').format(DateTime.now()),
                      style: TextStyle(
                        color: Color(0xFF36251D).withValues(alpha: 0.5),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFE2D1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.12)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Text(
                        "Today",
                        style: TextStyle(color: Color(0xFF36251D), fontSize: 11.5, fontWeight: FontWeight.w500),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.keyboard_arrow_down_rounded, size: 14, color: Color(0xFF756257)),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            // Row 1 Metrics: 24 Appointments & 18 Clients
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    icon: Icons.calendar_month_outlined,
                    value: "${appState.todayAppointmentsCount}",
                    label: "Appointments",
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    icon: Icons.people_outline_rounded,
                    value: "${appState.todayClientsCount}",
                    label: "Clients",
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Row 2 Metric: Revenue (Profit slide excluded per explicit instruction)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.08)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF36251D).withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      "₹",
                      style: TextStyle(
                        color: Color(0xFF36251D),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "₹${appState.todayRevenue.toInt()}",
                        style: const TextStyle(
                          color: Color(0xFF36251D),
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const Text(
                        "Total Revenue Today",
                        style: TextStyle(
                          color: Color(0xFF756257),
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Builder(
                    builder: (_) {
                      final paid = appState.branchInvoices
                          .where((i) => (i['status'] ?? '').toString().toLowerCase() == 'paid')
                          .toList();
                      final now = DateTime.now();
                      final todayStart = DateTime(now.year, now.month, now.day);
                      double todaySum = 0.0;
                      double prior7Sum = 0.0;
                      for (final inv in paid) {
                        final rawDt = (inv['paidAt'] ?? inv['createdAt'] ?? '').toString();
                        final dt = RuvexiAppState.parseBackendDate(rawDt);
                        final amt = (inv['grandTotal'] is num) ? (inv['grandTotal'] as num).toDouble() : 0.0;
                        if (dt == null || !dt.isBefore(todayStart)) {
                          todaySum += amt;
                        } else if (!dt.isBefore(todayStart.subtract(const Duration(days: 7)))) {
                          prior7Sum += amt;
                        }
                      }
                      final dailyAvg = prior7Sum / 7.0;
                      final pct = dailyAvg > 0
                          ? (((todaySum - dailyAvg) / dailyAvg) * 100.0)
                          : (todaySum > 0 ? 100.0 : 0.0);
                      final label = pct > 0
                          ? "+${pct.toStringAsFixed(0)}% vs avg"
                          : "${pct.toStringAsFixed(0)}% vs avg";
                      final isPositive = pct >= 0;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: (isPositive ? const Color(0xFF36251D) : Colors.redAccent).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          label,
                          style: TextStyle(
                            color: isPositive ? const Color(0xFF36251D) : Colors.redAccent,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // Neon Wavy Line Chart (7-day real revenue trend)
            SizedBox(
              height: 70,
              width: double.infinity,
              child: Builder(
                builder: (_) {
                  final now = DateTime.now();
                  final todayStart = DateTime(now.year, now.month, now.day);
                  final buckets = List<double>.filled(7, 0.0);
                  for (final inv in appState.branchInvoices) {
                    if ((inv['status'] ?? '').toString().toLowerCase() != 'paid') continue;
                    final rawDt = (inv['paidAt'] ?? inv['createdAt'] ?? '').toString();
                    final dt = RuvexiAppState.parseBackendDate(rawDt);
                    final amt = (inv['grandTotal'] is num) ? (inv['grandTotal'] as num).toDouble() : 0.0;
                    if (dt == null) {
                      buckets[6] += amt;
                    } else {
                      final dayOnly = DateTime(dt.year, dt.month, dt.day);
                      final diff = todayStart.difference(dayOnly).inDays;
                      if (diff >= 0 && diff < 7) {
                        buckets[6 - diff] += amt;
                      }
                    }
                  }
                  return CustomPaint(
                    painter: _NeonWavyChartPainter(points: buckets),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard({
    required IconData icon,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8D8C4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF36251D), size: 22),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  color: Color(0xFF36251D),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                label,
                style: TextStyle(
                  color: Color(0xFF36251D).withValues(alpha: 0.55),
                  fontSize: 11.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // 5. Quick Actions Section
  Widget _buildQuickActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Quick Actions",
          style: TextStyle(
            color: Color(0xFF36251D),
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            // Action 1: New Appointment
            Expanded(
              child: GestureDetector(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => NewAppointmentScreen(appState: appState),
                    ),
                  );
                },
                child: Container(
                  height: 84,
                  padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFE2D1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF36251D),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Icon(Icons.add_circle_outline_rounded, color: Color(0xFF36251D), size: 24),
                      SizedBox(height: 6),
                      Text(
                        "New\nAppointment",
                        style: TextStyle(
                          color: Color(0xFF36251D),
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),

            // Action 2: New Bill (POS)
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.qr_code_scanner_rounded,
                label: "New Bill\n(POS)",
                onTap: () => onNavigateToTab?.call(2),
              ),
            ),
            const SizedBox(width: 8),

            // Action 3: Add Customer
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.person_add_alt_1_outlined,
                label: "Add\nCustomer",
                onTap: () => onNavigateToTab?.call(3),
              ),
            ),
            const SizedBox(width: 8),

            // Action 4: Add Service
            Expanded(
              child: _buildQuickActionCard(
                icon: Icons.grid_view_rounded,
                label: "Add\nService",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ServicesPricingScreen(appState: appState)),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 84,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.12)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF36251D), size: 22),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(
                color: Color(0xFF36251D),
                fontSize: 10.5,
                fontWeight: FontWeight.w500,
                height: 1.2,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // 6. Today's Appointments Section
  Widget _buildTodaysAppointments(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              "Today's Appointments",
              style: TextStyle(
                color: Color(0xFF36251D),
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            GestureDetector(
              onTap: () => onNavigateToTab?.call(1),
              child: Row(
                children: const [
                  Text(
                    "View All",
                    style: TextStyle(
                      color: Color(0xFF36251D),
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(width: 4),
                  Icon(Icons.arrow_forward_rounded, color: Color(0xFF36251D), size: 14),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Appointments from state (Scoped to Active Branch)
        ...appState.branchAppointments.take(3).map((appt) {
          Color statusBg = const Color(0xFFEFE2D1);
          Color statusBorder = const Color(0xFF36251D);
          Color statusText = const Color(0xFF36251D);
          Color avatarBg = const Color(0xFF4C1D95);

          if (appt.status == "Confirmed") {
            statusBg = const Color(0xFFEFE2D1);
            statusBorder = const Color(0xFF3B82F6);
            statusText = const Color(0xFF60A5FA);
            avatarBg = const Color(0xFF334155);
          } else if (appt.status == "Upcoming") {
            statusBg = const Color(0xFF78350F).withOpacity(0.6);
            statusBorder = const Color(0xFFF59E0B);
            statusText = const Color(0xFFFBBF24);
            avatarBg = const Color(0xFF78350F);
          }

          final initials = appt.customerName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join();
          final timeStr = "${appt.time.hour.toString().padLeft(2, '0')}:${appt.time.minute.toString().padLeft(2, '0')} ${appt.time.hour >= 12 ? 'PM' : 'AM'}";

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _buildAppointmentItem(
              context: context,
              appt: appt,
              time: timeStr,
              avatarLetters: initials,
              avatarColor: avatarBg,
              customerName: appt.customerName,
              serviceName: appt.serviceName,
              statusLabel: appt.status,
              statusBg: statusBg,
              statusBorder: statusBorder,
              statusTextColor: statusText,
            ),
          );
        }),
      ],
    );
  }

  Widget _buildAppointmentItem({
    required BuildContext context,
    required Appointment appt,
    required String time,
    required String avatarLetters,
    required Color avatarColor,
    required String customerName,
    required String serviceName,
    required String statusLabel,
    required Color statusBg,
    required Color statusBorder,
    required Color statusTextColor,
  }) {
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AppointmentDetailsScreen(
              appState: appState,
              appointment: appt,
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.10)),
        ),
        child: Row(
          children: [
            // Left Vertical Green Bar
            Container(
              width: 3.5,
              height: 28,
              decoration: BoxDecoration(
                color: const Color(0xFF36251D),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),

            // Time
            Text(
              time,
              style: const TextStyle(
                color: Color(0xFF36251D),
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 14),

            // Avatar Badge
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: avatarColor,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: Text(
                avatarLetters,
                style: const TextStyle(
                  color: Color(0xFF36251D),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Customer and Service
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customerName,
                    style: const TextStyle(
                      color: Color(0xFF36251D),
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    serviceName,
                    style: TextStyle(
                      color: Color(0xFF36251D).withValues(alpha: 0.55),
                      fontSize: 11.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Status Badge Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: statusBorder.withValues(alpha: 0.5), width: 1),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  color: statusTextColor,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentBills(BuildContext context) {
    final bills = appState.branchInvoices.take(5).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                "Recent Bills & Receptionist Sales",
                style: TextStyle(
                  color: Color(0xFF36251D),
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => StaffCustomersScreen(
                      appState: appState,
                      showBackButton: true,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.receipt_long_rounded, size: 15, color: Color(0xFF36251D)),
              label: const Text(
                "View Register",
                style: TextStyle(
                  color: Color(0xFF36251D),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (bills.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFE8D8C4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFD9C8B3)),
            ),
            child: const Text(
              "No bills recorded for this branch view yet.",
              style: TextStyle(color: Color(0xFF756257), fontSize: 13),
            ),
          )
        else
          Column(
            children: bills.map((inv) {
              final customerName = (inv['customerName'] ?? inv['customer_name'] ?? 'Walk-in Guest').toString();
              final invNumber = (inv['invoiceNumber'] ?? inv['invoice_number'] ?? '').toString();
              final method = (inv['paymentMethod'] ?? inv['payment_method'] ?? 'CASH').toString().toUpperCase();
              final status = (inv['status'] ?? 'paid').toString().toLowerCase();
              final total = (inv['grandTotal'] is num)
                  ? (inv['grandTotal'] as num).toDouble()
                  : ((inv['total'] is num) ? (inv['total'] as num).toDouble() : 0.0);
              final billedBy = (inv['verifiedByName'] ?? inv['verified_by_name'] ?? inv['staffName'] ?? '').toString().trim();
              final invBranchId = (inv['branchId'] ?? inv['branch_id'] ?? '').toString();
              String branchLabel = '';
              if (appState.activeBranch == null && appState.branches.length > 1 && invBranchId.isNotEmpty) {
                for (final b in appState.branches) {
                  if (b.id == invBranchId) {
                    branchLabel = b.name;
                    break;
                  }
                }
              }
              final isPaid = status == 'paid';

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8D8C4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFD9C8B3)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF5ECE0),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.receipt_outlined, color: Color(0xFF36251D), size: 18),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName,
                            style: const TextStyle(
                              color: Color(0xFF36251D),
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            [
                              if (invNumber.isNotEmpty) invNumber,
                              method,
                              if (billedBy.isNotEmpty) 'By $billedBy',
                              if (branchLabel.isNotEmpty) branchLabel,
                            ].join(' • '),
                            style: const TextStyle(
                              color: Color(0xFF756257),
                              fontSize: 11.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "₹${total.round()}",
                          style: const TextStyle(
                            color: Color(0xFF36251D),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: isPaid
                                    ? const Color(0xFF10B981).withValues(alpha: 0.14)
                                    : const Color(0xFFA97843).withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                status.toUpperCase(),
                                style: TextStyle(
                                  color: isPaid ? const Color(0xFF047857) : const Color(0xFF9A5B13),
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (appState.canEditInvoiceRecord(inv)) ...[
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () => EditInvoiceSheet.show(
                                  context: context,
                                  appState: appState,
                                  invoice: inv,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFBF8F2),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFA97843)),
                                  ),
                                  child: const Text(
                                    "EDIT",
                                    style: TextStyle(
                                      color: Color(0xFF36251D),
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildOnboardingNoticeCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEFE2D1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF36251D).withValues(alpha: 0.6), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF36251D).withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF36251D).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: Color(0xFF36251D), size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "First-Time Studio Onboarding",
                      style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      "Configure your branch, UPI ID & first service to unlock billing.",
                      style: TextStyle(color: Color(0xFF756257), fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF36251D),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(21)),
              ),
              onPressed: () {
                SalonOnboardingSheet.show(
                  context,
                  appState: appState,
                  onComplete: (idx) {
                    if (onNavigateToTab != null) {
                      onNavigateToTab!(idx);
                    }
                  },
                );
              },
              icon: const Icon(Icons.rocket_launch_rounded, color: Color(0xFFF5ECE0), size: 16),
              label: const Text(
                "Complete Setup & Enable Billing",
                style: TextStyle(color: Color(0xFFF5ECE0), fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NeonWavyChartPainter extends CustomPainter {
  final List<double> points;

  _NeonWavyChartPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final values = points.length >= 2 ? points : List<double>.filled(7, 0.0);
    final maxVal = values.reduce((a, b) => a > b ? a : b);

    final offsets = <Offset>[];
    for (int i = 0; i < values.length; i++) {
      final x = (i / (values.length - 1)) * (w * 0.98);
      final normalized = maxVal > 0 ? (values[i] / maxVal).clamp(0.0, 1.0) : 0.0;
      final y = h * (0.85 - normalized * 0.70);
      offsets.add(Offset(x, y));
    }

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (int i = 0; i < offsets.length - 1; i++) {
      final p0 = offsets[i];
      final p1 = offsets[i + 1];
      final midX = (p0.dx + p1.dx) / 2;
      path.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
    }

    // Shaded Gradient under curve
    final fillPath = Path.from(path)
      ..lineTo(offsets.last.dx, h)
      ..lineTo(0, h)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF36251D).withValues(alpha: 0.38),
          const Color(0xFF36251D).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(fillPath, fillPaint);

    // Neon Green Stroke Line
    final strokePaint = Paint()
      ..color = const Color(0xFF36251D)
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, strokePaint);

    // Glowing Neon Endpoint Circle
    final endpoint = offsets.last;
    final glowPaint = Paint()
      ..color = const Color(0xFF36251D).withValues(alpha: 0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(endpoint, 6.0, glowPaint);

    final dotPaint = Paint()..color = Color(0xFF36251D);
    canvas.drawCircle(endpoint, 3.2, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _NeonWavyChartPainter oldDelegate) => oldDelegate.points != points;
}

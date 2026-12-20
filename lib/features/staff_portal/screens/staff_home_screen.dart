import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/shared/widgets/ruvexi_logo.dart';
import 'package:ruvexi_mobile/shared/widgets/branch_switcher_sheet.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/check_in_customer_screen.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/in_salon_screen.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/seats_stations_screen.dart';
import 'package:ruvexi_mobile/features/appointments/screens/appointments_screen.dart';

class StaffHomeScreen extends StatelessWidget {
  final RuvexiAppState appState;
  final void Function(int navIndex)? onNavigateToTab;

  const StaffHomeScreen({
    super.key,
    required this.appState,
    this.onNavigateToTab,
  });

  void _showRoleSwitcher(BuildContext context) {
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
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5ECE0),
      body: Stack(
        children: [
          // Top right ambient glow
          Positioned(
            top: -40,
            right: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF36251D).withOpacity(0.14),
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
                final inSalonTotal = appState.inSalonActiveCount + appState.waitingClientsCount;

                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. Top Bar
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const RuvexiLogoWidget(fontSize: 17, showSubtitle: true),
                          Row(
                            children: [
                              BranchTopDropdownPill(appState: appState),
                              const SizedBox(width: 8),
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
                                        border: Border.all(color: Color(0xFF36251D).withOpacity(0.12)),
                                      ),
                                      child: const Icon(Icons.notifications_none_rounded, color: Color(0xFF36251D), size: 20),
                                    ),
                                  ),
                                  Positioned(
                                    top: 2,
                                    right: 3,
                                    child: Container(
                                      width: 7.5,
                                      height: 7.5,
                                      decoration: const BoxDecoration(color: Color(0xFF36251D), shape: BoxShape.circle),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),

                      // 2. Greeting Row + Receptionist Role Pill
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 22,
                                backgroundColor: const Color(0xFFEFE2D1),
                                child: Text(
                                  appState.userInitial,
                                  style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 18),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appState.getTimeBasedGreeting(),
                                    style: TextStyle(color: Color(0xFF36251D).withOpacity(0.65), fontSize: 12.5),
                                  ),
                                  Row(
                                    children: [
                                      Text(
                                        appState.displayFirstName,
                                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 21, fontWeight: FontWeight.bold),
                                      ),
                                      const SizedBox(width: 6),
                                      const Text("👋", style: TextStyle(fontSize: 17)),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),

                          // Role Badge Pill
                          GestureDetector(
                            onTap: appState.canSwitchRoles ? () => _showRoleSwitcher(context) : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFE2D1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFF36251D).withOpacity(0.4)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    appState.isSalonStaff
                                        ? (appState.isStaffSelfBillingMode
                                            ? "Stylist (Self-Bill)"
                                            : "Stylist (Desk Bill)")
                                        : "Receptionist",
                                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                  if (appState.canSwitchRoles) ...[
                                    const SizedBox(width: 4),
                                    const Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: Color(0xFF36251D)),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),

                      if (appState.isSalonStaff) ...[
                        _buildStaffGeofenceCard(context),
                        const SizedBox(height: 16),
                      ],

                      // 3. 2x2 Quick Navigation Grid
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionGridTile(
                              icon: Icons.person_add_alt_1_outlined,
                              label: "Check-in\nCustomer",
                              isHighlighted: true,
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => CheckInCustomerScreen(appState: appState)),
                                );
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildActionGridTile(
                              icon: Icons.calendar_month_outlined,
                              label: "Appointments",
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => AppointmentsCalendarScreen(appState: appState)),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _buildActionGridTile(
                              icon: appState.canCurrentUserBillNow
                                  ? Icons.point_of_sale_outlined
                                  : Icons.lock_outline_rounded,
                              label: !appState.canCurrentUserBill
                                  ? "Billing\n(Front Desk)"
                                  : (appState.isStaffGeofenceBlocked
                                      ? (appState.isStaffCheckedIn ? "Billing\n(Out of Bounds)" : "Billing\n(Check In First)")
                                      : "Billing (POS)"),
                              onTap: appState.canCurrentUserBillNow
                                  ? () => onNavigateToTab?.call(2)
                                  : () {
                                      final msg = !appState.canCurrentUserBill
                                          ? "Front Desk Receptionist handles checkout at this branch."
                                          : appState.staffGeofenceBlockReason;
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          content: Text(msg),
                                          backgroundColor: const Color(0xFF36251D),
                                        ),
                                      );
                                    },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _buildActionGridTile(
                              icon: Icons.people_outline_rounded,
                              label: appState.isSalonStaff ? "My Clients" : "Customers",
                              onTap: () => onNavigateToTab?.call(1),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 4. Today at Salon Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8D8C4),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Color(0xFF36251D).withOpacity(0.10)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Today at Salon",
                              style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat('EEE, dd MMM yyyy').format(DateTime.now()),
                              style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11.5),
                            ),
                            const SizedBox(height: 16),

                            // 3 Metrics Row
                            Row(
                              children: [
                                Expanded(
                                  child: _buildStatSubCard(
                                    icon: Icons.people_outline_rounded,
                                    count: "$inSalonTotal",
                                    label: "In Salon",
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => InSalonScreen(appState: appState, initialTab: 0)),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildStatSubCard(
                                    icon: Icons.calendar_month_outlined,
                                    count: "${appState.branchAppointments.where((a) => a.status != 'Completed' && a.status != 'Cancelled').length}",
                                    label: "Scheduled",
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => AppointmentsCalendarScreen(appState: appState)),
                                      );
                                    },
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: _buildStatSubCard(
                                    icon: Icons.check_rounded,
                                    count: "${appState.staffCompletedCount}",
                                    label: "Completed",
                                    onTap: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (_) => InSalonScreen(appState: appState, initialTab: 2)),
                                      );
                                    },
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 5. Quick Access to Seats / Stations & In Salon Floor
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => SeatsStationsScreen(appState: appState)),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8D8C4),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFE2D1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.chair_alt_rounded, color: Color(0xFF36251D), size: 18),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("Seats / Stations Floor", style: TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 2),
                                    Text(
                                      "${appState.seatsInUseCount} In Use • ${appState.seatsAvailableCount} Available",
                                      style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => InSalonScreen(appState: appState)),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8D8C4),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFE2D1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.people_alt_outlined, color: Color(0xFF36251D), size: 18),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text("In Salon Queue", style: TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.bold)),
                                    const SizedBox(height: 2),
                                    Text(
                                      "${appState.inSalonActiveCount} Active • ${appState.waitingClientsCount} Waiting",
                                      style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffGeofenceCard(BuildContext context) {
    final checkedIn = appState.isStaffCheckedIn;
    final linked = appState.linkedStaffProfile;
    final out = linked?.outOfBounds == true || appState.myGeofenceStatus['outOfBounds'] == true;
    final active = appState.isGeofenceActive;
    final distNum = appState.myGeofenceStatus['lastDistanceMeters'] ?? linked?.lastDistanceMeters;
    final distLabel = distNum is num ? "${distNum.round()}m / ${appState.geofenceRadiusMeters}m" : "${appState.geofenceRadiusMeters}m radius";
    final leftLabel = (appState.myGeofenceStatus['leftGeofenceLabel'] ?? linked?.leftGeofenceLabel ?? '').toString();

    final Color accent;
    final String statusTitle;
    final String statusSubtitle;
    if (checkedIn && out) {
      accent = const Color(0xFF9E3F35);
      statusTitle = "Offline • Outside Salon Radius";
      statusSubtitle = leftLabel.isNotEmpty
          ? "Left bounds at $leftLabel ($distLabel). Return inside to resume billing."
          : "Outside bounds ($distLabel). Return inside to resume billing.";
    } else if (checkedIn) {
      accent = const Color(0xFF526B55);
      statusTitle = "Online • Checked In";
      statusSubtitle = active
          ? "Inside salon zone ($distLabel). GPS checks every 45s."
          : "Shift active. Owner has not pinned a GPS fence yet.";
    } else {
      accent = const Color(0xFFA97843);
      statusTitle = "Offline • Not Checked In";
      statusSubtitle = active
          ? "Check in inside $distLabel to go online & unlock billing."
          : "Tap Check In to start your shift.";
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8D8C4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.45)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusTitle,
                  style: TextStyle(color: accent, fontSize: 13.5, fontWeight: FontWeight.bold),
                ),
              ),
              if (checkedIn)
                IconButton(
                  tooltip: "Refresh GPS",
                  visualDensity: VisualDensity.compact,
                  onPressed: appState.isGeofenceBusy
                      ? null
                      : () async {
                          try {
                            await appState.pingCurrentStaffLocation(silent: false);
                          } catch (e) {
                            if (!context.mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(e.toString()), backgroundColor: const Color(0xFF9E3F35)),
                            );
                          }
                        },
                  icon: const Icon(Icons.my_location_rounded, size: 18, color: Color(0xFF36251D)),
                ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            statusSubtitle,
            style: const TextStyle(color: Color(0xFF756257), fontSize: 11.5),
          ),
          if (appState.lastGeofenceError != null && appState.lastGeofenceError!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              appState.lastGeofenceError!,
              style: const TextStyle(color: Color(0xFF9E3F35), fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: checkedIn ? const Color(0xFF756257) : const Color(0xFF36251D),
                foregroundColor: const Color(0xFFF5ECE0),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: appState.isGeofenceBusy
                  ? null
                  : () async {
                      try {
                        if (checkedIn) {
                          await appState.checkOutCurrentStaff();
                        } else {
                          await appState.checkInCurrentStaff();
                        }
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(checkedIn ? "Checked out successfully." : "Checked in inside salon radius."),
                            backgroundColor: const Color(0xFF36251D),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(e.toString()), backgroundColor: const Color(0xFF9E3F35)),
                        );
                      }
                    },
              icon: appState.isGeofenceBusy
                  ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)))
                  : Icon(checkedIn ? Icons.logout_rounded : Icons.login_rounded, size: 16),
              label: Text(
                appState.isGeofenceBusy
                    ? "Verifying GPS..."
                    : (checkedIn ? "Check Out" : "Check In with GPS"),
                style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionGridTile({
    required IconData icon,
    required String label,
    bool isHighlighted = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 92,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: isHighlighted ? const Color(0xFFEFE2D1) : const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isHighlighted ? const Color(0xFF36251D) : Color(0xFF36251D).withOpacity(0.10),
            width: isHighlighted ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: const Color(0xFF36251D), size: 24),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 12.5, fontWeight: FontWeight.w600, height: 1.2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatSubCard({
    required IconData icon,
    required String count,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: const Color(0xFF36251D), size: 17),
                const SizedBox(width: 6),
                Text(count, style: const TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }
}


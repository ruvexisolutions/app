import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/shared/widgets/ruvexi_logo.dart';
import 'package:ruvexi_mobile/features/legal/screens/legal_and_support_screens.dart';
import 'package:ruvexi_mobile/features/auth/screens/login_screen.dart';
import 'package:ruvexi_mobile/features/ai_receptionist/screens/ai_receptionist_inbox_screen.dart';

class StaffMoreScreen extends StatelessWidget {
  final RuvexiAppState appState;
  final VoidCallback? onBack;

  const StaffMoreScreen({
    super.key,
    required this.appState,
    this.onBack,
  });

  void _showMyProfileSheet(BuildContext context) {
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
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: const Color(0xFFEFE2D1),
              child: Text(appState.userInitial, style: const TextStyle(color: Color(0xFF36251D), fontSize: 26, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 12),
            Text(appState.displayName, style: const TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text("${appState.userRole == 'Owner' ? 'Salon Owner' : 'Front Desk Receptionist'} • ${appState.salonName}", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      Text(
                        () {
                          final matched = appState.branchStaff.where(
                            (s) => s.name.toLowerCase() == appState.currentUserName.toLowerCase(),
                          ).toList();
                          if (matched.isNotEmpty && matched.first.checkInTime.isNotEmpty) {
                            return matched.first.checkInTime;
                          }
                          return "--";
                        }(),
                        style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      Text("Clock In", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11)),
                    ],
                  ),
                  Column(
                    children: [
                      Text("${appState.staffCompletedCount}", style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 14)),
                      Text("Checkouts", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (appState.canSwitchRoles)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF36251D), size: 18),
                  label: const Text("Switch to Owner Mode", style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: Color(0xFF36251D)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    appState.switchRole("Owner");
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showNotificationsSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        final inSalon = appState.inSalonClients.where((c) => c.status == "In Salon").toList();
        final waiting = appState.inSalonClients.where((c) => c.status == "Waiting").toList();
        final availableSeats = appState.seats.where((s) => !s.isInUse).toList();
        final lowStock = appState.lowStockInventoryItems;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Salon Floor Alerts", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              if (inSalon.isEmpty && waiting.isEmpty && availableSeats.isEmpty && lowStock.isEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  alignment: Alignment.center,
                  child: Text("No active floor alerts at this time", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 13)),
                )
              else ...[
                ...lowStock.take(4).map(
                  (item) => _buildAlertItem(
                    item.runningOutOfStockMessage,
                    "Running out (<30%)",
                  ),
                ),
                if (inSalon.isNotEmpty)
                  _buildAlertItem("${inSalon.first.customerName} checked into ${inSalon.first.seatId}", "${inSalon.first.elapsedMinutes} mins ago"),
                if (waiting.isNotEmpty)
                  _buildAlertItem("${waiting.length} client${waiting.length == 1 ? '' : 's'} currently in Waiting queue", "Waiting"),
                if (availableSeats.isNotEmpty)
                  _buildAlertItem("${availableSeats.length} chair${availableSeats.length == 1 ? '' : 's'} ready for walk-ins", "Available"),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlertItem(String msg, String time) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFE8D8C4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xFF36251D).withOpacity(0.06)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(msg, style: const TextStyle(color: Color(0xFF36251D), fontSize: 12.5))),
          const SizedBox(width: 8),
          Text(time, style: const TextStyle(color: Color(0xFF36251D), fontSize: 10.5, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  void _showAboutSheet(BuildContext context) {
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
          children: [
            const RuvexiLogoWidget(fontSize: 20, showSubtitle: true),
            const SizedBox(height: 10),
            Text("Version 1.0.0 • Salon Operating System", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12)),
            const SizedBox(height: 18),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.shield_outlined, color: Color(0xFF36251D)),
              title: const Text("Privacy Policy", style: TextStyle(color: Color(0xFF36251D), fontSize: 14)),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFF9A8678)),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()));
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.description_outlined, color: Color(0xFF36251D)),
              title: const Text("Terms & Conditions", style: TextStyle(color: Color(0xFF36251D), fontSize: 14)),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFF9A8678)),
              onTap: () {
                Navigator.pop(ctx);
                Navigator.push(context, MaterialPageRoute(builder: (_) => const TermsConditionsScreen()));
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
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const RuvexiLogoWidget(fontSize: 16, showSubtitle: true),
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined, color: Color(0xFF756257), size: 22),
                    onPressed: () => _showNotificationsSheet(context),
                  ),
                ],
              ),
            ),

            // Title row
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 16),
              child: Row(
                children: [
                  if (onBack != null)
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
                      onPressed: onBack,
                    )
                  else
                    const SizedBox(width: 12),
                  const Text(
                    "More",
                    style: TextStyle(color: Color(0xFF36251D), fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.support_agent_rounded,
                    title: "AI Receptionist Inbox",
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => AIReceptionistInboxScreen(appState: appState)));
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.person_outline,
                    title: "My Profile",
                    onTap: () => _showMyProfileSheet(context),
                  ),
                  _buildMenuItem(
                    icon: Icons.notifications_none_rounded,
                    title: "Notifications",
                    onTap: () => _showNotificationsSheet(context),
                  ),
                  _buildMenuItem(
                    icon: Icons.help_outline_rounded,
                    title: "Help & Support",
                    onTap: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpSupportScreen()));
                    },
                  ),
                  _buildMenuItem(
                    icon: Icons.info_outline_rounded,
                    title: "About RUVEXI",
                    onTap: () => _showAboutSheet(context),
                  ),
                  const SizedBox(height: 24),

                  // Red Log Out Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        await appState.logout();
                        if (!context.mounted) return;
                        Navigator.of(context).pushAndRemoveUntil(
                          MaterialPageRoute(builder: (_) => LoginScreen(appState: appState)),
                          (route) => false,
                        );
                      },
                      icon: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444), size: 18),
                      label: const Text(
                        "Log Out",
                        style: TextStyle(color: Color(0xFFEF4444), fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: const Color(0xFFEF4444).withOpacity(0.45)),
                        backgroundColor: const Color(0xFFEFE2D1),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Color(0xFF756257), size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(title, style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w500)),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
          ],
        ),
      ),
    );
  }
}


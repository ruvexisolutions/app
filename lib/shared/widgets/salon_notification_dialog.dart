import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

void showSalonNotificationModal(BuildContext context, RuvexiAppState appState) {
  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFFEFE2D1),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setModalState) {
        final lowStockItems = appState.inventory.where((i) => i.isLowStock).toList();
        final upcomingAppts = appState.branchAppointments.where((a) => a.status != 'Cancelled').take(4).toList();
        final clockedInStaff = appState.branchStaff.where((s) => s.isClockedIn).toList();

        return Container(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Drag handle
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Color(0xFF9A8678),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title Row with Sync button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: const Color(0xFF36251D).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.notifications_active_rounded, color: Color(0xFF36251D), size: 18),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        "Salon Operations Hub",
                        style: TextStyle(
                          color: Color(0xFF36251D),
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF36251D),
                      side: const BorderSide(color: Color(0xFF36251D), width: 1),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: appState.isSyncing
                        ? const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF36251D)),
                          )
                        : const Icon(Icons.sync_rounded, size: 14),
                    label: Text(
                      appState.isSyncing ? "Syncing..." : "Sync Live",
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    onPressed: appState.isSyncing
                        ? null
                        : () async {
                            setModalState(() {});
                            await appState.syncWorkspace();
                            if (ctx.mounted) {
                              setModalState(() {});
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text("Workspace synced with cloud backend!"),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            }
                          },
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // System Status Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFE2D1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF36251D).withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Color(0xFF36251D),
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "${appState.salonName} • ${appState.activeBranchName.isNotEmpty ? appState.activeBranchName : 'Active Center'}",
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "${clockedInStaff.length} Stylists Clocked In • ${appState.todayAppointmentsCount} Appointments Scheduled",
                            style: TextStyle(color: Color(0xFF36251D).withOpacity(0.65), fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Low Stock Warning Section
              if (lowStockItems.isNotEmpty) ...[
                const Text(
                  "RUNNING OUT OF STOCK (<30%)",
                  style: TextStyle(
                    color: Color(0xFFB91C1C),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 8),
                ...lowStockItems.take(6).map(
                  (item) => Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFE2D1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFB91C1C).withOpacity(0.35)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            "${item.name} is running out of stock",
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "${item.stockPercentage}% left (${item.stock} ${item.unit})",
                          style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
                if (lowStockItems.length > 6)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      "+ ${lowStockItems.length - 6} more salon product${lowStockItems.length - 6 == 1 ? '' : 's'} below 30%",
                      style: const TextStyle(color: Color(0xFF756257), fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                const SizedBox(height: 10),
              ],

              // Upcoming Client Appointments
              const Text(
                "RECENT APPOINTMENTS",
                style: TextStyle(
                  color: Color(0xFF9A8678),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              if (upcomingAppts.isEmpty)
                Text(
                  "No upcoming bookings right now.",
                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.4), fontSize: 12),
                )
              else
                ...upcomingAppts.map(
                  (appt) => Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFE2D1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Color(0xFF36251D).withOpacity(0.06)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appt.customerName,
                                style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold),
                              ),
                              Text(
                                "${appt.serviceName} • With ${appt.staffName}",
                                style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF36251D).withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            appt.status,
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 10.5, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}


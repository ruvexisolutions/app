import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/features/appointments/screens/appointment_details_screen.dart';
import 'package:ruvexi_mobile/features/appointments/screens/new_appointment_screen.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';
import 'package:ruvexi_mobile/shared/widgets/branch_switcher_sheet.dart';

class AppointmentsCalendarScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const AppointmentsCalendarScreen({super.key, required this.appState});

  @override
  State<AppointmentsCalendarScreen> createState() => _AppointmentsCalendarScreenState();
}

class _AppointmentsCalendarScreenState extends State<AppointmentsCalendarScreen> {
  int _selectedFilterTab = 0; // 0: Today, 1: Upcoming, 2: Completed
  int _selectedDayIndex = 0;
  bool _filterByDay = false;
  DateTime? _customSelectedDate;
  late final List<Map<String, String>> _days;
  late final List<DateTime> _dayDates;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _dayDates = List.generate(7, (idx) => now.add(Duration(days: idx)));
    _days = List.generate(7, (idx) {
      final d = _dayDates[idx];
      final dayName = DateFormat('E').format(d);
      final dateStr = idx == 0 ? DateFormat('dd MMM').format(d) : DateFormat('dd').format(d);
      return {"day": dayName, "date": dateStr};
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5ECE0),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top App Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  if (Navigator.canPop(context)) ...[
                    IconButton(
                      icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Text(
                            "RUVEXI",
                            style: TextStyle(
                              color: Color(0xFF36251D),
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 2.0,
                            ),
                          ),
                          Container(
                            width: 3.5,
                            height: 7,
                            margin: const EdgeInsets.only(left: 2, bottom: 8),
                            decoration: BoxDecoration(
                              color: const Color(0xFF36251D),
                              borderRadius: BorderRadius.circular(1),
                            ),
                          ),
                        ],
                      ),
                      const Text(
                        "SOLUTIONS",
                        style: TextStyle(
                          color: Color(0xFF756257),
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 3.5,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Salon selector
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8D8C4),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Color(0xFF36251D).withOpacity(0.1)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.storefront_rounded, size: 12, color: Color(0xFF36251D)),
                        const SizedBox(width: 6),
                        Text(
                          widget.appState.salonName,
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.check_circle_rounded, size: 12, color: Color(0xFF36251D)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Bell notification
                  IconButton(
                    icon: const Icon(Icons.notifications_outlined, color: Color(0xFF36251D), size: 22),
                    tooltip: "Salon Alerts",
                    onPressed: () => showSalonNotificationModal(context, widget.appState),
                  ),
                ],
              ),
            ),

            // Title + Branch Pill
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Appointments",
                    style: TextStyle(
                      color: Color(0xFF36251D),
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.3,
                    ),
                  ),
                  ListenableBuilder(
                    listenable: widget.appState,
                    builder: (context, _) => widget.appState.branches.isNotEmpty
                        ? BranchTopDropdownPill(appState: widget.appState)
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),

            // Tab Filters: Today, Upcoming, Completed
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _buildTabPill(0, "Today"),
                  const SizedBox(width: 8),
                  _buildTabPill(1, "Upcoming"),
                  const SizedBox(width: 8),
                  _buildTabPill(2, "Completed"),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Date selector row
            SizedBox(
              height: 60,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _days.length + 1,
                itemBuilder: (context, index) {
                  if (index == _days.length) {
                    return Container(
                      width: 52,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                      ),
                      child: IconButton(
                        icon: const Icon(Icons.calendar_month_outlined, color: Color(0xFF756257), size: 20),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _customSelectedDate ?? DateTime.now(),
                            firstDate: DateTime(2025),
                            lastDate: DateTime(2030),
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              _customSelectedDate = picked;
                              _filterByDay = true;
                            });
                          }
                        },
                      ),
                    );
                  }

                  final item = _days[index];
                  final isSelected = _filterByDay && _customSelectedDate == null && _selectedDayIndex == index;

                  return GestureDetector(
                    onTap: () => setState(() {
                      if (_filterByDay && _selectedDayIndex == index && _customSelectedDate == null) {
                        _filterByDay = false;
                      } else {
                        _selectedDayIndex = index;
                        _customSelectedDate = null;
                        _filterByDay = true;
                      }
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFEFE2D1) : const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF36251D).withOpacity(0.4) : Color(0xFF36251D).withOpacity(0.08),
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            item["day"]!,
                            style: TextStyle(
                              color: isSelected ? const Color(0xFF36251D) : Color(0xFF756257),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            item["date"]!,
                            style: TextStyle(
                              color: isSelected ? Color(0xFF36251D) : Color(0xFF756257),
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Appointments List
            Expanded(
              child: ListenableBuilder(
                listenable: widget.appState,
                builder: (context, _) {
                  final targetDay = _customSelectedDate ?? _dayDates[_selectedDayIndex];
                  final list = widget.appState.branchAppointments.where((a) {
                    if (_filterByDay) {
                      final sameDay = a.time.year == targetDay.year &&
                          a.time.month == targetDay.month &&
                          a.time.day == targetDay.day;
                      if (!sameDay) return false;
                    }
                    if (_selectedFilterTab == 0) return a.status != "Completed" && a.status != "Cancelled";
                    if (_selectedFilterTab == 1) return a.status == "Upcoming" || a.status == "Confirmed";
                    if (_selectedFilterTab == 2) return a.status == "Completed";
                    return true;
                  }).toList();

                  if (list.isEmpty) {
                    return Center(
                      child: Text(
                        "No appointments in this view",
                        style: TextStyle(color: Color(0xFF36251D).withOpacity(0.4), fontSize: 14),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final appt = list[index];
                      return _buildAppointmentCard(appt);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF36251D),
        elevation: 4,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => NewAppointmentScreen(appState: widget.appState),
            ),
          );
        },
        child: const Icon(Icons.add, color: Color(0xFFF5ECE0), size: 28),
      ),
    );
  }

  Widget _buildTabPill(int index, String label) {
    final isSelected = _selectedFilterTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilterTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF36251D) : const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.transparent : Color(0xFF36251D).withOpacity(0.08),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Color(0xFFF5ECE0) : Color(0xFF756257),
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildAppointmentCard(Appointment appt) {
    final timeStr = "${appt.time.hour.toString().padLeft(2, '0')}:${appt.time.minute.toString().padLeft(2, '0')} ${appt.time.hour >= 12 ? 'PM' : 'AM'}";
    final initials = appt.customerName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join();

    Color pillBg = const Color(0xFFEFE2D1);
    Color pillText = const Color(0xFF38BDF8);
    if (appt.status == "In Service") {
      pillBg = const Color(0xFFEFE2D1);
      pillText = const Color(0xFF36251D);
    } else if (appt.status == "Confirmed") {
      pillBg = const Color(0xFFEFE2D1);
      pillText = const Color(0xFF60A5FA);
    } else if (appt.status == "Upcoming") {
      pillBg = const Color(0xFF332306);
      pillText = const Color(0xFFFBBF24);
    }

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AppointmentDetailsScreen(
              appState: widget.appState,
              appointment: appt,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
        ),
        child: Row(
          children: [
            // Left green indicator line
            Container(
              width: 3,
              height: 38,
              decoration: BoxDecoration(
                color: const Color(0xFF36251D),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),

            // Time
            Text(
              timeStr,
              style: const TextStyle(
                color: Color(0xFF36251D),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 14),

            // Avatar circle
            CircleAvatar(
              radius: 17,
              backgroundColor: const Color(0xFF2B2538),
              child: Text(
                initials,
                style: const TextStyle(
                  color: Color(0xFFD8B4FE),
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Name + service
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appt.customerName,
                    style: const TextStyle(
                      color: Color(0xFF36251D),
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    appt.serviceName,
                    style: TextStyle(
                      color: Color(0xFF36251D).withOpacity(0.55),
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Status Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                appt.status,
                style: TextStyle(
                  color: pillText,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

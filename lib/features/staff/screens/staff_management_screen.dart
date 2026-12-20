import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/features/staff/screens/staff_profile_screen.dart';
import 'package:ruvexi_mobile/features/staff/screens/staff_payroll_screen.dart';
import 'package:ruvexi_mobile/features/staff/widgets/edit_staff_dialog.dart';
import 'package:ruvexi_mobile/features/staff/widgets/invite_receptionist_sheet.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';

class StaffManagementScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const StaffManagementScreen({super.key, required this.appState});

  @override
  State<StaffManagementScreen> createState() => _StaffManagementScreenState();
}

class _StaffManagementScreenState extends State<StaffManagementScreen> {
  int _selectedTab = 0; // 0: All Staff, 1: Attendance

  @override
  void initState() {
    super.initState();
    if (widget.appState.canSwitchRoles) {
      widget.appState.refreshStaffPresence();
    }
  }

  Widget _buildPresenceBadge(StaffMember member) {
    final bool out = member.outOfBounds;
    final bool lost = member.signalLost;
    final bool online = member.isOnline;

    final Color bg;
    final Color fg;
    final String label;
    if (out) {
      bg = const Color(0xFF9E3F35).withValues(alpha: 0.14);
      fg = const Color(0xFF9E3F35);
      final left = member.leftGeofenceLabel.isNotEmpty ? " • Left ${member.leftGeofenceLabel}" : "";
      final dist = member.lastDistanceMeters != null ? " (${member.lastDistanceMeters!.round()}m)" : "";
      label = "Offline$left$dist";
    } else if (lost) {
      bg = const Color(0xFFA97843).withValues(alpha: 0.16);
      fg = const Color(0xFFA97843);
      label = "Offline • No GPS";
    } else if (online) {
      bg = const Color(0xFF526B55).withValues(alpha: 0.16);
      fg = const Color(0xFF526B55);
      final dist = member.lastDistanceMeters != null ? " • ${member.lastDistanceMeters!.round()}m" : "";
      label = "Online$dist";
    } else {
      bg = const Color(0xFFD9C8B3);
      fg = const Color(0xFF756257);
      label = "Offline";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 6, height: 6, decoration: BoxDecoration(color: fg, shape: BoxShape.circle)),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 10, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddStaffDialog() {
    showDialog(
      context: context,
      builder: (_) => _AddStaffDialog(appState: widget.appState),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5ECE0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5ECE0),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Staff",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.payments_outlined, color: Color(0xFF36251D), size: 20),
            tooltip: "Staff Roll & Payroll",
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => StaffPayrollScreen(appState: widget.appState)),
            ),
          ),
          if (widget.appState.canSwitchRoles)
            IconButton(
              icon: const Icon(Icons.person_add_alt_1_outlined, color: Color(0xFF36251D), size: 20),
              tooltip: "Invite Staff / Front Desk",
              onPressed: () => showInviteReceptionistSheet(context, widget.appState),
            ),
          IconButton(
            icon: const Icon(Icons.sync_rounded, color: Color(0xFF36251D), size: 20),
            tooltip: "Sync Staff",
            onPressed: () {
              widget.appState.syncWorkspace();
              if (widget.appState.canSwitchRoles) {
                widget.appState.refreshStaffPresence();
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Color(0xFF756257), size: 20),
            tooltip: "Staff Attendance Alerts",
            onPressed: () => showSalonNotificationModal(context, widget.appState),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.appState,
        builder: (context, _) {
          final visibleStaff = widget.appState.branchStaff;
          return Column(
            children: [
              // Tabs: All Staff, Attendance, Payroll
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    _buildTab(0, "All Staff (${visibleStaff.length})"),
                    const SizedBox(width: 8),
                    _buildTab(1, "Attendance"),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => StaffPayrollScreen(appState: widget.appState)),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8D8C4),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: const Color(0xFF36251D).withOpacity(0.25)),
                        ),
                        child: const Text(
                          "Payroll Roll",
                          style: TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Out-of-bounds alerts banner for Owners
              if (widget.appState.canSwitchRoles)
                Builder(builder: (_) {
                  final exitEvents = widget.appState.staffPresenceEvents
                      .where((e) => (e['eventType'] ?? e['event_type'] ?? '').toString() == 'out_of_bounds')
                      .take(3)
                      .toList();
                  if (exitEvents.isEmpty && !visibleStaff.any((s) => s.outOfBounds)) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF9E3F35).withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF9E3F35).withValues(alpha: 0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_off_outlined, color: Color(0xFF9E3F35), size: 16),
                            const SizedBox(width: 6),
                            Text(
                              "Out-of-Bounds Alerts (${visibleStaff.where((s) => s.outOfBounds).length} currently outside)",
                              style: const TextStyle(color: Color(0xFF9E3F35), fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        if (exitEvents.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          ...exitEvents.map((ev) {
                            final nm = (ev['staffName'] ?? 'Staff').toString();
                            final at = (ev['eventTimeLabel'] ?? ev['createdAt'] ?? '').toString();
                            final dist = ev['distanceMeters'] is num ? "${(ev['distanceMeters'] as num).round()}m" : "";
                            return Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Text(
                                "• $nm went outside salon radius at $at${dist.isNotEmpty ? ' ($dist)' : ''}",
                                style: const TextStyle(color: Color(0xFF36251D), fontSize: 11.5),
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  );
                }),

              // Staff List
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
                  itemCount: visibleStaff.length,
                  itemBuilder: (context, index) {
                    final member = visibleStaff[index];
                    return _selectedTab == 0 ? _buildStaffTile(member) : _buildAttendanceTile(member);
                  },
                ),
              ),
            ],
          );
        },
      ),
      bottomSheet: widget.appState.canSwitchRoles
          ? Container(
              color: const Color(0xFFF5ECE0),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: () => showInviteReceptionistSheet(context, widget.appState),
                        icon: const Icon(Icons.person_add_alt_1_outlined, color: Color(0xFF36251D), size: 18),
                        label: const Text(
                          "Invite Staff / Front Desk",
                          style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: const Color(0xFF36251D).withOpacity(0.4)),
                          backgroundColor: const Color(0xFF36251D).withOpacity(0.08),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _showAddStaffDialog,
                        icon: const Icon(Icons.add, color: Color(0xFFF5ECE0), size: 20),
                        label: const Text(
                          "Add Staff",
                          style: TextStyle(color: Color(0xFFF5ECE0), fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF36251D),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            )
          : null,
    );
  }

  Widget _buildTab(int index, String label) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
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

  Widget _buildAttendanceTile(StaffMember member) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8D8C4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: member.isClockedIn ? const Color(0xFF36251D).withOpacity(0.3) : Color(0xFF36251D).withOpacity(0.08),
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: member.isOnline ? const Color(0xFFEFE2D1) : const Color(0xFFD9C8B3),
                      child: Text(
                        member.name.isNotEmpty ? member.name.substring(0, 1) : "S",
                        style: TextStyle(
                          color: member.isOnline ? const Color(0xFF526B55) : const Color(0xFF756257),
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            member.name,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 14.5, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            member.role,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          _buildPresenceBadge(member),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: member.isClockedIn ? Colors.redAccent.withOpacity(0.18) : const Color(0xFF36251D),
                  foregroundColor: member.isClockedIn ? Colors.redAccent : const Color(0xFFF5ECE0),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => widget.appState.toggleStaffClockIn(member.id),
                child: Text(
                  member.isClockedIn ? "Clock Out" : "Clock In",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFE8D8C4),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Check-In Time", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.45), fontSize: 10.5)),
                    const SizedBox(height: 2),
                    Text(member.checkInTime, style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Services Today", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.45), fontSize: 10.5)),
                    const SizedBox(height: 2),
                    Text("${member.servicesCount}", style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("Sales Revenue", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.45), fontSize: 10.5)),
                    const SizedBox(height: 2),
                    Text("₹${member.serviceRevenue.toInt()}", style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStaffTile(StaffMember member) {
    final initial = member.name.trim().isNotEmpty ? member.name.trim().substring(0, 1).toUpperCase() : "S";
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => StaffProfileScreen(
              appState: widget.appState,
              staffMember: member,
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF36251D).withOpacity(0.08)),
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: const Color(0xFFEFE2D1),
              child: Text(
                initial,
                style: const TextStyle(
                  color: Color(0xFF36251D),
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          member.name,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF36251D),
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Flexible(child: _buildPresenceBadge(member)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _selectedTab == 0
                        ? member.role
                        : (member.isClockedIn ? "Clocked in • ${member.checkInTime}" : "Clocked Out"),
                    style: TextStyle(
                      color: const Color(0xFF36251D).withOpacity(0.65),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.phone_outlined, size: 12, color: const Color(0xFF36251D).withOpacity(0.55)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          member.phone.isNotEmpty ? member.phone : "No mobile",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(Icons.email_outlined, size: 12, color: const Color(0xFF36251D).withOpacity(0.55)),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          member.email.isNotEmpty ? member.email : "No email",
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 11.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5ECE0),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFF36251D).withOpacity(0.12)),
                        ),
                        child: Text(
                          "${member.assignedServicesCount > 0 ? member.assignedServicesCount : member.servicesCount} services • ₹${member.serviceRevenue.toInt()}",
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 10.5, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: Color(0xFF36251D), size: 19),
              tooltip: "Edit Staff",
              onPressed: () => showEditStaffDialog(context, widget.appState, member),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
          ],
        ),
      ),
    );
  }
}

class _AddStaffDialog extends StatefulWidget {
  final RuvexiAppState appState;

  const _AddStaffDialog({required this.appState});

  @override
  State<_AddStaffDialog> createState() => _AddStaffDialogState();
}

class _AddStaffDialogState extends State<_AddStaffDialog> {
  final _nameCtrl = TextEditingController();
  final _roleCtrl = TextEditingController(text: "Stylist");
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _commCtrl = TextEditingController(text: "15");
  final _baseSalaryCtrl = TextEditingController(text: "0");
  final _payoutUpiCtrl = TextEditingController();
  String _systemRole = "SALON_STAFF";
  String _salaryType = "base_plus_commission";
  bool _isSaving = false;
  String? _errorMsg;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _roleCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _commCtrl.dispose();
    _baseSalaryCtrl.dispose();
    _payoutUpiCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim().toLowerCase();
    if (name.isEmpty) {
      setState(() => _errorMsg = "Staff name is required.");
      return;
    }
    if (email.isNotEmpty && (!email.contains('@') || !email.contains('.'))) {
      setState(() => _errorMsg = "Enter a valid email address.");
      return;
    }
    final pct = double.tryParse(_commCtrl.text.trim()) ?? 15.0;
    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });
    final newMember = StaffMember(
      id: "st_${DateTime.now().millisecondsSinceEpoch}",
      name: name,
      role: _roleCtrl.text.trim().isNotEmpty ? _roleCtrl.text.trim() : "Stylist",
      phone: _phoneCtrl.text.trim(),
      email: email,
      commissionRate: (pct.clamp(0.0, 100.0)) / 100.0,
      branchId: widget.appState.activeBranch?.id ?? "",
      isActive: true,
      isClockedIn: true,
      checkInTime: "--",
      systemRole: _systemRole,
      salaryType: _salaryType,
      baseSalary: double.tryParse(_baseSalaryCtrl.text.trim()) ?? 0.0,
      payoutUpi: _payoutUpiCtrl.text.trim(),
    );
    final ok = await widget.appState.addStaff(newMember);
    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${newMember.name} added to staff roster")),
      );
    } else {
      setState(() {
        _isSaving = false;
        _errorMsg = widget.appState.lastSyncError?.replaceFirst('Exception: ', '') ??
            "Could not add staff member. Please check connection and try again.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: const Color(0xFFE8D8C4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF36251D), width: 1),
      ),
      title: const Text(
        "Add Staff Member",
        style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_errorMsg != null) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
                ),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Staff Name *",
                labelStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.6)),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _roleCtrl,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Role / Speciality",
                labelStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.6)),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Mobile Number",
                labelStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.6)),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Email Address (Optional)",
                labelStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.6)),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _commCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Commission Rate (%)",
                labelStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.6)),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _systemRole,
              dropdownColor: const Color(0xFFE8D8C4),
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
              decoration: InputDecoration(
                labelText: "App Access Role",
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
              items: const [
                DropdownMenuItem(value: "SALON_STAFF", child: Text("Stylist / Staff")),
                DropdownMenuItem(value: "SALON_RECEPTIONIST", child: Text("Front Desk / Receptionist")),
              ],
              onChanged: (val) => setState(() => _systemRole = val ?? "SALON_STAFF"),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _salaryType,
              dropdownColor: const Color(0xFFE8D8C4),
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
              decoration: InputDecoration(
                labelText: "Salary Structure",
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
              items: const [
                DropdownMenuItem(value: "base_plus_commission", child: Text("Base Salary + Commission")),
                DropdownMenuItem(value: "fixed_salary", child: Text("Fixed Salary Only")),
                DropdownMenuItem(value: "commission_only", child: Text("Commission Only")),
              ],
              onChanged: (val) => setState(() => _salaryType = val ?? "base_plus_commission"),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _baseSalaryCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Color(0xFF36251D)),
                    decoration: InputDecoration(
                      labelText: "Base Salary (₹)",
                      filled: true,
                      fillColor: const Color(0xFFF5ECE0),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _payoutUpiCtrl,
                    style: const TextStyle(color: Color(0xFF36251D)),
                    decoration: InputDecoration(
                      labelText: "Payout UPI",
                      filled: true,
                      fillColor: const Color(0xFFF5ECE0),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text("Cancel", style: TextStyle(color: Color(0xFF9A8678))),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)),
                )
              : const Text("Save Staff", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
}


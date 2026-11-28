import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

class StaffProfileScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final StaffMember staffMember;

  const StaffProfileScreen({
    super.key,
    required this.appState,
    required this.staffMember,
  });

  @override
  State<StaffProfileScreen> createState() => _StaffProfileScreenState();
}

class _StaffProfileScreenState extends State<StaffProfileScreen> {
  int _selectedTabIndex = 0; // 0: Overview, 1: Attendance, 2: Commission
  late StaffMember _staff;

  @override
  void initState() {
    super.initState();
    _staff = widget.staffMember;
  }

  void _showActionToast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF141815),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFF22C55E)),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _callStaff() async {
    final cleanNum = _staff.phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleanNum.isEmpty) {
      _showActionToast("No phone number saved for ${_staff.name}");
      return;
    }
    final uri = Uri.parse("tel:$cleanNum");
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      _showActionToast("Unable to open dialpad");
    }
  }

  Future<void> _messageStaffWhatsApp() async {
    final digits = _staff.phone.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      _showActionToast("No phone number saved for ${_staff.name}");
      return;
    }
    final waPhone = digits.length == 10 ? "91$digits" : digits;
    final msg = Uri.encodeComponent("Hi ${_staff.name}, ");
    final uri = Uri.parse("https://wa.me/$waPhone?text=$msg");
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      _showActionToast("Unable to open WhatsApp");
    }
  }

  void _showEditStaffDialog() {
    final nameCtrl = TextEditingController(text: _staff.name);
    final phoneCtrl = TextEditingController(text: _staff.phone);
    final roles = ["Stylist", "Senior Stylist", "Colorist", "Barber", "Therapist", "Receptionist", "Manager"];
    String selectedRole = roles.contains(_staff.role) ? _staff.role : "Stylist";
    String selectedBranchId = _staff.branchId.isNotEmpty
        ? _staff.branchId
        : (widget.appState.activeBranch?.id ?? "");
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          backgroundColor: const Color(0xFF101311),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF22C55E), width: 1),
          ),
          title: const Text("Edit Staff Member", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Name *",
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFF141815),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: "Phone",
                    labelStyle: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFF141815),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                Text("Role", style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: roles.map((r) {
                    final isSel = selectedRole == r;
                    return GestureDetector(
                      onTap: () => setDlgState(() => selectedRole = r),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFF1B3822) : const Color(0xFF141815),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isSel ? const Color(0xFF22C55E) : Colors.transparent),
                        ),
                        child: Text(
                          r,
                          style: TextStyle(
                            color: isSel ? const Color(0xFF22C55E) : Colors.white60,
                            fontSize: 11,
                            fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                if (widget.appState.branches.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text("Branch", style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12)),
                  const SizedBox(height: 6),
                  DropdownButtonFormField<String>(
                    value: widget.appState.branches.any((b) => b.id == selectedBranchId)
                        ? selectedBranchId
                        : widget.appState.branches.first.id,
                    dropdownColor: const Color(0xFF141815),
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: const Color(0xFF141815),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                    items: widget.appState.branches
                        .map((b) => DropdownMenuItem(value: b.id, child: Text(b.name)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setDlgState(() => selectedBranchId = val);
                    },
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF22C55E)),
              onPressed: isSaving
                  ? null
                  : () async {
                      final newName = nameCtrl.text.trim();
                      if (newName.isEmpty) return;
                      setDlgState(() => isSaving = true);
                      try {
                        await widget.appState.updateStaff(
                          _staff.id,
                          name: newName,
                          role: selectedRole,
                          phone: phoneCtrl.text.trim(),
                          branchId: selectedBranchId,
                        );
                        if (!mounted) return;
                        final refreshed = widget.appState.staff.firstWhere(
                          (s) => s.id == _staff.id,
                          orElse: () => _staff,
                        );
                        setState(() => _staff = refreshed);
                        Navigator.pop(ctx);
                        _showActionToast("Updated ${refreshed.name}");
                      } catch (e) {
                        setDlgState(() => isSaving = false);
                        _showActionToast("Failed to update staff: $e");
                      }
                    },
              child: isSaving
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : const Text("Save", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteStaff() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF101311),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
        ),
        title: const Text("Delete Staff Member", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        content: Text(
          "Remove ${_staff.name} from staff? This action cannot be undone.",
          style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel", style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await widget.appState.deleteStaff(_staff.id);
                if (!mounted) return;
                Navigator.pop(context);
              } catch (e) {
                _showActionToast("Failed to delete staff: $e");
              }
            },
            child: const Text("Delete", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060706),
      appBar: AppBar(
        backgroundColor: const Color(0xFF060706),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Staff Profile",
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: Color(0xFF22C55E), size: 20),
            tooltip: "Edit Staff",
            onPressed: _showEditStaffDialog,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
            tooltip: "Delete Staff",
            onPressed: _confirmDeleteStaff,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          children: [
            // Avatar
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: const Color(0xFF1E2822),
                    child: Text(
                      _staff.name.substring(0, 1),
                      style: const TextStyle(color: Color(0xFF22C55E), fontSize: 32, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFF22C55E),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, size: 12, color: Colors.black),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Name & Role
            Text(
              _staff.name,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              _staff.role,
              style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 13),
            ),
            const SizedBox(height: 8),

            // Active Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF122C1A),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF22C55E).withOpacity(0.3)),
              ),
              child: const Text(
                "Active",
                style: TextStyle(color: Color(0xFF22C55E), fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons: Call, Message
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionCircle(Icons.phone_outlined, "Call", _callStaff),
                const SizedBox(width: 32),
                _buildActionCircle(Icons.chat_bubble_outline, "Message", _messageStaffWhatsApp),
              ],
            ),
            const SizedBox(height: 24),

            // Tabs: Overview, Attendance
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF101311),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withOpacity(0.08)),
              ),
              child: Row(
                children: [
                  _buildTabSegment(0, "Overview"),
                  _buildTabSegment(1, "Attendance"),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tab Content
            if (_selectedTabIndex == 0) _buildOverviewTab(),
            if (_selectedTabIndex == 1) _buildAttendanceTab(),
          ],
        ),
      ),
    );
  }

  Widget _buildActionCircle(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF141815),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Icon(icon, color: Colors.white70, size: 18),
          ),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 11)),
        ],
      ),
    );
  }

  Widget _buildTabSegment(int index, String label) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF22C55E) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Colors.black : Colors.white70,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getTodayWorkLog() {
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final staffKey = _staff.name.trim().toLowerCase();
    final List<Map<String, dynamic>> work = [];

    for (final inv in widget.appState.branchInvoices) {
      final rawDate = (inv['paidAt'] ?? inv['createdAt'] ?? inv['date'] ?? '').toString();
      final isToday = rawDate.startsWith(todayStr) || rawDate.toLowerCase().contains('today');
      if (!isToday) continue;

      final invStaff = (inv['staffName'] ?? inv['staff_name'] ?? '').toString().trim().toLowerCase();
      final custName = (inv['customerName'] ?? inv['customer_name'] ?? 'Guest').toString();
      final items = (inv['items'] as List?) ?? const [];

      for (final rawItem in items) {
        if (rawItem is! Map) continue;
        final itemStaff = (rawItem['staffName'] ?? '').toString().trim().toLowerCase();
        final matches = (itemStaff.isNotEmpty && itemStaff == staffKey) ||
            (itemStaff.isEmpty && invStaff == staffKey);
        if (!matches) continue;
        final qty = (rawItem['quantity'] is num) ? (rawItem['quantity'] as num).toInt() : 1;
        final price = (rawItem['price'] is num) ? (rawItem['price'] as num).toDouble() : 0.0;
        work.add({
          'customer': custName,
          'service': qty > 1 ? "${rawItem['name']} × $qty" : "${rawItem['name'] ?? 'Service'}",
          'amount': price * qty,
        });
      }
    }
    return work;
  }

  Widget _buildOverviewTab() {
    final todayWork = _getTodayWorkLog();
    final liveTodayServices = todayWork.length > _staff.assignedServicesCount
        ? todayWork.length
        : (_staff.servicesCount > _staff.assignedServicesCount ? _staff.servicesCount : _staff.assignedServicesCount);
    final workRev = todayWork.fold<double>(0.0, (s, w) => s + ((w['amount'] as num?)?.toDouble() ?? 0.0));
    final liveTodayRevenue = workRev > _staff.serviceRevenue ? workRev : _staff.serviceRevenue;

    return Column(
      children: [
        // 2 Metric cards top
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF101311),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.calendar_month_outlined, color: Color(0xFF22C55E), size: 20),
                    const SizedBox(height: 12),
                    Text(
                      "$liveTodayServices",
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Services Done",
                      style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF101311),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("₹", style: TextStyle(color: Color(0xFF22C55E), fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Text(
                      "₹${liveTodayRevenue.toInt()}",
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Today's Revenue",
                      style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF101311),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Today's Work Done", style: TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.bold)),
                  Text("${todayWork.length} entries", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 11)),
                ],
              ),
              const SizedBox(height: 8),
              if (todayWork.isEmpty)
                Text("No completed bills recorded for ${_staff.name} today yet.", style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12))
              else
                ...todayWork.map((w) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text("${w['customer']} • ${w['service']}", style: const TextStyle(color: Colors.white70, fontSize: 12)),
                      ),
                      Text("₹${(w['amount'] as num).toInt()}", style: const TextStyle(color: Color(0xFF22C55E), fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2 Metric cards bottom
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF101311),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.access_time_rounded, color: Color(0xFF22C55E), size: 20),
                    const SizedBox(height: 12),
                    Text(
                      _staff.isClockedIn ? _staff.checkInTime : "Off",
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Shift Status",
                      style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF101311),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFF22C55E), size: 20),
                    const SizedBox(height: 12),
                    Text(
                      "${_staff.rating}",
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Avg. Rating",
                      style: TextStyle(color: Colors.white.withOpacity(0.55), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Assigned Services Tile
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF101311),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Row(
            children: [
              const Icon(Icons.content_cut, color: Color(0xFF22C55E), size: 20),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  "Assigned Services",
                  style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                "${_staff.assignedServicesCount} Services",
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: Colors.white38, size: 18),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAttendanceTab() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF101311),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Today's Shift Clock", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF122C1A),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_staff.isClockedIn ? "Clocked In • ${_staff.checkInTime}" : "Not Clocked In",
                  style: const TextStyle(color: Color(0xFF22C55E), fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text("Monthly Attendance: 26 / 26 Working Days (100% On-Time Record)",
            style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _staff.isClockedIn = !_staff.isClockedIn;
                _staff.checkInTime = _staff.isClockedIn ? "09:30 AM" : "--";
              });
              _showActionToast(_staff.isClockedIn ? "Clocked In successfully" : "Clocked Out successfully");
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _staff.isClockedIn ? Colors.redAccent.withOpacity(0.2) : const Color(0xFF22C55E),
              foregroundColor: _staff.isClockedIn ? Colors.redAccent : Colors.black,
            ),
            child: Text(_staff.isClockedIn ? "Clock Out Staff" : "Clock In Staff"),
          ),
        ],
      ),
    );
  }

}


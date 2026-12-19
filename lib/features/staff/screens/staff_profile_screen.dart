import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/staff/widgets/edit_staff_dialog.dart';
import 'package:ruvexi_mobile/features/staff/screens/staff_payroll_screen.dart';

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
        content: Text(msg, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFE8D8C4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: Color(0xFF36251D)),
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

  StaffMember _resolveLiveStaff() {
    final resolvedId = widget.appState.resolveStaffId(_staff.id);
    final idx = widget.appState.staff.indexWhere(
      (s) => s.id == _staff.id || s.id == resolvedId,
    );
    if (idx >= 0) {
      _staff = widget.appState.staff[idx];
    }
    return _staff;
  }

  Future<void> _openEditStaffDialog() async {
    final updated = await showEditStaffDialog(context, widget.appState, _resolveLiveStaff());
    if (updated != null && mounted) {
      setState(() => _staff = updated);
      _showActionToast("Updated ${updated.name}");
    }
  }

  void _confirmDeleteStaff() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFE8D8C4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.redAccent.withOpacity(0.5)),
        ),
        title: const Text("Delete Staff Member", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
        content: Text(
          "Remove ${_staff.name} from staff? This action cannot be undone.",
          style: TextStyle(color: Color(0xFF36251D).withOpacity(0.7), fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel", style: TextStyle(color: Color(0xFF9A8678))),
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
            child: const Text("Delete", style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        _resolveLiveStaff();
        final initial = _staff.name.trim().isNotEmpty
            ? _staff.name.trim().substring(0, 1).toUpperCase()
            : "S";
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
          "Staff Profile",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (widget.appState.canSwitchRoles) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: Color(0xFF36251D), size: 20),
              tooltip: "Edit Staff",
              onPressed: _openEditStaffDialog,
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
              tooltip: "Delete Staff",
              onPressed: _confirmDeleteStaff,
            ),
          ],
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
                    backgroundColor: const Color(0xFFEFE2D1),
                    child: Text(
                      initial,
                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 32, fontWeight: FontWeight.bold),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Color(0xFF36251D),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.check, size: 12, color: Color(0xFFF5ECE0)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Name & Role
            Text(
              _staff.name,
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              _staff.role,
              style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
            ),
            const SizedBox(height: 8),

            // Active Badge & Commission
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE2D1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF36251D).withOpacity(0.3)),
              ),
              child: Text(
                "Active • ${(_staff.commissionRate * 100).toStringAsFixed((_staff.commissionRate * 100) % 1 == 0 ? 0 : 1)}% Commission",
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.center,
              children: [
                if (_staff.baseSalary > 0 || _staff.salaryType != 'commission_only')
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8D8C4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD9C8B3)),
                    ),
                    child: Text(
                      "Base: ₹${_staff.baseSalary.toStringAsFixed(0)}/${_staff.payCycle == 'weekly' ? 'wk' : 'mo'}",
                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                if (_staff.systemRole.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8D8C4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD9C8B3)),
                    ),
                    child: Text(
                      _staff.systemRole,
                      style: const TextStyle(color: Color(0xFF756257), fontSize: 10.5, fontWeight: FontWeight.bold),
                    ),
                  ),
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => StaffPayrollScreen(appState: widget.appState)),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF36251D),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      "Payroll & Payslip",
                      style: TextStyle(color: Color(0xFFF2E7D5), fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Contact Details (Mobile & Email)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Icon(Icons.phone_outlined, size: 16, color: Color(0xFF36251D)),
                      const SizedBox(width: 10),
                      Text(
                        "Mobile:",
                        style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.6), fontSize: 12),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _staff.phone.isNotEmpty ? _staff.phone : "Not added",
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.email_outlined, size: 16, color: Color(0xFF36251D)),
                      const SizedBox(width: 10),
                      Text(
                        "Email:",
                        style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.6), fontSize: 12),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _staff.email.isNotEmpty ? _staff.email : "Not added",
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Action Buttons: Call, Message, Edit
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionCircle(Icons.phone_outlined, "Call", _callStaff),
                const SizedBox(width: 28),
                _buildActionCircle(Icons.chat_bubble_outline, "Message", _messageStaffWhatsApp),
                const SizedBox(width: 28),
                _buildActionCircle(Icons.edit_outlined, "Edit", _openEditStaffDialog),
              ],
            ),
            const SizedBox(height: 22),

            // Tabs: Overview, Attendance
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF36251D).withOpacity(0.08)),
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
      },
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
              color: const Color(0xFFE8D8C4),
              shape: BoxShape.circle,
              border: Border.all(color: Color(0xFF36251D).withOpacity(0.1)),
            ),
            child: Icon(icon, color: Color(0xFF756257), size: 18),
          ),
          const SizedBox(height: 6),
          Text(label, style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 11)),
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
            color: isSelected ? const Color(0xFF36251D) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Color(0xFFF5ECE0) : Color(0xFF756257),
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
    final staffIdKey = _staff.id.trim();
    final List<Map<String, dynamic>> work = [];

    for (final inv in widget.appState.branchInvoices) {
      if ((inv['status'] ?? 'paid').toString().toLowerCase() == 'refunded') continue;
      final rawDate = (inv['paidAt'] ?? inv['createdAt'] ?? inv['date'] ?? '').toString();
      final isToday = rawDate.startsWith(todayStr) || rawDate.toLowerCase().contains('today');
      if (!isToday) continue;

      final invStaffId = (inv['staffId'] ?? inv['staff_id'] ?? '').toString().trim();
      final invStaff = (inv['staffName'] ?? inv['staff_name'] ?? '').toString().trim().toLowerCase();
      final custName = (inv['customerName'] ?? inv['customer_name'] ?? 'Guest').toString();
      final items = (inv['items'] as List?) ?? const [];
      final double sub = (inv['subtotal'] is num) ? (inv['subtotal'] as num).toDouble() : 0.0;
      final double grand = (inv['grandTotal'] is num) ? (inv['grandTotal'] as num).toDouble() : sub;
      final double netScale = (sub > 0 && grand >= 0) ? (grand / sub) : 1.0;

      for (final rawItem in items) {
        if (rawItem is! Map) continue;
        final itemStaffId = (rawItem['staffId'] ?? rawItem['staff_id'] ?? '').toString().trim();
        final itemStaff = (rawItem['staffName'] ?? rawItem['staff_name'] ?? '').toString().trim().toLowerCase();
        final bool hasItemStaff = itemStaffId.isNotEmpty || itemStaff.isNotEmpty;
        final matches = hasItemStaff
            ? ((itemStaffId.isNotEmpty && itemStaffId == staffIdKey) ||
                (itemStaff.isNotEmpty && itemStaff == staffKey))
            : ((invStaffId.isNotEmpty && invStaffId == staffIdKey) ||
                (invStaff.isNotEmpty && invStaff == staffKey));
        if (!matches) continue;
        final qty = (rawItem['quantity'] is num)
            ? (rawItem['quantity'] as num).toInt()
            : ((rawItem['qty'] is num) ? (rawItem['qty'] as num).toInt() : 1);
        final price = (rawItem['price'] is num)
            ? (rawItem['price'] as num).toDouble()
            : ((rawItem['unitPrice'] is num) ? (rawItem['unitPrice'] as num).toDouble() : 0.0);
        final isService = (rawItem['type'] ?? 'service').toString().toLowerCase() != 'product';
        work.add({
          'customer': custName,
          'service': qty > 1 ? "${rawItem['name']} × $qty" : "${rawItem['name'] ?? 'Service'}",
          'qty': isService ? qty : 0,
          'amount': price * qty * netScale,
        });
      }
    }
    return work;
  }

  Widget _buildOverviewTab() {
    final todayWork = _getTodayWorkLog();
    final workQty = todayWork.fold<int>(0, (s, w) => s + ((w['qty'] as int?) ?? 0));
    final liveTodayServices = workQty > _staff.assignedServicesCount
        ? workQty
        : (_staff.servicesCount > _staff.assignedServicesCount ? _staff.servicesCount : _staff.assignedServicesCount);
    final workRev = todayWork.fold<double>(0.0, (s, w) => s + ((w['amount'] as num?)?.toDouble() ?? 0.0));
    final liveTodayRevenue = workRev > _staff.serviceRevenue ? workRev : _staff.serviceRevenue;
    final double estCommission = (liveTodayRevenue * _staff.commissionRate);

    return Column(
      children: [
        // 2 Metric cards top
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8D8C4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.calendar_month_outlined, color: Color(0xFF36251D), size: 20),
                    const SizedBox(height: 12),
                    Text(
                      "$liveTodayServices",
                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Services Done",
                      style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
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
                  color: const Color(0xFFE8D8C4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("₹", style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Text(
                      "₹${liveTodayRevenue.toInt()}",
                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Today's Revenue",
                      style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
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
            color: const Color(0xFFE8D8C4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Today's Work Done", style: TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.bold)),
                  Text("${todayWork.length} entries", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11)),
                ],
              ),
              const SizedBox(height: 8),
              if (todayWork.isEmpty)
                Text("No completed bills recorded for ${_staff.name} today yet.", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 12))
              else ...[
                ...todayWork.map((w) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text("${w['customer']} • ${w['service']}", style: const TextStyle(color: Color(0xFF756257), fontSize: 12)),
                      ),
                      Text("₹${(w['amount'] as num).round()}", style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
                    ],
                  ),
                )),
                const Divider(color: Color(0xFFD9C8B3), height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Est. Commission (${(_staff.commissionRate * 100).round()}%)",
                      style: const TextStyle(color: Color(0xFF756257), fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    Text(
                      "₹${estCommission.round()}",
                      style: const TextStyle(color: Color(0xFF10B981), fontSize: 12.5, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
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
                  color: const Color(0xFFE8D8C4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.access_time_rounded, color: Color(0xFF36251D), size: 20),
                    const SizedBox(height: 12),
                    Text(
                      _staff.isClockedIn ? _staff.checkInTime : "Off",
                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Shift Status",
                      style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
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
                  color: const Color(0xFFE8D8C4),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.star_rounded, color: Color(0xFF36251D), size: 20),
                    const SizedBox(height: 12),
                    Text(
                      _staff.rating != null ? "${_staff.rating}" : "—",
                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Avg. Rating",
                      style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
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
            color: const Color(0xFFE8D8C4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
          ),
          child: Row(
            children: [
              const Icon(Icons.content_cut, color: Color(0xFF36251D), size: 20),
              const SizedBox(width: 14),
              const Expanded(
                child: Text(
                  "Assigned Services",
                  style: TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
              Text(
                "${_staff.assignedServicesCount} Services",
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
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
        color: const Color(0xFFE8D8C4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Today's Shift Clock", style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 14)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFE2D1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(_staff.isClockedIn ? "Clocked In • ${_staff.checkInTime}" : "Not Clocked In",
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text("Services Completed: ${_staff.servicesCount}",
            style: TextStyle(color: Color(0xFF36251D).withOpacity(0.7), fontSize: 12)),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () async {
              final wasIn = _staff.isClockedIn;
              final nowStr = DateFormat('hh:mm a').format(DateTime.now());
              setState(() {
                _staff.isClockedIn = !wasIn;
                _staff.checkInTime = !wasIn ? nowStr : "--";
              });
              final updated = await widget.appState.toggleStaffClockIn(_staff.id);
              if (!mounted) return;
              if (updated != null) {
                setState(() => _staff = updated);
                _showActionToast(_staff.isClockedIn ? "Clocked In successfully" : "Clocked Out successfully");
              } else {
                setState(() => _staff.isClockedIn = wasIn);
                _showActionToast("Failed to sync attendance. Check connection and try again.");
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: _staff.isClockedIn ? Colors.redAccent.withOpacity(0.2) : const Color(0xFF36251D),
              foregroundColor: _staff.isClockedIn ? Colors.redAccent : Colors.black,
            ),
            child: Text(_staff.isClockedIn ? "Clock Out Staff" : "Clock In Staff"),
          ),
        ],
      ),
    );
  }

}


import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/features/pos/screens/checkout_screen.dart';

class AppointmentDetailsScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final Appointment appointment;

  const AppointmentDetailsScreen({
    super.key,
    required this.appState,
    required this.appointment,
  });

  @override
  State<AppointmentDetailsScreen> createState() => _AppointmentDetailsScreenState();
}

class _AppointmentDetailsScreenState extends State<AppointmentDetailsScreen> {
  late Appointment _appt;

  @override
  void initState() {
    super.initState();
    _appt = widget.appointment;
  }

  void _showActionToast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFE8D8C4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: RuvexiTheme.primaryAccent, width: 1),
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _reschedule() async {
    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_appt.time),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: RuvexiTheme.primaryAccent,
              surface: Color(0xFFE8D8C4),
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedTime != null) {
      final newDateTime = DateTime(
        _appt.time.year,
        _appt.time.month,
        _appt.time.day,
        pickedTime.hour,
        pickedTime.minute,
      );
      final updatedAppt = Appointment(
        id: _appt.id,
        customerName: _appt.customerName,
        customerPhone: _appt.customerPhone,
        serviceName: _appt.serviceName,
        staffName: _appt.staffName,
        time: newDateTime,
        durationMinutes: _appt.durationMinutes,
        price: _appt.price,
        status: "Confirmed",
        notes: _appt.notes,
        branchId: _appt.branchId,
      );
      try {
        final saved = await widget.appState.updateAppointmentDetails(updatedAppt);
        if (!mounted) return;
        setState(() => _appt = saved);
        _showActionToast("Appointment rescheduled to ${pickedTime.format(context)}");
      } catch (e) {
        if (!mounted) return;
        _showActionToast(e.toString().replaceFirst('Exception: ', ''));
      }
    }
  }

  void _startService() {
    setState(() {
      _appt.status = "In Service";
    });
    widget.appState.updateAppointmentStatus(_appt.id, "In Service");
    _showActionToast("Service started for ${_appt.customerName}!");
  }

  void _showAddServiceSheet() {
    final stylists = widget.appState.branchStylists.isNotEmpty
        ? widget.appState.branchStylists
        : widget.appState.branchStaff;
    String selectedStaffId = _appt.staffId;
    String selectedStaffName = _appt.staffName;
    if (selectedStaffId.isEmpty && stylists.isNotEmpty) {
      final matched = stylists.where(
        (s) => s.name.trim().toLowerCase() == _appt.staffName.trim().toLowerCase(),
      );
      if (matched.isNotEmpty) {
        selectedStaffId = matched.first.id;
        selectedStaffName = matched.first.name;
      } else {
        selectedStaffId = stylists.first.id;
        selectedStaffName = stylists.first.name;
      }
    }
    bool markPreviousDone = true;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.45,
          maxChildSize: 0.9,
          builder: (_, scrollCtrl) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Add Service to Visit",
                  style: TextStyle(color: Color(0xFF36251D), fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  "Pick the stylist serving this next step. All visit services will combine in checkout.",
                  style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 12),
                ),
                const SizedBox(height: 10),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  activeColor: const Color(0xFF36251D),
                  title: const Text(
                    "Mark previous active service as Done",
                    style: TextStyle(color: Color(0xFF36251D), fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  value: markPreviousDone,
                  onChanged: (val) => setModalState(() => markPreviousDone = val),
                ),
                const SizedBox(height: 6),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: stylists.map((st) {
                      final isSel = (selectedStaffId.isNotEmpty && selectedStaffId == st.id) ||
                          selectedStaffName.toLowerCase() == st.name.toLowerCase();
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            st.name,
                            style: TextStyle(
                              color: isSel ? const Color(0xFFF5ECE0) : const Color(0xFF36251D),
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                          ),
                          selected: isSel,
                          selectedColor: const Color(0xFF36251D),
                          backgroundColor: const Color(0xFFF5ECE0),
                          onSelected: (_) => setModalState(() {
                            selectedStaffId = st.id;
                            selectedStaffName = st.name;
                          }),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    itemCount: widget.appState.catalog.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final srv = widget.appState.catalog[idx];
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5ECE0),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(srv.name, style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.bold)),
                                  Text("₹${srv.price.toInt()} • ${srv.durationMinutes} min", style: const TextStyle(color: Color(0xFF756257), fontSize: 11.5)),
                                ],
                              ),
                            ),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF36251D),
                                foregroundColor: const Color(0xFFF5ECE0),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                minimumSize: Size.zero,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                              onPressed: () async {
                                await widget.appState.appendServiceToAppointment(
                                  _appt.id,
                                  srv,
                                  staffId: selectedStaffId,
                                  staffName: selectedStaffName,
                                  markPreviousDone: markPreviousDone,
                                );
                                if (!ctx.mounted || !mounted) return;
                                Navigator.pop(ctx);
                                setState(() {});
                                _showActionToast("Added ${srv.name} ($selectedStaffName) to visit!");
                              },
                              child: const Text("+ Add", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _proceedToCheckout() {
    widget.appState.startAppointmentBilling(_appt);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(appState: widget.appState),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initials = _appt.customerName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join();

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
          "Appointment Details",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined, color: Color(0xFF756257), size: 20),
            onPressed: () => _reschedule(),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Color(0xFF756257), size: 20),
            onPressed: () {
              showModalBottomSheet(
                context: context,
                backgroundColor: const Color(0xFFE8D8C4),
                shape: const RoundedRectangleBorder(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                builder: (ctx) => Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ListTile(
                        leading: const Icon(Icons.check_circle_outline, color: RuvexiTheme.primaryAccent),
                        title: const Text("Mark as Completed", style: TextStyle(color: Color(0xFF36251D))),
                        onTap: () {
                          widget.appState.updateAppointmentStatus(_appt.id, "Completed");
                          Navigator.pop(ctx);
                          _showActionToast("Marked as Completed");
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.cancel_outlined, color: Colors.redAccent),
                        title: const Text("Cancel Appointment", style: TextStyle(color: Colors.redAccent)),
                        onTap: () {
                          widget.appState.updateAppointmentStatus(_appt.id, "Cancelled");
                          Navigator.pop(ctx);
                          _showActionToast("Appointment cancelled");
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE2D1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF36251D).withOpacity(0.3)),
              ),
              child: Text(
                _appt.status,
                style: const TextStyle(
                  color: Color(0xFF36251D),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Customer Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: const Color(0xFF312E81),
                    child: Text(
                      initials,
                      style: const TextStyle(color: Color(0xFFA5B4FC), fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _appt.customerName,
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _appt.customerPhone,
                          style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  // Phone Call Button
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Color(0xFF36251D).withOpacity(0.06),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.phone_outlined, color: Color(0xFF756257), size: 18),
                    ),
                    onPressed: () => _showActionToast("Calling ${_appt.customerPhone}..."),
                  ),
                  // WhatsApp Button
                  IconButton(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: const Color(0xFF25D366).withOpacity(0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.chat_bubble_outline, color: Color(0xFF25D366), size: 18),
                    ),
                    onPressed: () => _showActionToast("Opening WhatsApp with ${_appt.customerName}..."),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Service details
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.content_cut_rounded, color: RuvexiTheme.primaryAccent, size: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _appt.visitServices.length > 1 ? "Visit Services (${_appt.visitServices.length})" : _appt.serviceName,
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        "₹${_appt.price.toInt()}",
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  if (_appt.visitServices.length > 1) ...[
                    const SizedBox(height: 10),
                    ..._appt.visitServices.map((vs) {
                      final isDone = vs.status == 'done';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5ECE0),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isDone ? Icons.check_circle_rounded : Icons.schedule_rounded,
                              size: 14,
                              color: isDone ? const Color(0xFF10B981) : const Color(0xFF36251D),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(vs.service.name, style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600)),
                                  Text(
                                    "By ${vs.staffName.isNotEmpty ? vs.staffName : _appt.staffName} • ${isDone ? 'Done' : 'Active'}",
                                    style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.55), fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            Text("₹${vs.service.price.toInt()}", style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold)),
                          ],
                        ),
                      );
                    }),
                  ],
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(color: Color(0xFFD9C8B3), height: 1),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.person_outline_rounded, color: RuvexiTheme.primaryAccent, size: 20),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _appt.staffName,
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            () {
                              final matched = widget.appState.branchStaff
                                  .where((s) => s.name.toLowerCase() == _appt.staffName.toLowerCase())
                                  .toList();
                              return matched.isNotEmpty && matched.first.role.isNotEmpty
                                  ? matched.first.role
                                  : "Assigned Staff";
                            }(),
                            style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Divider(color: Color(0xFFD9C8B3), height: 1),
                  ),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined, color: RuvexiTheme.primaryAccent, size: 20),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('EEE, dd MMM yyyy').format(_appt.time),
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "${TimeOfDay.fromDateTime(_appt.time).format(context)} (${_appt.durationMinutes} mins)",
                            style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Notes card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.description_outlined, color: Color(0xFF9A8678), size: 18),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _appt.notes.isNotEmpty ? _appt.notes : "No special instructions recorded.",
                      style: TextStyle(color: Color(0xFF36251D).withOpacity(0.8), fontSize: 13, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),

            // Action Buttons
            if (_appt.status == "Completed")
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _proceedToCheckout,
                  icon: const Icon(Icons.receipt_long, color: Color(0xFFF5ECE0), size: 18),
                  label: const Text(
                    "Re-Open / Generate New Bill",
                    style: TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    backgroundColor: const Color(0xFF36251D),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                ),
              )
            else
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _proceedToCheckout,
                      icon: const Icon(Icons.point_of_sale_rounded, color: Color(0xFFF5ECE0), size: 18),
                      label: Text(
                        _appt.price > 0
                            ? "Proceed to Billing (₹${_appt.price.toStringAsFixed(0)})"
                            : "Proceed to Billing & Checkout",
                        style: const TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: const Color(0xFF36251D),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        elevation: 0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _reschedule,
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: Color(0xFF36251D).withOpacity(0.2)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            backgroundColor: Colors.transparent,
                          ),
                          child: const Text(
                            "Reschedule",
                            style: TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      if (_appt.status != "In Service") ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _startService,
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: Color(0xFF36251D), width: 1.2),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              backgroundColor: const Color(0xFFE8D8C4),
                            ),
                            child: const Text(
                              "Start Service",
                              style: TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ] else ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _showAddServiceSheet,
                            icon: const Icon(Icons.add_rounded, color: Color(0xFF36251D), size: 18),
                            label: const Text(
                              "Add Service",
                              style: TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              side: const BorderSide(color: Color(0xFF36251D), width: 1.2),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              backgroundColor: const Color(0xFFE8D8C4),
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
      ),
    );
  }
}


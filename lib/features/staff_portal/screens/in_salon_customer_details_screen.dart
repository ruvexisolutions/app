import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/shared/widgets/ruvexi_logo.dart';
import 'package:ruvexi_mobile/shared/widgets/customer_avatar.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/staff_billing_screen.dart';

class InSalonCustomerDetailsScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final InSalonClient client;

  const InSalonCustomerDetailsScreen({
    super.key,
    required this.appState,
    required this.client,
  });

  @override
  State<InSalonCustomerDetailsScreen> createState() => _InSalonCustomerDetailsScreenState();
}

class _InSalonCustomerDetailsScreenState extends State<InSalonCustomerDetailsScreen> {
  void _showUpdateSheet() {
    String selectedSeat = widget.client.seatId;
    String selectedStaff = widget.client.assignedStaff;
    final availableSeats = widget.appState.seats
        .where((s) => !s.isInUse || s.id == widget.client.seatId)
        .map((s) => s.id)
        .toList();
    if (!availableSeats.contains("Waiting")) availableSeats.add("Waiting");

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Update In-Salon Assignment", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              const Text("Seat / Station", style: TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: availableSeats.map((s) {
                  final isSel = selectedSeat == s;
                  return ChoiceChip(
                    label: Text(s, style: TextStyle(color: isSel ? Color(0xFFF5ECE0) : Color(0xFF36251D), fontWeight: FontWeight.bold)),
                    selected: isSel,
                    selectedColor: const Color(0xFF36251D),
                    backgroundColor: const Color(0xFFE8D8C4),
                    onSelected: (_) => setModalState(() => selectedSeat = s),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const Text("Assigned Staff", style: TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: widget.appState.branchStylists.map((st) {
                  final isSel = selectedStaff == st.name;
                  return ChoiceChip(
                    label: Text(st.name, style: TextStyle(color: isSel ? Color(0xFFF5ECE0) : Color(0xFF36251D), fontWeight: FontWeight.bold)),
                    selected: isSel,
                    selectedColor: const Color(0xFF36251D),
                    backgroundColor: const Color(0xFFE8D8C4),
                    onSelected: (_) => setModalState(() => selectedStaff = st.name),
                  );
                }).toList(),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                  onPressed: () {
                    widget.appState.updateInSalonClient(
                      clientId: widget.client.id,
                      newSeatId: selectedSeat,
                      newStaff: selectedStaff,
                    );
                    Navigator.pop(ctx);
                    setState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Customer assignment updated")),
                    );
                  },
                  child: const Text("Save Assignment", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddServiceToVisitSheet() {
    final stylists = widget.appState.branchStylists.isNotEmpty
        ? widget.appState.branchStylists
        : widget.appState.branchStaff;
    String selectedStaffName = widget.client.visitServices.isNotEmpty &&
            widget.client.visitServices.last.staffName.isNotEmpty
        ? widget.client.visitServices.last.staffName
        : widget.client.assignedStaff;
    String selectedStaffId = widget.client.visitServices.isNotEmpty
        ? widget.client.visitServices.last.staffId
        : '';
    if (selectedStaffId.isEmpty && stylists.isNotEmpty) {
      final matched = stylists.where(
        (s) => s.name.trim().toLowerCase() == selectedStaffName.trim().toLowerCase(),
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
    String query = '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final filteredCatalog = widget.appState.catalog.where((srv) {
            if (query.trim().isEmpty) return true;
            final q = query.trim().toLowerCase();
            return srv.name.toLowerCase().contains(q) ||
                srv.category.toLowerCase().contains(q);
          }).toList();

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.78,
            minChildSize: 0.5,
            maxChildSize: 0.92,
            builder: (_, scrollCtrl) => Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Add Service for Same Visit",
                        style: TextStyle(color: Color(0xFF36251D), fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Color(0xFF756257)),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  Text(
                    "Assign the stylist performing this next service. All services combine into 1 bill.",
                    style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 12),
                  ),
                  const SizedBox(height: 12),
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
                  const Text(
                    "Stylist Performing Next Service",
                    style: TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  if (stylists.isEmpty)
                    Text(
                      selectedStaffName.isNotEmpty ? selectedStaffName : "No branch stylists listed",
                      style: const TextStyle(color: Color(0xFF756257), fontSize: 12),
                    )
                  else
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
                  TextField(
                    onChanged: (v) => setModalState(() => query = v),
                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF756257), size: 18),
                      hintText: "Search service to add...",
                      hintStyle: const TextStyle(color: Color(0xFF9A8678), fontSize: 13),
                      filled: true,
                      fillColor: const Color(0xFFF5ECE0),
                      isDense: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollCtrl,
                      itemCount: filteredCatalog.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final srv = filteredCatalog[idx];
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5ECE0),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF36251D).withOpacity(0.08)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      srv.name,
                                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.bold),
                                    ),
                                    Text(
                                      "₹${srv.price.toInt()} • ${srv.durationMinutes} min • ${srv.category}",
                                      style: const TextStyle(color: Color(0xFF756257), fontSize: 11.5),
                                    ),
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
                                  await widget.appState.appendServiceToInSalonVisit(
                                    widget.client,
                                    srv,
                                    staffId: selectedStaffId,
                                    staffName: selectedStaffName,
                                    markPreviousDone: markPreviousDone,
                                  );
                                  if (!ctx.mounted || !mounted) return;
                                  Navigator.pop(ctx);
                                  setState(() {});
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text("Added ${srv.name} ($selectedStaffName) to visit")),
                                  );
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
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final client = widget.client;
    final initials = client.customerName.split(' ').map((n) => n.isNotEmpty ? n[0] : '').take(2).join();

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
                    tooltip: "Salon Alerts",
                    onPressed: () => showSalonNotificationModal(context, widget.appState),
                  ),
                ],
              ),
            ),

            // Back + Title
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 14),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const Text(
                    "Customer Details",
                    style: TextStyle(color: Color(0xFF36251D), fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    // Customer Header Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                      ),
                      child: Row(
                        children: [
                          CustomerAvatarWidget(
                            name: client.customerName,
                            radius: 26,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  client.customerName,
                                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  client.phone,
                                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEFE2D1),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    client.status,
                                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 10.5, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Dialing ${client.phone}...")),
                              );
                            },
                            icon: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: const BoxDecoration(
                                color: Color(0xFFEFE2D1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.phone_outlined, color: Color(0xFF36251D), size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Details List Card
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
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                "Visit Services & Stylists",
                                style: TextStyle(color: Color(0xFF756257), fontSize: 12, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                "Combined: ₹${client.totalServiceAmount.toInt()}",
                                style: const TextStyle(color: Color(0xFF36251D), fontSize: 12.5, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...client.visitServices.asMap().entries.map((entry) {
                            final vs = entry.value;
                            final isDone = vs.status == 'done';
                            return Container(
                              margin: EdgeInsets.only(bottom: entry.key < client.visitServices.length - 1 ? 8 : 0),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF5ECE0),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: const Color(0xFF36251D).withOpacity(0.08)),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    isDone ? Icons.check_circle_rounded : Icons.content_cut_rounded,
                                    color: isDone ? const Color(0xFF10B981) : const Color(0xFF36251D),
                                    size: 16,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          vs.service.name,
                                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.w600),
                                        ),
                                        Text(
                                          "Stylist: ${vs.staffName.isNotEmpty ? vs.staffName : client.assignedStaff} • ${isDone ? 'Done' : 'Active'}",
                                          style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.6), fontSize: 11.5),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    "₹${vs.service.price.toInt()}",
                                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            );
                          }),
                          const Divider(color: Color(0xFFD9C8B3), height: 24),
                          _buildDetailRow(Icons.chair_alt_outlined, "Seat / Station", client.seatId),
                          const Divider(color: Color(0xFFD9C8B3), height: 24),
                          _buildDetailRow(Icons.person_outline_rounded, "Primary Staff", client.assignedStaff),
                          const Divider(color: Color(0xFFD9C8B3), height: 24),
                          _buildDetailRow(
                            Icons.access_time_rounded,
                            "Check-in Time",
                            "${client.checkInTime} (${client.elapsedMinutes} min ago)",
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: _showAddServiceToVisitSheet,
                        icon: const Icon(Icons.add_circle_outline_rounded, color: Color(0xFF36251D), size: 18),
                        label: const Text(
                          "Add Another Service / Stylist",
                          style: TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF36251D), width: 1.2),
                          backgroundColor: const Color(0xFFE8D8C4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Action Buttons Row: Update & Move to Billing
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: OutlinedButton(
                              onPressed: _showUpdateSheet,
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: Color(0xFF36251D).withOpacity(0.18)),
                                backgroundColor: const Color(0xFFE8D8C4),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              child: const Text(
                                "Update",
                                style: TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: widget.appState.canCurrentUserBill
                                  ? () {
                                      widget.appState.moveClientToBilling(client);
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => StaffBillingScreen(appState: widget.appState),
                                        ),
                                      );
                                    }
                                  : () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          content: Text("Front Desk Receptionist handles checkout at this branch."),
                                          backgroundColor: Color(0xFF36251D),
                                        ),
                                      );
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: widget.appState.canCurrentUserBill
                                    ? const Color(0xFF36251D)
                                    : const Color(0xFF9A8678),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                                elevation: 0,
                              ),
                              child: Text(
                                widget.appState.canCurrentUserBill
                                    ? "Bill (₹${client.totalServiceAmount.toInt()})"
                                    : "Front Desk Bills",
                                style: const TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: Color(0xFF9A8678), size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11)),
              const SizedBox(height: 3),
              Text(value, style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}


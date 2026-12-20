import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/shared/widgets/customer_avatar.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/check_in_customer_screen.dart';
import 'package:ruvexi_mobile/features/crm/widgets/loyalty_card_sheet.dart';
import 'package:ruvexi_mobile/features/crm/widgets/edit_customer_sheet.dart';
import 'package:ruvexi_mobile/features/pos/screens/pos_screen.dart';
import 'package:ruvexi_mobile/features/pos/widgets/edit_invoice_sheet.dart';
import 'package:url_launcher/url_launcher.dart';

class CustomerProfileScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final Customer customer;

  const CustomerProfileScreen({
    super.key,
    required this.appState,
    required this.customer,
  });

  @override
  State<CustomerProfileScreen> createState() => _CustomerProfileScreenState();
}

class _CustomerProfileScreenState extends State<CustomerProfileScreen> {
  int _selectedTabIndex = 0; // 0: Overview, 1: Visits, 2: Packages, 3: Notes
  late Customer _customer;

  @override
  void initState() {
    super.initState();
    _customer = widget.customer;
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

  void _showUpgradeMembershipSheet() {
    final tiers = [
      {"name": "VIP / Diamond Member", "discount": "20% off all services enterprise-wide", "color": const Color(0xFF36251D)},
      {"name": "Platinum Member", "discount": "15% off all services enterprise-wide", "color": const Color(0xFFA855F7)},
      {"name": "Gold Member", "discount": "10% off all services enterprise-wide", "color": const Color(0xFF756257)},
      {"name": "Silver Regular", "discount": "5% off all services enterprise-wide", "color": const Color(0xFF94A3B8)},
      {"name": "Standard Client", "discount": "No automatic cross-branch discount", "color": Color(0xFF9A8678)},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Universal Membership Tier",
                  style: TextStyle(color: Color(0xFF36251D), fontSize: 17, fontWeight: FontWeight.bold),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF9A8678), size: 20),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              "Valid across all branches. Selected tier automatically applies discount at every checkout.",
              style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
            ),
            const SizedBox(height: 16),
            ...tiers.map((t) {
              final isCurrent = _customer.membership.toLowerCase() == (t["name"] as String).toLowerCase();
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isCurrent ? const Color(0xFFEFE2D1) : const Color(0xFFE8D8C4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isCurrent ? const Color(0xFF36251D) : Color(0xFF36251D).withOpacity(0.06),
                  ),
                ),
                child: ListTile(
                  dense: true,
                  leading: Icon(Icons.stars_rounded, color: t["color"] as Color, size: 22),
                  title: Text(
                    t["name"] as String,
                    style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    t["discount"] as String,
                    style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11),
                  ),
                  trailing: isCurrent
                      ? const Icon(Icons.check_circle, color: Color(0xFF36251D), size: 20)
                      : const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
                  onTap: () async {
                    Navigator.pop(ctx);
                    final newTier = t["name"] as String;
                    await widget.appState.updateCustomerMembership(_customer.id, newTier);
                    setState(() {
                      _customer = _customer.copyWith(membership: newTier);
                    });
                    _showActionToast("Membership updated to $newTier across all branches!");
                  },
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showScheduleFollowUpSheet() {
    int selectedWeeks = 3;
    final catalog = widget.appState.catalog;
    final serviceNames = catalog.isNotEmpty ? catalog.map((s) => s.name).toList() : ["Hair Cut & Styling"];
    String selectedService = serviceNames.first;

    final staffList = widget.appState.branchStylists;
    final staffNames = staffList.isNotEmpty ? staffList.map((s) => s.name).toList() : ["Front Desk"];
    String selectedStaff = staffNames.first;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final followUpDate = DateTime.now().add(Duration(days: selectedWeeks * 7));
          final dateStr = DateFormat("EEE, dd MMM yyyy").format(followUpDate);

          return Padding(
            padding: EdgeInsets.only(
              left: 22,
              right: 22,
              top: 22,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        "Schedule Visit: ${_customer.name}",
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Color(0xFF9A8678), size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  "Set up customer return appointment and reminder",
                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                ),
                const SizedBox(height: 16),
                const Text(
                  "Recommended Interval",
                  style: TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildIntervalChip("2 Weeks", 2, selectedWeeks, (val) => setModalState(() => selectedWeeks = val)),
                    const SizedBox(width: 8),
                    _buildIntervalChip("3 Weeks", 3, selectedWeeks, (val) => setModalState(() => selectedWeeks = val)),
                    const SizedBox(width: 8),
                    _buildIntervalChip("4 Weeks (1 Mo)", 4, selectedWeeks, (val) => setModalState(() => selectedWeeks = val)),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8D8C4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF36251D).withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, color: Color(0xFF36251D), size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Target Date: $dateStr",
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF36251D),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () async {
                      Navigator.pop(ctx);
                      try {
                        final matchedCatalog = widget.appState.catalog
                            .where((s) => s.name.toLowerCase() == selectedService.toLowerCase())
                            .toList();
                        final resolvedPrice = matchedCatalog.isNotEmpty ? matchedCatalog.first.price : 0.0;
                        final appt = Appointment(
                          id: "appt_${DateTime.now().millisecondsSinceEpoch}",
                          customerName: _customer.name,
                          customerPhone: _customer.phone,
                          serviceName: selectedService,
                          staffName: selectedStaff,
                          time: followUpDate,
                          price: resolvedPrice,
                          status: "Upcoming",
                          notes: "Follow-up visit booked via CRM",
                          branchId: _customer.branchId.isNotEmpty
                              ? _customer.branchId
                              : (widget.appState.activeBranch?.id ?? ""),
                        );
                        await widget.appState.addAppointment(appt);
                        _showActionToast("Appointment booked for ${_customer.name} on $dateStr");
                      } catch (e) {
                        _showActionToast("Error booking: $e");
                      }
                    },
                    child: const Text("Confirm & Schedule Appointment", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildIntervalChip(String label, int weeks, int current, ValueChanged<int> onSelect) {
    final isSelected = current == weeks;
    return GestureDetector(
      onTap: () => onSelect(weeks),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF36251D) : const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: isSelected ? const Color(0xFF36251D) : Color(0xFF9A8678)),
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
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final liveMatch = widget.appState.customers.where((c) => c.id == _customer.id).toList();
        if (liveMatch.isNotEmpty) {
          _customer = liveMatch.first;
        }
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
          "Customer Profile",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          if (widget.appState.canSwitchRoles)
            IconButton(
              icon: const Icon(Icons.edit_outlined, size: 20, color: Color(0xFF36251D)),
              tooltip: "Edit Customer Details",
              onPressed: () async {
                final updated = await EditCustomerSheet.show(
                  context: context,
                  appState: widget.appState,
                  customer: _customer,
                );
                if (updated != null && mounted) {
                  setState(() => _customer = updated);
                  _showActionToast("Customer details updated!");
                }
              },
            ),
          TextButton.icon(
            onPressed: () => LoyaltyCardSheet.show(
              context: context,
              appState: widget.appState,
              customer: _customer,
            ),
            icon: const Icon(Icons.card_membership_rounded, size: 17, color: Color(0xFFA97843)),
            label: Text(
              _customer.loyaltyCardNumber.isNotEmpty ? "Pass" : "Loyalty Card",
              style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 12),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xFFF5ECE0),
            border: Border(top: BorderSide(color: Color(0xFFD9C8B3), width: 0.8)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.point_of_sale_rounded, color: Color(0xFFF5ECE0), size: 20),
                  label: const Text(
                    "Start New Bill (POS)",
                    style: TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF36251D),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    widget.appState.posSelectedCustomer = _customer;
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PosBillingScreen(appState: widget.appState),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.login_rounded, color: Color(0xFF36251D), size: 16),
                        label: const Text(
                          "Check In",
                          style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Color(0xFF36251D), width: 1.2),
                          backgroundColor: const Color(0xFFE8D8C4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => CheckInCustomerScreen(appState: widget.appState),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 44,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.calendar_month_outlined, color: Color(0xFF36251D), size: 16),
                        label: const Text(
                          "Schedule Visit",
                          style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: const Color(0xFF36251D).withValues(alpha: 0.2)),
                          backgroundColor: const Color(0xFFE8D8C4),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: _showScheduleFollowUpSheet,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
        child: Column(
          children: [
            // Avatar
            Center(
              child: Stack(
                children: [
                  CustomerAvatarWidget(
                    name: _customer.name,
                    radius: 40,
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

            // Name & Phone
            Text(
              _customer.name,
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              _customer.phone,
              style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
            ),
            const SizedBox(height: 8),

            // Regular Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFFEFE2D1),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF36251D).withOpacity(0.3)),
              ),
              child: Text(
                _customer.tag,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 20),

            // Action Buttons: Call, WhatsApp, Message
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildActionCircle(Icons.phone_outlined, "Call", () async {
                  final cleanNum = _customer.phone.replaceAll(RegExp(r'[^0-9+]'), '');
                  final uri = Uri.parse("tel:$cleanNum");
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                  } else {
                    _showActionToast("Dialing ${_customer.phone}...");
                  }
                }),
                const SizedBox(width: 24),
                _buildActionCircle(Icons.chat_bubble_outline, "WhatsApp", () async {
                  final digits = _customer.phone.replaceAll(RegExp(r'[^0-9]'), '');
                  final phoneParam = digits.length == 10 ? '91$digits' : digits;
                  final text = Uri.encodeComponent("Hello ${_customer.name}, from ${widget.appState.salonName}!");
                  final uri = Uri.parse("https://wa.me/$phoneParam?text=$text");
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri, mode: LaunchMode.externalApplication);
                  } else {
                    _showActionToast("Launching WhatsApp with ${_customer.name}...");
                  }
                }),
                const SizedBox(width: 24),
                _buildActionCircle(Icons.mail_outline, "Message", () async {
                  final cleanNum = _customer.phone.replaceAll(RegExp(r'[^0-9+]'), '');
                  final uri = Uri.parse("sms:$cleanNum");
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                  } else {
                    _showActionToast("Sending SMS to ${_customer.phone}...");
                  }
                }),
              ],
            ),
            const SizedBox(height: 24),

            // Tab Bar: Overview, Visits, Packages, Notes
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: Row(
                children: [
                  _buildTabSegment(0, "Overview"),
                  _buildTabSegment(1, "Visits"),
                  _buildTabSegment(2, "Packages"),
                  _buildTabSegment(3, "Notes"),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Tab Content
            if (_selectedTabIndex == 0) _buildOverviewTab(),
            if (_selectedTabIndex == 1) _buildVisitsTab(),
            if (_selectedTabIndex == 2) _buildPackagesTab(),
            if (_selectedTabIndex == 3) _buildNotesTab(),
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

  Map<String, dynamic> _getServiceInsights() {
    final custId = _customer.id.trim();
    final custKey = RuvexiAppState.phoneMatchKey(_customer.phone);

    bool matchesClient({String? customerId, String? phone}) {
      final invCid = (customerId ?? '').trim();
      if (custId.isNotEmpty && invCid.isNotEmpty && invCid == custId) return true;
      if (custKey.isEmpty) return false;
      final pKey = RuvexiAppState.phoneMatchKey(phone ?? '');
      return pKey.isNotEmpty && pKey == custKey;
    }

    final List<Map<String, dynamic>> history = [];
    final Map<String, int> serviceCounts = {};
    int invoiceVisitCount = 0;

    for (final inv in widget.appState.branchInvoices) {
      if (!matchesClient(
        customerId: (inv['customerId'] ?? inv['customer_id'])?.toString(),
        phone: (inv['customerPhone'] ?? inv['customer_phone'])?.toString(),
      )) {
        continue;
      }
      final st = (inv['status'] ?? 'paid').toString().toLowerCase();
      final isVoided = st == 'cancelled' || st == 'refunded';
      if (!isVoided) invoiceVisitCount++;
      final rawDate = inv['paidAt'] ?? inv['paid_at'] ?? inv['createdAt'] ?? inv['created_at'] ?? inv['date'];
      final parsedDate = RuvexiAppState.parseBackendDate(rawDate) ?? DateTime.now();
      final dateStr = DateFormat("dd MMM yyyy").format(parsedDate);
      final items = (inv['items'] as List?) ?? const [];
      final stylist = (inv['staffName'] ?? inv['stylistName'] ?? 'Salon Staff').toString();

      for (final rawItem in items) {
        if (rawItem is! Map) continue;
        final itemName = (rawItem['name'] ?? '').toString().trim();
        if (itemName.isEmpty) continue;
        final qty = (rawItem['quantity'] is num)
            ? (rawItem['quantity'] as num).toInt()
            : int.tryParse('${rawItem['quantity'] ?? rawItem['qty'] ?? 1}') ?? 1;
        final unitPrice = (rawItem['price'] is num)
            ? (rawItem['price'] as num).toDouble()
            : double.tryParse('${rawItem['price'] ?? 0}') ?? 0.0;
        final lineTotal = (rawItem['total'] is num)
            ? (rawItem['total'] as num).toDouble()
            : unitPrice * qty;

        if (!isVoided && (rawItem['type'] ?? 'service').toString().toLowerCase() != 'membership') {
          serviceCounts[itemName] = (serviceCounts[itemName] ?? 0) + qty;
        }
        history.add({
          'date': dateStr,
          'sortTime': parsedDate,
          'service': qty > 1 ? '$itemName × $qty' : itemName,
          'stylist': stylist,
          'amount': "₹${lineTotal.toStringAsFixed(0)}",
          'status': st,
          'invoice': inv,
        });
      }
    }

    int aptCount = 0;
    for (final apt in widget.appState.branchAppointments) {
      if (!matchesClient(phone: apt.customerPhone)) continue;
      if (apt.status.toLowerCase().contains('cancel')) continue;
      aptCount++;
      final sName = apt.serviceName.trim();
      if (sName.isNotEmpty) {
        serviceCounts[sName] = (serviceCounts[sName] ?? 0) + 1;
        history.add({
          'date': DateFormat("dd MMM yyyy").format(apt.time),
          'sortTime': apt.time,
          'service': sName,
          'stylist': apt.staffName,
          'amount': "₹${apt.price.toStringAsFixed(0)}",
          'status': apt.status.toLowerCase(),
        });
      }
    }

    history.sort((a, b) => (b['sortTime'] as DateTime).compareTo(a['sortTime'] as DateTime));

    String favoriteService = "No services yet";
    int maxCount = 0;
    serviceCounts.forEach((name, count) {
      if (count > maxCount) {
        maxCount = count;
        favoriteService = maxCount > 1 ? "$name ($maxCount×)" : name;
      }
    });

    final int effectiveVisits = _customer.visitsCount > 0
        ? _customer.visitsCount
        : (invoiceVisitCount > 0 ? invoiceVisitCount : aptCount);

    return {
      'effectiveVisits': effectiveVisits,
      'favoriteService': favoriteService,
      'history': history,
    };
  }

  Widget _buildOverviewTab() {
    final insights = _getServiceInsights();
    final int visits = insights['effectiveVisits'] as int;
    final String favoriteService = insights['favoriteService'] as String;
    final List<Map<String, dynamic>> previousServices =
        insights['history'] as List<Map<String, dynamic>>;

    return Column(
      children: [
        // 2 Metric cards side by side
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
                    const SizedBox(
                      height: 22,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Icon(Icons.wallet_outlined, color: Color(0xFF36251D), size: 20),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "$visits",
                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Total Visits",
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
                    const SizedBox(
                      height: 22,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text("₹", style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "₹${_customer.totalSpent.toInt()}",
                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      "Total Spend",
                      style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Favorite Service Row
        _buildInfoRow(
          icon: Icons.favorite_outline_rounded,
          title: "Favorite Service",
          value: favoriteService,
          valueColor: favoriteService == "No services yet" ? Color(0xFF9A8678) : const Color(0xFF36251D),
        ),
        const SizedBox(height: 10),

        // Loyalty Points Row
        _buildInfoRow(
          icon: Icons.card_giftcard_rounded,
          title: "Loyalty Points",
          value: "${_customer.loyaltyPoints} pts",
        ),
        const SizedBox(height: 10),

        // Membership Row
        _buildInfoRow(
          icon: Icons.verified_outlined,
          title: "Membership Tier",
          value: _customer.membership,
          valueColor: _customer.hasActiveMembership ? const Color(0xFF36251D) : const Color(0xFF36251D),
          onTap: _showUpgradeMembershipSheet,
        ),
        const SizedBox(height: 10),

        // Previous Opted Services Card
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
                  const Row(
                    children: [
                      Icon(Icons.history_rounded, color: Color(0xFF36251D), size: 17),
                      SizedBox(width: 8),
                      Text(
                        "Previous Opted Services",
                        style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  Text(
                    "${previousServices.length} total",
                    style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (previousServices.isEmpty)
                Text(
                  "No previous opted services recorded yet.",
                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 12),
                )
              else
                ...previousServices.take(5).map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: const BoxDecoration(color: Color(0xFF36251D), shape: BoxShape.circle),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item['service'].toString(),
                                style: const TextStyle(color: Color(0xFF36251D), fontSize: 12.5, fontWeight: FontWeight.w600),
                              ),
                              Text(
                                "${item['date']} • ${item['stylist']}",
                                style: TextStyle(color: Color(0xFF36251D).withOpacity(0.45), fontSize: 10.5),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          item['amount'].toString(),
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 12.5, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Universal Cross-Branch Access Badge
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: _customer.hasActiveMembership ? const Color(0xFFEFE2D1) : const Color(0xFFE8D8C4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _customer.hasActiveMembership
                  ? const Color(0xFF36251D).withValues(alpha: 0.35)
                  : const Color(0xFF36251D).withValues(alpha: 0.12),
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.all_inclusive_rounded,
                color: const Color(0xFF36251D),
                size: 19,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _customer.hasActiveMembership
                          ? "Universal Branch Access Active"
                          : "Cross-Branch Recognition",
                      style: const TextStyle(
                        color: Color(0xFF36251D),
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _customer.hasActiveMembership
                          ? "Recognized at every branch with ${_customer.membershipDiscountPercent.toInt()}% automatic member discount"
                          : "Customer profile and history are synced across all branches",
                      style: const TextStyle(color: Color(0xFF756257), fontSize: 11),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _showUpgradeMembershipSheet,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF36251D),
                  backgroundColor: const Color(0xFFF5ECE0),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(color: const Color(0xFF36251D).withValues(alpha: 0.2)),
                  ),
                ),
                child: const Text("Change", style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildVisitsTab() {
    final insights = _getServiceInsights();
    final List<Map<String, dynamic>> history =
        insights['history'] as List<Map<String, dynamic>>;

    if (history.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(vertical: 30),
        alignment: Alignment.center,
        child: Text(
          "No previous visits recorded for this client yet",
          style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 13),
        ),
      );
    }

    return Column(
      children: history.map((item) {
        return _buildVisitTile(
          item['date'].toString(),
          item['service'].toString(),
          item['stylist'].toString(),
          item['amount'].toString(),
          status: (item['status'] ?? '').toString(),
          invoice: item['invoice'] is Map ? Map<String, dynamic>.from(item['invoice'] as Map) : null,
        );
      }).toList(),
    );
  }

  Widget _buildVisitTile(
    String date,
    String service,
    String stylist,
    String amount, {
    String status = '',
    Map<String, dynamic>? invoice,
  }) {
    final st = status.toLowerCase();
    final Color badgeBg = st == 'refunded' || st == 'cancelled'
        ? const Color(0xFFB91C1C).withOpacity(0.12)
        : st == 'partially_refunded'
            ? const Color(0xFFA97843).withOpacity(0.18)
            : const Color(0xFF526B55).withOpacity(0.14);
    final Color badgeFg = st == 'refunded' || st == 'cancelled'
        ? const Color(0xFFB91C1C)
        : st == 'partially_refunded'
            ? const Color(0xFFA97843)
            : const Color(0xFF526B55);
    final canEdit = invoice != null && widget.appState.canEditInvoiceRecord(invoice);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFE8D8C4),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(service, style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold)),
                    ),
                    if (st.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(5)),
                        child: Text(
                          st.replaceAll('_', ' ').toUpperCase(),
                          style: TextStyle(color: badgeFg, fontSize: 9, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text("$date • Stylist: $stylist", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 11)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(amount, style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold)),
              if (canEdit)
                InkWell(
                  onTap: () => EditInvoiceSheet.show(
                    context: context,
                    appState: widget.appState,
                    invoice: invoice,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Text("Edit Bill", style: TextStyle(color: Color(0xFFA97843), fontSize: 10.5, fontWeight: FontWeight.bold)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPackagesTab() {
    final activePackages = widget.appState.packages;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFE8D8C4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
      ),
      child: activePackages.isEmpty
          ? Text(
              "No active prepaid packages recorded for this client.",
              style: TextStyle(color: Color(0xFF36251D).withOpacity(0.65), fontSize: 12),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: activePackages.map((pkg) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pkg.title, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 14)),
                    const SizedBox(height: 2),
                    Text("${pkg.servicesIncluded.length} Services • ₹${pkg.price.toStringAsFixed(0)}${pkg.description.isNotEmpty ? ' • ${pkg.description}' : ''}",
                        style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12)),
                  ],
                ),
              )).toList(),
            ),
    );
  }

  void _editFormulaNotesDialog() {
    final ctrl = TextEditingController(
      text: _customer.formulaNotes ?? "",
    );

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFE8D8C4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF36251D), width: 1),
        ),
        title: const Text("Hair / Skin Technical Formula", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Record color shade codes, bleach ratios, scalp sensitivities or styling notes for ${_customer.name}:",
              style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 4,
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
              decoration: InputDecoration(
                hintText: "e.g. Loreal Majirel 6.1 (30ml) + 20 Vol (45ml). 35 mins processing. Sensitive scalp.",
                hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.3), fontSize: 12),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF36251D))),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Cancel", style: TextStyle(color: Color(0xFF9A8678))),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
            onPressed: () async {
              final newNotes = ctrl.text.trim();
              await widget.appState.updateCustomerFormula(_customer.id, newNotes);
              setState(() {
                _customer = _customer.copyWith(formulaNotes: newNotes);
              });
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _showActionToast("Technical formula notes saved successfully");
            },
            child: const Text("Save Formula", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildNotesTab() {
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
              const Text("Formulation & Preference Notes", style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 14)),
              IconButton(
                icon: const Icon(Icons.edit_outlined, color: Color(0xFF36251D), size: 18),
                onPressed: _editFormulaNotesDialog,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            (_customer.formulaNotes ?? "").trim().isNotEmpty
                ? _customer.formulaNotes!
                : "No technical formulation or preference notes recorded yet.",
            style: TextStyle(color: Color(0xFF36251D).withOpacity(0.8), fontSize: 13, height: 1.4),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String title,
    required String value,
    Color? valueColor,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFF36251D), size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: valueColor ?? Color(0xFF36251D),
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
          ],
        ),
      ),
    );
  }
}


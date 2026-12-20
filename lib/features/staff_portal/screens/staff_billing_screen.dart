import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/widgets/category_service_picker_sheet.dart';
import 'package:ruvexi_mobile/core/widgets/customer_picker_sheet.dart';
import 'package:ruvexi_mobile/shared/widgets/ruvexi_logo.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/staff_payment_screen.dart';

class StaffBillingScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final bool showBackButton;
  final VoidCallback? onBack;

  const StaffBillingScreen({
    super.key,
    required this.appState,
    this.showBackButton = true,
    this.onBack,
  });

  @override
  State<StaffBillingScreen> createState() => _StaffBillingScreenState();
}

class _StaffBillingScreenState extends State<StaffBillingScreen> {
  double _discount = 0.0;
  bool _manualDiscountOverride = false;
  String _selectedStylist = "";
  bool _redeemLoyalty = false;
  double _tipAmount = 0.0;
  final TextEditingController _tipCtrl = TextEditingController();

  @override
  void dispose() {
    _tipCtrl.dispose();
    super.dispose();
  }

  void _setTip(double value) {
    final safe = value < 0 ? 0.0 : value.roundToDouble();
    setState(() {
      _tipAmount = safe;
      _tipCtrl.text = safe > 0 ? safe.toInt().toString() : '';
    });
  }

  @override
  void initState() {
    super.initState();
    final linkedSelf = widget.appState.isSalonStaff ? widget.appState.linkedStaffProfile : null;
    if (linkedSelf != null) {
      _selectedStylist = linkedSelf.name;
    } else {
      final stylists = widget.appState.branchStylists;
      if (stylists.isNotEmpty) {
        _selectedStylist = stylists.first.name;
      } else if (widget.appState.branchStaff.isNotEmpty) {
        _selectedStylist = widget.appState.branchStaff.first.name;
      }
    }
    if (widget.appState.discountAmount > 0) {
      _discount = widget.appState.discountAmount;
      _manualDiscountOverride = true;
    }
  }

  void _showStylistPickerSheet() {
    if (widget.appState.isSalonStaff) return;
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
            const Text("Select Stylist in Charge", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (widget.appState.branchStylists.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  "No stylists found for this branch. Add a stylist in Staff Management.",
                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
                ),
              )
            else
              ...widget.appState.branchStylists.map((st) {
                final isSel = _selectedStylist == st.name;
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFEFE2D1),
                    child: Text(st.name.isNotEmpty ? st.name[0] : "S", style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
                  ),
                  title: Text(st.name, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600)),
                  subtitle: Text(st.role, style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 12)),
                  trailing: isSel ? const Icon(Icons.check_circle, color: Color(0xFF36251D)) : null,
                  onTap: () {
                    setState(() => _selectedStylist = st.name);
                    Navigator.pop(ctx);
                  },
                );
              }),
          ],
        ),
      ),
    );
  }

  String get _selectedStylistId {
    final pool = widget.appState.branchStylists.isNotEmpty
        ? widget.appState.branchStylists
        : widget.appState.branchStaff;
    for (final st in pool) {
      if (st.name.trim().toLowerCase() == _selectedStylist.trim().toLowerCase()) {
        return st.id;
      }
    }
    return '';
  }

  void _showItemStylistPicker(int cartIndex) {
    if (widget.appState.isSalonStaff) return;
    final pool = widget.appState.branchStylists.isNotEmpty
        ? widget.appState.branchStylists
        : widget.appState.branchStaff;
    if (pool.isEmpty) {
      _showStylistPickerSheet();
      return;
    }
    final currentName = widget.appState.posCart[cartIndex].staffName ?? _selectedStylist;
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
            Text(
              "Stylist for ${widget.appState.posCart[cartIndex].name}",
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            ...pool.map((st) {
              final isSel = currentName.trim().toLowerCase() == st.name.trim().toLowerCase();
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFEFE2D1),
                  child: Text(st.name.isNotEmpty ? st.name[0] : "S", style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
                ),
                title: Text(st.name, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600)),
                subtitle: Text(st.role, style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.5), fontSize: 12)),
                trailing: isSel ? const Icon(Icons.check_circle, color: Color(0xFF36251D)) : null,
                onTap: () {
                  widget.appState.updateCartItemStylist(cartIndex, staffId: st.id, staffName: st.name);
                  Navigator.pop(ctx);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showAddProductSheet() {
    final products = widget.appState.inventory;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(Icons.shopping_bag_outlined, color: Color(0xFF36251D), size: 20),
                    SizedBox(width: 8),
                    Text("Add Homecare Product to Bill", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Color(0xFF9A8678), size: 20),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (products.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    "No homecare products found. Add items in Services -> Homecare Products tab.",
                    style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.5),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: products.length,
                  itemBuilder: (context, i) {
                    final p = products[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(p.name, style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 2),
                                Text(
                                  "₹${p.price.toInt()} • ${p.category} • ${p.stock} in stock",
                                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF36251D),
                              foregroundColor: const Color(0xFFF5ECE0),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                            onPressed: () {
                              widget.appState.addProductToCart(
                                p,
                                staffId: _selectedStylistId,
                                staffName: _selectedStylist,
                              );
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Added ${p.name} to bill")),
                              );
                            },
                            child: const Text("+ Add", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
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
  }

  void _pickCustomer() {
    CustomerPickerSheet.show(
      context: context,
      appState: widget.appState,
      onSelected: (c) {
        setState(() {
          _redeemLoyalty = false;
          _manualDiscountOverride = false;
          _discount = 0.0;
          widget.appState.setDiscountAmount(0.0);
        });
      },
    );
  }

  int _calcMaxRedeemablePoints(Customer? customer, double subtotal, double appliedDiscount) {
    if (customer == null) return 0;
    final cfg = widget.appState.loyaltyConfig;
    if (cfg['isEnabled'] == false) return 0;
    final minPts = (cfg['minRedeemPoints'] is num) ? (cfg['minRedeemPoints'] as num).toInt() : 100;
    if (customer.loyaltyPoints < minPts) return 0;
    final ptValRaw = (cfg['pointValueInr'] is num) ? (cfg['pointValueInr'] as num).toDouble() : 1.0;
    final ptVal = ptValRaw > 0 ? ptValRaw : 1.0;
    final maxPct = (cfg['maxRedeemPercent'] is num) ? (cfg['maxRedeemPercent'] as num).toDouble() : 50.0;
    final taxable = (subtotal - appliedDiscount).clamp(0.0, double.infinity);
    final maxInr = (taxable * (maxPct / 100.0)).clamp(0.0, taxable);
    final capPts = (maxInr / ptVal).floor();
    return customer.loyaltyPoints < capPts ? customer.loyaltyPoints : capPts;
  }

  double _pointValueInr() {
    final v = widget.appState.loyaltyConfig['pointValueInr'];
    final d = (v is num) ? v.toDouble() : 1.0;
    return d > 0 ? d : 1.0;
  }

  void _showAddServiceSheet() {
    CategoryServicePickerSheet.showAddToCart(
      context: context,
      catalog: widget.appState.catalog,
      title: "Add Service to Bill",
      onAdd: (s) {
        widget.appState.addServiceToCart(
          s,
          staffId: _selectedStylistId,
          staffName: _selectedStylist,
        );
      },
    );
  }

  void _editDiscountDialog() {
    final subtotal = widget.appState.cartSubtotal;
    final ctrl = TextEditingController(text: _discount > 0 ? _discount.toInt().toString() : '');
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Apply Salon Discount",
                      style: TextStyle(color: Color(0xFF36251D), fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Color(0xFF9A8678), size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  "Owner discount for this bill (Subtotal: ₹${subtotal.toInt()})",
                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildPresetChip("No Discount (₹0)", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _discount = 0.0;
                          widget.appState.discountAmount = 0.0;
                        });
                        Navigator.pop(ctx);
                      }, isSelected: _discount == 0),
                      const SizedBox(width: 8),
                      _buildPresetChip("5%", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _discount = ((subtotal * 0.05)).roundToDouble();
                          widget.appState.discountAmount = _discount;
                        });
                        Navigator.pop(ctx);
                      }),
                      const SizedBox(width: 8),
                      _buildPresetChip("10%", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _discount = ((subtotal * 0.10)).roundToDouble();
                          widget.appState.discountAmount = _discount;
                        });
                        Navigator.pop(ctx);
                      }),
                      const SizedBox(width: 8),
                      _buildPresetChip("15%", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _discount = ((subtotal * 0.15)).roundToDouble();
                          widget.appState.discountAmount = _discount;
                        });
                        Navigator.pop(ctx);
                      }),
                      const SizedBox(width: 8),
                      _buildPresetChip("20%", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _discount = ((subtotal * 0.20)).roundToDouble();
                          widget.appState.discountAmount = _discount;
                        });
                        Navigator.pop(ctx);
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.currency_rupee, color: Color(0xFF36251D), size: 18),
                    hintText: "Enter custom discount (₹)",
                    hintStyle: const TextStyle(color: Color(0xFF9A8678), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFFE8D8C4),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Color(0xFF36251D).withOpacity(0.1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF36251D)),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF36251D),
                      foregroundColor: const Color(0xFFF5ECE0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: () {
                      final val = double.tryParse(ctrl.text.trim()) ?? 0.0;
                      setState(() {
                        _manualDiscountOverride = true;
                        _discount = val.clamp(0.0, subtotal);
                        widget.appState.discountAmount = _discount;
                      });
                      Navigator.pop(ctx);
                    },
                    child: const Text("Apply Discount", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPresetChip(String label, VoidCallback onTap, {bool isSelected = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEFE2D1) : const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? const Color(0xFF36251D) : Color(0xFF36251D).withOpacity(0.1),
            width: isSelected ? 1.2 : 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? const Color(0xFF36251D) : Color(0xFF756257),
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5ECE0),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.appState,
          builder: (context, _) {
            final customer = widget.appState.posSelectedCustomer;
            final customerName = customer?.name ?? "Walk-in Customer";
            final customerPhone = customer?.phone ?? "Tap to link customer";

            final subtotal = widget.appState.cartSubtotal;
            final memPct = !_manualDiscountOverride ? widget.appState.membershipDiscountPercentFor(customer) : 0.0;
            final autoMemDiscount = (customer != null && memPct > 0) ? ((subtotal * memPct) / 100.0).clamp(0.0, subtotal) : 0.0;
            _discount = _manualDiscountOverride ? widget.appState.discountAmount.clamp(0.0, subtotal) : autoMemDiscount;
            final appliedDiscount = _discount;
            final maxPts = _calcMaxRedeemablePoints(customer, subtotal, appliedDiscount);
            final redeemedPts = _redeemLoyalty ? maxPts : 0;
            final ptVal = _pointValueInr();
            final loyaltyOff = (redeemedPts * ptVal).clamp(0.0, (subtotal - appliedDiscount).clamp(0.0, double.infinity));
            final totalPayable = (subtotal - appliedDiscount - loyaltyOff + _tipAmount).clamp(0.0, double.infinity);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Bar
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
                  padding: const EdgeInsets.fromLTRB(8, 4, 20, 12),
                  child: Row(
                    children: [
                      if (widget.showBackButton)
                        IconButton(
                          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
                          onPressed: () {
                            if (widget.onBack != null) {
                              widget.onBack!();
                            } else if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            }
                          },
                        )
                      else
                        const SizedBox(width: 12),
                      const Text(
                        "Billing (POS)",
                        style: TextStyle(color: Color(0xFF36251D), fontSize: 19, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),

                if (!widget.appState.canCurrentUserBill)
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8D8C4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF36251D).withOpacity(0.3)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.lock_outline_rounded, color: Color(0xFF36251D), size: 18),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Front Desk Receptionist handles checkout at this branch. Stylist self-billing is disabled.",
                            style: TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  )
                else if (widget.appState.isStaffGeofenceBlocked)
                  Container(
                    margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF9E3F35).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF9E3F35).withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.location_off_outlined, color: Color(0xFF9E3F35), size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            widget.appState.staffGeofenceBlockReason,
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: const Color(0xFF36251D),
                            foregroundColor: const Color(0xFFF5ECE0),
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            minimumSize: Size.zero,
                          ),
                          onPressed: widget.appState.isGeofenceBusy
                              ? null
                              : () async {
                                  try {
                                    if (widget.appState.isStaffCheckedIn) {
                                      await widget.appState.pingCurrentStaffLocation(silent: false);
                                    } else {
                                      await widget.appState.checkInCurrentStaff();
                                    }
                                  } catch (e) {
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text(e.toString()), backgroundColor: const Color(0xFF9E3F35)),
                                    );
                                  }
                                },
                          child: Text(
                            widget.appState.isStaffCheckedIn ? "Verify GPS" : "Check In",
                            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Customer Banner
                        GestureDetector(
                          onTap: _pickCustomer,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8D8C4),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: customer != null && customer.hasActiveMembership
                                    ? const Color(0xFF36251D).withValues(alpha: 0.5)
                                    : Color(0xFF36251D).withOpacity(0.08),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 19,
                                      backgroundColor: customer != null && customer.hasActiveMembership
                                          ? const Color(0xFF2B2612)
                                          : const Color(0xFF312E81),
                                      child: Text(
                                        customerName[0],
                                        style: TextStyle(
                                          color: customer != null && customer.hasActiveMembership
                                              ? const Color(0xFF36251D)
                                              : const Color(0xFFA5B4FC),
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
                                              Text(customerName, style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold)),
                                              if (customer != null && customer.hasActiveMembership) ...[
                                                const SizedBox(width: 6),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                                  decoration: BoxDecoration(
                                                    color: const Color(0xFF2B2612),
                                                    borderRadius: BorderRadius.circular(4),
                                                    border: Border.all(color: const Color(0xFF36251D).withValues(alpha: 0.4)),
                                                  ),
                                                  child: Text(
                                                    customer.membership,
                                                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 9.5, fontWeight: FontWeight.bold),
                                                  ),
                                                ),
                                              ],
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(customerPhone, style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12)),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.close, color: Color(0xFF9A8678), size: 18),
                                      onPressed: () {
                                        setState(() {
                                          _redeemLoyalty = false;
                                          _manualDiscountOverride = false;
                                          _discount = 0.0;
                                          widget.appState.setDiscountAmount(0.0);
                                        });
                                        widget.appState.setPosCustomer(null);
                                      },
                                    ),
                                  ],
                                ),
                                if (customer != null && customer.hasActiveMembership) ...[
                                  const SizedBox(height: 8),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFE2D1),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(color: const Color(0xFF36251D).withValues(alpha: 0.25)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.stars_rounded, color: Color(0xFF36251D), size: 14),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            "Universal All-Branches Member: Auto ${customer.membershipDiscountPercent.toInt()}% discount active",
                                            style: const TextStyle(
                                              color: Color(0xFF36251D),
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Stylist Selection Bar
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8D8C4),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.badge_outlined, color: Color(0xFF36251D), size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _selectedStylist.isNotEmpty
                                      ? (widget.appState.isSalonStaff
                                          ? "Stylist: $_selectedStylist (Self-Attributed)"
                                          : "Stylist: $_selectedStylist")
                                      : "Stylist: Tap to assign",
                                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ),
                              if (!widget.appState.isSalonStaff)
                                GestureDetector(
                                  onTap: _showStylistPickerSheet,
                                  child: const Text(
                                    "Change",
                                    style: TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Services & Products Header + Buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Services & Homecare Products", style: TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.bold)),
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: _showAddServiceSheet,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFE2D1),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: const Color(0xFF36251D).withOpacity(0.5)),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.content_cut, color: Color(0xFF36251D), size: 11),
                                        SizedBox(width: 4),
                                        Text("+ Service", style: TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: _showAddProductSheet,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEFE2D1),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: const Color(0xFF36251D).withOpacity(0.5)),
                                    ),
                                    child: const Row(
                                      children: [
                                        Icon(Icons.shopping_bag_outlined, color: Color(0xFF36251D), size: 11),
                                        SizedBox(width: 4),
                                        Text("+ Homecare", style: TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.bold)),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        // Cart Items
                        if (widget.appState.posCart.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8D8C4),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                            ),
                            child: Center(
                              child: Text("No services added. Tap 'Add Service' above.",
                                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 12)),
                            ),
                          ),

                        ...widget.appState.posCart.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final cartItem = entry.value;
                          final isProd = cartItem.isProduct;
                          final itemStylistLabel = (cartItem.staffName != null && cartItem.staffName!.trim().isNotEmpty)
                              ? cartItem.staffName!
                              : (_selectedStylist.isNotEmpty ? _selectedStylist : "Assign Stylist");
                          return Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8D8C4),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8D8C4),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    isProd ? Icons.shopping_bag_rounded : Icons.content_cut,
                                    color: const Color(0xFF36251D),
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(cartItem.name, style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                            decoration: BoxDecoration(
                                              color: isProd ? const Color(0xFF251A10) : const Color(0xFFEFE2D1),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: Text(
                                              isProd ? "HOMECARE" : "SERVICE",
                                              style: TextStyle(color: isProd ? const Color(0xFFF59E0B) : const Color(0xFF36251D), fontSize: 8.5, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        children: [
                                          Text("₹${cartItem.price.toInt()}", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12)),
                                          const SizedBox(width: 8),
                                          GestureDetector(
                                            onTap: widget.appState.isSalonStaff ? null : () => _showItemStylistPicker(idx),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFF5ECE0),
                                                borderRadius: BorderRadius.circular(6),
                                                border: Border.all(color: const Color(0xFF36251D).withOpacity(0.15)),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(Icons.person_outline, size: 11, color: Color(0xFF36251D)),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    itemStylistLabel,
                                                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 10.5, fontWeight: FontWeight.w600),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8D8C4),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: Color(0xFF36251D).withOpacity(0.1)),
                                  ),
                                  child: Row(
                                    children: [
                                      GestureDetector(
                                        onTap: () => widget.appState.updateCartItemQuantityAt(idx, -1),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                          child: Text("−", style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                      Text("${cartItem.quantity}", style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
                                      GestureDetector(
                                        onTap: () => widget.appState.updateCartItemQuantityAt(idx, 1),
                                        child: const Padding(
                                          padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                                          child: Text("+", style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold)),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                        const SizedBox(height: 16),

                        // Financial Breakdown Card
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8D8C4),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                          ),
                          child: Column(
                            children: [
                              _buildSummaryRow("Subtotal", "₹${subtotal.toInt()}"),
                              const SizedBox(height: 10),
                              GestureDetector(
                                onTap: _editDiscountDialog,
                                child: _buildSummaryRow("Discount (Tap to edit)", "-₹${appliedDiscount.toInt()}", valueColor: const Color(0xFF36251D)),
                              ),
                              if (maxPts > 0) ...[
                                const SizedBox(height: 6),
                                CheckboxListTile(
                                  contentPadding: EdgeInsets.zero,
                                  dense: true,
                                  activeColor: const Color(0xFF36251D),
                                  value: _redeemLoyalty,
                                  onChanged: (v) => setState(() => _redeemLoyalty = v ?? false),
                                  title: Text("Redeem $maxPts loyalty pts", style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.w600)),
                                  subtitle: Text("-₹${(maxPts * ptVal).toStringAsFixed(0)} off", style: const TextStyle(color: Color(0xFFA97843), fontSize: 11, fontWeight: FontWeight.bold)),
                                ),
                              ],
                              const SizedBox(height: 12),
                              // Tip for Stylists Section
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5ECE0),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _tipAmount > 0
                                        ? const Color(0xFFA97843)
                                        : const Color(0xFF36251D).withValues(alpha: 0.10),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Row(
                                          children: [
                                            Icon(Icons.volunteer_activism_outlined, color: Color(0xFFA97843), size: 16),
                                            SizedBox(width: 6),
                                            Text(
                                              "Tip for Stylists",
                                              style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          _tipAmount > 0 ? "+₹${_tipAmount.toInt()}" : "₹0",
                                          style: TextStyle(
                                            color: _tipAmount > 0 ? const Color(0xFFA97843) : const Color(0xFF756257),
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    SingleChildScrollView(
                                      scrollDirection: Axis.horizontal,
                                      child: Row(
                                        children: [
                                          _buildPresetChip("₹0", () => _setTip(0), isSelected: _tipAmount == 0),
                                          const SizedBox(width: 6),
                                          _buildPresetChip("₹50", () => _setTip(50), isSelected: _tipAmount == 50),
                                          const SizedBox(width: 6),
                                          _buildPresetChip("₹100", () => _setTip(100), isSelected: _tipAmount == 100),
                                          const SizedBox(width: 6),
                                          _buildPresetChip("₹200", () => _setTip(200), isSelected: _tipAmount == 200),
                                          const SizedBox(width: 6),
                                          _buildPresetChip(
                                            "10%",
                                            () => _setTip((subtotal * 0.10).roundToDouble()),
                                            isSelected: subtotal > 0 && (_tipAmount - (subtotal * 0.10).roundToDouble()).abs() < 0.5,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    TextField(
                                      controller: _tipCtrl,
                                      keyboardType: TextInputType.number,
                                      onChanged: (val) {
                                        final parsed = double.tryParse(val.trim()) ?? 0.0;
                                        setState(() => _tipAmount = parsed < 0 ? 0.0 : parsed.roundToDouble());
                                      },
                                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600),
                                      decoration: InputDecoration(
                                        prefixIcon: const Icon(Icons.currency_rupee, size: 15, color: Color(0xFF756257)),
                                        hintText: "Custom tip amount (optional)",
                                        hintStyle: const TextStyle(color: Color(0xFF9A8678), fontSize: 12),
                                        isDense: true,
                                        filled: true,
                                        fillColor: const Color(0xFFE8D8C4),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(10),
                                          borderSide: BorderSide.none,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Divider(color: Color(0xFFD9C8B3), height: 1),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text("Total Payable", style: TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.bold)),
                                  Text(
                                    "₹${totalPayable.round()}",
                                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Proceed to Payment Button
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed: (!widget.appState.canCurrentUserBillNow || widget.appState.posCart.isEmpty)
                                ? null
                                : () {
                                    final applyMem = !_manualDiscountOverride && customer != null;
                                    widget.appState.discountAmount = _manualDiscountOverride ? appliedDiscount : 0.0;
                                    widget.appState.tipAmount = _tipAmount;
                                    final itemsList = widget.appState.posCart
                                        .map((c) => {
                                              "name": c.name,
                                              "price": c.price,
                                              "qty": c.quantity,
                                              "type": c.type,
                                              "staffId": c.staffId ?? _selectedStylistId,
                                              "staffName": c.staffName ?? _selectedStylist,
                                            })
                                        .toList();
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => StaffPaymentScreen(
                                          appState: widget.appState,
                                          totalAmount: totalPayable.roundToDouble(),
                                          customerName: customerName,
                                          customerPhone: customerPhone,
                                          staffName: _selectedStylist,
                                          billedItems: itemsList,
                                          tipAmount: _tipAmount,
                                          loyaltyPointsRedeemed: redeemedPts,
                                          applyMembershipDiscount: applyMem,
                                        ),
                                      ),
                                    );
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF36251D),
                              disabledBackgroundColor: Color(0xFF9A8678),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              elevation: 0,
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  !widget.appState.canCurrentUserBill
                                      ? "Front Desk Handles Checkout"
                                      : (widget.appState.isStaffGeofenceBlocked
                                          ? (widget.appState.isStaffCheckedIn ? "Outside Salon Radius" : "Check In Inside Radius to Bill")
                                          : "Proceed to Payment"),
                                  style: const TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                if (widget.appState.canCurrentUserBillNow) ...[
                                  const SizedBox(width: 8),
                                  const Icon(Icons.arrow_forward_rounded, color: Color(0xFFF5ECE0), size: 18),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: Color(0xFF36251D).withOpacity(0.65), fontSize: 13)),
        Text(value, style: TextStyle(color: valueColor ?? Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }
}


import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/core/widgets/customer_picker_sheet.dart';
import 'package:ruvexi_mobile/features/pos/screens/payment_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const CheckoutScreen({super.key, required this.appState});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  double _customDiscountAmount = 0.0;
  double _selectedDiscountPercent = 0.0;
  bool _isPercentDiscount = false;
  bool _manualDiscountOverride = false;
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
    final customer = widget.appState.posSelectedCustomer;
    final memPct = widget.appState.membershipDiscountPercentFor(customer);
    if (customer != null && memPct > 0) {
      _isPercentDiscount = true;
      _selectedDiscountPercent = memPct;
      _manualDiscountOverride = false;
    } else if (widget.appState.discountAmount > 0) {
      _customDiscountAmount = widget.appState.discountAmount;
      _manualDiscountOverride = true;
    }
  }

  double get _subtotal => widget.appState.cartSubtotal;
  double get _discount {
    if (_isPercentDiscount) {
      return ((_subtotal * _selectedDiscountPercent) / 100.0).clamp(0.0, _subtotal);
    }
    return _customDiscountAmount.clamp(0.0, _subtotal);
  }

  int get _maxRedeemablePoints {
    final customer = widget.appState.posSelectedCustomer;
    if (customer == null) return 0;
    final cfg = widget.appState.loyaltyConfig;
    if (cfg['isEnabled'] == false) return 0;
    final minPts = (cfg['minRedeemPoints'] is num) ? (cfg['minRedeemPoints'] as num).toInt() : 100;
    if (customer.loyaltyPoints < minPts) return 0;
    final ptValRaw = (cfg['pointValueInr'] is num) ? (cfg['pointValueInr'] as num).toDouble() : 1.0;
    final ptVal = ptValRaw > 0 ? ptValRaw : 1.0;
    final maxPct = (cfg['maxRedeemPercent'] is num) ? (cfg['maxRedeemPercent'] as num).toDouble() : 50.0;
    final taxable = (_subtotal - _discount).clamp(0.0, double.infinity);
    final maxInr = (taxable * (maxPct / 100.0)).clamp(0.0, taxable);
    final byCap = (maxInr / ptVal).floor();
    return customer.loyaltyPoints < byCap ? customer.loyaltyPoints : byCap;
  }

  int get _redeemedPointsCount => _redeemLoyalty ? _maxRedeemablePoints : 0;
  double get _loyaltyDiscountInr {
    final cfg = widget.appState.loyaltyConfig;
    final ptValRaw = (cfg['pointValueInr'] is num) ? (cfg['pointValueInr'] as num).toDouble() : 1.0;
    final ptVal = ptValRaw > 0 ? ptValRaw : 1.0;
    return (_redeemedPointsCount * ptVal).clamp(0.0, (_subtotal - _discount).clamp(0.0, double.infinity));
  }

  double get _totalPayable => (_subtotal - _discount - _loyaltyDiscountInr + _tipAmount).clamp(0.0, double.infinity);

  void _openDiscountDialog() {
    int mode = _isPercentDiscount ? 1 : 0; // 0: Rupees (₹), 1: Percent (%)
    final ctrl = TextEditingController(
      text: _isPercentDiscount
          ? (_selectedDiscountPercent > 0 ? _selectedDiscountPercent.toInt().toString() : '')
          : (_customDiscountAmount > 0 ? _customDiscountAmount.toInt().toString() : ''),
    );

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
                      "Set Salon Discount",
                      style: TextStyle(color: Color(0xFF36251D), fontSize: 17, fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Color(0xFF9A8678), size: 20),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                Text(
                  "Decide custom discount for this bill (Subtotal: ₹${_subtotal.toInt()})",
                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                ),
                const SizedBox(height: 16),

                // Toggle: Flat Amount (₹) vs Percentage (%)
                Container(
                  height: 40,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8D8C4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setSheetState(() => mode = 0),
                          child: Container(
                            decoration: BoxDecoration(
                              color: mode == 0 ? const Color(0xFF36251D) : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              "Flat Amount (₹)",
                              style: TextStyle(
                                color: mode == 0 ? Color(0xFFF5ECE0) : Color(0xFF756257),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: () => setSheetState(() => mode = 1),
                          child: Container(
                            decoration: BoxDecoration(
                              color: mode == 1 ? const Color(0xFF36251D) : Colors.transparent,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              "Percentage (%)",
                              style: TextStyle(
                                color: mode == 1 ? Color(0xFFF5ECE0) : Color(0xFF756257),
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Quick percentage / amount chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildPresetChip("No Discount (₹0)", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _isPercentDiscount = false;
                          _customDiscountAmount = 0.0;
                          _selectedDiscountPercent = 0.0;
                          widget.appState.discountAmount = 0.0;
                        });
                        Navigator.pop(ctx);
                      }, isSelected: _discount == 0),
                      const SizedBox(width: 8),
                      _buildPresetChip("5%", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _isPercentDiscount = true;
                          _selectedDiscountPercent = 5.0;
                          _customDiscountAmount = ((_subtotal * 0.05)).roundToDouble();
                          widget.appState.discountAmount = _customDiscountAmount;
                        });
                        Navigator.pop(ctx);
                      }, isSelected: _isPercentDiscount && _selectedDiscountPercent == 5),
                      const SizedBox(width: 8),
                      _buildPresetChip("10%", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _isPercentDiscount = true;
                          _selectedDiscountPercent = 10.0;
                          _customDiscountAmount = ((_subtotal * 0.10)).roundToDouble();
                          widget.appState.discountAmount = _customDiscountAmount;
                        });
                        Navigator.pop(ctx);
                      }, isSelected: _isPercentDiscount && _selectedDiscountPercent == 10),
                      const SizedBox(width: 8),
                      _buildPresetChip("15%", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _isPercentDiscount = true;
                          _selectedDiscountPercent = 15.0;
                          _customDiscountAmount = ((_subtotal * 0.15)).roundToDouble();
                          widget.appState.discountAmount = _customDiscountAmount;
                        });
                        Navigator.pop(ctx);
                      }, isSelected: _isPercentDiscount && _selectedDiscountPercent == 15),
                      const SizedBox(width: 8),
                      _buildPresetChip("20%", () {
                        setState(() {
                          _manualDiscountOverride = true;
                          _isPercentDiscount = true;
                          _selectedDiscountPercent = 20.0;
                          _customDiscountAmount = ((_subtotal * 0.20)).roundToDouble();
                          widget.appState.discountAmount = _customDiscountAmount;
                        });
                        Navigator.pop(ctx);
                      }, isSelected: _isPercentDiscount && _selectedDiscountPercent == 20),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Custom Value Input Field
                TextField(
                  controller: ctrl,
                  keyboardType: TextInputType.number,
                  autofocus: true,
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                  decoration: InputDecoration(
                    prefixIcon: Icon(
                      mode == 0 ? Icons.currency_rupee : Icons.percent,
                      color: const Color(0xFF36251D),
                      size: 18,
                    ),
                    hintText: mode == 0 ? "Enter discount in ₹ (e.g. 100)" : "Enter discount % (e.g. 12)",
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
                const SizedBox(height: 20),

                // Apply button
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
                        if (mode == 1) {
                          _isPercentDiscount = true;
                          _selectedDiscountPercent = val.clamp(0.0, 100.0);
                          _customDiscountAmount = ((_subtotal * _selectedDiscountPercent) / 100.0).roundToDouble();
                        } else {
                          _isPercentDiscount = false;
                          _customDiscountAmount = val.clamp(0.0, _subtotal);
                          _selectedDiscountPercent = _subtotal > 0 ? ((_customDiscountAmount / _subtotal) * 100.0).roundToDouble() : 0.0;
                        }
                        widget.appState.discountAmount = _customDiscountAmount;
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

  void _addMoreServices() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Add Service to Bill",
              style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            ...widget.appState.catalog.map(
              (s) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.content_cut, color: Color(0xFF36251D)),
                title: Text(s.name, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600)),
                subtitle: Text("₹${s.price.toInt()}", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5))),
                trailing: const Icon(Icons.add_circle_outline, color: Color(0xFF36251D)),
                onTap: () {
                  setState(() {
                    widget.appState.addServiceToCart(s);
                  });
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final customer = widget.appState.posSelectedCustomer ??
        Customer(
          id: "cst_walkin",
          name: "Walk-in Guest",
          phone: "Tap to assign or register client",
          email: "",
          visitsCount: 1,
          totalSpent: 0,
        );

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
          "Checkout",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Customer Bar
            GestureDetector(
              onTap: () {
                CustomerPickerSheet.show(
                  context: context,
                  appState: widget.appState,
                  onSelected: (selCustomer) {
                    setState(() {
                      _redeemLoyalty = false;
                      _manualDiscountOverride = false;
                      final memPct = widget.appState.membershipDiscountPercentFor(selCustomer);
                      if (selCustomer != null && memPct > 0) {
                        _isPercentDiscount = true;
                        _selectedDiscountPercent = memPct;
                        _customDiscountAmount = 0.0;
                      } else {
                        _isPercentDiscount = false;
                        _selectedDiscountPercent = 0.0;
                        _customDiscountAmount = 0.0;
                      }
                      widget.appState.discountAmount = 0.0;
                    });
                  },
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8D8C4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: widget.appState.posSelectedCustomer != null
                        ? (customer.hasActiveMembership
                            ? const Color(0xFF36251D).withValues(alpha: 0.5)
                            : const Color(0xFF36251D).withOpacity(0.5))
                        : Color(0xFF36251D).withOpacity(0.08),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: widget.appState.posSelectedCustomer != null
                              ? (customer.hasActiveMembership ? const Color(0xFF2B2612) : const Color(0xFFEFE2D1))
                              : const Color(0xFFE8D8C4),
                          child: Text(
                            customer.name.isNotEmpty ? customer.name.substring(0, 1).toUpperCase() : "W",
                            style: TextStyle(
                              color: widget.appState.posSelectedCustomer != null
                                  ? (customer.hasActiveMembership ? const Color(0xFF36251D) : const Color(0xFF36251D))
                                  : Color(0xFF756257),
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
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
                                  Text(
                                    customer.name,
                                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                                  ),
                                  if (widget.appState.posSelectedCustomer != null) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: customer.hasActiveMembership ? const Color(0xFF2B2612) : const Color(0xFFEFE2D1),
                                        borderRadius: BorderRadius.circular(4),
                                        border: customer.hasActiveMembership ? Border.all(color: const Color(0xFF36251D).withValues(alpha: 0.5)) : null,
                                      ),
                                      child: Text(
                                        customer.hasActiveMembership ? customer.membership : "Selected",
                                        style: TextStyle(
                                          color: customer.hasActiveMembership ? const Color(0xFF36251D) : const Color(0xFF36251D),
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                customer.phone.isNotEmpty ? customer.phone : "Tap to link or add new customer",
                                style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8D8C4),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: const Color(0xFF36251D).withOpacity(0.35)),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.person_add_alt, size: 14, color: Color(0xFF36251D)),
                              SizedBox(width: 4),
                              Text(
                                "Change / Add",
                                style: TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (customer.hasActiveMembership) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFE2D1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF36251D).withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.stars_rounded, color: Color(0xFF36251D), size: 15),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                "Universal Cross-Branch Access • Auto ${customer.membershipDiscountPercent.toInt()}% Member Privilege Applied",
                                style: const TextStyle(
                                  color: Color(0xFF36251D),
                                  fontSize: 11,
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

            // Services Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Services (${widget.appState.posCart.length})",
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.bold),
                ),
                GestureDetector(
                  onTap: _addMoreServices,
                  child: const Text(
                    "Add More",
                    style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Items List
            ...widget.appState.posCart.map((cartItem) {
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
                    Icon(cartItem.isProduct ? Icons.shopping_bag_rounded : Icons.content_cut, color: const Color(0xFF36251D), size: 18),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            cartItem.name,
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "₹${cartItem.price.toInt()}",
                            style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    // Stepper
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Color(0xFF36251D).withOpacity(0.1)),
                      ),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                widget.appState.updateCartQuantity(cartItem.id, -1);
                              });
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              child: Text("-", style: TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold)),
                            ),
                          ),
                          Text(
                            "${cartItem.quantity}",
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                          ),
                          GestureDetector(
                            onTap: () {
                              setState(() {
                                widget.appState.updateCartQuantity(cartItem.id, 1);
                              });
                            },
                            child: const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              child: Text("+", style: TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold)),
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

            // Summary Breakdown
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: Column(
                children: [
                  _buildSummaryRow("Subtotal", "₹${_subtotal.toInt()}"),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onTap: _openDiscountDialog,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: _discount > 0 ? const Color(0xFFEFE2D1).withOpacity(0.4) : const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _discount > 0 ? const Color(0xFF36251D).withOpacity(0.5) : Color(0xFF36251D).withOpacity(0.1),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.local_offer_outlined, color: Color(0xFF36251D), size: 15),
                              const SizedBox(width: 8),
                              Text(
                                _discount > 0
                                    ? "Discount (${_isPercentDiscount ? '${_selectedDiscountPercent.toInt()}%' : '₹${_discount.toInt()}'})"
                                    : "Discount (Tap to set)",
                                style: TextStyle(
                                  color: _discount > 0 ? const Color(0xFF36251D) : Color(0xFF756257),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Text(
                                _discount > 0 ? "-₹${_discount.toInt()}" : "₹0",
                                style: const TextStyle(
                                  color: Color(0xFF36251D),
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(Icons.edit_outlined, color: Color(0xFF36251D), size: 14),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_maxRedeemablePoints > 0) ...[
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      activeColor: const Color(0xFF36251D),
                      value: _redeemLoyalty,
                      onChanged: (v) => setState(() => _redeemLoyalty = v ?? false),
                      title: Text(
                        "Redeem $_maxRedeemablePoints loyalty pts",
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 12.5, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        "-₹${(_maxRedeemablePoints * ((widget.appState.loyaltyConfig['pointValueInr'] is num && (widget.appState.loyaltyConfig['pointValueInr'] as num) > 0) ? (widget.appState.loyaltyConfig['pointValueInr'] as num).toDouble() : 1.0)).toStringAsFixed(0)} off",
                        style: const TextStyle(color: Color(0xFFA97843), fontSize: 11.5, fontWeight: FontWeight.bold),
                      ),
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
                                () => _setTip((_subtotal * 0.10).roundToDouble()),
                                isSelected: _subtotal > 0 && (_tipAmount - (_subtotal * 0.10).roundToDouble()).abs() < 0.5,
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
                      const Text(
                        "Total Payable",
                        style: TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "₹${_totalPayable.toInt()}",
                        style: const TextStyle(
                          color: Color(0xFF36251D),
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Proceed to Payment Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  if (widget.appState.posCart.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Cart is empty. Add a service first.")),
                    );
                    return;
                  }
                  widget.appState.discountAmount = _manualDiscountOverride ? _discount : 0.0;
                  widget.appState.tipAmount = _tipAmount;
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => PaymentScreen(
                        appState: widget.appState,
                        amount: _totalPayable,
                        customerName: customer.name,
                        tipAmount: _tipAmount,
                        loyaltyPointsRedeemed: _redeemedPointsCount,
                        applyMembershipDiscount: !_manualDiscountOverride && widget.appState.posSelectedCustomer != null,
                      ),
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF36251D),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Proceed to Payment",
                      style: TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    SizedBox(width: 8),
                    Icon(Icons.arrow_forward_rounded, color: Color(0xFFF5ECE0), size: 18),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(color: Color(0xFF36251D).withOpacity(0.65), fontSize: 13),
        ),
        Text(
          value,
          style: TextStyle(color: valueColor ?? Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}


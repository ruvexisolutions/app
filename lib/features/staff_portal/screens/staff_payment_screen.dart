import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/shared/widgets/ruvexi_logo.dart';
import 'package:ruvexi_mobile/shared/widgets/upi_qr_dialog.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/checkout_complete_screen.dart';

class StaffPaymentScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final double totalAmount;
  final String customerName;
  final String customerPhone;
  final String staffName;
  final List<Map<String, dynamic>> billedItems;
  final double tipAmount;
  final int loyaltyPointsRedeemed;
  final bool applyMembershipDiscount;

  const StaffPaymentScreen({
    super.key,
    required this.appState,
    required this.totalAmount,
    required this.customerName,
    this.customerPhone = "",
    this.staffName = "",
    this.billedItems = const [],
    this.tipAmount = 0.0,
    this.loyaltyPointsRedeemed = 0,
    this.applyMembershipDiscount = true,
  });

  @override
  State<StaffPaymentScreen> createState() => _StaffPaymentScreenState();
}

class _StaffPaymentScreenState extends State<StaffPaymentScreen> {
  int _selectedMethod = 0; // 0: UPI, 1: Card, 2: Cash, 3: Split Payment
  bool _isProcessing = false;
  late final TextEditingController _splitCashCtrl;
  late final TextEditingController _splitUpiCtrl;
  final TextEditingController _pendingNoteCtrl = TextEditingController();
  bool _updatingSplit = false;

  @override
  void initState() {
    super.initState();
    final halfCash = double.parse((widget.totalAmount / 2).toStringAsFixed(2));
    final remUpi = double.parse((widget.totalAmount - halfCash).clamp(0.0, double.infinity).toStringAsFixed(2));
    _splitCashCtrl = TextEditingController(text: halfCash % 1 == 0 ? halfCash.toInt().toString() : halfCash.toStringAsFixed(2));
    _splitUpiCtrl = TextEditingController(text: remUpi % 1 == 0 ? remUpi.toInt().toString() : remUpi.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _splitCashCtrl.dispose();
    _splitUpiCtrl.dispose();
    _pendingNoteCtrl.dispose();
    super.dispose();
  }

  void _onSplitCashChanged(String val) {
    if (_updatingSplit) return;
    _updatingSplit = true;
    final cash = (double.tryParse(val.trim()) ?? 0.0).clamp(0.0, widget.totalAmount);
    final upi = (widget.totalAmount - cash).clamp(0.0, widget.totalAmount);
    _splitUpiCtrl.text = upi % 1 == 0 ? upi.toInt().toString() : upi.toStringAsFixed(2);
    _updatingSplit = false;
    setState(() {});
  }

  void _onSplitUpiChanged(String val) {
    if (_updatingSplit) return;
    _updatingSplit = true;
    final upi = (double.tryParse(val.trim()) ?? 0.0).clamp(0.0, widget.totalAmount);
    final cash = (widget.totalAmount - upi).clamp(0.0, widget.totalAmount);
    _splitCashCtrl.text = cash % 1 == 0 ? cash.toInt().toString() : cash.toStringAsFixed(2);
    _updatingSplit = false;
    setState(() {});
  }

  final List<Map<String, dynamic>> _methods = [
    {
      "title": "Google Pay",
      "subtitle": "GPay instant settlement",
      "icon": Icons.account_balance_wallet_rounded,
      "tag": "Google Pay",
    },
    {
      "title": "PhonePe",
      "subtitle": "PhonePe instant UPI payment",
      "icon": Icons.phone_android_rounded,
      "tag": "PhonePe",
    },
    {
      "title": "UPI / QR Code",
      "subtitle": "Scan with any UPI app",
      "icon": Icons.qr_code_2_rounded,
      "tag": "UPI",
    },
    {
      "title": "Cash",
      "subtitle": "Direct physical counter cash",
      "icon": Icons.payments_outlined,
      "tag": "Cash",
    },
    {
      "title": "Card",
      "subtitle": "Credit / Debit POS machine",
      "icon": Icons.credit_card_rounded,
      "tag": "Card",
    },
    {
      "title": "Split Payment",
      "subtitle": "Split Cash & UPI",
      "icon": Icons.call_split_rounded,
      "tag": "SPLIT",
    },
    {
      "title": "Pending / Pay Later",
      "subtitle": "Save unpaid bill & collect later",
      "icon": Icons.schedule_rounded,
      "tag": "PENDING",
    },
  ];

  Future<void> _completePayment() async {
    final tag = _methods[_selectedMethod]["tag"] as String;
    if (tag == "UPI" || tag == "Google Pay" || tag == "PhonePe") {
      final invNum = "RVX-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000000}";
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => UpiQrModalDialog(
          appState: widget.appState,
          amount: widget.totalAmount,
          customerName: widget.customerName,
          invoiceNumber: invNum,
          onPaymentConfirmed: () => _executeStaffCheckoutBackend(tag, invNum),
        ),
      );
      return;
    }
    if (tag == "SPLIT") {
      final cashAmt = double.tryParse(_splitCashCtrl.text.trim()) ?? -1;
      final upiAmt = double.tryParse(_splitUpiCtrl.text.trim()) ?? -1;
      if (cashAmt < 0 || upiAmt < 0 || (cashAmt + upiAmt - widget.totalAmount).abs() > 0.01) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Cash + UPI must equal ₹${widget.totalAmount.toStringAsFixed(2)}"),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
      await _executeStaffCheckoutBackend("SPLIT", null, {'cash': cashAmt, 'upi': upiAmt});
      return;
    }
    if (tag == "PENDING") {
      await _executeStaffCheckoutBackendImpl(
        "PENDING",
        null,
        null,
        invoiceStatus: 'pending',
        notes: _pendingNoteCtrl.text.trim().isNotEmpty
            ? _pendingNoteCtrl.text.trim()
            : 'Customer payment pending',
      );
      return;
    }
    await _executeStaffCheckoutBackend(tag);
  }

  Future<void> _executeStaffCheckoutBackend(
    String tag, [
    String? explicitInvoiceNum,
    Map<String, double>? splitBreakdown,
  ]) =>
      _executeStaffCheckoutBackendImpl(tag, explicitInvoiceNum, splitBreakdown);

  Future<void> _executeStaffCheckoutBackendImpl(
    String tag,
    String? explicitInvoiceNum,
    Map<String, double>? splitBreakdown, {
    String invoiceStatus = 'paid',
    String? notes,
  }) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final invNum = explicitInvoiceNum ?? "RVX-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000000}";
    Map<String, dynamic> savedInv;
    try {
      savedInv = await widget.appState.completeStaffCheckout(
        method: tag,
        amount: widget.totalAmount,
        invoiceNumber: invNum,
        staffName: widget.staffName,
        splitBreakdown: splitBreakdown,
        loyaltyPointsRedeemed: widget.loyaltyPointsRedeemed,
        applyMembershipDiscount: widget.applyMembershipDiscount,
        tipAmount: widget.tipAmount,
        status: invoiceStatus,
        notes: notes,
      );
    } on RuvexiApiException catch (e) {
      debugPrint("Staff payment rejected: $e");
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: const Color(0xFFB91C1C),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    } catch (e) {
      debugPrint("Staff payment failed: $e");
      if (!mounted) return;
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Payment failed to save: ${e.toString().replaceFirst('Exception: ', '')}"),
          backgroundColor: const Color(0xFFB91C1C),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (!mounted) return;
    setState(() => _isProcessing = false);

    final finalAmt = (savedInv['grandTotal'] is num)
        ? (savedInv['grandTotal'] as num).toDouble()
        : widget.totalAmount;
    final finalInvNum = (savedInv['invoiceNumber'] ?? invNum).toString();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => CheckoutCompleteScreen(
          appState: widget.appState,
          amount: finalAmt,
          customerName: widget.customerName,
          customerPhone: widget.customerPhone,
          paymentMethod: tag,
          billedItems: widget.billedItems,
          invoiceNumber: finalInvNum,
          invoiceId: (savedInv['id'] ?? '').toString(),
          tipAmount: widget.tipAmount,
          isPending: invoiceStatus == 'pending',
        ),
      ),
      (route) => route.isFirst,
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    "Payment",
                    style: TextStyle(color: Color(0xFF36251D), fontSize: 19, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Total Amount Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFE2D1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.account_balance_wallet_outlined, color: Color(0xFF36251D), size: 22),
                          ),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Total Amount",
                                style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "₹${widget.totalAmount.toInt()}",
                                style: const TextStyle(color: Color(0xFF36251D), fontSize: 24, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    const Text(
                      "Select Payment Method",
                      style: TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 14),

                    // Methods List
                    ...List.generate(_methods.length, (idx) {
                      final m = _methods[idx];
                      final isSelected = _selectedMethod == idx;
                      final subtitle = m["subtitle"] as String;

                      return GestureDetector(
                        onTap: () => setState(() => _selectedMethod = idx),
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE8D8C4),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isSelected ? const Color(0xFF36251D) : Color(0xFF36251D).withOpacity(0.08),
                              width: isSelected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                m["icon"] as IconData,
                                color: isSelected ? const Color(0xFF36251D) : Color(0xFF756257),
                                size: 22,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m["title"] as String,
                                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                                    ),
                                    if (subtitle.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        subtitle,
                                        style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected ? const Color(0xFF36251D) : Color(0xFF9A8678),
                                    width: 2,
                                  ),
                                ),
                                child: isSelected
                                    ? Center(
                                        child: Container(
                                          width: 10,
                                          height: 10,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Color(0xFF36251D),
                                          ),
                                        ),
                                      )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      );
                    }),

                    if (_methods[_selectedMethod]["tag"] == "SPLIT")
                      Container(
                        margin: const EdgeInsets.only(top: 4, bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFE2D1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFF36251D).withOpacity(0.4)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Split Cash & UPI Breakdown",
                              style: TextStyle(color: Color(0xFF36251D), fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _splitCashCtrl,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    onChanged: _onSplitCashChanged,
                                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                                    decoration: InputDecoration(
                                      labelText: "Cash (₹)",
                                      labelStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12),
                                      filled: true,
                                      fillColor: const Color(0xFFE8D8C4),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    controller: _splitUpiCtrl,
                                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                                    onChanged: _onSplitUpiChanged,
                                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                                    decoration: InputDecoration(
                                      labelText: "UPI (₹)",
                                      labelStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12),
                                      filled: true,
                                      fillColor: const Color(0xFFE8D8C4),
                                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                    if (_methods[_selectedMethod]["tag"] == "PENDING")
                      Container(
                        margin: const EdgeInsets.only(top: 4, bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFE2D1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFA97843).withValues(alpha: 0.5)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "Pending Payment Note (Optional)",
                              style: TextStyle(color: Color(0xFF36251D), fontSize: 12.5, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _pendingNoteCtrl,
                              style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                              decoration: InputDecoration(
                                hintText: "e.g. Client will pay tomorrow via UPI",
                                hintStyle: const TextStyle(color: Color(0xFF9A8678), fontSize: 12),
                                filled: true,
                                fillColor: const Color(0xFFF5ECE0),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                              ),
                            ),
                          ],
                        ),
                      ),

                    const SizedBox(height: 28),

                    // Complete Payment Button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: _isProcessing ? null : _completePayment,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF36251D),
                          disabledBackgroundColor: const Color(0xFFEFE2D1),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: _isProcessing
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(color: Color(0xFFF5ECE0), strokeWidth: 2.5),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    _methods[_selectedMethod]["tag"] == "PENDING"
                                        ? "Save as Pending (₹${widget.totalAmount.toStringAsFixed(0)})"
                                        : (_selectedMethod <= 2
                                            ? "Show UPI QR Code (₹${widget.totalAmount.toStringAsFixed(0)})"
                                            : "Complete Payment"),
                                    style: const TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(width: 8),
                                  Icon(
                                    _methods[_selectedMethod]["tag"] == "PENDING"
                                        ? Icons.schedule_rounded
                                        : (_selectedMethod <= 2 ? Icons.qr_code_rounded : Icons.check_rounded),
                                    color: const Color(0xFFF5ECE0),
                                    size: 18,
                                  ),
                                ],
                              ),
                      ),
                    ),
                    const SizedBox(height: 30),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


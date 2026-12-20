import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ruvexi_mobile/core/network/api_config.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/shared/widgets/upi_qr_dialog.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/checkout_complete_screen.dart';

class PaymentScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final double amount;
  final String customerName;
  final double tipAmount;
  final int loyaltyPointsRedeemed;
  final bool applyMembershipDiscount;

  const PaymentScreen({
    super.key,
    required this.appState,
    required this.amount,
    this.customerName = "Walk-in Guest",
    this.tipAmount = 0.0,
    this.loyaltyPointsRedeemed = 0,
    this.applyMembershipDiscount = true,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  int _selectedMethodIndex = 0; // 0: UPI, 1: Card, 2: Cash, 3: Split
  bool _isProcessing = false;
  late final TextEditingController _splitCashCtrl;
  late final TextEditingController _splitUpiCtrl;
  final TextEditingController _pendingNoteCtrl = TextEditingController();
  bool _updatingSplit = false;

  @override
  void initState() {
    super.initState();
    final halfCash = double.parse((widget.amount / 2).toStringAsFixed(2));
    final remUpi = double.parse((widget.amount - halfCash).clamp(0.0, double.infinity).toStringAsFixed(2));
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
    final cash = (double.tryParse(val.trim()) ?? 0.0).clamp(0.0, widget.amount);
    final upi = (widget.amount - cash).clamp(0.0, widget.amount);
    _splitUpiCtrl.text = upi % 1 == 0 ? upi.toInt().toString() : upi.toStringAsFixed(2);
    _updatingSplit = false;
    setState(() {});
  }

  void _onSplitUpiChanged(String val) {
    if (_updatingSplit) return;
    _updatingSplit = true;
    final upi = (double.tryParse(val.trim()) ?? 0.0).clamp(0.0, widget.amount);
    final cash = (widget.amount - upi).clamp(0.0, widget.amount);
    _splitCashCtrl.text = cash % 1 == 0 ? cash.toInt().toString() : cash.toStringAsFixed(2);
    _updatingSplit = false;
    setState(() {});
  }

  final List<Map<String, dynamic>> _methods = [
    {
      "title": "Google Pay",
      "subtitle": "GPay instant counter settlement",
      "icon": Icons.account_balance_wallet_rounded,
      "tag": "Google Pay",
    },
    {
      "title": "PhonePe",
      "subtitle": "PhonePe instant UPI settlement",
      "icon": Icons.phone_android_rounded,
      "tag": "PhonePe",
    },
    {
      "title": "UPI / QR Code",
      "subtitle": "Scan with any UPI QR App",
      "icon": Icons.qr_code_2_rounded,
      "tag": "UPI",
    },
    {
      "title": "Cash",
      "subtitle": "Direct physical counter currency",
      "icon": Icons.payments_outlined,
      "tag": "CASH",
    },
    {
      "title": "Card",
      "subtitle": "Credit / Debit Card POS",
      "icon": Icons.credit_card_rounded,
      "tag": "CARD",
    },
    {
      "title": "Split Payment",
      "subtitle": "Split between Cash & UPI",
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

  Future<void> _collectPayment() async {
    final activeCustomerName = widget.appState.posSelectedCustomer?.name ?? (widget.customerName.isNotEmpty ? widget.customerName : "Walk-in Guest");
    final methodTag = _methods[_selectedMethodIndex]["tag"] as String;
    if (methodTag == "UPI" || methodTag == "Google Pay" || methodTag == "PhonePe") {
      final invNum = "RVX-${DateTime.now().millisecondsSinceEpoch % 100000}";
      showDialog(
        context: context,
        barrierDismissible: true,
        builder: (ctx) => UpiQrModalDialog(
          appState: widget.appState,
          amount: widget.amount,
          customerName: activeCustomerName,
          invoiceNumber: invNum,
          onPaymentConfirmed: () => _executePaymentBackend(methodTag, invNum),
        ),
      );
      return;
    }
    if (methodTag == "SPLIT") {
      final cashAmt = double.tryParse(_splitCashCtrl.text.trim()) ?? -1;
      final upiAmt = double.tryParse(_splitUpiCtrl.text.trim()) ?? -1;
      if (cashAmt < 0 || upiAmt < 0 || (cashAmt + upiAmt - widget.amount).abs() > 0.01) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Cash + UPI must equal ₹${widget.amount.toStringAsFixed(2)}"),
            backgroundColor: Colors.redAccent,
          ),
        );
        return;
      }
      await _executePaymentBackend("SPLIT", null, {'cash': cashAmt, 'upi': upiAmt});
      return;
    }
    if (methodTag == "PENDING") {
      await _executePaymentBackendImpl(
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
    await _executePaymentBackend(methodTag);
  }

  Future<void> _executePaymentBackend(
    String methodTag, [
    String? explicitInvoiceNum,
    Map<String, double>? splitBreakdown,
  ]) =>
      _executePaymentBackendImpl(methodTag, explicitInvoiceNum, splitBreakdown);

  Future<void> _executePaymentBackendImpl(
    String methodTag,
    String? explicitInvoiceNum,
    Map<String, double>? splitBreakdown, {
    String invoiceStatus = 'paid',
    String? notes,
  }) async {
    if (_isProcessing) return;
    setState(() => _isProcessing = true);

    final activeCustomerName = widget.appState.posSelectedCustomer?.name ?? (widget.customerName.isNotEmpty ? widget.customerName : "Walk-in Guest");
    final billed = widget.appState.posCart
        .map((c) => {
              'name': c.name,
              'price': c.price,
              'qty': c.quantity,
              'type': c.type,
              'staffName': c.staffName ?? '',
            })
        .toList();
    final customerPhone = widget.appState.posSelectedCustomer?.phone ?? '';

    final invNum = explicitInvoiceNum ?? "RVX-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch % 1000000}";

    Map<String, dynamic> savedInv;
    try {
      savedInv = await widget.appState.completePayment(
        method: methodTag,
        amount: widget.amount,
        invoiceNumber: invNum,
        splitBreakdown: splitBreakdown,
        loyaltyPointsRedeemed: widget.loyaltyPointsRedeemed,
        applyMembershipDiscount: widget.applyMembershipDiscount,
        tipAmount: widget.tipAmount,
        status: invoiceStatus,
        notes: notes,
      );
    } on RuvexiApiException catch (e) {
      debugPrint("Payment completion rejected: $e");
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
      debugPrint("Payment completion failed: $e");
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
        : widget.amount;
    final finalInvNum = (savedInv['invoiceNumber'] ?? invNum).toString();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => CheckoutCompleteScreen(
          appState: widget.appState,
          amount: finalAmt,
          customerName: activeCustomerName,
          customerPhone: customerPhone,
          paymentMethod: methodTag,
          billedItems: billed,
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
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5ECE0),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Payment",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Amount to Pay Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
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
                    child: const Icon(Icons.receipt_long_rounded, color: Color(0xFF36251D), size: 24),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Amount to Pay",
                        style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "₹${widget.amount.toInt()}",
                        style: const TextStyle(
                          color: Color(0xFF36251D),
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Select Payment Method Header
            const Text(
              "Select Payment Method",
              style: TextStyle(
                color: Color(0xFF36251D),
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 14),

            // Options
            ...List.generate(_methods.length, (index) {
              final item = _methods[index];
              final isSelected = _selectedMethodIndex == index;

              return GestureDetector(
                onTap: () => setState(() => _selectedMethodIndex = index),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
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
                      Icon(item["icon"] as IconData, color: isSelected ? const Color(0xFF36251D) : Color(0xFF756257), size: 22),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item["title"] as String,
                              style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item["subtitle"] as String,
                              style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 11),
                            ),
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
                          color: isSelected ? const Color(0xFF36251D) : Colors.transparent,
                        ),
                        child: isSelected
                            ? const Icon(Icons.check, size: 12, color: Color(0xFFF5ECE0))
                            : null,
                      ),
                    ],
                  ),
                ),
              );
            }),

            if (_methods[_selectedMethodIndex]["tag"] == "SPLIT")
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

            if (_methods[_selectedMethodIndex]["tag"] == "PENDING")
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

            const SizedBox(height: 36),

            // Collect Payment Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _collectPayment,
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
                    : Text(
                        _methods[_selectedMethodIndex]["tag"] == "PENDING"
                            ? "Save as Pending (₹${widget.amount.toStringAsFixed(0)})"
                            : (_selectedMethodIndex <= 2
                                ? "Show UPI QR Code (₹${widget.amount.toStringAsFixed(0)})"
                                : "Collect Payment ₹${widget.amount.toStringAsFixed(0)}"),
                        style: const TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

class EditInvoiceSheet extends StatefulWidget {
  final RuvexiAppState appState;
  final Map<String, dynamic> invoice;
  final ValueChanged<Map<String, dynamic>>? onSaved;

  const EditInvoiceSheet({
    super.key,
    required this.appState,
    required this.invoice,
    this.onSaved,
  });

  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    required RuvexiAppState appState,
    required Map<String, dynamic> invoice,
  }) {
    return showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EditInvoiceSheet(appState: appState, invoice: invoice),
    );
  }

  @override
  State<EditInvoiceSheet> createState() => _EditInvoiceSheetState();
}

class _EditInvoiceSheetState extends State<EditInvoiceSheet> {
  late List<Map<String, dynamic>> _items;
  late String _discountMode; // 'amount' | 'percent'
  late final TextEditingController _discountCtrl;
  late final TextEditingController _tipCtrl;
  late final TextEditingController _pointsCtrl;
  late final TextEditingController _notesCtrl;
  late final TextEditingController _reasonCtrl;
  late final TextEditingController _splitCashCtrl;
  late final TextEditingController _splitUpiCtrl;
  late final TextEditingController _splitCardCtrl;
  late final TextEditingController _splitWalletCtrl;
  late final TextEditingController _refundReasonCtrl;

  late String _paymentMethod;
  bool _isSaving = false;
  bool _showRefundBox = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final rawItems = widget.invoice['items'] as List? ?? [];
    _items = rawItems.whereType<Map>().map((it) {
      final m = Map<String, dynamic>.from(it);
      final qty = (m['quantity'] is num)
          ? (m['quantity'] as num).toInt()
          : (int.tryParse('${m['qty'] ?? 1}') ?? 1);
      final price = (m['price'] is num)
          ? (m['price'] as num).toDouble()
          : double.tryParse('${m['unitPrice'] ?? 0}') ?? 0.0;
      return <String, dynamic>{
        'id': (m['id'] ?? '').toString(),
        'name': (m['name'] ?? 'Salon Service').toString(),
        'type': (m['type'] ?? 'service').toString(),
        'quantity': qty < 1 ? 1 : qty,
        'price': price,
        'staffId': (m['staffId'] ?? widget.invoice['staffId'] ?? '').toString(),
        'staffName': (m['staffName'] ?? widget.invoice['staffName'] ?? '').toString(),
      };
    }).toList();

    final discPct = _num(widget.invoice['discountPercent']);
    final discAmt = _num(widget.invoice['discountAmount'] ?? widget.invoice['discount']);
    _discountMode = discPct > 0 ? 'percent' : 'amount';
    _discountCtrl = TextEditingController(
      text: (discPct > 0 ? discPct : discAmt).toStringAsFixed(0),
    );
    _tipCtrl = TextEditingController(
      text: _num(widget.invoice['tipAmount']).toStringAsFixed(0),
    );
    _pointsCtrl = TextEditingController(
      text: '${_int(widget.invoice['pointsRedeemed'] ?? widget.invoice['loyaltyPointsRedeemed'])}',
    );
    _notesCtrl = TextEditingController(text: (widget.invoice['notes'] ?? '').toString());
    _reasonCtrl = TextEditingController();
    _refundReasonCtrl = TextEditingController(text: 'Customer requested adjustment');

    final rawPay = (widget.invoice['paymentMethod'] ?? 'CASH').toString().toUpperCase();
    if (rawPay.contains('GOOGLE') || rawPay.contains('GPAY') || rawPay.contains('PHONEPE') || rawPay == 'UPI') {
      _paymentMethod = 'UPI';
    } else if (['CASH', 'UPI', 'CARD', 'WALLET', 'RAZORPAY', 'SPLIT', 'PENDING'].contains(rawPay)) {
      _paymentMethod = rawPay;
    } else {
      _paymentMethod = 'CASH';
    }

    final bd = widget.invoice['paymentBreakdown'] ?? widget.invoice['splitDetails'];
    final initCash = bd is Map ? _num(bd['cash']) : 0.0;
    final initUpi = bd is Map ? _num(bd['upi']) : 0.0;
    final initCard = bd is Map ? _num(bd['card']) : 0.0;
    final initWallet = bd is Map ? _num(bd['wallet']) : 0.0;
    _splitCashCtrl = TextEditingController(text: initCash.toStringAsFixed(initCash % 1 == 0 ? 0 : 2));
    _splitUpiCtrl = TextEditingController(text: initUpi.toStringAsFixed(initUpi % 1 == 0 ? 0 : 2));
    _splitCardCtrl = TextEditingController(text: initCard.toStringAsFixed(initCard % 1 == 0 ? 0 : 2));
    _splitWalletCtrl = TextEditingController(text: initWallet.toStringAsFixed(initWallet % 1 == 0 ? 0 : 2));
  }

  @override
  void dispose() {
    _discountCtrl.dispose();
    _tipCtrl.dispose();
    _pointsCtrl.dispose();
    _notesCtrl.dispose();
    _reasonCtrl.dispose();
    _splitCashCtrl.dispose();
    _splitUpiCtrl.dispose();
    _splitCardCtrl.dispose();
    _splitWalletCtrl.dispose();
    _refundReasonCtrl.dispose();
    super.dispose();
  }

  double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? 0}') ?? 0.0;
  int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? 0}') ?? 0;

  double get _subtotal => _items.fold<double>(
        0.0,
        (s, it) => s + (_num(it['price']) * (_int(it['quantity']).clamp(1, 999))),
      );

  double get _discountAmount {
    final val = (double.tryParse(_discountCtrl.text.trim()) ?? 0.0).clamp(0.0, double.infinity);
    if (_discountMode == 'percent') {
      return ((_subtotal * val.clamp(0.0, 100.0)) / 100.0);
    }
    return val.clamp(0.0, _subtotal);
  }

  double get _pointValueInr {
    final raw = widget.appState.loyaltyConfig['pointValueInr'];
    final v = _num(raw);
    return v > 0 ? v : 1.0;
  }

  int get _pointsRedeemed => _int(int.tryParse(_pointsCtrl.text.trim()) ?? 0).clamp(0, 999999);
  double get _pointsDiscount => (_pointsRedeemed * _pointValueInr).clamp(0.0, (_subtotal - _discountAmount).clamp(0.0, double.infinity));
  double get _tipAmount => (double.tryParse(_tipCtrl.text.trim()) ?? 0.0).clamp(0.0, double.infinity);
  double get _previewTotal => (_subtotal - _discountAmount - _pointsDiscount + _tipAmount).clamp(0.0, double.infinity);

  void _openCatalogAdder() {
    final services = widget.appState.catalog;
    final products = widget.appState.inventory.where((i) => i.price > 0).toList();
    final stylists = widget.appState.branchStylists;
    final defStaff = stylists.isNotEmpty ? stylists.first : (widget.appState.staff.isNotEmpty ? widget.appState.staff.first : null);

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFFBF8F2),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.55,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Add Service or Homecare Product", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                Expanded(
                  child: ListView(
                    children: [
                      ...services.map((s) => ListTile(
                            leading: const Icon(Icons.content_cut_rounded, color: Color(0xFF36251D)),
                            title: Text(s.name, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600)),
                            trailing: Text("₹${s.price.toInt()}", style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
                            onTap: () {
                              setState(() {
                                _items.add({
                                  'id': s.id,
                                  'name': s.name,
                                  'type': 'service',
                                  'quantity': 1,
                                  'price': s.price,
                                  'staffId': defStaff?.id ?? '',
                                  'staffName': defStaff?.name ?? '',
                                });
                              });
                              Navigator.pop(ctx);
                            },
                          )),
                      ...products.map((p) => ListTile(
                            leading: const Icon(Icons.shopping_bag_outlined, color: Color(0xFFA97843)),
                            title: Text("${p.name} (${p.stock} left)", style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600)),
                            trailing: Text("₹${p.price.toInt()}", style: const TextStyle(color: Color(0xFFA97843), fontWeight: FontWeight.bold)),
                            onTap: () {
                              setState(() {
                                _items.add({
                                  'id': p.id,
                                  'name': p.name,
                                  'type': 'product',
                                  'quantity': 1,
                                  'price': p.price,
                                  'staffId': defStaff?.id ?? '',
                                  'staffName': defStaff?.name ?? '',
                                });
                              });
                              Navigator.pop(ctx);
                            },
                          )),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveEdits() async {
    final invId = (widget.invoice['id'] ?? '').toString().trim();
    if (invId.isEmpty) {
      setState(() => _errorMsg = "This bill has not synced with the server yet. Please sync and try again.");
      return;
    }
    if (_items.isEmpty) {
      setState(() => _errorMsg = "At least one service or product item is required.");
      return;
    }
    if (_reasonCtrl.text.trim().isEmpty) {
      setState(() => _errorMsg = "Please enter an edit reason for the billing audit trail.");
      return;
    }
    Map<String, double>? splitDetails;
    if (_paymentMethod == 'SPLIT') {
      final c = double.tryParse(_splitCashCtrl.text.trim()) ?? -1;
      final u = double.tryParse(_splitUpiCtrl.text.trim()) ?? -1;
      final card = double.tryParse(_splitCardCtrl.text.trim()) ?? 0;
      final wallet = double.tryParse(_splitWalletCtrl.text.trim()) ?? 0;
      if (c < 0 || u < 0 || card < 0 || wallet < 0) {
        setState(() => _errorMsg = "Split tender amounts cannot be negative.");
        return;
      }
      final sum = c + u + card + wallet;
      if ((sum - _previewTotal).abs() > 0.01) {
        setState(() => _errorMsg = "Split total (₹${sum.toStringAsFixed(2)}) must equal ₹${_previewTotal.toStringAsFixed(2)}");
        return;
      }
      splitDetails = {
        'cash': c,
        'upi': u,
        if (card > 0) 'card': card,
        if (wallet > 0) 'wallet': wallet,
      };
    }

    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });

    try {
      final payload = <String, dynamic>{
        'items': _items,
        'discountPercent': _discountMode == 'percent' ? (double.tryParse(_discountCtrl.text.trim()) ?? 0.0) : 0.0,
        'discountAmount': _discountMode == 'amount' ? _discountAmount : 0.0,
        'loyaltyPointsRedeemed': _pointsRedeemed,
        'tipAmount': _tipAmount,
        'paymentMethod': _paymentMethod,
        if (splitDetails != null) 'paymentBreakdown': splitDetails,
        if (splitDetails != null) 'splitDetails': splitDetails,
        'notes': _notesCtrl.text.trim(),
        'reason': _reasonCtrl.text.trim(),
      };
      final updated = await widget.appState.editInvoice(invId, payload);
      if (!mounted) return;
      widget.onSaved?.call(updated);
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMsg = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _processRefund() async {
    final invId = (widget.invoice['id'] ?? '').toString().trim();
    if (invId.isEmpty) {
      setState(() => _errorMsg = "This bill has not synced with the server yet. Please sync and try again.");
      return;
    }
    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });
    try {
      final updated = await widget.appState.refundInvoice(
        invId,
        reason: _refundReasonCtrl.text.trim().isNotEmpty
            ? _refundReasonCtrl.text.trim()
            : 'Manager refund',
      );
      if (!mounted) return;
      widget.onSaved?.call(updated);
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMsg = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final stylists = widget.appState.branchStylists.isNotEmpty
        ? widget.appState.branchStylists
        : widget.appState.staff;
    final statusLower = (widget.invoice['status'] ?? 'paid').toString().toLowerCase();
    final isPaid = statusLower == 'paid';
    final canRefund = isPaid && widget.appState.canSwitchRoles;
    final history = (widget.invoice['editHistory'] as List?) ?? [];

    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: const BoxDecoration(
        color: Color(0xFFF5ECE0),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
            child: Row(
              children: [
                const Icon(Icons.edit_note_rounded, color: Color(0xFF36251D), size: 22),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Edit Bill ${(widget.invoice['invoiceNumber'] ?? '').toString()}",
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "${widget.invoice['customerName'] ?? 'Guest'} • Status: ${statusLower.toUpperCase()}",
                        style: const TextStyle(color: Color(0xFF756257), fontSize: 11),
                      ),
                    ],
                  ),
                ),
                if (canRefund)
                  TextButton.icon(
                    onPressed: () => setState(() => _showRefundBox = !_showRefundBox),
                    icon: const Icon(Icons.replay_rounded, size: 16, color: Colors.redAccent),
                    label: const Text("Refund", style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                  ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Color(0xFF756257)),
                ),
              ],
            ),
          ),
          const Divider(color: Color(0xFFD9C8B3), height: 1),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(18, 14, 18, MediaQuery.of(context).viewInsets.bottom + 24),
              children: [
                if (_errorMsg != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
                    ),
                    child: Text(_errorMsg!, style: const TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                if (_showRefundBox && canRefund) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.redAccent.withOpacity(0.35)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Manager Refund (Reverses Stock, Loyalty & Register)", style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _refundReasonCtrl,
                          decoration: InputDecoration(
                            labelText: "Refund Reason",
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _processRefund,
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                            child: const Text("Confirm Full Refund", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text("LINE ITEMS (${_items.length})", style: const TextStyle(color: Color(0xFF756257), fontSize: 11, fontWeight: FontWeight.bold)),
                    TextButton.icon(
                      onPressed: _openCatalogAdder,
                      icon: const Icon(Icons.add_circle_outline, size: 16, color: Color(0xFF36251D)),
                      label: const Text("Add Item", style: TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                ..._items.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final item = entry.value;
                  final qty = _int(item['quantity']).clamp(1, 999);
                  final price = _num(item['price']);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBF8F2),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD9C8B3)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text((item['name'] ?? '').toString(), style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 13)),
                                  Text("₹${price.toStringAsFixed(0)} • ${(item['type'] ?? 'service').toString().toUpperCase()}", style: const TextStyle(color: Color(0xFF756257), fontSize: 11)),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => setState(() {
                                if (qty > 1) {
                                  _items[idx]['quantity'] = qty - 1;
                                } else {
                                  _items.removeAt(idx);
                                }
                              }),
                              icon: const Icon(Icons.remove_circle_outline, size: 20, color: Color(0xFF36251D)),
                            ),
                            Text("$qty", style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
                            IconButton(
                              onPressed: () => setState(() => _items[idx]['quantity'] = qty + 1),
                              icon: const Icon(Icons.add_circle_outline, size: 20, color: Color(0xFF36251D)),
                            ),
                          ],
                        ),
                        if (stylists.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            value: stylists.any((s) => s.id == item['staffId']) ? item['staffId'].toString() : null,
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: "Assigned Stylist",
                              filled: true,
                              fillColor: const Color(0xFFE8D8C4),
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide.none),
                            ),
                            items: stylists
                                .map((s) => DropdownMenuItem<String>(value: s.id, child: Text(s.name, style: const TextStyle(fontSize: 12, color: Color(0xFF36251D)))))
                                .toList(),
                            onChanged: (val) {
                              if (val == null) return;
                              final st = stylists.firstWhere((s) => s.id == val);
                              setState(() {
                                _items[idx]['staffId'] = st.id;
                                _items[idx]['staffName'] = st.name;
                              });
                            },
                          ),
                        ],
                      ],
                    ),
                  );
                }),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: _discountMode,
                        decoration: InputDecoration(
                          labelText: "Discount Mode",
                          filled: true,
                          fillColor: const Color(0xFFFBF8F2),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                        items: const [
                          DropdownMenuItem(value: 'amount', child: Text("Flat ₹")),
                          DropdownMenuItem(value: 'percent', child: Text("Percent %")),
                        ],
                        onChanged: (v) => setState(() => _discountMode = v ?? 'amount'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _discountCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: _discountMode == 'percent' ? "Discount %" : "Discount ₹",
                          filled: true,
                          fillColor: const Color(0xFFFBF8F2),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _pointsCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: "Redeem Points",
                          filled: true,
                          fillColor: const Color(0xFFFBF8F2),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _tipCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: "Stylist Tip (₹)",
                          filled: true,
                          fillColor: const Color(0xFFFBF8F2),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: _paymentMethod,
                  decoration: InputDecoration(
                    labelText: "Payment Method",
                    filled: true,
                    fillColor: const Color(0xFFFBF8F2),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                  items: [
                    const DropdownMenuItem(value: 'CASH', child: Text("Cash")),
                    const DropdownMenuItem(value: 'UPI', child: Text("UPI")),
                    const DropdownMenuItem(value: 'CARD', child: Text("Card")),
                    const DropdownMenuItem(value: 'WALLET', child: Text("Wallet")),
                    if (_paymentMethod == 'RAZORPAY')
                      const DropdownMenuItem(value: 'RAZORPAY', child: Text("Razorpay (Online)")),
                    const DropdownMenuItem(value: 'SPLIT', child: Text("Split Payment")),
                    const DropdownMenuItem(value: 'PENDING', child: Text("Pending")),
                  ],
                  onChanged: (v) => setState(() => _paymentMethod = v ?? 'CASH'),
                ),
                if (_paymentMethod == 'SPLIT') ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _splitCashCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: "Split Cash ₹",
                            filled: true,
                            fillColor: const Color(0xFFFBF8F2),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _splitUpiCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: "Split UPI ₹",
                            filled: true,
                            fillColor: const Color(0xFFFBF8F2),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _splitCardCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: "Split Card ₹",
                            filled: true,
                            fillColor: const Color(0xFFFBF8F2),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _splitWalletCtrl,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: InputDecoration(
                            labelText: "Split Wallet ₹",
                            filled: true,
                            fillColor: const Color(0xFFFBF8F2),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: _reasonCtrl,
                  decoration: InputDecoration(
                    labelText: "Audit Reason for Bill Edit *",
                    hintText: "e.g. Added keratin treatment, corrected stylist",
                    filled: true,
                    fillColor: const Color(0xFFFBF8F2),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _notesCtrl,
                  decoration: InputDecoration(
                    labelText: "Bill Notes (Optional)",
                    filled: true,
                    fillColor: const Color(0xFFFBF8F2),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                if (history.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Text("AUDIT HISTORY (${history.length})", style: const TextStyle(color: Color(0xFF756257), fontSize: 11, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  ...history.reversed.take(4).map((h) {
                    final m = h is Map ? h : {};
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        "• ${m['editedByName'] ?? 'Staff'}: ${m['reason'] ?? 'Updated'} (₹${_num(m['previousGrandTotal'] ?? m['previousTotal']).toStringAsFixed(0)} → ₹${_num(m['newGrandTotal'] ?? m['newTotal']).toStringAsFixed(0)})",
                        style: const TextStyle(color: Color(0xFF756257), fontSize: 11),
                      ),
                    );
                  }),
                ],
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8D8C4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFD9C8B3)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text("Updated Payable Total", style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 14)),
                      Text("₹${_previewTotal.toStringAsFixed(0)}", style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 18)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveEdits,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF36251D),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.save_rounded, color: Color(0xFFF2E7D5), size: 18),
                    label: Text(
                      _isSaving ? "Saving Audit & Stock..." : "Save Updated Bill",
                      style: const TextStyle(color: Color(0xFFF2E7D5), fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/network/api_config.dart';
import 'package:url_launcher/url_launcher.dart';

class LoyaltyCardSheet extends StatefulWidget {
  final RuvexiAppState appState;
  final Customer customer;

  const LoyaltyCardSheet({
    super.key,
    required this.appState,
    required this.customer,
  });

  static Future<void> show({
    required BuildContext context,
    required RuvexiAppState appState,
    required Customer customer,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LoyaltyCardSheet(appState: appState, customer: customer),
    );
  }

  @override
  State<LoyaltyCardSheet> createState() => _LoyaltyCardSheetState();
}

class _LoyaltyCardSheetState extends State<LoyaltyCardSheet> {
  Map<String, dynamic>? _cardData;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadCard();
  }

  Future<void> _loadCard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await widget.appState.api.fetchCustomerLoyaltyCard(widget.customer.id);
      if (!mounted) return;
      setState(() {
        _cardData = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  int _intVal(dynamic v, [int def = 0]) =>
      v is num ? v.toInt() : (int.tryParse('${v ?? def}') ?? def);

  double _numVal(dynamic v, [double def = 0.0]) =>
      v is num ? v.toDouble() : (double.tryParse('${v ?? def}') ?? def);

  String get _cardNumber =>
      (_cardData?['cardNumber'] ?? widget.customer.loyaltyCardNumber).toString().trim().isNotEmpty
          ? (_cardData?['cardNumber'] ?? widget.customer.loyaltyCardNumber).toString()
          : 'RVX-PASS-NEW';

  String get _publicCardUrl {
    final base = RuvexiApiConfig.webAppUrl.replaceAll(RegExp(r'/+$'), '');
    final slug = widget.appState.salonSlug.trim();
    if (slug.isEmpty) return '$base/book';
    return '$base/book/$slug/card?code=${Uri.encodeQueryComponent(_cardNumber)}';
  }

  Future<void> _shareOnWhatsApp() async {
    final cleanPhone = widget.customer.phone.replaceAll(RegExp(r'\D'), '');
    final waPhone = cleanPhone.length == 10 ? '91$cleanPhone' : cleanPhone;
    final pts = _intVal(_cardData?['pointsBalance'], widget.customer.loyaltyPoints);
    final msg = Uri.encodeComponent(
      'Hi ${widget.customer.name}, view your ${widget.appState.salonName} Digital Loyalty Card ($_cardNumber • $pts pts): $_publicCardUrl',
    );
    final uri = Uri.parse(
      waPhone.isNotEmpty ? 'https://wa.me/$waPhone?text=$msg' : 'https://wa.me/?text=$msg',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _redeemStampReward() async {
    setState(() => _busy = true);
    try {
      await widget.appState.api.redeemLoyaltyStamp(
        widget.customer.id,
        notes: 'Redeemed from mobile CRM',
      );
      await widget.appState.refreshMembershipAndLoyalty();
      await widget.appState.syncWorkspace();
      await _loadCard();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stamp reward redeemed successfully!'),
          backgroundColor: Color(0xFF526B55),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showEnrollDialog() async {
    final plans = widget.appState.membershipPlans;
    if (plans.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Create a Membership Plan in Offers -> Memberships first.'),
        ),
      );
      return;
    }
    String selectedPlanId = (plans.first['id'] ?? '').toString();
    String payMethod = 'UPI';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFFFBF8F2),
          title: const Text('Enroll in Membership Plan', style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 16)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedPlanId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Membership Plan'),
                items: plans.map((p) {
                  final id = (p['id'] ?? '').toString();
                  final nm = (p['name'] ?? 'VIP Plan').toString();
                  final pr = _numVal(p['price']);
                  final disc = _numVal(p['discountPercent']);
                  return DropdownMenuItem(
                    value: id,
                    child: Text('$nm (₹${pr.toInt()} • ${disc.toStringAsFixed(0)}% off)', style: const TextStyle(fontSize: 13)),
                  );
                }).toList(),
                onChanged: (v) => setDlg(() => selectedPlanId = v ?? selectedPlanId),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: payMethod,
                decoration: const InputDecoration(labelText: 'Payment Method'),
                items: const [
                  DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                  DropdownMenuItem(value: 'CASH', child: Text('Cash')),
                  DropdownMenuItem(value: 'CARD', child: Text('Card')),
                ],
                onChanged: (v) => setDlg(() => payMethod = v ?? 'UPI'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
              child: const Text('Enroll Now', style: TextStyle(color: Color(0xFFF2E7D5))),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;

    setState(() => _busy = true);
    try {
      await widget.appState.api.enrollMembership({
        'customerId': widget.customer.id,
        'planId': selectedPlanId,
        'paymentMethod': payMethod,
      });
      await widget.appState.refreshMembershipAndLoyalty();
      await widget.appState.syncWorkspace();
      await _loadCard();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Membership activated!'),
          backgroundColor: Color(0xFF526B55),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancelMembership(String membershipId) async {
    setState(() => _busy = true);
    try {
      await widget.appState.api.cancelMembership(membershipId);
      await widget.appState.refreshMembershipAndLoyalty();
      await widget.appState.syncWorkspace();
      await _loadCard();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showAdjustDialog() async {
    final ptsCtrl = TextEditingController(text: '50');
    final stampCtrl = TextEditingController(text: '0');
    final reasonCtrl = TextEditingController(text: 'Manager bonus reward');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F2),
        title: const Text('Adjust Points & Stamps', style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 16)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: ptsCtrl, keyboardType: TextInputType.numberWithOptions(signed: true), decoration: const InputDecoration(labelText: 'Points Delta (+/-)')),
            TextField(controller: stampCtrl, keyboardType: TextInputType.numberWithOptions(signed: true), decoration: const InputDecoration(labelText: 'Stamps Delta (+/-)')),
            TextField(controller: reasonCtrl, decoration: const InputDecoration(labelText: 'Reason')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
            child: const Text('Apply', style: TextStyle(color: Color(0xFFF2E7D5))),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      await widget.appState.api.adjustCustomerLoyalty(
        widget.customer.id,
        pointsDelta: int.tryParse(ptsCtrl.text.trim()) ?? 0,
        stampsDelta: int.tryParse(stampCtrl.text.trim()) ?? 0,
        reason: reasonCtrl.text.trim(),
      );
      await widget.appState.syncWorkspace();
      await _loadCard();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pts = _intVal(_cardData?['pointsBalance'], widget.customer.loyaltyPoints);
    final stamps = _intVal(_cardData?['stampsCount'], widget.customer.loyaltyStamps);
    final cfg = _cardData?['config'] is Map
        ? Map<String, dynamic>.from(_cardData!['config'] as Map)
        : widget.appState.loyaltyConfig;
    final stampTarget = _intVal(cfg['stampTarget'], 10).clamp(1, 30);
    final stampReward = (cfg['stampRewardTitle'] ?? 'Complimentary Signature Service').toString();
    final activeMem = _cardData?['activeMembership'] is Map
        ? Map<String, dynamic>.from(_cardData!['activeMembership'] as Map)
        : widget.appState.activeMembershipForCustomer(widget.customer.id);
    final ledger = (_cardData?['transactions'] as List?) ?? [];

    return Container(
      height: MediaQuery.of(context).size.height * 0.88,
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
                const Icon(Icons.card_membership_rounded, color: Color(0xFFA97843)),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Loyalty Pass & Membership', style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
                      Text(widget.customer.name, style: const TextStyle(color: Color(0xFF756257), fontSize: 11)),
                    ],
                  ),
                ),
                if (widget.appState.canSwitchRoles)
                  TextButton(
                    onPressed: _busy ? null : _showAdjustDialog,
                    child: const Text('Adjust', style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 12)),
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
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF36251D)))
                : ListView(
                    padding: const EdgeInsets.all(18),
                    children: [
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                        ),
                      // Espresso Card Pass
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF36251D), Color(0xFF53392D)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [BoxShadow(color: const Color(0xFF36251D).withOpacity(0.25), blurRadius: 14, offset: const Offset(0, 6))],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    (cfg['cardTitle'] ?? 'Privilege Loyalty Card').toString().toUpperCase(),
                                    style: const TextStyle(color: Color(0xFFE8D8C4), fontSize: 10, letterSpacing: 1.1, fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(_cardNumber, style: const TextStyle(color: Color(0xFFFBF8F2), fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      _cardStat('POINTS', '$pts'),
                                      const SizedBox(width: 16),
                                      _cardStat('STAMPS', '$stamps/$stampTarget'),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: _cardNumber));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Copied pass code $_cardNumber')),
                                );
                              },
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                width: 88,
                                height: 88,
                                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFBF8F2),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: const Color(0xFFA97843).withValues(alpha: 0.5)),
                                ),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.verified_user_rounded, size: 26, color: Color(0xFF36251D)),
                                    SizedBox(height: 4),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'DIGITAL PASS',
                                        maxLines: 1,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Color(0xFF36251D), fontSize: 8.5, fontWeight: FontWeight.bold, letterSpacing: 0.4),
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Tap to copy',
                                        maxLines: 1,
                                        style: TextStyle(color: Color(0xFF756257), fontSize: 7.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: _cardNumber));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Copied $_cardNumber')),
                                );
                              },
                              icon: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF36251D)),
                              label: const Text('Copy Card #', style: TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
                              style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFD9C8B3))),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _shareOnWhatsApp,
                              icon: const Icon(Icons.share_rounded, size: 16, color: Color(0xFFF2E7D5)),
                              label: const Text('WhatsApp Pass', style: TextStyle(color: Color(0xFFF2E7D5), fontSize: 12, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF526B55)),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Visit Stamps
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBF8F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFD9C8B3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('VISIT STAMPS PUNCH CARD', style: TextStyle(color: Color(0xFF756257), fontSize: 10, fontWeight: FontWeight.bold)),
                                Text('$stamps / $stampTarget', style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 12)),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text('Reward: $stampReward', style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: List.generate(stampTarget, (i) {
                                final earned = i < stamps;
                                return Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: earned ? const Color(0xFFA97843) : const Color(0xFFE8D8C4),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: earned ? const Color(0xFFA97843) : const Color(0xFFD9C8B3)),
                                  ),
                                  child: Icon(
                                    earned ? Icons.check_rounded : Icons.star_border_rounded,
                                    size: 14,
                                    color: earned ? Colors.white : const Color(0xFF756257),
                                  ),
                                );
                              }),
                            ),
                            if (stamps >= stampTarget) ...[
                              const SizedBox(height: 12),
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _busy ? null : _redeemStampReward,
                                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFA97843)),
                                  child: Text('Redeem "$stampReward"', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Active Membership Box
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBF8F2),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFD9C8B3)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('SALON MEMBERSHIP', style: TextStyle(color: Color(0xFF756257), fontSize: 10, fontWeight: FontWeight.bold)),
                                TextButton(
                                  onPressed: _busy ? null : _showEnrollDialog,
                                  child: Text(activeMem != null ? 'Switch Plan' : 'Enroll Client', style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 12)),
                                ),
                              ],
                            ),
                            if (activeMem != null) ...[
                              Text(
                                '${activeMem['planName'] ?? activeMem['tierCode'] ?? 'VIP Plan'} (${_numVal(activeMem['discountPercent']).toStringAsFixed(0)}% Off)',
                                style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Points Boost: ${_numVal(activeMem['pointsMultiplier'], 1.0)}× • Valid until ${(activeMem['expiresAt'] ?? '').toString().split('T').first}',
                                style: const TextStyle(color: Color(0xFF526B55), fontSize: 11, fontWeight: FontWeight.w600),
                              ),
                              if (widget.appState.canSwitchRoles)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _busy ? null : () => _cancelMembership((activeMem['id'] ?? '').toString()),
                                    child: const Text('Cancel Membership', style: TextStyle(color: Colors.redAccent, fontSize: 11)),
                                  ),
                                ),
                            ] else
                              const Text('No active membership plan enrolled.', style: TextStyle(color: Color(0xFF756257), fontSize: 12)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Loyalty Ledger
                      const Text('LOYALTY TRANSACTION LEDGER', style: TextStyle(color: Color(0xFF756257), fontSize: 10, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      if (ledger.isEmpty)
                        const Text('No points or stamp transactions recorded yet.', style: TextStyle(color: Color(0xFF756257), fontSize: 12))
                      else
                        ...ledger.take(15).map((raw) {
                          final tx = raw is Map ? raw : {};
                          final pDelta = _intVal(tx['pointsDelta']);
                          final sDelta = _intVal(tx['stampsDelta']);
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFBF8F2),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: const Color(0xFFD9C8B3)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text((tx['description'] ?? tx['txnType'] ?? 'Update').toString(), style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.w600)),
                                      Text('${tx['performedByName'] ?? 'POS'} • ${(tx['createdAt'] ?? '').toString().split('T').first}', style: const TextStyle(color: Color(0xFF756257), fontSize: 10)),
                                    ],
                                  ),
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    if (pDelta != 0)
                                      Text(
                                        '${pDelta > 0 ? '+' : ''}$pDelta pts',
                                        style: TextStyle(color: pDelta >= 0 ? const Color(0xFF526B55) : Colors.redAccent, fontWeight: FontWeight.bold, fontSize: 12),
                                      ),
                                    if (sDelta != 0)
                                      Text('${sDelta > 0 ? '+' : ''}$sDelta stamps', style: const TextStyle(color: Color(0xFFA97843), fontSize: 11, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _cardStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFFD9C8B3), fontSize: 9, letterSpacing: 0.9)),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

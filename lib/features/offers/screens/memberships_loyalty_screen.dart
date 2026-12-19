import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/crm/widgets/loyalty_card_sheet.dart';

class MembershipsLoyaltyScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const MembershipsLoyaltyScreen({super.key, required this.appState});

  @override
  State<MembershipsLoyaltyScreen> createState() => _MembershipsLoyaltyScreenState();
}

class _MembershipsLoyaltyScreenState extends State<MembershipsLoyaltyScreen> {
  int _tab = 0; // 0: Plans, 1: Loyalty Rules, 2: Card Lookup
  bool _saving = false;

  late final TextEditingController _cardTitleCtrl;
  late final TextEditingController _earnRateCtrl;
  late final TextEditingController _ptValCtrl;
  late final TextEditingController _minRedeemCtrl;
  late final TextEditingController _maxRedeemCtrl;
  late final TextEditingController _stampTargetCtrl;
  late final TextEditingController _stampRewardCtrl;
  late final TextEditingController _welcomePtsCtrl;
  bool _loyaltyEnabled = true;

  final _lookupCtrl = TextEditingController();
  Map<String, dynamic>? _lookupResult;
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    final cfg = widget.appState.loyaltyConfig;
    _loyaltyEnabled = cfg['isEnabled'] != false;
    _cardTitleCtrl = TextEditingController(text: (cfg['cardTitle'] ?? 'Privilege Loyalty Card').toString());
    _earnRateCtrl = TextEditingController(text: '${cfg['earnRatePercent'] ?? 5}');
    _ptValCtrl = TextEditingController(text: '${cfg['pointValueInr'] ?? 1}');
    _minRedeemCtrl = TextEditingController(text: '${cfg['minRedeemPoints'] ?? 100}');
    _maxRedeemCtrl = TextEditingController(text: '${cfg['maxRedeemPercent'] ?? 50}');
    _stampTargetCtrl = TextEditingController(text: '${cfg['stampTarget'] ?? 10}');
    _stampRewardCtrl = TextEditingController(
      text: (cfg['stampRewardTitle'] ?? 'Complimentary Signature Service').toString(),
    );
    _welcomePtsCtrl = TextEditingController(text: '${cfg['welcomeBonusPoints'] ?? 50}');
    widget.appState.refreshMembershipAndLoyalty().then((_) {
      if (!mounted) return;
      final refreshed = widget.appState.loyaltyConfig;
      if (refreshed.isEmpty) return;
      setState(() {
        _loyaltyEnabled = refreshed['isEnabled'] != false;
        _cardTitleCtrl.text = (refreshed['cardTitle'] ?? 'Privilege Loyalty Card').toString();
        _earnRateCtrl.text = '${refreshed['earnRatePercent'] ?? 5}';
        _ptValCtrl.text = '${refreshed['pointValueInr'] ?? 1}';
        _minRedeemCtrl.text = '${refreshed['minRedeemPoints'] ?? 100}';
        _maxRedeemCtrl.text = '${refreshed['maxRedeemPercent'] ?? 50}';
        _stampTargetCtrl.text = '${refreshed['stampTarget'] ?? 10}';
        _stampRewardCtrl.text = (refreshed['stampRewardTitle'] ?? 'Complimentary Signature Service').toString();
        _welcomePtsCtrl.text = '${refreshed['welcomeBonusPoints'] ?? 50}';
      });
    }).catchError((_) {});
  }

  @override
  void dispose() {
    _cardTitleCtrl.dispose();
    _earnRateCtrl.dispose();
    _ptValCtrl.dispose();
    _minRedeemCtrl.dispose();
    _maxRedeemCtrl.dispose();
    _stampTargetCtrl.dispose();
    _stampRewardCtrl.dispose();
    _welcomePtsCtrl.dispose();
    _lookupCtrl.dispose();
    super.dispose();
  }

  double _num(dynamic v, [double d = 0]) => v is num ? v.toDouble() : double.tryParse('${v ?? d}') ?? d;

  Future<void> _createPlanDialog() async {
    final nameCtrl = TextEditingController();
    final tierCtrl = TextEditingController(text: 'Gold Member');
    final priceCtrl = TextEditingController(text: '1999');
    final daysCtrl = TextEditingController(text: '365');
    final discCtrl = TextEditingController(text: '10');
    final multCtrl = TextEditingController(text: '1.5');
    final perksCtrl = TextEditingController(text: 'Priority Chair, Birthday Gift');
    bool allBranches = widget.appState.activeBranch == null;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFFFBF8F2),
          title: const Text('New Membership Plan', style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Plan Name *')),
                TextField(controller: tierCtrl, decoration: const InputDecoration(labelText: 'Tier Label')),
                Row(
                  children: [
                    Expanded(child: TextField(controller: priceCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Price (₹)'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: daysCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Validity (Days)'))),
                  ],
                ),
                Row(
                  children: [
                    Expanded(child: TextField(controller: discCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Discount %'))),
                    const SizedBox(width: 8),
                    Expanded(child: TextField(controller: multCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Pts Multiplier'))),
                  ],
                ),
                TextField(controller: perksCtrl, decoration: const InputDecoration(labelText: 'Perks (comma separated)')),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  activeColor: const Color(0xFF36251D),
                  title: const Text('Valid across all branches', style: TextStyle(color: Color(0xFF36251D), fontSize: 12.5)),
                  value: allBranches,
                  onChanged: (v) => setDlg(() => allBranches = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
              child: const Text('Create Plan', style: TextStyle(color: Color(0xFFF2E7D5))),
            ),
          ],
        ),
      ),
    );
    final planName = nameCtrl.text.trim();
    final tierVal = tierCtrl.text.trim();
    final priceVal = double.tryParse(priceCtrl.text.trim()) ?? 0.0;
    final daysVal = int.tryParse(daysCtrl.text.trim()) ?? 365;
    final discVal = double.tryParse(discCtrl.text.trim()) ?? 0.0;
    final multVal = double.tryParse(multCtrl.text.trim()) ?? 1.0;
    final perksVal = perksCtrl.text.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    nameCtrl.dispose();
    tierCtrl.dispose();
    priceCtrl.dispose();
    daysCtrl.dispose();
    discCtrl.dispose();
    multCtrl.dispose();
    perksCtrl.dispose();
    if (ok != true || planName.isEmpty) return;

    setState(() => _saving = true);
    try {
      await widget.appState.api.createMembershipPlan({
        'name': planName,
        'tierCode': tierVal,
        'price': priceVal,
        'durationDays': daysVal,
        'discountPercent': discVal,
        'pointsMultiplier': multVal,
        'perks': perksVal,
        'allBranches': allBranches,
        if (!allBranches && widget.appState.activeBranch?.id != null) 'branchId': widget.appState.activeBranch!.id,
      });
      await widget.appState.refreshMembershipAndLoyalty();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Membership plan created!'), backgroundColor: Color(0xFF526B55)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveLoyaltyConfig() async {
    setState(() => _saving = true);
    try {
      final updated = await widget.appState.api.updateLoyaltyConfig({
        'isEnabled': _loyaltyEnabled,
        'cardTitle': _cardTitleCtrl.text.trim(),
        'earnRatePercent': double.tryParse(_earnRateCtrl.text.trim()) ?? 5.0,
        'pointValueInr': double.tryParse(_ptValCtrl.text.trim()) ?? 1.0,
        'minRedeemPoints': int.tryParse(_minRedeemCtrl.text.trim()) ?? 100,
        'maxRedeemPercent': double.tryParse(_maxRedeemCtrl.text.trim()) ?? 50.0,
        'stampTarget': int.tryParse(_stampTargetCtrl.text.trim()) ?? 10,
        'stampRewardTitle': _stampRewardCtrl.text.trim(),
        'welcomeBonusPoints': int.tryParse(_welcomePtsCtrl.text.trim()) ?? 50,
      });
      widget.appState.loyaltyConfig = updated;
      await widget.appState.refreshMembershipAndLoyalty();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Loyalty card rules saved!'), backgroundColor: Color(0xFF526B55)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _searchCard() async {
    final code = _lookupCtrl.text.trim();
    if (code.isEmpty) return;
    setState(() => _searching = true);
    try {
      final res = await widget.appState.api.lookupLoyaltyCard(code);
      if (!mounted) return;
      setState(() {
        _lookupResult = res;
        _searching = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _lookupResult = null;
        _searching = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMgr = widget.appState.canSwitchRoles;
    return Scaffold(
      backgroundColor: const Color(0xFFF5ECE0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5ECE0),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Memberships & Loyalty', style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold)),
        actions: [
          if (isMgr && _tab == 0)
            IconButton(
              onPressed: _saving ? null : _createPlanDialog,
              icon: const Icon(Icons.add_circle_outline, color: Color(0xFF36251D)),
              tooltip: 'New Membership Plan',
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.appState,
        builder: (context, _) {
          final plans = widget.appState.membershipPlans;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    _pill(0, 'Plans (${plans.length})'),
                    const SizedBox(width: 8),
                    _pill(1, 'Loyalty Rules'),
                    const SizedBox(width: 8),
                    _pill(2, 'Card Lookup'),
                  ],
                ),
              ),
              Expanded(
                child: _tab == 0
                    ? ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          if (plans.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 40),
                              child: Center(
                                child: Text('No membership plans yet. Tap + to create Silver, Gold, or VIP tiers.', style: TextStyle(color: Color(0xFF756257))),
                              ),
                            )
                          else
                            ...plans.map((p) => Container(
                                  margin: const EdgeInsets.only(bottom: 12),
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
                                          Expanded(
                                            child: Text((p['name'] ?? 'Plan').toString(), style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 15)),
                                          ),
                                          Text('₹${_num(p['price']).toInt()} / ${p['durationDays'] ?? 365}d', style: const TextStyle(color: Color(0xFFA97843), fontWeight: FontWeight.bold)),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text('${_num(p['discountPercent']).toStringAsFixed(0)}% Auto Bill Discount • ${_num(p['pointsMultiplier'], 1)}× Loyalty Points', style: const TextStyle(color: Color(0xFF526B55), fontSize: 12, fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                )),
                        ],
                      )
                    : _tab == 1
                        ? ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              SwitchListTile(
                                title: const Text('Enable Salon Loyalty Card Program', style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 14)),
                                activeColor: const Color(0xFF36251D),
                                value: _loyaltyEnabled,
                                onChanged: isMgr ? (v) => setState(() => _loyaltyEnabled = v) : null,
                              ),
                              TextField(controller: _cardTitleCtrl, enabled: isMgr, decoration: const InputDecoration(labelText: 'Card Title')),
                              Row(
                                children: [
                                  Expanded(child: TextField(controller: _earnRateCtrl, enabled: isMgr, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Earn Rate %'))),
                                  const SizedBox(width: 10),
                                  Expanded(child: TextField(controller: _ptValCtrl, enabled: isMgr, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '1 Point Value (₹)'))),
                                ],
                              ),
                              Row(
                                children: [
                                  Expanded(child: TextField(controller: _minRedeemCtrl, enabled: isMgr, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Min Redeem Pts'))),
                                  const SizedBox(width: 10),
                                  Expanded(child: TextField(controller: _maxRedeemCtrl, enabled: isMgr, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Max Bill % Redeem'))),
                                ],
                              ),
                              Row(
                                children: [
                                  Expanded(child: TextField(controller: _stampTargetCtrl, enabled: isMgr, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Stamps Per Reward'))),
                                  const SizedBox(width: 10),
                                  Expanded(child: TextField(controller: _welcomePtsCtrl, enabled: isMgr, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Welcome Bonus Pts'))),
                                ],
                              ),
                              TextField(controller: _stampRewardCtrl, enabled: isMgr, decoration: const InputDecoration(labelText: 'Stamp Reward Title')),
                              if (isMgr) ...[
                                const SizedBox(height: 18),
                                SizedBox(
                                  height: 48,
                                  child: ElevatedButton(
                                    onPressed: _saving ? null : _saveLoyaltyConfig,
                                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                                    child: Text(_saving ? 'Saving...' : 'Save Loyalty Configuration', style: const TextStyle(color: Color(0xFFF2E7D5), fontWeight: FontWeight.bold)),
                                  ),
                                ),
                              ],
                            ],
                          )
                        : ListView(
                            padding: const EdgeInsets.all(16),
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: TextField(
                                      controller: _lookupCtrl,
                                      decoration: const InputDecoration(
                                        hintText: 'Enter RVX-XXXX-XXXX card number...',
                                        filled: true,
                                        fillColor: Color(0xFFFBF8F2),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: _searching ? null : _searchCard,
                                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                                    child: const Text('Find', style: TextStyle(color: Color(0xFFF2E7D5))),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              if (_lookupResult != null && _lookupResult!['customer'] is Map) ...[
                                Builder(builder: (context) {
                                  final custObj = Customer.fromJson(Map<String, dynamic>.from(_lookupResult!['customer'] as Map));
                                  return Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFBF8F2),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: const Color(0xFFD9C8B3)),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(custObj.name, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 16)),
                                        Text('${custObj.phone} • Card: ${_lookupResult!['cardNumber']}', style: const TextStyle(color: Color(0xFF756257), fontSize: 12)),
                                        const SizedBox(height: 8),
                                        Text('${_lookupResult!['pointsBalance']} pts • ${_lookupResult!['stampsCount']} stamps', style: const TextStyle(color: Color(0xFFA97843), fontWeight: FontWeight.bold)),
                                        const SizedBox(height: 10),
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton(
                                            onPressed: () => LoyaltyCardSheet.show(
                                              context: context,
                                              appState: widget.appState,
                                              customer: custObj,
                                            ),
                                            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                                            child: const Text('Open Full Loyalty Pass', style: TextStyle(color: Color(0xFFF2E7D5), fontWeight: FontWeight.bold)),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ],
                          ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _pill(int idx, String label) {
    final sel = _tab == idx;
    return GestureDetector(
      onTap: () => setState(() => _tab = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: sel ? const Color(0xFF36251D) : const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFD9C8B3)),
        ),
        child: Text(label, style: TextStyle(color: sel ? const Color(0xFFF2E7D5) : const Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.bold)),
      ),
    );
  }
}

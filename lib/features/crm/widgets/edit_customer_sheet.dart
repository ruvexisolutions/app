import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

class EditCustomerSheet {
  static Future<Customer?> show({
    required BuildContext context,
    required RuvexiAppState appState,
    required Customer customer,
  }) {
    return showModalBottomSheet<Customer>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) => _EditCustomerSheetBody(
        appState: appState,
        customer: customer,
      ),
    );
  }
}

class _EditCustomerSheetBody extends StatefulWidget {
  final RuvexiAppState appState;
  final Customer customer;

  const _EditCustomerSheetBody({
    required this.appState,
    required this.customer,
  });

  @override
  State<_EditCustomerSheetBody> createState() => _EditCustomerSheetBodyState();
}

class _EditCustomerSheetBodyState extends State<_EditCustomerSheetBody> {
  static const List<String> _tiers = [
    'Standard',
    'Silver Regular',
    'Gold Member',
    'Platinum Member',
    'VIP / Diamond Member',
  ];

  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _dobCtrl;
  late final TextEditingController _pointsCtrl;
  late final TextEditingController _formulaCtrl;
  late String _gender;
  late String _membership;
  late String _preferredStaff;
  late String _branchId;
  bool _isSaving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    _nameCtrl = TextEditingController(text: c.name);
    _phoneCtrl = TextEditingController(text: c.phone);
    _emailCtrl = TextEditingController(text: c.email);
    _dobCtrl = TextEditingController(text: c.dateOfBirth);
    _pointsCtrl = TextEditingController(text: c.loyaltyPoints.toString());
    _formulaCtrl = TextEditingController(text: c.formulaNotes ?? '');
    _gender = ['Female', 'Male', 'Other'].contains(c.gender) ? c.gender : 'Female';
    _membership = _tiers.firstWhere(
      (t) => t.toLowerCase() == c.membership.trim().toLowerCase(),
      orElse: () => c.membership.trim().isNotEmpty ? c.membership.trim() : 'Standard',
    );
    _preferredStaff = c.preferredStaff;
    _branchId = c.branchId;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _dobCtrl.dispose();
    _pointsCtrl.dispose();
    _formulaCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDob() async {
    final initial = DateTime.tryParse(_dobCtrl.text.trim()) ?? DateTime(1995, 1, 1);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(DateTime.now()) ? DateTime(1995, 1, 1) : initial,
      firstDate: DateTime(1930),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _dobCtrl.text = DateFormat('yyyy-MM-dd').format(picked));
    }
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    if (name.isEmpty) {
      setState(() => _errorMsg = 'Customer name is required.');
      return;
    }
    if (phone.isEmpty) {
      setState(() => _errorMsg = 'Phone number is required.');
      return;
    }
    final pts = int.tryParse(_pointsCtrl.text.trim());
    if (_pointsCtrl.text.trim().isNotEmpty && (pts == null || pts < 0)) {
      setState(() => _errorMsg = 'Loyalty points must be a valid non-negative number.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });

    try {
      final updated = await widget.appState.updateCustomerDetails(
        widget.customer.id,
        name: name,
        phone: phone,
        email: _emailCtrl.text.trim(),
        gender: _gender,
        dateOfBirth: _dobCtrl.text.trim(),
        membership: _membership,
        loyaltyPoints: widget.appState.canSwitchRoles ? (pts ?? 0) : null,
        preferredStaff: _preferredStaff,
        formulaNotes: _formulaCtrl.text.trim(),
        branchId: (widget.appState.canSwitchRoles && _branchId.isNotEmpty) ? _branchId : null,
      );
      if (!mounted) return;
      Navigator.pop(context, updated);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _errorMsg = e.toString();
      });
    }
  }

  InputDecoration _fieldDeco(String label, {Widget? suffixIcon}) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Color(0xFF756257), fontSize: 12.5),
      filled: true,
      fillColor: const Color(0xFFF5ECE0),
      suffixIcon: suffixIcon,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: const Color(0xFF36251D).withValues(alpha: 0.12)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: const Color(0xFF36251D).withValues(alpha: 0.12)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Color(0xFF36251D), width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = widget.appState.canSwitchRoles;
    final tierOptions = _tiers.contains(_membership) ? _tiers : [_membership, ..._tiers];
    final staffNames = <String>{
      '',
      ...widget.appState.staff.map((s) => s.name.trim()).where((n) => n.isNotEmpty),
      if (_preferredStaff.trim().isNotEmpty) _preferredStaff.trim(),
    }.toList();
    final branches = widget.appState.branches;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 18,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Edit Customer Details',
                      style: TextStyle(
                        color: Color(0xFF36251D),
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF756257)),
                    onPressed: _isSaving ? null : () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5),
                decoration: _fieldDeco('Full Name *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5),
                decoration: _fieldDeco('Phone Number *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5),
                decoration: _fieldDeco('Email Address'),
              ),
              const SizedBox(height: 10),
              const Text(
                'Gender',
                style: TextStyle(color: Color(0xFF756257), fontSize: 12, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              Row(
                children: ['Female', 'Male', 'Other'].map((g) {
                  final sel = _gender == g;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _gender = g),
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          color: sel ? const Color(0xFF36251D) : const Color(0xFFF5ECE0),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: sel
                                ? const Color(0xFF36251D)
                                : const Color(0xFF36251D).withValues(alpha: 0.14),
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          g,
                          style: TextStyle(
                            color: sel ? const Color(0xFFF5ECE0) : const Color(0xFF756257),
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _dobCtrl,
                readOnly: true,
                onTap: _pickDob,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5),
                decoration: _fieldDeco(
                  'Date of Birth',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.calendar_today_outlined, size: 17, color: Color(0xFF756257)),
                    onPressed: _pickDob,
                  ),
                ),
              ),
              if (isOwner) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        initialValue: _membership,
                        isExpanded: true,
                        dropdownColor: const Color(0xFFF5ECE0),
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                        decoration: _fieldDeco('Membership Tier'),
                        items: tierOptions
                            .map((t) => DropdownMenuItem(value: t, child: Text(t, overflow: TextOverflow.ellipsis)))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _membership = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _pointsCtrl,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 13.5),
                        decoration: _fieldDeco('Loyalty Pts'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: staffNames.contains(_preferredStaff) ? _preferredStaff : '',
                isExpanded: true,
                dropdownColor: const Color(0xFFF5ECE0),
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                decoration: _fieldDeco('Preferred Stylist'),
                items: staffNames
                    .map((n) => DropdownMenuItem(value: n, child: Text(n.isEmpty ? 'No Preference' : n)))
                    .toList(),
                onChanged: (v) => setState(() => _preferredStaff = v ?? ''),
              ),
              if (isOwner && branches.length > 1) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: branches.any((b) => b.id == _branchId) ? _branchId : branches.first.id,
                  isExpanded: true,
                  dropdownColor: const Color(0xFFF5ECE0),
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                  decoration: _fieldDeco('Branch'),
                  items: branches
                      .map((b) => DropdownMenuItem(value: b.id, child: Text(b.name, overflow: TextOverflow.ellipsis)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _branchId = v);
                  },
                ),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _formulaCtrl,
                maxLines: 3,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                decoration: _fieldDeco('Technical Formula & Notes'),
              ),
              if (_errorMsg != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorMsg!,
                  style: const TextStyle(color: Color(0xFF9E3F35), fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF36251D),
                    foregroundColor: const Color(0xFFF5ECE0),
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: _isSaving ? null : _save,
                  child: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)),
                        )
                      : const Text(
                          'Save Customer Details',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

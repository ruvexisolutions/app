import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

/// Shared dialog to edit a staff member's profile, contact info, role, commission & branch.
Future<StaffMember?> showEditStaffDialog(
  BuildContext context,
  RuvexiAppState appState,
  StaffMember staffMember,
) {
  return showDialog<StaffMember?>(
    context: context,
    builder: (ctx) => _EditStaffDialog(
      appState: appState,
      staffMember: staffMember,
    ),
  );
}

class _EditStaffDialog extends StatefulWidget {
  final RuvexiAppState appState;
  final StaffMember staffMember;

  const _EditStaffDialog({
    required this.appState,
    required this.staffMember,
  });

  @override
  State<_EditStaffDialog> createState() => _EditStaffDialogState();
}

class _EditStaffDialogState extends State<_EditStaffDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _commCtrl;
  late final TextEditingController _baseSalaryCtrl;
  late final TextEditingController _payoutUpiCtrl;
  late List<String> _roles;
  late String _selectedRole;
  late String _systemRole;
  late bool _isReadOnlySystemRole;
  late String _salaryType;
  late String _payCycle;
  String? _selectedBranchId;
  bool _isSaving = false;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    final member = widget.staffMember;
    _nameCtrl = TextEditingController(text: member.name);
    _phoneCtrl = TextEditingController(text: member.phone);
    _emailCtrl = TextEditingController(text: member.email);
    final pct = member.commissionRate * 100.0;
    _commCtrl = TextEditingController(
      text: pct.toStringAsFixed(pct % 1 == 0 ? 0 : 1),
    );
    _baseSalaryCtrl = TextEditingController(
      text: member.baseSalary > 0 ? member.baseSalary.toStringAsFixed(0) : "0",
    );
    _payoutUpiCtrl = TextEditingController(text: member.payoutUpi);
    final rawSysRole = member.systemRole.trim().toUpperCase();
    _isReadOnlySystemRole = rawSysRole == "SALON_MANAGER" ||
        rawSysRole == "OWNER" ||
        rawSysRole == "ADMIN" ||
        rawSysRole == "SUPER_ADMIN";
    if (_isReadOnlySystemRole || rawSysRole.isEmpty) {
      _systemRole = rawSysRole;
    } else if (rawSysRole == "SALON_RECEPTIONIST") {
      _systemRole = "SALON_RECEPTIONIST";
    } else {
      _systemRole = "SALON_STAFF";
    }
    _salaryType = ['commission_only', 'fixed_salary', 'base_plus_commission'].contains(member.salaryType)
        ? member.salaryType
        : 'commission_only';
    _payCycle = member.payCycle == 'weekly' ? 'weekly' : 'monthly';

    final baseRoles = <String>[
      "Stylist",
      "Senior Stylist",
      "Senior Hair Stylist",
      "Master Colorist",
      "Colorist",
      "Barber",
      "Therapist",
      "Salon Receptionist",
      "Receptionist",
      "Manager",
    ];
    _roles = baseRoles.contains(member.role) || member.role.trim().isEmpty
        ? baseRoles
        : [member.role, ...baseRoles];
    _selectedRole = _roles.contains(member.role) ? member.role : "Stylist";

    final branches = widget.appState.branches;
    if (branches.isNotEmpty) {
      if (member.branchId.isNotEmpty && branches.any((b) => b.id == member.branchId)) {
        _selectedBranchId = member.branchId;
      } else if (widget.appState.activeBranch != null &&
          branches.any((b) => b.id == widget.appState.activeBranch!.id)) {
        _selectedBranchId = widget.appState.activeBranch!.id;
      } else {
        _selectedBranchId = branches.first.id;
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _commCtrl.dispose();
    _baseSalaryCtrl.dispose();
    _payoutUpiCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final newName = _nameCtrl.text.trim();
    final newEmail = _emailCtrl.text.trim().toLowerCase();
    if (newName.isEmpty) {
      setState(() => _errorMsg = "Staff name is required.");
      return;
    }
    if (newEmail.isNotEmpty && (!newEmail.contains('@') || !newEmail.contains('.'))) {
      setState(() => _errorMsg = "Enter a valid email address.");
      return;
    }
    final parsedCommPct = double.tryParse(_commCtrl.text.trim());
    final normalizedComm = parsedCommPct != null
        ? (parsedCommPct.clamp(0.0, 100.0) / 100.0)
        : widget.staffMember.commissionRate;

    setState(() {
      _isSaving = true;
      _errorMsg = null;
    });
    try {
      final updated = await widget.appState.updateStaff(
        widget.staffMember.id,
        name: newName,
        role: _selectedRole,
        phone: _phoneCtrl.text.trim(),
        email: newEmail,
        commissionRate: normalizedComm,
        branchId: _selectedBranchId,
        systemRole: _isReadOnlySystemRole || _systemRole.isEmpty ? null : _systemRole,
        salaryType: _salaryType,
        baseSalary: double.tryParse(_baseSalaryCtrl.text.trim()) ?? 0.0,
        payCycle: _payCycle,
        payoutUpi: _payoutUpiCtrl.text.trim(),
      );
      if (mounted) {
        Navigator.pop(context, updated);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMsg = e.toString().replaceFirst('Exception: ', '');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final branches = widget.appState.branches;
    return AlertDialog(
      backgroundColor: const Color(0xFFE8D8C4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFF36251D), width: 1),
      ),
      title: const Text(
        "Edit Staff Member",
        style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_errorMsg != null) ...[
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.redAccent.withOpacity(0.4)),
                ),
                child: Text(
                  _errorMsg!,
                  style: const TextStyle(color: Colors.redAccent, fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              ),
            ],
            TextField(
              controller: _nameCtrl,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Name *",
                labelStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Mobile Number",
                prefixIcon: Icon(Icons.phone_outlined, size: 18, color: const Color(0xFF36251D).withOpacity(0.6)),
                labelStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _emailCtrl,
              keyboardType: TextInputType.emailAddress,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Email Address",
                prefixIcon: Icon(Icons.email_outlined, size: 18, color: const Color(0xFF36251D).withOpacity(0.6)),
                labelStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _commCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Commission Rate (%)",
                prefixIcon: Icon(Icons.percent_rounded, size: 18, color: const Color(0xFF36251D).withOpacity(0.6)),
                labelStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 13),
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 12),
            Text("Role", style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 12)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _roles.map((r) {
                final isSel = _selectedRole == r;
                return GestureDetector(
                  onTap: () => setState(() => _selectedRole = r),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSel ? const Color(0xFF36251D) : const Color(0xFFF5ECE0),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSel ? const Color(0xFF36251D) : const Color(0xFF36251D).withOpacity(0.15),
                      ),
                    ),
                    child: Text(
                      r,
                      style: TextStyle(
                        color: isSel ? const Color(0xFFF5ECE0) : const Color(0xFF756257),
                        fontSize: 11,
                        fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            if (branches.isNotEmpty && _selectedBranchId != null) ...[
              const SizedBox(height: 12),
              Text("Branch", style: TextStyle(color: const Color(0xFF36251D).withOpacity(0.65), fontSize: 12)),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                value: _selectedBranchId,
                dropdownColor: const Color(0xFFE8D8C4),
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFF5ECE0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
                items: branches
                    .map((b) => DropdownMenuItem(value: b.id, child: Text(b.name)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedBranchId = val);
                },
              ),
            ],
            const SizedBox(height: 12),
            if (_isReadOnlySystemRole)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5ECE0),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFD9C8B3)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("App Access Role", style: TextStyle(color: Color(0xFF756257), fontSize: 12)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF36251D),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _systemRole == "SALON_MANAGER" ? "OWNER / MANAGER" : _systemRole,
                        style: const TextStyle(color: Color(0xFFF2E7D5), fontSize: 10.5, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              )
            else
              DropdownButtonFormField<String>(
                value: _systemRole.isEmpty ? "" : _systemRole,
                dropdownColor: const Color(0xFFE8D8C4),
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                decoration: InputDecoration(
                  labelText: "App Access Role",
                  filled: true,
                  fillColor: const Color(0xFFF5ECE0),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
                items: [
                  if (widget.staffMember.systemRole.trim().isEmpty)
                    const DropdownMenuItem(value: "", child: Text("Unlinked (No Login Access)")),
                  const DropdownMenuItem(value: "SALON_STAFF", child: Text("Stylist / Staff")),
                  const DropdownMenuItem(value: "SALON_RECEPTIONIST", child: Text("Front Desk / Receptionist")),
                ],
                onChanged: (val) => setState(() => _systemRole = val ?? ""),
              ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _salaryType,
              dropdownColor: const Color(0xFFE8D8C4),
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
              decoration: InputDecoration(
                labelText: "Salary Structure",
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
              items: const [
                DropdownMenuItem(value: "commission_only", child: Text("Commission Only")),
                DropdownMenuItem(value: "base_plus_commission", child: Text("Base Salary + Commission")),
                DropdownMenuItem(value: "fixed_salary", child: Text("Fixed Salary Only")),
              ],
              onChanged: (val) => setState(() => _salaryType = val ?? "commission_only"),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _baseSalaryCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Color(0xFF36251D)),
                    decoration: InputDecoration(
                      labelText: "Base Salary (₹)",
                      filled: true,
                      fillColor: const Color(0xFFF5ECE0),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _payCycle,
                    dropdownColor: const Color(0xFFE8D8C4),
                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                    decoration: InputDecoration(
                      labelText: "Pay Cycle",
                      filled: true,
                      fillColor: const Color(0xFFF5ECE0),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                    items: const [
                      DropdownMenuItem(value: "monthly", child: Text("Monthly")),
                      DropdownMenuItem(value: "weekly", child: Text("Weekly")),
                    ],
                    onChanged: (val) => setState(() => _payCycle = val ?? "monthly"),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _payoutUpiCtrl,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Payout UPI ID",
                filled: true,
                fillColor: const Color(0xFFF5ECE0),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text("Cancel", style: TextStyle(color: Color(0xFF9A8678))),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)),
                )
              : const Text(
                  "Save",
                  style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

class StaffPayrollScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const StaffPayrollScreen({super.key, required this.appState});

  @override
  State<StaffPayrollScreen> createState() => _StaffPayrollScreenState();
}

class _StaffPayrollScreenState extends State<StaffPayrollScreen> {
  String _month = DateFormat('yyyy-MM').format(DateTime.now());
  bool _loading = true;
  int _loadSeq = 0;
  Map<String, dynamic>? _summary;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadPayroll();
  }

  double _num(dynamic v) => v is num ? v.toDouble() : double.tryParse('${v ?? 0}') ?? 0.0;
  int _int(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? 0}') ?? 0;

  Future<void> _loadPayroll() async {
    final seq = ++_loadSeq;
    final targetMonth = _month;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final isMgr = widget.appState.canSwitchRoles;
      final res = isMgr
          ? await widget.appState.api.fetchPayrollSummary(
              month: targetMonth,
              branchId: widget.appState.activeBranch?.id,
            )
          : await widget.appState.api.fetchMyPayrollSummary(month: targetMonth);
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _summary = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || seq != _loadSeq) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _shiftMonth(int delta) {
    final parts = _month.split('-');
    final y = int.tryParse(parts[0]) ?? DateTime.now().year;
    final m = int.tryParse(parts.length > 1 ? parts[1] : '1') ?? DateTime.now().month;
    final dt = DateTime(y, m + delta, 1);
    setState(() => _month = DateFormat('yyyy-MM').format(dt));
    _loadPayroll();
  }

  Future<void> _showAttendanceDialog(Map<String, dynamic> row) async {
    String attStatus = 'present';
    final dateCtrl = TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
    final hoursCtrl = TextEditingController(text: '8');
    final notesCtrl = TextEditingController();

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFFFBF8F2),
          title: Text('Muster Roll: ${row['staffName']}', style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 15)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: dateCtrl, decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)')),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: attStatus,
                decoration: const InputDecoration(labelText: 'Attendance Status'),
                items: const [
                  DropdownMenuItem(value: 'present', child: Text('Present (Full Day)')),
                  DropdownMenuItem(value: 'half_day', child: Text('Half Day')),
                  DropdownMenuItem(value: 'leave', child: Text('Paid Leave')),
                  DropdownMenuItem(value: 'absent', child: Text('Absent (Unpaid)')),
                ],
                onChanged: (v) {
                  setDlg(() {
                    attStatus = v ?? 'present';
                    hoursCtrl.text = attStatus == 'present' ? '8' : (attStatus == 'half_day' ? '4' : '0');
                  });
                },
              ),
              TextField(controller: hoursCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Hours Worked')),
              TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes (Optional)')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
              child: const Text('Mark Attendance', style: TextStyle(color: Color(0xFFF2E7D5))),
            ),
          ],
        ),
      ),
    );
    final workDateVal = dateCtrl.text.trim();
    final hoursVal = double.tryParse(hoursCtrl.text.trim());
    final notesVal = notesCtrl.text.trim();
    dateCtrl.dispose();
    hoursCtrl.dispose();
    notesCtrl.dispose();
    if (ok != true) return;

    try {
      await widget.appState.api.upsertPayrollAttendance({
        'staffId': (row['staffId'] ?? '').toString(),
        'workDate': workDateVal,
        'status': attStatus,
        'hoursWorked': hoursVal ?? (attStatus == 'present' ? 8.0 : (attStatus == 'half_day' ? 4.0 : 0.0)),
        'notes': notesVal,
      });
      await _loadPayroll();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent),
      );
    }
  }

  Future<void> _showPayoutDialog(Map<String, dynamic> row) async {
    final baseDue = _num(row['balanceDue']);
    final bonusCtrl = TextEditingController(text: '0');
    final dedCtrl = TextEditingController(text: '0');
    final advCtrl = TextEditingController(text: '0');
    final paidCtrl = TextEditingController(text: baseDue.toStringAsFixed(0));
    final refCtrl = TextEditingController();
    bool userEditedPaid = false;
    String method = (row['payoutUpi'] ?? '').toString().isNotEmpty ? 'UPI' : 'Bank Transfer';

    double calcNetDue() {
      final b = double.tryParse(bonusCtrl.text.trim()) ?? 0.0;
      final d = double.tryParse(dedCtrl.text.trim()) ?? 0.0;
      final a = double.tryParse(advCtrl.text.trim()) ?? 0.0;
      return (baseDue + b - d - a).clamp(0.0, double.infinity);
    }

    void syncSuggestedPaid(StateSetter setDlg) {
      if (!userEditedPaid) {
        paidCtrl.text = calcNetDue().toStringAsFixed(0);
      }
      setDlg(() {});
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          backgroundColor: const Color(0xFFFBF8F2),
          title: Text('Settle Payout: ${row['staffName']}', style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 15)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Balance Due: ₹${baseDue.toStringAsFixed(0)}', style: const TextStyle(color: Color(0xFFA97843), fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text('Net After Adjustments: ₹${calcNetDue().toStringAsFixed(0)}', style: const TextStyle(color: Color(0xFF526B55), fontSize: 12, fontWeight: FontWeight.w600)),
                if ((row['payoutUpi'] ?? '').toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'UPI: ${row['payoutUpi']}',
                          style: const TextStyle(color: Color(0xFF756257), fontSize: 11.5),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.only(left: 6),
                        icon: const Icon(Icons.copy_rounded, size: 15, color: Color(0xFF36251D)),
                        tooltip: 'Copy UPI ID',
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: row['payoutUpi'].toString()));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Payout UPI ID copied')),
                          );
                        },
                      ),
                    ],
                  ),
                ],
                TextField(
                  controller: paidCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) {
                    userEditedPaid = true;
                  },
                  decoration: const InputDecoration(labelText: 'Paid Amount (₹)'),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: bonusCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => syncSuggestedPaid(setDlg),
                        decoration: const InputDecoration(labelText: 'Bonus (₹)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: dedCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => syncSuggestedPaid(setDlg),
                        decoration: const InputDecoration(labelText: 'Deduction (₹)'),
                      ),
                    ),
                  ],
                ),
                TextField(
                  controller: advCtrl,
                  keyboardType: TextInputType.number,
                  onChanged: (_) => syncSuggestedPaid(setDlg),
                  decoration: const InputDecoration(labelText: 'Advance Recovered (₹)'),
                ),
                DropdownButtonFormField<String>(
                  value: method,
                  decoration: const InputDecoration(labelText: 'Payout Mode'),
                  items: const [
                    DropdownMenuItem(value: 'Bank Transfer', child: Text('Bank Transfer')),
                    DropdownMenuItem(value: 'UPI', child: Text('UPI')),
                    DropdownMenuItem(value: 'Cash', child: Text('Cash')),
                  ],
                  onChanged: (v) => setDlg(() => method = v ?? 'Bank Transfer'),
                ),
                TextField(controller: refCtrl, decoration: const InputDecoration(labelText: 'UTR / Transfer Ref')),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
              child: const Text('Record Payout', style: TextStyle(color: Color(0xFFF2E7D5))),
            ),
          ],
        ),
      ),
    );
    final bonusVal = double.tryParse(bonusCtrl.text.trim()) ?? 0.0;
    final dedVal = double.tryParse(dedCtrl.text.trim()) ?? 0.0;
    final advVal = double.tryParse(advCtrl.text.trim()) ?? 0.0;
    final paidVal = double.tryParse(paidCtrl.text.trim()) ?? 0.0;
    final refVal = refCtrl.text.trim();
    bonusCtrl.dispose();
    dedCtrl.dispose();
    advCtrl.dispose();
    paidCtrl.dispose();
    refCtrl.dispose();
    if (ok != true) return;

    try {
      await widget.appState.api.createPayrollPayout({
        'staffId': (row['staffId'] ?? '').toString(),
        'periodMonth': _month,
        'bonusAmount': bonusVal,
        'deductionAmount': dedVal,
        'advanceAmount': advVal,
        'paidAmount': paidVal,
        'paymentMethod': method,
        'paymentReference': refVal,
        'notes': 'Salary & Commission Settlement ($_month)',
        'status': 'paid',
      });
      await widget.appState.syncWorkspace();
      await _loadPayroll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payout settled for ${row['staffName']}'), backgroundColor: const Color(0xFF526B55)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', '')), backgroundColor: Colors.redAccent),
      );
    }
  }

  void _showPayslipModal(Map<String, dynamic> row) {
    final bonusTotal = _num(row['bonusTotal'] ?? row['bonusAmount']);
    final deductionTotal = _num(row['deductionTotal'] ?? row['deductionAmount']);
    final advanceTotal = _num(row['advanceTotal'] ?? row['advanceAmount']);
    final slipText = [
      '${widget.appState.salonName} — PAYSLIP ($_month)',
      'Staff: ${row['staffName']} (${row['role']})',
      'System Role: ${row['systemRole'] ?? 'SALON_STAFF'}',
      if ((row['payoutUpi'] ?? '').toString().trim().isNotEmpty) 'Payout UPI: ${row['payoutUpi']}',
      'Attendance: ${row['effectiveWorkDays']} days (P:${row['daysPresent']} H:${row['halfDays']} L:${row['leaves']} A:${row['absents']})',
      'Base Salary Earned: ₹${_num(row['baseSalaryEarned']).toStringAsFixed(0)}',
      'Service/Product Sales: ₹${_num(row['salesRevenue']).toStringAsFixed(0)}',
      'Commission Earned (${row['commissionRate']}%): ₹${_num(row['commissionEarned']).toStringAsFixed(0)}',
      'Client Tips: ₹${_num(row['tipsEarned']).toStringAsFixed(0)}',
      'Bonus: ₹${bonusTotal.toStringAsFixed(0)}',
      'Deductions & Advances: -₹${(deductionTotal + advanceTotal).toStringAsFixed(0)}',
      'Net Payable: ₹${_num(row['netPayable']).toStringAsFixed(0)}',
      'Paid So Far: ₹${_num(row['paidAmount']).toStringAsFixed(0)} | Balance Due: ₹${_num(row['balanceDue']).toStringAsFixed(0)}',
    ].join('\n');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFFBF8F2),
        title: Text('Payslip • $_month', style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
        content: SingleChildScrollView(
          child: Text(slipText, style: const TextStyle(color: Color(0xFF36251D), fontSize: 12.5, height: 1.5)),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: slipText));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Payslip copied to clipboard')));
            },
            icon: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF36251D)),
            label: const Text('Copy Slip', style: TextStyle(color: Color(0xFF36251D))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
            child: const Text('Close', style: TextStyle(color: Color(0xFFF2E7D5))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = ((_summary?['staffPayroll'] as List?) ?? []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    final totals = _summary?['totals'] is Map ? Map<String, dynamic>.from(_summary!['totals'] as Map) : <String, dynamic>{};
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
        title: const Text('Staff Roll & Payroll', style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 18)),
        actions: [
          IconButton(onPressed: () => _shiftMonth(-1), icon: const Icon(Icons.chevron_left, color: Color(0xFF36251D))),
          Center(child: Text(_month, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 13))),
          IconButton(onPressed: () => _shiftMonth(1), icon: const Icon(Icons.chevron_right, color: Color(0xFF36251D))),
        ],
      ),
      body: RefreshIndicator(
        color: const Color(0xFF36251D),
        onRefresh: _loadPayroll,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFF36251D)))
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (_error != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Colors.redAccent.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
                      child: Text(_error!, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
                    ),
                  if (totals.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFD9C8B3)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _kpiCol('Net Payroll', '₹${_num(totals['totalNetPayable']).toStringAsFixed(0)}'),
                          _kpiCol('Paid', '₹${_num(totals['totalPaid']).toStringAsFixed(0)}'),
                          _kpiCol('Balance Due', '₹${_num(totals['totalBalanceDue']).toStringAsFixed(0)}'),
                        ],
                      ),
                    ),
                  if (rows.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.symmetric(vertical: 40),
                        child: Text('No payroll records for this month.', style: TextStyle(color: Color(0xFF756257))),
                      ),
                    )
                  else
                    ...rows.map((row) {
                      final due = _num(row['balanceDue']);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFBF8F2),
                          borderRadius: BorderRadius.circular(16),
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
                                      Text((row['staffName'] ?? '').toString(), style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 15)),
                                      Text('${row['role'] ?? ''} • ${row['systemRole'] ?? 'SALON_STAFF'}', style: const TextStyle(color: Color(0xFF756257), fontSize: 11)),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: due <= 0 ? const Color(0xFF526B55).withOpacity(0.15) : const Color(0xFFA97843).withOpacity(0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    due <= 0 ? 'Settled' : 'Due ₹${due.toStringAsFixed(0)}',
                                    style: TextStyle(color: due <= 0 ? const Color(0xFF526B55) : const Color(0xFFA97843), fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'Muster Roll: ${_num(row['effectiveWorkDays'])} days (P:${_int(row['daysPresent'])} H:${_int(row['halfDays'])} L:${_int(row['leaves'])} A:${_int(row['absents'])})',
                              style: const TextStyle(color: Color(0xFF756257), fontSize: 11.5),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Base ₹${_num(row['baseSalaryEarned']).toStringAsFixed(0)} + Comm ₹${_num(row['commissionEarned']).toStringAsFixed(0)} (${row['commissionRate']}% of ₹${_num(row['salesRevenue']).toStringAsFixed(0)}) + Tips ₹${_num(row['tipsEarned']).toStringAsFixed(0)}',
                              style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                if (isMgr)
                                  Expanded(
                                    child: OutlinedButton(
                                      onPressed: () => _showAttendanceDialog(row),
                                      style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFD9C8B3))),
                                      child: const Text('Attendance', style: TextStyle(color: Color(0xFF36251D), fontSize: 11.5)),
                                    ),
                                  ),
                                if (isMgr) const SizedBox(width: 8),
                                Expanded(
                                  child: OutlinedButton(
                                    onPressed: () => _showPayslipModal(row),
                                    style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFFD9C8B3))),
                                    child: const Text('Payslip', style: TextStyle(color: Color(0xFF36251D), fontSize: 11.5)),
                                  ),
                                ),
                                if (isMgr) ...[
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: ElevatedButton(
                                      onPressed: () => _showPayoutDialog(row),
                                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                                      child: const Text('Pay', style: TextStyle(color: Color(0xFFF2E7D5), fontSize: 11.5, fontWeight: FontWeight.bold)),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                ],
              ),
      ),
    );
  }

  Widget _kpiCol(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Color(0xFF756257), fontSize: 10)),
        Text(val, style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';

class ExpensesScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const ExpensesScreen({super.key, required this.appState});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  String _selectedPeriod = "This Month";

  void _showAddExpenseDialog() {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String category = "Salon Products & Supplies";

    final categories = [
      "Salon Products & Supplies",
      "Rent",
      "Utilities (Electricity, Water)",
      "Staff Incentives",
      "Others",
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: const Color(0xFFE8D8C4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF36251D), width: 1),
          ),
          title: const Text("Record Salon Expense", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: category,
                dropdownColor: const Color(0xFFE8D8C4),
                style: const TextStyle(color: Color(0xFF36251D)),
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFE8D8C4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
                items: categories.map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 12)))).toList(),
                onChanged: (val) {
                  if (val != null) setModalState(() => category = val);
                },
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Color(0xFF36251D)),
                decoration: InputDecoration(
                  hintText: "Amount (₹)",
                  hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.4)),
                  filled: true,
                  fillColor: const Color(0xFFE8D8C4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                style: const TextStyle(color: Color(0xFF36251D)),
                decoration: InputDecoration(
                  hintText: "Expense description / receipt note",
                  hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.4)),
                  filled: true,
                  fillColor: const Color(0xFFE8D8C4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel", style: TextStyle(color: Color(0xFF9A8678))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
              onPressed: () {
                final amt = double.tryParse(amountCtrl.text);
                if (amt != null && amt > 0) {
                  widget.appState.addExpense(
                    ExpenseItem(
                      id: "exp_${DateTime.now().millisecondsSinceEpoch}",
                      category: category,
                      amount: amt,
                      date: DateTime.now(),
                      note: noteCtrl.text.trim(),
                      branchId: widget.appState.activeBranch?.id ?? "",
                    ),
                  );
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Recorded ₹${amt.toInt()} under $category")),
                  );
                }
              },
              child: const Text("Save Expense", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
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
          "Expenses",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: ElevatedButton.icon(
              onPressed: _showAddExpenseDialog,
              icon: const Icon(Icons.add, color: Color(0xFFF5ECE0), size: 16),
              label: const Text("Add Expense", style: TextStyle(color: Color(0xFFF5ECE0), fontSize: 12, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF36251D),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                elevation: 0,
              ),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.appState,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Filter dropdown: This Month
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8D8C4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_selectedPeriod, style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 4),
                      const Icon(Icons.keyboard_arrow_down, color: Color(0xFF756257), size: 16),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Total Expenses Hero Card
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
                        child: const Icon(Icons.bar_chart_rounded, color: Color(0xFF36251D), size: 24),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Total Expenses",
                            style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            "₹${widget.appState.branchTotalExpenses.toInt()}",
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Breakdown list
                ...widget.appState.branchExpenses.map((exp) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8D8C4),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.receipt_outlined, color: Color(0xFF36251D), size: 18),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(exp.category, style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold)),
                              if (exp.note.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(exp.note, style: TextStyle(color: Color(0xFF36251D).withOpacity(0.45), fontSize: 11)),
                              ],
                            ],
                          ),
                        ),
                        Text(
                          "₹${exp.amount.toInt()}",
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
                      ],
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}


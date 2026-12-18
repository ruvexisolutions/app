import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/shared/widgets/customer_avatar.dart';

class CustomerPickerSheet extends StatefulWidget {
  final RuvexiAppState appState;
  final Function(Customer?) onSelected;
  final String title;
  final bool allowWalkInGuest;
  final String newCustomerTitle;
  final String newCustomerButtonLabel;
  final bool updatePosSelection;
  final Customer? selectedCustomer;

  const CustomerPickerSheet({
    super.key,
    required this.appState,
    required this.onSelected,
    this.title = "Select Customer",
    this.allowWalkInGuest = true,
    this.newCustomerTitle = "New Customer for Bill",
    this.newCustomerButtonLabel = "Add & Select for Billing",
    this.updatePosSelection = true,
    this.selectedCustomer,
  });

  static void show({
    required BuildContext context,
    required RuvexiAppState appState,
    required Function(Customer?) onSelected,
    String title = "Select Customer",
    bool allowWalkInGuest = true,
    String newCustomerTitle = "New Customer for Bill",
    String newCustomerButtonLabel = "Add & Select for Billing",
    bool updatePosSelection = true,
    Customer? selectedCustomer,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: Color(0xFF36251D), width: 1),
      ),
      builder: (ctx) => CustomerPickerSheet(
        appState: appState,
        onSelected: onSelected,
        title: title,
        allowWalkInGuest: allowWalkInGuest,
        newCustomerTitle: newCustomerTitle,
        newCustomerButtonLabel: newCustomerButtonLabel,
        updatePosSelection: updatePosSelection,
        selectedCustomer: selectedCustomer,
      ),
    );
  }

  @override
  State<CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<CustomerPickerSheet> {
  String _searchQuery = "";
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showAddNewCustomerDialog({String initialSeed = ""}) {
    final seedTrim = initialSeed.trim();
    final isPhoneSeed = seedTrim.isNotEmpty && RegExp(r'^[0-9+\-\s()]+$').hasMatch(seedTrim);
    final nameCtrl = TextEditingController(text: isPhoneSeed ? "" : seedTrim);
    final phoneCtrl = TextEditingController(text: isPhoneSeed ? seedTrim : "+91 ");
    String selectedGender = "Female";
    DateTime? selectedDob;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: Color(0xFF36251D), width: 1.2),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          final dupMatch = widget.appState.findCustomerByPhone(phoneCtrl.text);
          return Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.person_add_alt_1_rounded, color: Color(0xFF36251D), size: 22),
                          const SizedBox(width: 8),
                          Text(
                            widget.newCustomerTitle,
                            style: const TextStyle(color: Color(0xFF36251D), fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, color: Color(0xFF9A8678), size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Enter client name and mobile number. Stored to your CRM without duplicates.",
                    style: TextStyle(color: const Color(0xFF36251D).withValues(alpha: 0.55), fontSize: 12),
                  ),
                const SizedBox(height: 16),

                // Name field
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 14),
                  decoration: InputDecoration(
                    labelText: "Customer Full Name",
                    labelStyle: TextStyle(color: Color(0xFF36251D).withValues(alpha: 0.6), fontSize: 13),
                    hintText: "e.g. Full Name",
                    hintStyle: TextStyle(color: Color(0xFF36251D).withValues(alpha: 0.25), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFFE8D8C4),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Color(0xFF36251D).withValues(alpha: 0.1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF36251D), width: 1.5),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Phone field
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  onChanged: (_) => setDialogState(() {}),
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontFamily: 'monospace'),
                  decoration: InputDecoration(
                    labelText: "Mobile Number *",
                    labelStyle: TextStyle(color: const Color(0xFF36251D).withValues(alpha: 0.6), fontSize: 13),
                    hintText: "+91 98765 43210",
                    hintStyle: TextStyle(color: const Color(0xFF36251D).withValues(alpha: 0.25), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFFE8D8C4),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: const Color(0xFF36251D).withValues(alpha: 0.1)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Color(0xFF36251D), width: 1.5),
                    ),
                  ),
                ),
                if (dupMatch != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFE2D1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFF36251D).withValues(alpha: 0.35)),
                    ),
                    child: Text(
                      "Existing client found: ${dupMatch.name} (${dupMatch.phone}) — will link without duplicate.",
                      style: const TextStyle(color: Color(0xFF36251D), fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Gender selector
                Row(
                  children: ["Female", "Male", "Other"].map((g) {
                    final isSel = selectedGender == g;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setDialogState(() => selectedGender = g),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          decoration: BoxDecoration(
                            color: isSel ? const Color(0xFFEFE2D1) : const Color(0xFFE8D8C4),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: isSel ? const Color(0xFF36251D) : Color(0xFF36251D).withValues(alpha: 0.1)),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            g,
                            style: TextStyle(
                              color: isSel ? const Color(0xFF36251D) : Color(0xFF756257),
                              fontSize: 12,
                              fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),

                // Date of Birth picker
                InkWell(
                  onTap: () async {
                    final now = DateTime.now();
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDob ?? DateTime(now.year - 24, now.month, now.day),
                      firstDate: DateTime(1940),
                      lastDate: now,
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDob = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8D8C4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.1)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.cake_outlined, color: Color(0xFF9A8678), size: 18),
                        const SizedBox(width: 10),
                        Text(
                          selectedDob != null
                              ? "DOB: ${DateFormat('dd MMM yyyy').format(selectedDob!)}"
                              : "Date of Birth (Optional)",
                          style: TextStyle(
                            color: selectedDob != null ? Color(0xFF36251D) : Color(0xFF36251D).withValues(alpha: 0.4),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Action button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF36251D),
                      foregroundColor: const Color(0xFFF5ECE0),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            final name = nameCtrl.text.trim();
                            final phone = phoneCtrl.text.trim();
                            final digits = RuvexiAppState.normalizePhoneDigits(phone);
                            if (name.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Please enter the customer name")),
                              );
                              return;
                            }
                            if (digits.length < 10) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text("Please enter a valid 10-digit mobile number")),
                              );
                              return;
                            }

                            setDialogState(() => isSaving = true);
                            try {
                              final dobStr = selectedDob != null ? DateFormat('yyyy-MM-dd').format(selectedDob!) : "";
                              final existingMatch = widget.appState.findCustomerByPhone(phone);
                              final candidate = Customer(
                                id: existingMatch?.id ?? "cst_${DateTime.now().millisecondsSinceEpoch}",
                                name: name,
                                phone: phone,
                                email: "",
                                gender: selectedGender,
                                dateOfBirth: dobStr,
                                visitsCount: existingMatch?.visitsCount ?? 0,
                                totalSpent: existingMatch?.totalSpent ?? 0,
                                membership: existingMatch?.membership ?? "Standard",
                                tag: existingMatch?.tag ?? "New",
                                branchId: widget.appState.activeBranch?.id ?? "",
                              );

                              final savedCustomer = await widget.appState.addCustomer(candidate);
                              if (widget.updatePosSelection) {
                                widget.appState.setPosCustomer(savedCustomer);
                              }
                              widget.onSelected(savedCustomer);

                              if (!mounted) return;
                              Navigator.pop(ctx); // Close Add Dialog
                              Navigator.pop(this.context); // Close Customer Picker Sheet

                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    existingMatch != null
                                        ? "Selected existing customer ${savedCustomer.name}!"
                                        : "Saved ${savedCustomer.name} to Customers!",
                                  ),
                                  backgroundColor: const Color(0xFFEFE2D1),
                                ),
                              );
                            } catch (e) {
                              setDialogState(() => isSaving = false);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(e.toString()), backgroundColor: Colors.redAccent),
                              );
                            }
                          },
                    child: isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)),
                          )
                        : Text(
                            dupMatch != null ? "Select Existing Customer" : widget.newCustomerButtonLabel,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.toLowerCase().trim();
    final qDigits = RuvexiAppState.normalizePhoneDigits(query);
    final activeSelected = widget.selectedCustomer ??
        (widget.updatePosSelection ? widget.appState.posSelectedCustomer : null);
    final matchingCustomers = widget.appState.visibleCustomers.where((c) {
      if (query.isEmpty) return true;
      final cDigits = RuvexiAppState.normalizePhoneDigits(c.phone);
      return c.name.toLowerCase().contains(query) ||
          c.phone.contains(query) ||
          (qDigits.isNotEmpty && cDigits.contains(qDigits));
    }).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.82,
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 17, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF36251D),
                  foregroundColor: const Color(0xFFF5ECE0),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.add, size: 16, color: Color(0xFFF5ECE0)),
                label: const Text(
                  "New Customer",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                onPressed: () => _showAddNewCustomerDialog(),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search Field
          Container(
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE8D8C4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Color(0xFF36251D).withValues(alpha: 0.1)),
            ),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (val) => setState(() => _searchQuery = val),
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, color: Color(0xFF9A8678), size: 18),
                hintText: "Search by client name or phone...",
                hintStyle: TextStyle(color: Color(0xFF36251D).withValues(alpha: 0.35), fontSize: 12),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 11),
              ),
            ),
          ),
          const SizedBox(height: 12),

          if (widget.allowWalkInGuest)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: const Color(0xFFE8D8C4),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(
                    color: activeSelected == null
                        ? const Color(0xFF36251D).withValues(alpha: 0.5)
                        : const Color(0xFF36251D).withValues(alpha: 0.05),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  dense: true,
                  leading: const CircleAvatar(
                    radius: 16,
                    backgroundColor: Color(0xFFEFE2D1),
                    child: Icon(Icons.person_outline, color: Color(0xFF36251D), size: 18),
                  ),
                  title: const Text(
                    "Walk-in Customer",
                    style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 13.5),
                  ),
                  subtitle: Text(
                    "Anonymous guest bill without phone number",
                    style: TextStyle(color: Color(0xFF36251D).withValues(alpha: 0.5), fontSize: 11),
                  ),
                  trailing: activeSelected == null
                      ? const Icon(Icons.check_circle_rounded, color: Color(0xFF36251D), size: 20)
                      : null,
                  onTap: () {
                    if (widget.updatePosSelection) {
                      widget.appState.setPosCustomer(null);
                    }
                    widget.onSelected(null);
                    Navigator.pop(context);
                  },
                ),
              ),
            ),

          const Divider(color: Color(0xFFD9C8B3), height: 16),

          // Scrollable list of registered customers
          Expanded(
            child: matchingCustomers.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_rounded, color: Color(0xFF36251D).withValues(alpha: 0.3), size: 36),
                        const SizedBox(height: 8),
                        Text(
                          "No customer found matching '$_searchQuery'",
                          style: TextStyle(color: Color(0xFF36251D).withValues(alpha: 0.5), fontSize: 13),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: const Color(0xFF36251D),
                            side: const BorderSide(color: Color(0xFF36251D)),
                          ),
                          icon: const Icon(Icons.person_add_alt_1, size: 16),
                          label: Text(_searchQuery.trim().isEmpty
                              ? "Add New Customer"
                              : "Add '${_searchQuery.trim()}' as New Customer"),
                          onPressed: () => _showAddNewCustomerDialog(initialSeed: _searchQuery),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: matchingCustomers.length,
                    itemBuilder: (ctx, idx) {
                      final c = matchingCustomers[idx];
                      final isSelected = activeSelected?.id == c.id;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Material(
                          color: isSelected ? const Color(0xFFEFE2D1) : const Color(0xFFE8D8C4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isSelected ? const Color(0xFF36251D) : const Color(0xFF36251D).withValues(alpha: 0.04),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                          dense: true,
                          leading: CustomerAvatarWidget(
                            name: c.name,
                            radius: 16,
                          ),
                          title: Text(
                            c.name,
                            style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600, fontSize: 13.5),
                          ),
                          subtitle: Text(
                            c.hasActiveMembership
                                ? "${c.phone.isNotEmpty ? c.phone : 'Member'} • Universal ${c.membershipDiscountPercent.toInt()}% Discount"
                                : (c.phone.isNotEmpty ? c.phone : "No phone number"),
                            style: TextStyle(
                              color: c.hasActiveMembership ? const Color(0xFF36251D).withValues(alpha: 0.85) : Color(0xFF36251D).withValues(alpha: 0.5),
                              fontSize: 11,
                              fontWeight: c.hasActiveMembership ? FontWeight.w500 : FontWeight.normal,
                            ),
                          ),
                          trailing: isSelected
                              ? const Icon(Icons.check_circle_rounded, color: Color(0xFF36251D), size: 20)
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: c.hasActiveMembership
                                            ? const Color(0xFF36251D).withValues(alpha: 0.15)
                                            : Color(0xFF36251D).withValues(alpha: 0.06),
                                        borderRadius: BorderRadius.circular(6),
                                        border: c.hasActiveMembership
                                            ? Border.all(color: const Color(0xFF36251D).withValues(alpha: 0.45), width: 1)
                                            : null,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (c.hasActiveMembership) ...[
                                            const Icon(Icons.stars_rounded, color: Color(0xFF36251D), size: 12),
                                            const SizedBox(width: 4),
                                          ],
                                          Text(
                                            c.membership,
                                            style: TextStyle(
                                              color: c.hasActiveMembership
                                                  ? const Color(0xFF36251D)
                                                  : (c.membership.toLowerCase().contains("vip")
                                                      ? const Color(0xFF36251D)
                                                      : Color(0xFF756257)),
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (c.hasActiveMembership) ...[
                                      const SizedBox(height: 3),
                                      const Text(
                                        "All-Branches VIP",
                                        style: TextStyle(
                                          color: Color(0xFF36251D),
                                          fontSize: 9,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                          onTap: () {
                            if (widget.updatePosSelection) {
                              widget.appState.setPosCustomer(c);
                            }
                            widget.onSelected(c);
                            Navigator.pop(context);
                          },
                        ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

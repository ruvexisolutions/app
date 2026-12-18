import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/core/widgets/category_service_picker_sheet.dart';
import 'package:ruvexi_mobile/core/widgets/customer_picker_sheet.dart';

class NewAppointmentScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final Customer? initialCustomer;

  const NewAppointmentScreen({
    super.key,
    required this.appState,
    this.initialCustomer,
  });

  @override
  State<NewAppointmentScreen> createState() => _NewAppointmentScreenState();
}

class _NewAppointmentScreenState extends State<NewAppointmentScreen> {
  int _selectedTypeIndex = 1; // 0: Walk-in, 1: Appointment, 2: Block
  bool _isNewCustomerMode = false;
  Customer? _selectedCustomer;
  Customer? _duplicatePhoneMatch;
  ServiceItem? _selectedService;
  StaffMember? _selectedStaff;
  DateTime _selectedDate = DateTime.now();
  final TextEditingController _newNameController = TextEditingController();
  final TextEditingController _newPhoneController = TextEditingController(text: "+91 ");
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _selectedCustomer = widget.initialCustomer;
    _isNewCustomerMode = widget.initialCustomer == null && widget.appState.visibleCustomers.isEmpty;
    if (widget.appState.catalog.isNotEmpty) {
      _selectedService = widget.appState.catalog.first;
    }
    if (widget.appState.branchStylists.isNotEmpty) {
      _selectedStaff = widget.appState.branchStylists.first;
    }
    _newPhoneController.addListener(_onNewPhoneChanged);
  }

  void _onNewPhoneChanged() {
    final match = widget.appState.findCustomerByPhone(_newPhoneController.text);
    if (match?.id != _duplicatePhoneMatch?.id) {
      setState(() => _duplicatePhoneMatch = match);
    }
  }

  @override
  void dispose() {
    _newPhoneController.removeListener(_onNewPhoneChanged);
    _newNameController.dispose();
    _newPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _pickCustomer() {
    CustomerPickerSheet.show(
      context: context,
      appState: widget.appState,
      title: "Select Existing Customer",
      allowWalkInGuest: false,
      newCustomerTitle: "New Customer",
      newCustomerButtonLabel: "Save & Select Customer",
      updatePosSelection: false,
      selectedCustomer: _selectedCustomer,
      onSelected: (picked) {
        if (picked != null) {
          setState(() {
            _isNewCustomerMode = false;
            _selectedCustomer = picked;
          });
        }
      },
    );
  }

  void _pickService() async {
    final picked = await CategoryServicePickerSheet.showSingle(
      context: context,
      catalog: widget.appState.catalog,
      title: "Select Service by Category",
      current: _selectedService,
    );
    if (picked != null) {
      setState(() => _selectedService = picked);
    }
  }

  void _pickStaff() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Select Staff",
              style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            ...widget.appState.branchStylists.map(
              (st) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: const Color(0xFFE8D8C4),
                  child: Text(st.name[0], style: const TextStyle(color: RuvexiTheme.primaryAccent)),
                ),
                title: Text(st.name, style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600)),
                subtitle: Text(st.role, style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 12)),
                trailing: _selectedStaff?.id == st.id
                    ? const Icon(Icons.check_circle, color: RuvexiTheme.primaryAccent, size: 20)
                    : null,
                onTap: () {
                  setState(() => _selectedStaff = st);
                  Navigator.pop(ctx);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickDateTime() async {
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate.isBefore(DateTime(now.year, now.month, now.day)) ? now : _selectedDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (!mounted) return;
    final baseDate = pickedDate ?? _selectedDate;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDate),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary: RuvexiTheme.primaryAccent,
              surface: Color(0xFFE8D8C4),
            ),
          ),
          child: child!,
        );
      },
    );

    if (pickedDate != null || pickedTime != null) {
      setState(() {
        _selectedDate = DateTime(
          baseDate.year,
          baseDate.month,
          baseDate.day,
          pickedTime?.hour ?? _selectedDate.hour,
          pickedTime?.minute ?? _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _createAppointment() async {
    if (_isSubmitting) return;
    final isBlockSlot = _selectedTypeIndex == 2;
    if (_selectedStaff == null || (!isBlockSlot && _selectedService == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select service and staff")),
      );
      return;
    }

    Customer? resolvedCustomer;
    String customerNameVal = "Time Block";
    String customerPhoneVal = "";

    if (!isBlockSlot) {
      if (_isNewCustomerMode) {
        final rawName = _newNameController.text.trim();
        final rawPhone = _newPhoneController.text.trim();
        if (rawName.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Please enter customer full name")),
          );
          return;
        }
        if (RuvexiAppState.normalizePhoneDigits(rawPhone).length < 10) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Please enter a valid 10-digit mobile number")),
          );
          return;
        }
        setState(() => _isSubmitting = true);
        resolvedCustomer = await widget.appState.ensureCustomerInCrm(
          name: rawName,
          phone: rawPhone,
          preferredStaff: _selectedStaff!.name,
          tag: _selectedTypeIndex == 0 ? 'Walk-In' : 'Appointment',
        );
        customerNameVal = resolvedCustomer?.name ?? rawName;
        customerPhoneVal = resolvedCustomer?.phone.isNotEmpty == true ? resolvedCustomer!.phone : rawPhone;
      } else {
        if (_selectedCustomer == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Please select an existing customer or switch to New Customer")),
          );
          return;
        }
        setState(() => _isSubmitting = true);
        resolvedCustomer = _selectedCustomer;
        customerNameVal = _selectedCustomer!.name;
        customerPhoneVal = _selectedCustomer!.phone;
      }
    } else {
      setState(() => _isSubmitting = true);
    }

    final newAppt = Appointment(
      id: "apt_${DateTime.now().millisecondsSinceEpoch}",
      customerId: resolvedCustomer?.id ?? '',
      customerName: customerNameVal,
      customerPhone: customerPhoneVal,
      serviceId: _selectedService?.id ?? '',
      serviceName: _selectedService?.name ?? "Time Block",
      staffId: _selectedStaff!.id,
      staffName: _selectedStaff!.name,
      time: _selectedDate,
      durationMinutes: _selectedService?.durationMinutes ?? 30,
      price: isBlockSlot ? 0.0 : (_selectedService?.price ?? 0.0),
      status: isBlockSlot ? "Blocked" : "Confirmed",
      notes: _notesController.text.trim(),
      branchId: widget.appState.activeBranch?.id ?? "",
    );

    try {
      await widget.appState.addAppointment(newAppt);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isBlockSlot
                ? "Blocked slot at ${DateFormat('hh:mm a').format(_selectedDate)}"
                : "Appointment created for $customerNameVal!",
          ),
          backgroundColor: const Color(0xFFEFE2D1),
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.redAccent,
        ),
      );
    }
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
          "New Appointment",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Column(
          children: [
            // Segmented selector: Walk-in | Appointment | Block
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: Row(
                children: [
                  _buildSegment(0, "Walk-in"),
                  _buildSegment(1, "Appointment"),
                  _buildSegment(2, "Block"),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (_selectedTypeIndex != 2) ...[
              // Existing vs New Customer Toggle
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8D8C4),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF36251D).withOpacity(0.1)),
                ),
                child: Row(
                  children: [
                    _buildCustomerModePill(
                      isNewMode: false,
                      icon: Icons.people_outline,
                      label: "Existing Customer",
                    ),
                    _buildCustomerModePill(
                      isNewMode: true,
                      icon: Icons.person_add_alt_1_outlined,
                      label: "New Customer",
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              if (!_isNewCustomerMode)
                _buildSelectorTile(
                  icon: Icons.person_outline,
                  label: _selectedCustomer != null
                      ? (_selectedCustomer!.phone.isNotEmpty
                          ? "${_selectedCustomer!.name} (${_selectedCustomer!.phone})"
                          : _selectedCustomer!.name)
                      : "Select Existing Customer",
                  hasValue: _selectedCustomer != null,
                  onTap: _pickCustomer,
                )
              else
                Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF36251D).withOpacity(0.08)),
                      ),
                      child: TextField(
                        controller: _newNameController,
                        textCapitalization: TextCapitalization.words,
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 14),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.person_outline, color: Color(0xFF756257), size: 20),
                          hintText: "Customer Full Name *",
                          hintStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.4), fontSize: 14),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFF36251D).withOpacity(0.08)),
                      ),
                      child: TextField(
                        controller: _newPhoneController,
                        keyboardType: TextInputType.phone,
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontFamily: 'monospace'),
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.phone_outlined, color: Color(0xFF756257), size: 20),
                          hintText: "Mobile Number *",
                          hintStyle: TextStyle(color: const Color(0xFF36251D).withOpacity(0.4), fontSize: 14),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                        ),
                      ),
                    ),
                    if (_duplicatePhoneMatch != null) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFE2D1),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFF36251D).withOpacity(0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.link_rounded, color: Color(0xFF36251D), size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Existing client '${_duplicatePhoneMatch!.name}' matches this number — will link without duplicate.",
                                style: const TextStyle(color: Color(0xFF36251D), fontSize: 11.5, fontWeight: FontWeight.w500),
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                setState(() {
                                  _selectedCustomer = _duplicatePhoneMatch;
                                  _isNewCustomerMode = false;
                                });
                              },
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 8),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              ),
                              child: const Text("Select", style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              const SizedBox(height: 12),
            ],

            // Select Services
            _buildSelectorTile(
              icon: Icons.content_cut,
              label: _selectedService != null ? "${_selectedService!.name} (₹${_selectedService!.price.toInt()})" : "Select Services",
              hasValue: _selectedService != null,
              onTap: _pickService,
            ),
            const SizedBox(height: 12),

            // Select Staff
            _buildSelectorTile(
              icon: Icons.badge_outlined,
              label: _selectedStaff != null ? "${_selectedStaff!.name} (${_selectedStaff!.role})" : "Select Staff",
              hasValue: _selectedStaff != null,
              onTap: _pickStaff,
            ),
            const SizedBox(height: 12),

            // Date & Time
            _buildSelectorTile(
              icon: Icons.calendar_today_outlined,
              label: "${DateFormat('EEE, dd MMM').format(_selectedDate)} • ${TimeOfDay.fromDateTime(_selectedDate).format(context)}",
              hasValue: true,
              onTap: _pickDateTime,
            ),
            const SizedBox(height: 12),

            // Notes field
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: TextField(
                controller: _notesController,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 14),
                maxLines: 3,
                decoration: InputDecoration(
                  prefixIcon: const Padding(
                    padding: EdgeInsets.only(bottom: 30),
                    child: Icon(Icons.description_outlined, color: Color(0xFF9A8678), size: 20),
                  ),
                  hintText: "Notes (Optional)",
                  hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.35), fontSize: 14),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
              ),
            ),
            const SizedBox(height: 36),

            // Create Appointment Button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _createAppointment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF36251D),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)),
                      )
                    : const Text(
                        "Create Appointment",
                        style: TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerModePill({
    required bool isNewMode,
    required IconData icon,
    required String label,
  }) {
    final isSelected = _isNewCustomerMode == isNewMode;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _isNewCustomerMode = isNewMode),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF36251D) : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          alignment: Alignment.center,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 15, color: isSelected ? const Color(0xFFF5ECE0) : const Color(0xFF756257)),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: isSelected ? const Color(0xFFF5ECE0) : const Color(0xFF756257),
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSegment(int index, String label) {
    final isSelected = _selectedTypeIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTypeIndex = index),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF36251D) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? Color(0xFFF5ECE0) : Color(0xFF756257),
              fontSize: 13,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectorTile({
    required IconData icon,
    required String label,
    required bool hasValue,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Color(0xFF756257), size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  color: hasValue ? Color(0xFF36251D) : Color(0xFF9A8678),
                  fontSize: 14,
                  fontWeight: hasValue ? FontWeight.w500 : FontWeight.normal,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 20),
          ],
        ),
      ),
    );
  }
}


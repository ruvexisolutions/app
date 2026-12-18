import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/shared/widgets/ruvexi_logo.dart';

class PublicBookingScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const PublicBookingScreen({super.key, required this.appState});

  @override
  State<PublicBookingScreen> createState() => _PublicBookingScreenState();
}

class _PublicBookingScreenState extends State<PublicBookingScreen> {
  final TextEditingController _guestNameCtrl = TextEditingController();
  final TextEditingController _guestPhoneCtrl = TextEditingController();
  ServiceItem? selectedService;
  String selectedStylist = "";
  DateTime selectedDate = DateTime.now();
  String selectedTime = "";
  bool _isSubmitting = false;

  final List<String> timeSlots = [
    "10:00 AM",
    "11:30 AM",
    "01:00 PM",
    "02:30 PM",
    "04:00 PM",
    "05:30 PM",
    "07:00 PM"
  ];

  @override
  void initState() {
    super.initState();
    if (widget.appState.catalog.isNotEmpty) {
      selectedService = widget.appState.catalog.first;
    }
    if (widget.appState.branchStaff.isNotEmpty) {
      selectedStylist = widget.appState.branchStaff.first.name;
    }
  }

  @override
  void dispose() {
    _guestNameCtrl.dispose();
    _guestPhoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmBooking() async {
    if (_isSubmitting) return;
    if (selectedService == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select a service.")),
      );
      return;
    }
    final guestName = _guestNameCtrl.text.trim();
    final guestPhone = _guestPhoneCtrl.text.trim();
    if (guestName.isEmpty || guestPhone.replaceAll(RegExp(r'\D'), '').length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Enter client name and valid 10-digit phone number.")),
      );
      return;
    }
    if (selectedTime.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please pick a time slot.")),
      );
      return;
    }

    final staffName = selectedStylist.isNotEmpty
        ? selectedStylist
        : (widget.appState.branchStaff.isNotEmpty ? widget.appState.branchStaff.first.name : "");
    final dateStr =
        "${selectedDate.year.toString().padLeft(4, '0')}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}";

    setState(() => _isSubmitting = true);
    String passCode = "";
    try {
      final slug = widget.appState.salonSlug.trim();
      if (slug.isNotEmpty) {
        final res = await widget.appState.api.createPublicBooking(slug, {
          if (widget.appState.activeBranch != null) 'branchId': widget.appState.activeBranch!.id,
          'customerName': guestName,
          'customerPhone': guestPhone,
          'serviceId': selectedService!.id,
          'serviceIds': [selectedService!.id],
          'serviceName': selectedService!.name,
          'staffName': staffName.isNotEmpty ? staffName : 'Any Available Specialist',
          'date': dateStr,
          'startTime': selectedTime,
          'time': selectedTime,
          'price': selectedService!.price,
          'durationMinutes': selectedService!.durationMinutes,
        });
        passCode = (res['bookingCode'] ?? '').toString();
        final aptMap = res['appointment'];
        final custMap = res['customer'] is Map ? Map<String, dynamic>.from(res['customer'] as Map) : null;
        if (aptMap is Map) {
          widget.appState.recordPublicAppointment(
            Appointment.fromJson(Map<String, dynamic>.from(aptMap)),
            customerJson: custMap,
          );
        }
      } else {
        widget.appState.addAppointment(
          Appointment(
            id: "a_${DateTime.now().millisecondsSinceEpoch}",
            customerName: guestName,
            customerPhone: guestPhone,
            serviceId: selectedService!.id,
            serviceName: selectedService!.name,
            staffName: staffName,
            time: selectedDate,
            price: selectedService!.price,
            durationMinutes: selectedService!.durationMinutes,
            status: "Confirmed",
          ),
        );
      }

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: RuvexiTheme.card,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text("Booking Confirmed!", style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
          content: Text(
            "${passCode.isNotEmpty ? 'Pass Code: $passCode\n' : ''}Your appointment for ${selectedService!.name} on $selectedTime has been reserved.",
            style: TextStyle(color: RuvexiTheme.textMuted, fontSize: 13),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: RuvexiTheme.primaryAccent),
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Done", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
            )
          ],
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Booking failed: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const RuvexiLogoWidget(fontSize: 16),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: RuvexiTheme.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: RuvexiTheme.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("ONLINE SALON BOOKING", style: TextStyle(color: RuvexiTheme.primaryAccent, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: 1.5)),
                  const SizedBox(height: 4),
                  Text(widget.appState.salonName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF36251D))),
                  const SizedBox(height: 4),
                  const Text("Select your preferred treatment, stylist, and time.", style: TextStyle(color: RuvexiTheme.textMuted, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Text("1. Select Service", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF36251D))),
            const SizedBox(height: 10),
            ...widget.appState.catalog.map((service) {
              final isSelected = selectedService?.id == service.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: isSelected
                      ? RuvexiTheme.primaryAccent.withValues(alpha: 0.12)
                      : RuvexiTheme.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected ? RuvexiTheme.primaryAccent : RuvexiTheme.border,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    title: Text(service.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF36251D))),
                    subtitle: Text("${service.category} • ${service.durationMinutes} min", style: TextStyle(color: RuvexiTheme.textMuted, fontSize: 12)),
                    trailing: Text("₹${service.price.toStringAsFixed(0)}", style: const TextStyle(fontWeight: FontWeight.bold, color: RuvexiTheme.goldAccent, fontSize: 14)),
                    onTap: () {
                      setState(() {
                        selectedService = service;
                      });
                    },
                  ),
                ),
              );
            }),
            const SizedBox(height: 20),
            const Text("2. Guest Details", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF36251D))),
            const SizedBox(height: 10),
            TextField(
              controller: _guestNameCtrl,
              decoration: const InputDecoration(
                labelText: "Full Name",
                hintText: "Enter guest name",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _guestPhoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: "Mobile Number",
                hintText: "10-digit WhatsApp/mobile",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text("3. Select Time Slot", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Color(0xFF36251D))),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: timeSlots.map((slot) {
                final isSelected = selectedTime == slot;
                return ChoiceChip(
                  label: Text(slot),
                  selected: isSelected,
                  selectedColor: RuvexiTheme.primaryAccent,
                  backgroundColor: RuvexiTheme.surface,
                  labelStyle: TextStyle(
                    color: isSelected ? Color(0xFFF5ECE0) : Color(0xFF36251D),
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                  onSelected: (val) {
                    if (val) setState(() => selectedTime = slot);
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: RuvexiTheme.primaryAccent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isSubmitting ? null : _confirmBooking,
                child: Text(
                  _isSubmitting ? "Reserving Slot..." : "Confirm & Reserve Slot",
                  style: const TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/services/location_service.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/features/business/screens/branches_management_screen.dart';
import 'package:ruvexi_mobile/features/business/screens/subscription_screen.dart';
import 'package:ruvexi_mobile/features/staff/widgets/invite_receptionist_sheet.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';

class BusinessSettingsScreen extends StatelessWidget {
  final RuvexiAppState appState;

  const BusinessSettingsScreen({super.key, required this.appState});

  void _showEditProfileSheet(BuildContext context) {
    final nameCtrl = TextEditingController(text: appState.salonName);
    final locCtrl = TextEditingController(text: appState.salonLocation);
    final phoneCtrl = TextEditingController(text: appState.salonPhone);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 22,
          right: 22,
          top: 22,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Edit Salon Atelier Info", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Salon Name",
                labelStyle: const TextStyle(color: Color(0xFF36251D)),
                filled: true,
                fillColor: const Color(0xFFE8D8C4),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: locCtrl,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Location / City",
                labelStyle: const TextStyle(color: Color(0xFF36251D)),
                filled: true,
                fillColor: const Color(0xFFE8D8C4),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "Salon Phone / Contact",
                labelStyle: const TextStyle(color: Color(0xFF36251D)),
                filled: true,
                fillColor: const Color(0xFFE8D8C4),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                onPressed: () async {
                  final newName = nameCtrl.text.trim();
                  final newLoc = locCtrl.text.trim();
                  final newPhone = phoneCtrl.text.trim();
                  Navigator.pop(ctx);
                  try {
                    await appState.updateSalonProfile(name: newName, location: newLoc, phone: newPhone);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Business profile saved successfully")),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.toString()), backgroundColor: Colors.redAccent),
                    );
                  }
                },
                child: const Text("Save Changes", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showGeofenceSheet(BuildContext context) {
    final latCtrl = TextEditingController(
      text: appState.salonLatitude != null ? appState.salonLatitude!.toStringAsFixed(6) : '',
    );
    final lngCtrl = TextEditingController(
      text: appState.salonLongitude != null ? appState.salonLongitude!.toStringAsFixed(6) : '',
    );
    final radiusCtrl = TextEditingController(text: appState.geofenceRadiusMeters.toString());
    bool enabled = appState.geofenceEnabled;
    bool isFetchingGps = false;
    bool isSaving = false;
    String? errorMsg;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            left: 22,
            right: 22,
            top: 22,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Staff Attendance Geofence",
                  style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Pin your salon GPS location. Staff must check in and stay inside this radius (default 100m) to bill.",
                  style: TextStyle(color: Color(0xFF756257), fontSize: 12),
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: const Color(0xFF36251D),
                  title: const Text(
                    "Enable Geofence Billing Gate",
                    style: TextStyle(color: Color(0xFF36251D), fontSize: 13.5, fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    "Staff outside bounds appear offline with exit timestamp.",
                    style: TextStyle(color: Color(0xFF756257), fontSize: 11),
                  ),
                  value: enabled,
                  onChanged: (v) => setSheetState(() => enabled = v),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF36251D),
                      side: const BorderSide(color: Color(0xFF36251D)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: isFetchingGps
                        ? null
                        : () async {
                            setSheetState(() {
                              isFetchingGps = true;
                              errorMsg = null;
                            });
                            try {
                              final fix = await LocationService.getCurrentLocation();
                              latCtrl.text = fix.latitude.toStringAsFixed(6);
                              lngCtrl.text = fix.longitude.toStringAsFixed(6);
                            } catch (e) {
                              setSheetState(() => errorMsg = e.toString());
                            } finally {
                              setSheetState(() => isFetchingGps = false);
                            }
                          },
                    icon: isFetchingGps
                        ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF36251D)))
                        : const Icon(Icons.my_location_rounded, size: 17),
                    label: Text(
                      isFetchingGps ? "Reading GPS..." : "Use Current GPS Location",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12.5),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: latCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                        decoration: InputDecoration(
                          labelText: "Latitude",
                          filled: true,
                          fillColor: const Color(0xFFF5ECE0),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: lngCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                        decoration: InputDecoration(
                          labelText: "Longitude",
                          filled: true,
                          fillColor: const Color(0xFFF5ECE0),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: radiusCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                  decoration: InputDecoration(
                    labelText: "Allowed Radius (meters, 25–2000)",
                    hintText: "100",
                    filled: true,
                    fillColor: const Color(0xFFF5ECE0),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(errorMsg!, style: const TextStyle(color: Color(0xFF9E3F35), fontSize: 12, fontWeight: FontWeight.w600)),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (appState.salonLatitude != null || appState.salonLongitude != null)
                      TextButton(
                        onPressed: isSaving
                            ? null
                            : () async {
                                setSheetState(() => isSaving = true);
                                try {
                                  await appState.updateSalonGeofence(clearLocation: true, enabled: false);
                                  if (!ctx.mounted) return;
                                  Navigator.pop(ctx);
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text("Salon GPS pin cleared.")),
                                  );
                                } catch (e) {
                                  setSheetState(() {
                                    isSaving = false;
                                    errorMsg = e.toString();
                                  });
                                }
                              },
                        child: const Text("Clear Pin", style: TextStyle(color: Color(0xFF9E3F35))),
                      ),
                    const Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF36251D),
                        foregroundColor: const Color(0xFFF5ECE0),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      onPressed: isSaving
                          ? null
                          : () async {
                              final latStr = latCtrl.text.trim();
                              final lngStr = lngCtrl.text.trim();
                              final lat = latStr.isEmpty ? null : double.tryParse(latStr);
                              final lng = lngStr.isEmpty ? null : double.tryParse(lngStr);
                              final rad = int.tryParse(radiusCtrl.text.trim()) ?? 100;
                              if ((latStr.isNotEmpty || lngStr.isNotEmpty) && (lat == null || lng == null || lat < -90 || lat > 90 || lng < -180 || lng > 180)) {
                                setSheetState(() => errorMsg = "Enter valid latitude (-90..90) and longitude (-180..180).");
                                return;
                              }
                              if (rad < 25 || rad > 2000) {
                                setSheetState(() => errorMsg = "Radius must be between 25 and 2000 meters.");
                                return;
                              }
                              setSheetState(() {
                                isSaving = true;
                                errorMsg = null;
                              });
                              try {
                                await appState.updateSalonGeofence(
                                  latitude: lat,
                                  longitude: lng,
                                  radiusMeters: rad,
                                  enabled: enabled,
                                );
                                if (!ctx.mounted) return;
                                Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text("Geofence saved (${rad}m radius).")),
                                );
                              } catch (e) {
                                setSheetState(() {
                                  isSaving = false;
                                  errorMsg = e.toString();
                                });
                              }
                            },
                      child: isSaving
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)))
                          : const Text("Save Geofence", style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showBillingModeSheet(BuildContext context) {
    String selectedMode = appState.billingMode == 'staff_self_billing'
        ? 'staff_self_billing'
        : 'receptionist';
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          Widget buildOption({
            required String value,
            required IconData icon,
            required String title,
            required String subtitle,
          }) {
            final isSelected = selectedMode == value;
            return GestureDetector(
              onTap: isSaving
                  ? null
                  : () => setSheetState(() => selectedMode = value),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF36251D).withOpacity(0.1)
                      : const Color(0xFFF5ECE0),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF36251D)
                        : const Color(0xFF36251D).withOpacity(0.15),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(icon, color: const Color(0xFF36251D), size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: const TextStyle(
                              color: Color(0xFF36251D),
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              color: const Color(0xFF36251D).withOpacity(0.65),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isSelected)
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF36251D),
                        size: 20,
                      ),
                  ],
                ),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Billing Workflow Mode",
                  style: TextStyle(
                    color: Color(0xFF36251D),
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  "Default workflow across branches (can be overridden per branch).",
                  style: TextStyle(
                    color: const Color(0xFF36251D).withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                buildOption(
                  value: 'receptionist',
                  icon: Icons.support_agent_rounded,
                  title: "Front Desk Receptionist Bills",
                  subtitle: "Receptionists & managers collect payments at the desk. Staff focus on services.",
                ),
                const SizedBox(height: 10),
                buildOption(
                  value: 'staff_self_billing',
                  icon: Icons.content_cut_rounded,
                  title: "Staff Self-Billing Mode",
                  subtitle: "Stylists bill their own clients directly without requiring a front desk manager.",
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF36251D),
                      foregroundColor: const Color(0xFFF5ECE0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: isSaving
                        ? null
                        : () async {
                            setSheetState(() => isSaving = true);
                            try {
                              await appState.updateSalonBillingMode(selectedMode);
                              if (!context.mounted) return;
                              Navigator.pop(ctx);
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    selectedMode == 'staff_self_billing'
                                        ? "Updated to Staff Self-Billing Mode"
                                        : "Updated to Front Desk Receptionist Billing",
                                  ),
                                ),
                              );
                            } catch (e) {
                              setSheetState(() => isSaving = false);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text("Failed to update billing mode: $e"),
                                  backgroundColor: Colors.redAccent,
                                ),
                              );
                            }
                          },
                    child: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFFF5ECE0),
                            ),
                          )
                        : const Text(
                            "Save Workflow Mode",
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showOperatingHoursSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Operating Hours", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 14),
            _buildHourRow(
              appState.activeBranch != null ? appState.activeBranch!.name : appState.salonName,
              appState.activeBranch != null && appState.activeBranch!.city.isNotEmpty
                  ? appState.activeBranch!.city
                  : "Configured in Web Portal",
              "Active",
            ),
            const SizedBox(height: 10),
            const Text(
              "Manage opening/closing hours for online bookings from Business Settings on web.",
              style: TextStyle(color: Color(0xFF756257), fontSize: 12),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Done", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHourRow(String days, String hours, String status) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(days, style: const TextStyle(color: Color(0xFF756257), fontSize: 13)),
        Text(hours, style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }

  void _showUpiSettingsSheet(BuildContext context) {
    final upiCtrl = TextEditingController(text: appState.salonUpiId);
    final payeeCtrl = TextEditingController(text: appState.salonName);
    final gstinCtrl = TextEditingController(text: appState.salonGstin);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: 22,
          right: 22,
          top: 22,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Direct UPI Settings",
              style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            const Text(
              "Configure your merchant UPI ID. Customer counter QR settlements go straight to your salon account with zero fees.",
              style: TextStyle(color: Color(0xFF756257), fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: upiCtrl,
              style: const TextStyle(color: Color(0xFF36251D), fontFamily: 'monospace'),
              decoration: InputDecoration(
                labelText: "Salon Merchant UPI ID (VPA)",
                hintText: "e.g. yoursalon@okhdfcbank",
                labelStyle: const TextStyle(color: Color(0xFF36251D)),
                hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.3), fontSize: 12),
                filled: true,
                fillColor: const Color(0xFFE8D8C4),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: payeeCtrl,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                labelText: "UPI Payee Display Name",
                labelStyle: const TextStyle(color: Color(0xFF36251D)),
                filled: true,
                fillColor: const Color(0xFFE8D8C4),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                onPressed: () async {
                  final newUpi = upiCtrl.text.trim();
                  final newPayee = payeeCtrl.text.trim();
                  Navigator.pop(ctx);
                  try {
                    await appState.updateSalonPaymentSettings(upiId: newUpi, payeeName: newPayee);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Salon Direct UPI settings saved successfully")),
                    );
                  } catch (e) {
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e.toString()), backgroundColor: Colors.redAccent),
                    );
                  }
                },
                child: const Text("Save Payment Settings", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
              ),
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
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        title: const Text(
          "Business",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Color(0xFF756257), size: 20),
            tooltip: "Salon Alerts",
            onPressed: () => showSalonNotificationModal(context, appState),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Column(
          children: [
            // Salon Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE8D8C4),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.storefront_rounded, color: Color(0xFF36251D), size: 24),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appState.salonName,
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appState.salonLocation,
                          style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: Color(0xFF756257), size: 18),
                    onPressed: () => _showEditProfileSheet(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Settings Items
            _buildSettingTile(
              icon: Icons.person_outline,
              title: "Business Profile",
              onTap: () => _showEditProfileSheet(context),
            ),
            _buildSettingTile(
              icon: Icons.access_time,
              title: "Operating Hours",
              onTap: () => _showOperatingHoursSheet(context),
            ),
            _buildSettingTile(
              icon: Icons.store_mall_directory_outlined,
              title: "Branches & Outlets",
              trailingBadge: appState.branches.isNotEmpty
                  ? "${appState.branches.length} ${appState.branches.length == 1 ? 'OUTLET' : 'OUTLETS'}"
                  : "MANAGE",
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => BranchesManagementScreen(appState: appState)),
                );
              },
            ),
            _buildSettingTile(
              icon: Icons.location_on_outlined,
              title: "Staff Attendance Geofence",
              trailingBadge: appState.isGeofenceActive
                  ? "${appState.geofenceRadiusMeters}m ON"
                  : (appState.geofenceEnabled ? "SETUP GPS" : "OFF"),
              onTap: () => _showGeofenceSheet(context),
            ),
            _buildSettingTile(
              icon: Icons.point_of_sale_outlined,
              title: "Billing Workflow Mode",
              trailingBadge: appState.billingMode == 'staff_self_billing'
                  ? "SELF-BILLING"
                  : "RECEPTIONIST",
              onTap: () => _showBillingModeSheet(context),
            ),
            _buildSettingTile(
              icon: Icons.person_add_alt_1_outlined,
              title: "Invite Staff / Front Desk",
              trailingBadge: "TEAM INVITE",
              onTap: () => showInviteReceptionistSheet(context, appState),
            ),
            _buildSettingTile(
              icon: Icons.receipt_long_outlined,
              title: "Payments & Direct UPI",
              trailingBadge: appState.salonUpiId.isNotEmpty ? "DIRECT UPI" : "SETUP UPI",
              onTap: () => _showUpiSettingsSheet(context),
            ),
            _buildSettingTile(
              icon: Icons.cloud_done_outlined,
              title: "Sync Workspace Now",
              onTap: () async {
                try {
                  await appState.syncWorkspace();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Workspace synced with Railway cloud")),
                  );
                } catch (e) {
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString()), backgroundColor: Colors.redAccent),
                  );
                }
              },
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildSettingTile({
    required IconData icon,
    required String title,
    String? trailingBadge,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
        ),
        child: Row(
          children: [
            Icon(icon, color: Color(0xFF756257), size: 20),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.w500),
              ),
            ),
            if (trailingBadge != null) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFE2D1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  trailingBadge,
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
            ],
            const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
          ],
        ),
      ),
    );
  }
}


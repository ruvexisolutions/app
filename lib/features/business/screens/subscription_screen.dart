import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:url_launcher/url_launcher.dart';

class SubscriptionScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const SubscriptionScreen({super.key, required this.appState});

  @override
  State<SubscriptionScreen> createState() => _SubscriptionScreenState();
}

class _SubscriptionScreenState extends State<SubscriptionScreen> {
  bool _isAnnual = false;

  static const List<Map<String, dynamic>> _defaultPlans = [
    {
      'id': 'starter',
      'name': 'Starter Studio',
      'badge': 'Web + App',
      'tagline': 'For solo studios & teams up to 3 chairs using staff self-billing.',
      'monthlyPriceInr': 1799.0,
      'annualMonthlyPriceInr': 1499.0,
      'limits': {'maxBranches': 1, 'maxChairs': 3, 'maxStaff': 6},
      'highlights': [
        'Combined Web Dashboard + Mobile App',
        'Up to 1 branch, 3 chairs & 6 staff',
        'Staff Self-Billing & POS (Pending + Tips)',
        'Appointments, Customer CRM & Edit Details',
        'Salon & Homecare Stock (30% Low-Stock Alerts)',
        'Public Online Booking Link & Basic Reports',
      ],
    },
    {
      'id': 'growth',
      'name': 'Growth Studio',
      'badge': 'Most Popular',
      'tagline': 'AI-powered Web + App suite with dual billing, geofence & WhatsApp.',
      'monthlyPriceInr': 5999.0,
      'annualMonthlyPriceInr': 4799.0,
      'limits': {'maxBranches': 2, 'maxChairs': 10, 'maxStaff': 20},
      'highlights': [
        'Everything in Starter (Web + Mobile App)',
        'Up to 2 branches, 10 chairs & 20 staff',
        'Receptionist & Staff Dual Billing Mode',
        'AI Suite (Assistant, Insights, Marketing & Receptionist)',
        'GPS Geofenced Check-In & Live Staff Presence',
        'Memberships, Loyalty Cards, Bill Editing & Payroll',
        'Meta WhatsApp Cloud API & Campaigns',
      ],
    },
    {
      'id': 'enterprise',
      'name': 'Multi-Branch Chain',
      'badge': 'Unlimited',
      'tagline': 'Unlimited outlets, AI Style Studio, cross-branch loyalty & white-label.',
      'monthlyPriceInr': 12999.0,
      'annualMonthlyPriceInr': 10399.0,
      'limits': {'maxBranches': null, 'maxChairs': null, 'maxStaff': null},
      'highlights': [
        'Everything in Growth (Web + Mobile App)',
        'Unlimited branches, chairs & staff',
        'Multi-Branch Consolidation & Cross-Branch Loyalty',
        'AI Style Studio Virtual Try-On',
        'Custom Domain & White-Label Booking',
        'Priority Concierge & Dedicated SLA',
      ],
    },
  ];

  RuvexiAppState get appState => widget.appState;

  @override
  void initState() {
    super.initState();
    appState.syncSubscriptionDetails();
  }

  String _formatLimit(dynamic val) => val == null ? 'Unlimited' : '$val';

  Future<void> _openWhatsAppActivation(BuildContext context, {String? planName, double? charge}) async {
    final phone = appState.conciergeWhatsapp.replaceAll(RegExp(r'[^0-9]'), '');
    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Concierge WhatsApp is not configured on the server yet."),
          backgroundColor: Colors.orangeAccent,
        ),
      );
      return;
    }
    final pkgText = planName != null
        ? "$planName (${_isAnnual ? 'Annual' : 'Monthly'}${charge != null ? ' - ₹${charge.toStringAsFixed(0)}' : ''})"
        : "paid combined Web + App package";
    final msg = Uri.encodeComponent(
      "Hi RUVEXI Team! Please activate $pkgText for ${appState.salonName} (${appState.currentUserEmail}).",
    );
    final uri = Uri.parse("https://wa.me/$phone?text=$msg");
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not open WhatsApp on this device.")),
      );
    }
  }

  void _openActivationSheet(BuildContext context, Map<String, dynamic> plan) {
    final upi = appState.conciergeUpiId;
    final monthly = ((plan['monthlyPriceInr'] as num?) ?? 5999).toDouble();
    final annualMonthly = ((plan['annualMonthlyPriceInr'] as num?) ?? 4799).toDouble();
    final charge = _isAnnual ? annualMonthly * 12 : monthly;
    final planTitle = (plan['name'] ?? 'Growth Studio').toString();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFFBF8F2),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Activate $planTitle",
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                "Combined Web Dashboard + Mobile App • ₹${charge.toStringAsFixed(0)} ${_isAnnual ? '/ year' : '/ month'}",
                style: const TextStyle(color: Color(0xFF756257), fontSize: 12, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 14),
              if (upi.isNotEmpty)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.qr_code_2_rounded, color: Color(0xFF36251D)),
                  title: Text("UPI ID: $upi", style: const TextStyle(color: Color(0xFF36251D), fontSize: 13)),
                  subtitle: const Text("Tap to copy UPI ID", style: TextStyle(color: Color(0xFF9A8678), fontSize: 11)),
                  trailing: const Icon(Icons.copy_rounded, size: 16, color: Color(0xFF36251D)),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: upi));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text("Copied UPI ID: $upi")),
                    );
                  },
                ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.chat_bubble_outline_rounded, color: Color(0xFF526B55)),
                title: const Text("Send Request on WhatsApp", style: TextStyle(color: Color(0xFF36251D), fontSize: 13)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF9A8678)),
                onTap: () {
                  Navigator.pop(ctx);
                  _openWhatsAppActivation(context, planName: planTitle, charge: charge);
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.refresh_rounded, color: Color(0xFF36251D)),
                title: const Text("Refresh Subscription Status", style: TextStyle(color: Color(0xFF36251D), fontSize: 13)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFF9A8678)),
                onTap: () async {
                  Navigator.pop(ctx);
                  await appState.syncSubscriptionDetails();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Active Plan: ${appState.planName}")),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2E7D5),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF2E7D5),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Packages & Subscription",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 17, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        top: false,
        child: ListenableBuilder(
          listenable: appState,
          builder: (context, _) {
            final plans = appState.subscriptionPlans.length == 3
                ? appState.subscriptionPlans
                : _defaultPlans;
            final fullAccess = appState.fullAccessOverride;
            final effPlan = fullAccess ? 'enterprise' : appState.effectivePlan.toLowerCase();
            final limits = (appState.entitlements['limits'] is Map)
                ? Map<String, dynamic>.from(appState.entitlements['limits'] as Map)
                : (plans.firstWhere((p) => p['id'] == effPlan, orElse: () => plans[1])['limits'] as Map);

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Current Plan Hero Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: const Color(0xFF241710),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFF36251D)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF36251D),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: const Color(0xFFE4CFB7).withValues(alpha: 0.25)),
                              ),
                              child: const Text(
                                "WEB + MOBILE APP INCLUDED",
                                style: TextStyle(color: Color(0xFFE4CFB7), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.4),
                              ),
                            ),
                            if (fullAccess)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF526B55),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  "FULL ACCESS ACTIVE",
                                  style: TextStyle(color: Color(0xFFFFFDF9), fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.4),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          fullAccess ? "Full Enterprise Access" : appState.planName,
                          style: const TextStyle(color: Color(0xFFF2E7D5), fontSize: 21, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          fullAccess
                              ? "Unconditional full access active for ${appState.currentUserEmail} across Web & Mobile App."
                              : "${appState.salonName} • ${appState.subscriptionStatus.toUpperCase()}",
                          style: TextStyle(color: const Color(0xFFE4CFB7).withValues(alpha: 0.8), fontSize: 12, height: 1.4),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _limitChip("Branches", _formatLimit(limits['maxBranches'])),
                            const SizedBox(width: 8),
                            _limitChip("Chairs", _formatLimit(limits['maxChairs'])),
                            const SizedBox(width: 8),
                            _limitChip("Staff", _formatLimit(limits['maxStaff'])),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Cycle Toggle
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          "Combined Packages",
                          style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8D8C4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFD9C8B3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _cycleBtn("Monthly", !_isAnnual, () => setState(() => _isAnnual = false)),
                            _cycleBtn("Annual", _isAnnual, () => setState(() => _isAnnual = true)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Plan Cards
                  ...plans.map((plan) => _buildPlanCard(context, plan, effPlan, fullAccess)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _limitChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: const Color(0xFF36251D),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFFF2E7D5), fontSize: 12, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2),
            Text(
              label.toUpperCase(),
              style: const TextStyle(color: Color(0xFF9A8678), fontSize: 9, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _cycleBtn(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? const Color(0xFF36251D) : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: active ? const Color(0xFFF2E7D5) : const Color(0xFF756257),
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildPlanCard(
    BuildContext context,
    Map<String, dynamic> plan,
    String effPlan,
    bool fullAccess,
  ) {
    final id = (plan['id'] ?? '').toString();
    final isFeatured = id == 'growth';
    final isCurrent = effPlan == id;
    final price = _isAnnual
        ? ((plan['annualMonthlyPriceInr'] as num?) ?? 0).toDouble()
        : ((plan['monthlyPriceInr'] as num?) ?? 0).toDouble();
    final highlights = (plan['highlights'] is List)
        ? (plan['highlights'] as List).map((e) => e.toString()).toList()
        : <String>[];

    final bg = isFeatured ? const Color(0xFF241710) : const Color(0xFFFFFDF9);
    final border = isFeatured ? const Color(0xFF36251D) : const Color(0xFFD9C8B3);
    final primaryText = isFeatured ? const Color(0xFFF2E7D5) : const Color(0xFF36251D);
    final subText = isFeatured ? const Color(0xFFE4CFB7) : const Color(0xFF756257);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border, width: isCurrent ? 1.8 : 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                (plan['badge'] ?? 'Web + App').toString().toUpperCase(),
                style: TextStyle(
                  color: isFeatured ? const Color(0xFFE4CFB7) : const Color(0xFFA97843),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.6,
                ),
              ),
              const Spacer(),
              if (isCurrent)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF526B55),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    fullAccess ? "Full Access" : "Current Plan",
                    style: const TextStyle(color: Color(0xFFFFFDF9), fontSize: 10, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            (plan['name'] ?? id).toString(),
            style: TextStyle(color: primaryText, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 3),
          Text(
            (plan['tagline'] ?? '').toString(),
            style: TextStyle(color: subText.withValues(alpha: 0.9), fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                "₹${price.toStringAsFixed(0)}",
                style: TextStyle(
                  color: isFeatured ? const Color(0xFFE4CFB7) : const Color(0xFF36251D),
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Text(
                "/ month",
                style: TextStyle(color: isFeatured ? const Color(0xFF9A8678) : const Color(0xFF756257), fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(color: isFeatured ? const Color(0xFF36251D) : const Color(0xFFD9C8B3), height: 1),
          const SizedBox(height: 12),
          ...highlights.map(
            (h) => Padding(
              padding: const EdgeInsets.only(bottom: 7),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 16,
                    color: isFeatured ? const Color(0xFFE4CFB7) : const Color(0xFF526B55),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      h,
                      style: TextStyle(color: primaryText.withValues(alpha: 0.92), fontSize: 12.5, height: 1.3),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: ElevatedButton(
              onPressed: fullAccess
                  ? () => ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Full Enterprise access is already active on this account.")),
                      )
                  : () => _openActivationSheet(context, plan),
              style: ElevatedButton.styleFrom(
                backgroundColor: isFeatured ? const Color(0xFFF2E7D5) : const Color(0xFF36251D),
                foregroundColor: isFeatured ? const Color(0xFF36251D) : const Color(0xFFF2E7D5),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(
                fullAccess
                    ? "Included in Full Access"
                    : (isCurrent ? "Manage Plan" : "Activate ${(plan['name'] ?? '').toString().split(' ').first}"),
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

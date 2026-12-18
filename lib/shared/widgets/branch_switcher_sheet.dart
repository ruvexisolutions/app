import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/business/screens/branches_management_screen.dart';

void showBranchSwitcherSheet(BuildContext context, RuvexiAppState appState) {
  if (!appState.canSwitchBranch) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          "Terminal locked to ${appState.activeBranch?.name ?? 'assigned branch'}. Receptionists cannot switch branches.",
        ),
        backgroundColor: const Color(0xFFEFE2D1),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
    return;
  }
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => BranchSwitcherSheet(appState: appState),
  );
}

class BranchSwitcherSheet extends StatelessWidget {
  final RuvexiAppState appState;

  const BranchSwitcherSheet({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFFE8D8C4),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(
          top: BorderSide(color: Color(0xFFD9C8B3), width: 1.5),
        ),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 16,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Color(0xFF36251D).withOpacity(0.2),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFF36251D).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFF36251D).withOpacity(0.35)),
                ),
                child: const Icon(Icons.storefront_rounded, color: Color(0xFF36251D), size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Switch Branch Studio",
                      style: TextStyle(
                        color: Color(0xFF36251D),
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      appState.branches.isNotEmpty
                          ? "${appState.branches.length} ${appState.branches.length == 1 ? 'outlet registered' : 'outlets registered'}"
                          : "Single primary atelier",
                      style: TextStyle(
                        color: Color(0xFF36251D).withOpacity(0.55),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close, color: Color(0xFF71717A), size: 20),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // List of Branches
          if (appState.branches.isNotEmpty) ...[
            if (appState.branches.length > 1 && appState.canSwitchBranch) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  onTap: () {
                    appState.setActiveBranch(null);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Showing consolidated activity across all branches"),
                        backgroundColor: Color(0xFF36251D),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: appState.activeBranch == null
                          ? const Color(0xFF36251D).withOpacity(0.08)
                          : const Color(0xFFE8D8C4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: appState.activeBranch == null
                            ? const Color(0xFF36251D)
                            : const Color(0xFFD9C8B3),
                        width: appState.activeBranch == null ? 1.4 : 1.0,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5ECE0),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.hub_rounded,
                            size: 18,
                            color: Color(0xFF36251D),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "All Branches (All Outlets)",
                                style: TextStyle(
                                  color: Color(0xFF36251D),
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "Combined billing & reports across ${appState.branches.length} locations",
                                style: const TextStyle(
                                  color: Color(0xFF756257),
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (appState.activeBranch == null)
                          const Icon(Icons.check_circle_rounded, color: Color(0xFF36251D), size: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.45,
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: appState.branches.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, index) {
                  final b = appState.branches[index];
                  final isSelected = appState.activeBranch?.id == b.id;
                  return InkWell(
                    onTap: () {
                      appState.setActiveBranch(b);
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Switched active branch to ${b.name}"),
                          backgroundColor: const Color(0xFF36251D),
                          duration: const Duration(seconds: 2),
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF36251D).withOpacity(0.08)
                            : const Color(0xFFE8D8C4),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF36251D)
                              : const Color(0xFFD9C8B3),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF36251D).withOpacity(0.18)
                                  : const Color(0xFFE8D8C4),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.store_mall_directory_outlined,
                              color: isSelected ? const Color(0xFF36251D) : Color(0xFF756257),
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.name,
                                  style: TextStyle(
                                    color: isSelected ? Color(0xFF36251D) : Color(0xFF36251D).withOpacity(0.9),
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  [
                                    if (b.city.isNotEmpty) b.city,
                                    "${b.chairs} Chairs",
                                    if (b.phone.isNotEmpty) b.phone,
                                  ].join(" • "),
                                  style: TextStyle(
                                    color: Color(0xFF36251D).withOpacity(0.5),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelected)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF36251D).withOpacity(0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.check, color: Color(0xFF36251D), size: 12),
                                  SizedBox(width: 4),
                                  Text(
                                    "ACTIVE",
                                    style: TextStyle(
                                      color: Color(0xFF36251D),
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ] else ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFE8D8C4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFD9C8B3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.storefront_rounded, color: Color(0xFF36251D), size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appState.salonName,
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appState.salonLocation.isNotEmpty
                              ? appState.salonLocation
                              : "Main Flagship Studio",
                          style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF36251D).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      "PRIMARY",
                      style: TextStyle(color: Color(0xFF36251D), fontSize: 10, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),

          // Action Button: Add/Manage Outlets (Manager/Owner only)
          if (appState.canSwitchBranch) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => BranchesManagementScreen(appState: appState)),
                  );
                },
                icon: const Icon(Icons.add_business_outlined, color: Color(0xFF36251D), size: 16),
                label: const Text(
                  "Manage & Add Outlets",
                  style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: BorderSide(color: const Color(0xFF36251D).withOpacity(0.4)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class BranchTopDropdownPill extends StatelessWidget {
  final RuvexiAppState appState;

  const BranchTopDropdownPill({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final activeBranch = appState.activeBranch;
    final canSwitch = appState.canSwitchBranch;
    final hasMultipleBranches = appState.branches.length > 1 && canSwitch;
    final currentBranchLabel = activeBranch != null
        ? activeBranch.name
        : (hasMultipleBranches ? "All Branches" : appState.salonName);

    return GestureDetector(
      onTap: () {
        if (!canSwitch) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Terminal locked to ${activeBranch?.name ?? 'assigned branch'}. Receptionists cannot switch branches.",
              ),
              backgroundColor: const Color(0xFFEFE2D1),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
            ),
          );
          return;
        }
        showBranchSwitcherSheet(context, appState);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6.5),
        decoration: BoxDecoration(
          color: const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: hasMultipleBranches
                ? const Color(0xFF36251D).withOpacity(0.35)
                : Color(0xFF36251D).withOpacity(0.14),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              canSwitch ? Icons.storefront_rounded : Icons.lock_outline_rounded,
              size: 13,
              color: canSwitch
                  ? (hasMultipleBranches ? const Color(0xFF36251D) : Color(0xFF756257))
                  : const Color(0xFF94A3B8),
            ),
            const SizedBox(width: 6),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 120),
              child: Text(
                currentBranchLabel,
                style: const TextStyle(
                  color: Color(0xFF36251D),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (canSwitch && hasMultipleBranches) ...[
              const SizedBox(width: 4),
              const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 16,
                color: Color(0xFF36251D),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

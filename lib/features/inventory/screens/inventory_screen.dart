import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';

class InventoryScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const InventoryScreen({super.key, required this.appState});

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  int _selectedCategoryIndex = 0; // 0: All, 1: Hair Care, 2: Skin Care, 3: Tools
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  final List<String> _categories = ["All", "Hair Care", "Skin Care", "Tools"];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddItemDialog() {
    final nameCtrl = TextEditingController();
    final volumeCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    String category = "Hair Care";

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFFE8D8C4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Color(0xFF36251D), width: 1),
        ),
        title: const Text("Add Salon Product", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                hintText: "Salon Product Name",
                hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.4)),
                filled: true,
                fillColor: const Color(0xFFE8D8C4),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: volumeCtrl,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                hintText: "Size / Volume (e.g. 500 ml)",
                hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.4)),
                filled: true,
                fillColor: const Color(0xFFE8D8C4),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: stockCtrl,
              keyboardType: TextInputType.number,
              style: const TextStyle(color: Color(0xFF36251D)),
              decoration: InputDecoration(
                hintText: "Initial Stock Units",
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
              if (nameCtrl.text.isNotEmpty) {
                final initialStock = int.tryParse(stockCtrl.text) ?? 10;
                final newItem = InventoryItem(
                  id: "inv_${DateTime.now().millisecondsSinceEpoch}",
                  name: nameCtrl.text.trim(),
                  sizeVolume: volumeCtrl.text.trim(),
                  category: category,
                  stock: initialStock,
                  baselineStock: initialStock,
                  minAlert: initialStock > 0 ? ((initialStock * 25) ~/ 100).clamp(1, initialStock) : 1,
                );
                widget.appState.addInventoryItem(newItem);
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("${newItem.name} added to salon products")),
                );
              }
            },
            child: const Text("Add Salon Product", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showAdjustStockSheet(InventoryItem item) {
    int pendingStock = item.stock;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFFE8D8C4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(item.name, style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text("${item.sizeVolume} • ${item.category}", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.5), fontSize: 12)),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle_outline, color: Color(0xFF756257), size: 32),
                    onPressed: isSaving
                        ? null
                        : () {
                            if (pendingStock > 0) {
                              setSheetState(() => pendingStock -= 1);
                            }
                          },
                  ),
                  const SizedBox(width: 24),
                  Text(
                    "$pendingStock",
                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 24),
                  IconButton(
                    icon: const Icon(Icons.add_circle_outline, color: Color(0xFF36251D), size: 32),
                    onPressed: isSaving
                        ? null
                        : () {
                            setSheetState(() => pendingStock += 1);
                          },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                  onPressed: isSaving
                      ? null
                      : () async {
                          setSheetState(() => isSaving = true);
                          try {
                            final messenger = ScaffoldMessenger.of(context);
                            await widget.appState.adjustInventoryStock(item.id, pendingStock);
                            if (mounted) setState(() {});
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (mounted && item.isLowStock) {
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(item.runningOutOfStockMessage),
                                  backgroundColor: const Color(0xFFB91C1C),
                                ),
                              );
                            }
                          } catch (e) {
                            if (ctx.mounted) {
                              setSheetState(() => isSaving = false);
                              ScaffoldMessenger.of(this.context).showSnackBar(
                                SnackBar(content: Text("Could not update stock: $e")),
                              );
                            }
                          }
                        },
                  child: isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)),
                        )
                      : const Text("Update Stock", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
                ),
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
      backgroundColor: const Color(0xFFF5ECE0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5ECE0),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF36251D), size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          "Salon Products",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded, color: Color(0xFF36251D), size: 20),
            tooltip: "Sync Salon Products",
            onPressed: () => widget.appState.syncWorkspace(),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Color(0xFF756257), size: 20),
            tooltip: "Low Stock Alerts",
            onPressed: () => showSalonNotificationModal(context, widget.appState),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.appState,
        builder: (context, _) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 2 Top metric cards: Total Items (1,248) and Low Stock (12)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8D8C4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.inventory_2_outlined, color: Color(0xFF36251D), size: 22),
                            const SizedBox(height: 10),
                            Text(
                              "${widget.appState.totalInventoryItemsCount}",
                              style: const TextStyle(color: Color(0xFF36251D), fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Total Items",
                              style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8D8C4),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B), size: 22),
                            const SizedBox(height: 10),
                            Text(
                              "${widget.appState.lowStockInventoryCount}",
                              style: const TextStyle(color: Color(0xFF36251D), fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Low Stock",
                              style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Search Bar
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8D8C4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF9A8678), size: 18),
                      hintText: "Search salon product or brand",
                      hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.35), fontSize: 13),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),

              // Category chips
              SizedBox(
                height: 38,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _categories.length,
                  itemBuilder: (context, index) {
                    final cat = _categories[index];
                    final isSelected = _selectedCategoryIndex == index;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedCategoryIndex = index),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                        margin: const EdgeInsets.only(right: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF36251D) : const Color(0xFFE8D8C4),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? Colors.transparent : Color(0xFF36251D).withOpacity(0.08),
                          ),
                        ),
                        child: Text(
                          cat,
                          style: TextStyle(
                            color: isSelected ? Color(0xFFF5ECE0) : Color(0xFF756257),
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),

              // Product List
              Expanded(
                child: _buildProductList(),
              ),
            ],
          );
        },
      ),
      bottomSheet: Container(
        color: const Color(0xFFF5ECE0),
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
        child: SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _showAddItemDialog,
            icon: const Icon(Icons.add, color: Color(0xFFF5ECE0), size: 20),
            label: const Text(
              "Add Item",
              style: TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF36251D),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProductList() {
    final selectedCat = _categories[_selectedCategoryIndex];
    final items = widget.appState.inventory.where((item) {
      final matchesQuery = item.name.toLowerCase().contains(_searchQuery);
      if (!matchesQuery) return false;
      if (selectedCat == "All") return true;
      return item.category.toLowerCase() == selectedCat.toLowerCase();
    }).toList();

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        final isLow = item.isLowStock;

        return GestureDetector(
          onTap: () => _showAdjustStockSheet(item),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFE8D8C4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8D8C4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.inventory_2_outlined, color: Color(0xFF36251D), size: 18),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 14, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.sizeVolume,
                        style: TextStyle(color: Color(0xFF36251D).withOpacity(0.55), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  isLow
                      ? "Stock: ${item.stock} (${item.stockPercentage}% • Running out)"
                      : "Stock: ${item.stock} (${item.stockPercentage}%)",
                  style: TextStyle(
                    color: isLow ? const Color(0xFFEF4444) : Color(0xFF756257),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.chevron_right, color: Color(0xFF9A8678), size: 18),
              ],
            ),
          ),
        );
      },
    );
  }
}

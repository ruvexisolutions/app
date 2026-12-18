import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_notification_dialog.dart';

class ServicesPricingScreen extends StatefulWidget {
  final RuvexiAppState appState;

  const ServicesPricingScreen({super.key, required this.appState});

  @override
  State<ServicesPricingScreen> createState() => _ServicesPricingScreenState();
}

class _ServicesPricingScreenState extends State<ServicesPricingScreen> {
  int _selectedTab = 0; // 0: Services, 1: Products, 2: Packages
  int _selectedCategoryIndex = 0;
  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = "";

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<String> get _categories {
    final set = <String>{};
    for (final s in widget.appState.catalog) {
      final c = s.category.trim();
      if (c.isNotEmpty) set.add(c);
    }
    final sorted = set.toList()..sort();
    return ["All", ...sorted];
  }

  void _showAddProductDialog() {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final stockCtrl = TextEditingController();
    final brandCtrl = TextEditingController();
    String category = "Hair Care";
    final categoriesList = ["Hair Care", "Skin Care", "Styling & Beard", "Hair Color", "Tools & Essentials"];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: const Color(0xFFE8D8C4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF36251D), width: 1),
          ),
          title: const Row(
            children: [
              Icon(Icons.shopping_bag_outlined, color: Color(0xFF36251D), size: 20),
              SizedBox(width: 8),
              Text("Add Homecare Product", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Color(0xFF36251D)),
                  decoration: InputDecoration(
                    labelText: "Homecare Product Name *",
                    labelStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
                    hintText: "e.g. Moroccanoil Treatment Serum",
                    hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.3), fontSize: 12),
                    filled: true,
                    fillColor: const Color(0xFFE8D8C4),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Color(0xFF36251D)),
                  decoration: InputDecoration(
                    labelText: "Homecare Price (₹) *",
                    labelStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
                    hintText: "e.g. 650",
                    hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.3), fontSize: 12),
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
                    labelText: "Current Stock Quantity *",
                    labelStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
                    hintText: "e.g. 15",
                    hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.3), fontSize: 12),
                    filled: true,
                    fillColor: const Color(0xFFE8D8C4),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: brandCtrl,
                  style: const TextStyle(color: Color(0xFF36251D)),
                  decoration: InputDecoration(
                    labelText: "Brand / Size",
                    labelStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
                    hintText: "e.g. L'Oreal / 100ml",
                    hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.3), fontSize: 12),
                    filled: true,
                    fillColor: const Color(0xFFE8D8C4),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                Text("Category", style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: categoriesList.map((cat) {
                    final isSel = category == cat;
                    return GestureDetector(
                      onTap: () => setModalState(() => category = cat),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: isSel ? const Color(0xFFEFE2D1) : const Color(0xFFE8D8C4),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isSel ? const Color(0xFF36251D) : Colors.transparent),
                        ),
                        child: Text(
                          cat,
                          style: TextStyle(
                            color: isSel ? const Color(0xFF36251D) : Color(0xFF756257),
                            fontSize: 11,
                            fontWeight: isSel ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Cancel", style: TextStyle(color: Color(0xFF9A8678))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
              onPressed: () {
                final name = nameCtrl.text.trim();
                final price = double.tryParse(priceCtrl.text.trim()) ?? 0.0;
                final stock = int.tryParse(stockCtrl.text.trim()) ?? 10;
                if (name.isNotEmpty && price > 0) {
                  final newItem = InventoryItem(
                    id: "prod_${DateTime.now().millisecondsSinceEpoch}",
                    name: name,
                    category: category,
                    price: price,
                    stock: stock,
                    baselineStock: stock,
                    minAlert: stock > 0 ? ((stock * 25) ~/ 100).clamp(1, stock) : 1,
                    sizeVolume: brandCtrl.text.trim(),
                    unit: "pcs",
                  );
                  widget.appState.addProduct(newItem);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("$name added to homecare products")),
                  );
                }
              },
              child: const Text("Save Homecare Product", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddServiceDialog() {
    final nameCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final durationCtrl = TextEditingController(text: "30");
    String category = "Hair";
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: const Color(0xFFE8D8C4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF36251D), width: 1),
          ),
          title: const Text("Add New Service", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                style: const TextStyle(color: Color(0xFF36251D)),
                decoration: InputDecoration(
                  hintText: "Service Name",
                  hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.4)),
                  filled: true,
                  fillColor: const Color(0xFFE8D8C4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: priceCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Color(0xFF36251D)),
                decoration: InputDecoration(
                  hintText: "Price (₹)",
                  hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.4)),
                  filled: true,
                  fillColor: const Color(0xFFE8D8C4),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: durationCtrl,
                keyboardType: TextInputType.number,
                style: const TextStyle(color: Color(0xFF36251D)),
                decoration: InputDecoration(
                  hintText: "Duration (minutes)",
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
              onPressed: isSaving
                  ? null
                  : () async {
                      final parsedPrice = double.tryParse(priceCtrl.text.trim());
                      if (nameCtrl.text.trim().isEmpty || parsedPrice == null || parsedPrice < 0) return;
                      final newSvc = ServiceItem(
                        id: "s_${DateTime.now().millisecondsSinceEpoch}",
                        name: nameCtrl.text.trim(),
                        category: category,
                        price: parsedPrice,
                        durationMinutes: int.tryParse(durationCtrl.text) ?? 30,
                      );
                      setModalState(() => isSaving = true);
                      try {
                        await widget.appState.addService(newSvc);
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(content: Text("${newSvc.name} added to catalog")),
                        );
                      } catch (e) {
                        setModalState(() => isSaving = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text("Failed to save service: $e"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)),
                    )
                  : const Text("Save Service", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _showEditServiceDialog(ServiceItem item) {
    final nameCtrl = TextEditingController(text: item.name);
    final priceCtrl = TextEditingController(
      text: item.price % 1 == 0 ? item.price.toInt().toString() : item.price.toString(),
    );
    final durationCtrl = TextEditingController(text: item.durationMinutes.toString());
    final branchName = widget.appState.activeBranchName.isNotEmpty
        ? widget.appState.activeBranchName
        : "Current Branch";
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          backgroundColor: const Color(0xFFE8D8C4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFF36251D), width: 1),
          ),
          title: const Row(
            children: [
              Icon(Icons.edit_outlined, color: Color(0xFF36251D), size: 20),
              SizedBox(width: 8),
              Text("Edit Service", style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFE2D1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFF36251D).withOpacity(0.35)),
                  ),
                  child: Text(
                    "Name applies across all branches.\nPrice applies only to: $branchName",
                    style: const TextStyle(color: Color(0xFF86EFAC), fontSize: 11, height: 1.35),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  style: const TextStyle(color: Color(0xFF36251D)),
                  decoration: InputDecoration(
                    labelText: "Service Name *",
                    labelStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFFE8D8C4),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: priceCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Color(0xFF36251D)),
                  decoration: InputDecoration(
                    labelText: "$branchName Price (₹) *",
                    labelStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFFE8D8C4),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: durationCtrl,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: Color(0xFF36251D)),
                  decoration: InputDecoration(
                    labelText: "Duration (minutes)",
                    labelStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 13),
                    filled: true,
                    fillColor: const Color(0xFFE8D8C4),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      setModalState(() => isSaving = true);
                      try {
                        await widget.appState.deleteService(item.id);
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(content: Text("Deleted ${item.name} from all branches")),
                        );
                      } catch (e) {
                        setModalState(() => isSaving = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text("Failed to delete service: $e"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
              child: const Text("Delete", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
            ),
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text("Cancel", style: TextStyle(color: Color(0xFF9A8678))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
              onPressed: isSaving
                  ? null
                  : () async {
                      final newName = nameCtrl.text.trim();
                      final newPrice = double.tryParse(priceCtrl.text.trim());
                      final newDur = int.tryParse(durationCtrl.text.trim());
                      if (newName.isEmpty || newPrice == null || newPrice < 0) return;

                      setModalState(() => isSaving = true);
                      try {
                        await widget.appState.updateService(
                          item,
                          name: newName,
                          price: newPrice,
                          durationMinutes: newDur,
                        );
                        if (!mounted) return;
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(content: Text("Updated $newName (₹${newPrice.toInt()} for $branchName)")),
                        );
                      } catch (e) {
                        setModalState(() => isSaving = false);
                        if (!mounted) return;
                        ScaffoldMessenger.of(this.context).showSnackBar(
                          SnackBar(
                            content: Text("Failed to update service: $e"),
                            backgroundColor: Colors.redAccent,
                          ),
                        );
                      }
                    },
              child: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF5ECE0)),
                    )
                  : const Text("Save Changes", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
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
          "Services",
          style: TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.sync_rounded, color: Color(0xFF36251D), size: 20),
            tooltip: "Sync Services",
            onPressed: () => widget.appState.syncWorkspace(),
          ),
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Color(0xFF756257), size: 20),
            tooltip: "Salon Alerts",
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
              // Tabs: Services, Products, Packages
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    _buildTab(0, "Services"),
                    const SizedBox(width: 8),
                    _buildTab(1, "Homecare Products"),
                    const SizedBox(width: 8),
                    _buildTab(2, "Packages"),
                  ],
                ),
              ),

              // Search bar for Owner catalog items
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8D8C4),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFF36251D).withValues(alpha: 0.12)),
                  ),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: const TextStyle(color: Color(0xFF36251D), fontSize: 13),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF9A8678), size: 18),
                      hintText: _selectedTab == 0
                          ? "Search services by name or category..."
                          : (_selectedTab == 1
                              ? "Search homecare products..."
                              : "Search packages..."),
                      hintStyle: TextStyle(color: const Color(0xFF36251D).withValues(alpha: 0.45), fontSize: 12.5),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: "Clear search",
                              icon: const Icon(Icons.close, color: Color(0xFF756257), size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() => _searchQuery = "");
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 11),
                    ),
                  ),
                ),
              ),

              // Category chips
              if (_selectedTab == 0) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 38,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final cats = _categories;
                      final cat = cats[index];
                      final isSelected = _selectedCategoryIndex == index;
                      final count = cat == "All"
                          ? widget.appState.catalog.length
                          : widget.appState.catalog.where((s) => s.category.toLowerCase() == cat.toLowerCase()).length;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedCategoryIndex = index),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          margin: const EdgeInsets.only(right: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF36251D) : const Color(0xFFE8D8C4),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: isSelected ? Colors.transparent : Color(0xFF36251D).withOpacity(0.08),
                            ),
                          ),
                          child: Text(
                            cat == "All" ? "All ($count)" : "$cat ($count)",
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
              ],
              const SizedBox(height: 14),

              // Service items, Product items, or Package items
              Expanded(
                child: _selectedTab == 0
                    ? _buildServicesList()
                    : (_selectedTab == 1 ? _buildProductsList() : _buildPackagesList()),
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
            onPressed: () {
              if (_selectedTab == 0) {
                _showAddServiceDialog();
              } else if (_selectedTab == 1) {
                _showAddProductDialog();
              } else {
                _showCreatePackageDialog();
              }
            },
            icon: const Icon(Icons.add, color: Color(0xFFF5ECE0), size: 20),
            label: Text(
              _selectedTab == 0
                  ? "Add Service"
                  : (_selectedTab == 1 ? "Add Homecare Product" : "Create Package"),
              style: const TextStyle(color: Color(0xFFF5ECE0), fontSize: 15, fontWeight: FontWeight.bold),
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

  void _showCreatePackageDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final priceCtrl = TextEditingController();
    final selectedServiceNames = <String>{};

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final originalTotal = widget.appState.catalog
              .where((s) => selectedServiceNames.contains(s.name))
              .fold(0.0, (sum, s) => sum + s.price);
          return AlertDialog(
            backgroundColor: const Color(0xFFE8D8C4),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFF36251D), width: 1),
            ),
            title: const Text(
              "Create Combo Package",
              style: TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: titleCtrl,
                    style: const TextStyle(color: Color(0xFF36251D)),
                    decoration: InputDecoration(
                      hintText: "Package Title (e.g. Bridal Glow Combo)",
                      hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.4)),
                      filled: true,
                      fillColor: const Color(0xFFE8D8C4),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descCtrl,
                    style: const TextStyle(color: Color(0xFF36251D)),
                    decoration: InputDecoration(
                      hintText: "Short Description",
                      hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.4)),
                      filled: true,
                      fillColor: const Color(0xFFE8D8C4),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(color: Color(0xFF36251D)),
                    decoration: InputDecoration(
                      hintText: "Package Price (₹)",
                      hintStyle: TextStyle(color: Color(0xFF36251D).withOpacity(0.4)),
                      filled: true,
                      fillColor: const Color(0xFFE8D8C4),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    ),
                  ),
                  if (widget.appState.catalog.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      "Include Services (${selectedServiceNames.length} selected)",
                      style: TextStyle(color: Color(0xFF36251D).withOpacity(0.75), fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: widget.appState.catalog.take(12).map((srv) {
                        final selected = selectedServiceNames.contains(srv.name);
                        return FilterChip(
                          selected: selected,
                          label: Text(srv.name, style: const TextStyle(fontSize: 11)),
                          selectedColor: const Color(0xFF36251D),
                          labelStyle: TextStyle(color: selected ? const Color(0xFFF5ECE0) : const Color(0xFF36251D)),
                          onSelected: (v) {
                            setModalState(() {
                              if (v) {
                                selectedServiceNames.add(srv.name);
                              } else {
                                selectedServiceNames.remove(srv.name);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("Cancel", style: TextStyle(color: Color(0xFF9A8678))),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D)),
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  final price = double.tryParse(priceCtrl.text.trim()) ?? 0.0;
                  if (title.isEmpty || price <= 0) return;
                  widget.appState.addPackage(PackageItem(
                    id: "pkg_${DateTime.now().millisecondsSinceEpoch}",
                    title: title,
                    description: descCtrl.text.trim().isNotEmpty
                        ? descCtrl.text.trim()
                        : "${selectedServiceNames.length} bundled services",
                    price: price,
                    originalPrice: originalTotal > price ? originalTotal : price,
                    servicesIncluded: selectedServiceNames.toList(),
                  ));
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(this.context).showSnackBar(
                    SnackBar(content: Text("$title package created")),
                  );
                },
                child: const Text("Create Package", style: TextStyle(color: Color(0xFFF5ECE0), fontWeight: FontWeight.bold)),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTab(int index, String label) {
    final isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTab = index),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF36251D) : const Color(0xFFE8D8C4),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? Colors.transparent : Color(0xFF36251D).withOpacity(0.08),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Color(0xFFF5ECE0) : Color(0xFF756257),
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildServicesList() {
    final cats = _categories;
    final catIndex = _selectedCategoryIndex >= cats.length ? 0 : _selectedCategoryIndex;
    final selectedCat = cats[catIndex];
    final query = _searchQuery.trim().toLowerCase();
    final list = widget.appState.catalog.where((s) {
      final matchesCat = selectedCat == "All" || s.category.toLowerCase() == selectedCat.toLowerCase();
      if (!matchesCat) return false;
      if (query.isEmpty) return true;
      return s.name.toLowerCase().contains(query) || s.category.toLowerCase().contains(query);
    }).toList();
    final branchName = widget.appState.activeBranchName.isNotEmpty
        ? widget.appState.activeBranchName
        : "Main Branch";

    if (list.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.search_off_rounded, color: const Color(0xFF36251D).withValues(alpha: 0.3), size: 46),
              const SizedBox(height: 12),
              Text(
                query.isNotEmpty ? 'No services match "$_searchQuery"' : "No Services Yet",
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                query.isNotEmpty
                    ? "Try a different service name or switch categories."
                    : "Tap Add Service below to build your service menu.",
                textAlign: TextAlign.center,
                style: TextStyle(color: const Color(0xFF36251D).withValues(alpha: 0.55), fontSize: 12),
              ),
              if (query.isNotEmpty) ...[
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    _searchCtrl.clear();
                    setState(() => _searchQuery = "");
                  },
                  child: const Text(
                    "Clear Search",
                    style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
      itemCount: list.length + 1,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFEFE2D1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF36251D).withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.tune_rounded, color: Color(0xFF36251D), size: 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Editing prices for $branchName • Tap any service to update its Name & Branch Price",
                    style: const TextStyle(color: Color(0xFFBBF7D0), fontSize: 11.5, fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          );
        }

        final item = list[index - 1];
        return GestureDetector(
          onTap: () => _showEditServiceDialog(item),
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
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8D8C4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.content_cut, color: Color(0xFF36251D), size: 18),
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
                        "₹${item.price.toInt()}",
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                Text(
                  "${item.durationMinutes} min",
                  style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.edit_outlined, color: Color(0xFF36251D), size: 17),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProductsList() {
    final query = _searchQuery.trim().toLowerCase();
    final products = widget.appState.inventory.where((item) {
      if (query.isEmpty) return true;
      return item.name.toLowerCase().contains(query) || item.category.toLowerCase().contains(query);
    }).toList();
    if (products.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag_outlined, color: const Color(0xFF36251D).withValues(alpha: 0.3), size: 48),
            const SizedBox(height: 12),
            Text(
              query.isNotEmpty ? 'No homecare products match "$_searchQuery"' : "No Homecare Products Yet",
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              query.isNotEmpty
                  ? "Try another homecare product name or clear search."
                  : "Add shampoos, serums, waxes, and treatments to sell at POS.",
              style: TextStyle(color: const Color(0xFF36251D).withValues(alpha: 0.4), fontSize: 12),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final item = products[index];
        final isLow = item.isLowStock;
        return Container(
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
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0xFFE8D8C4),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.shopping_bag_rounded, color: Color(0xFF36251D), size: 18),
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
                    Row(
                      children: [
                        Text(
                          "₹${item.price.toInt()}",
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "• ${item.category}",
                          style: TextStyle(color: Color(0xFF36251D).withOpacity(0.45), fontSize: 11),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isLow ? const Color(0xFF2B1D11) : const Color(0xFFEFE2D1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  "${item.stock} in stock",
                  style: TextStyle(
                    color: isLow ? const Color(0xFFF59E0B) : const Color(0xFF36251D),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPackagesList() {
    final query = _searchQuery.trim().toLowerCase();
    final pkgs = widget.appState.packages.where((pkg) {
      if (query.isEmpty) return true;
      return pkg.title.toLowerCase().contains(query) ||
          pkg.description.toLowerCase().contains(query) ||
          pkg.servicesIncluded.any((s) => s.toLowerCase().contains(query));
    }).toList();
    if (pkgs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inventory_2_outlined, color: const Color(0xFF36251D).withValues(alpha: 0.3), size: 46),
            const SizedBox(height: 12),
            Text(
              query.isNotEmpty ? 'No packages match "$_searchQuery"' : "No Packages Yet",
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
      itemCount: pkgs.length,
      itemBuilder: (context, index) {
        final pkg = pkgs[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFE8D8C4),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(pkg.title, style: const TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.bold)),
                  Text("₹${pkg.price.toInt()}", style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 6),
              Text(pkg.description, style: TextStyle(color: Color(0xFF36251D).withOpacity(0.6), fontSize: 12)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: pkg.servicesIncluded.map((s) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8D8C4),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Color(0xFF36251D).withOpacity(0.08)),
                  ),
                  child: Text(s, style: const TextStyle(color: Color(0xFF756257), fontSize: 10)),
                )).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}


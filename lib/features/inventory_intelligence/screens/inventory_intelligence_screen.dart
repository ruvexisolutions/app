import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';

typedef InventoryDataLoader = Future<Map<String, dynamic>> Function({
  required String period,
  String? startDate,
  String? endDate,
  String? branchId,
  int horizonDays,
  bool forceRefresh,
});

/// S2-05 AI Inventory Intelligence Screen.
///
/// Owner/Manager only (`appState.canSwitchRoles == true`).
/// Displays salon-wide physical inventory overview (no fabricated branch stock),
/// low-stock & out-of-stock alerts, consumption summary, deterministic depletion
/// forecasts (7d / 14d / 30d), slow-moving & overstock lists, reorder suggestions
/// with explicit missing assumptions, and AI advisory commentary.
class InventoryIntelligenceScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final InventoryDataLoader? testLoader;

  const InventoryIntelligenceScreen({
    super.key,
    required this.appState,
    this.testLoader,
  });

  @override
  State<InventoryIntelligenceScreen> createState() =>
      _InventoryIntelligenceScreenState();
}

class _InventoryIntelligenceScreenState
    extends State<InventoryIntelligenceScreen> {
  static const List<Map<String, String>> _periodOptions = [
    {'id': 'this_week', 'label': 'This Week'},
    {'id': 'this_month', 'label': 'This Month'},
    {'id': 'last_month', 'label': 'Last Month'},
  ];

  String _selectedPeriod = 'this_month';
  int _selectedHorizon = 14;
  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  int? _errorStatusCode;
  Map<String, dynamic>? _payload;

  final NumberFormat _inr =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    if (!widget.appState.canSwitchRoles) {
      _isLoading = false;
      return;
    }
    _loadData(forceRefresh: false);
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    if (!widget.appState.canSwitchRoles) return;
    setState(() {
      if (_payload == null) {
        _isLoading = true;
      } else {
        _isRefreshing = true;
      }
      _errorMessage = null;
      _errorStatusCode = null;
    });

    try {
      final Map<String, dynamic> result;
      if (widget.testLoader != null) {
        result = await widget.testLoader!(
          period: _selectedPeriod,
          branchId: (widget.appState.activeBranch?.id.isNotEmpty == true)
              ? widget.appState.activeBranch!.id
              : (widget.appState.userBranchId.isNotEmpty ? widget.appState.userBranchId : null),
          horizonDays: _selectedHorizon,
          forceRefresh: forceRefresh,
        );
      } else {
        result = await widget.appState.api.generateInventoryIntelligence(
          period: _selectedPeriod,
          branchId: (widget.appState.activeBranch?.id.isNotEmpty == true)
              ? widget.appState.activeBranch!.id
              : (widget.appState.userBranchId.isNotEmpty ? widget.appState.userBranchId : null),
          horizonDays: _selectedHorizon,
          forceRefresh: forceRefresh,
        );
      }
      if (!mounted) return;
      setState(() {
        _payload = result;
        _isLoading = false;
        _isRefreshing = false;
      });
    } on RuvexiApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _errorStatusCode = e.statusCode;
        _isLoading = false;
        _isRefreshing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Unable to load inventory intelligence. Check your network connection.';
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.appState.canSwitchRoles) {
      return Scaffold(
        backgroundColor: RuvexiTheme.background,
        appBar: AppBar(title: const Text('Salon Products Intelligence')),
        body: _buildAccessDenied(),
      );
    }

    return Scaffold(
      backgroundColor: RuvexiTheme.background,
      appBar: AppBar(
        title: const Text('Salon Products Intelligence'),
        actions: [
          if (!_isLoading)
            IconButton(
              icon: _isRefreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed:
                  _isRefreshing ? null : () => _loadData(forceRefresh: true),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return _buildError();
    }
    if (_payload == null) {
      return const Center(child: Text('No salon products data available.'));
    }

    return RefreshIndicator(
      onRefresh: () => _loadData(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isRefreshing) const LinearProgressIndicator(),
          _buildPeriodSelector(),
          const SizedBox(height: 12),
          _buildOverviewSection(),
          const SizedBox(height: 16),
          _buildLowStockSection(),
          const SizedBox(height: 16),
          _buildForecastSection(),
          const SizedBox(height: 16),
          _buildReorderSection(),
          const SizedBox(height: 16),
          _buildSlowMovingAndOverstockSection(),
          const SizedBox(height: 16),
          _buildAISection(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildPeriodSelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _periodOptions.map((opt) {
          final id = opt['id']!;
          final selected = id == _selectedPeriod;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(opt['label']!),
              selected: selected,
              onSelected: (_) {
                if (!selected) {
                  setState(() => _selectedPeriod = id);
                  _loadData(forceRefresh: false);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildOverviewSection() {
    final ov = (_payload!['overview'] as Map<String, dynamic>?) ?? {};
    final totalItems = ov['total_items'] as int? ?? 0;
    final outOfStock = ov['out_of_stock_count'] as int? ?? 0;
    final belowMin = ov['below_min_count'] as int? ?? 0;
    final lowStock = ov['low_stock_count'] as int? ?? 0;
    final slowMoving = ov['slow_moving_count'] as int? ?? 0;
    final overstock = ov['overstock_count'] as int? ?? 0;
    final costVal = (ov['estimated_cost_value_inr'] as num?)?.toDouble();
    final scopeNote = ov['scope_note'] as String? ?? 'Salon-wide physical stock.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Salon Products Overview'),
        const SizedBox(height: 4),
        Text(scopeNote,
            style: const TextStyle(fontSize: 11, color: Colors.grey)),
        const SizedBox(height: 8),
        if (totalItems == 0)
          _infoBanner('No salon products found for this salon.'),
        Row(children: [
          Expanded(
              child: _statCard(
                  'Total Items', '$totalItems', Icons.inventory_2, Colors.teal)),
          const SizedBox(width: 8),
          Expanded(
              child: _statCard('Out of Stock', '$outOfStock',
                  Icons.error_outline, Colors.red)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _statCard('Low / Below Min', '${belowMin + lowStock}',
                  Icons.warning_amber, Colors.orange)),
          const SizedBox(width: 8),
          Expanded(
              child: _statCard('Slow Moving', '$slowMoving',
                  Icons.hourglass_empty, Colors.blueGrey)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _statCard(
                  'Overstock', '$overstock', Icons.layers, Colors.purple)),
          const SizedBox(width: 8),
          Expanded(
              child: _statCard(
                  'Cost Value',
                  costVal != null ? _inr.format(costVal) : 'N/A',
                  Icons.account_balance_wallet_outlined,
                  Colors.green)),
        ]),
      ],
    );
  }

  Widget _buildLowStockSection() {
    final items = (_payload!['lowStockItems'] as List<dynamic>?) ?? [];
    if (items.isEmpty) return const SizedBox.shrink();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Low-Stock Alerts'),
            const SizedBox(height: 8),
            ...items.take(8).map((item) {
              final m = item as Map<String, dynamic>;
              final status = m['stock_status'] as String? ?? 'low_stock';
              final color = status == 'out_of_stock' ? Colors.red : Colors.orange;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.warning_amber_rounded, color: color, size: 20),
                title: Text(m['name'] as String? ?? ''),
                subtitle: Text(
                  'Stock: ${m['current_stock']} ${m['unit']} · Min: ${m['min_threshold']} (${m['threshold_source']})',
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildForecastSection() {
    final forecasts = (_payload!['forecasts'] as List<dynamic>?) ?? [];
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _sectionTitle('Stock Depletion Forecast'),
                DropdownButton<int>(
                  value: _selectedHorizon,
                  underline: const SizedBox.shrink(),
                  items: const [
                    DropdownMenuItem(value: 7, child: Text('7 Days')),
                    DropdownMenuItem(value: 14, child: Text('14 Days')),
                    DropdownMenuItem(value: 30, child: Text('30 Days')),
                  ],
                  onChanged: (val) {
                    if (val != null && val != _selectedHorizon) {
                      setState(() => _selectedHorizon = val);
                      _loadData(forceRefresh: false);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (forecasts.isEmpty)
              _infoBanner('No depletion forecasts available.')
            else
              ...forecasts.take(6).map((f) {
                final m = f as Map<String, dynamic>;
                final sufficient = m['sufficient_data'] as bool? ?? false;
                final daysOut = m['estimated_days_until_stockout'];
                final stockoutDate = m['estimated_stockout_date'];
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(m['name'] as String? ?? ''),
                  subtitle: Text(
                    sufficient
                        ? 'Stock: ${m['current_stock']} ${m['unit']} · Rate: ${m['avg_daily_consumption']}/day · Est. stockout: ${daysOut ?? 'N/A'}d${stockoutDate != null ? ' ($stockoutDate)' : ''}'
                        : 'Insufficient movement history for $_selectedHorizon-day projection.',
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildReorderSection() {
    final recs = (_payload!['reorderRecommendations'] as List<dynamic>?) ?? [];
    if (recs.isEmpty) return const SizedBox.shrink();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Reorder Review Suggestions'),
            const SizedBox(height: 4),
            const Text(
              'Estimates only — review lead time and supplier availability before ordering.',
              style: TextStyle(fontSize: 11, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            ...recs.take(6).map((r) {
              final m = r as Map<String, dynamic>;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.shopping_cart_outlined,
                    size: 18, color: Colors.indigo),
                title: Text(
                    '${m['name']} — Suggest ~${m['suggested_reorder_qty']} ${m['unit']} (${m['urgency']})'),
                subtitle: Text(m['rationale'] as String? ?? ''),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildSlowMovingAndOverstockSection() {
    final slow = (_payload!['slowMovingItems'] as List<dynamic>?) ?? [];
    final over = (_payload!['overstockItems'] as List<dynamic>?) ?? [];
    if (slow.isEmpty && over.isEmpty) return const SizedBox.shrink();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Slow-Moving & Overstock'),
            const SizedBox(height: 8),
            if (slow.isNotEmpty)
              Text('Slow-Moving: ${slow.map((e) => (e as Map)['name']).take(5).join(', ')}',
                  style: const TextStyle(fontSize: 13)),
            if (over.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                    'Overstock: ${over.map((e) => (e as Map)['name']).take(5).join(', ')}',
                    style: const TextStyle(fontSize: 13)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildAISection() {
    final aiInsights = (_payload!['aiInsights'] as Map<String, dynamic>?);
    final aiAvailable = (_payload!['aiAvailable'] as bool?) ?? false;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('AI Salon Products Summary'),
        const SizedBox(height: 8),
        if (!aiAvailable || aiInsights == null)
          _infoBanner(
            'AI summary temporarily unavailable. Deterministic stock metrics and forecasts above are live.',
          )
        else
          Card(
            elevation: 2,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    aiInsights['executive_summary'] as String? ?? '',
                    style: const TextStyle(fontSize: 14, height: 1.45),
                  ),
                  const SizedBox(height: 10),
                  if ((aiInsights['recommendations'] as List<dynamic>?)
                          ?.isNotEmpty ??
                      false) ...[
                    const Text('Recommendations',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    ...((aiInsights['recommendations'] as List<dynamic>)
                        .take(4)
                        .map((r) {
                      final rm = r as Map<String, dynamic>;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '• ${rm['action']} (${rm['rationale']})',
                          style: const TextStyle(fontSize: 13),
                        ),
                      );
                    })),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoBanner(String msg) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Text(msg, style: const TextStyle(fontSize: 12)),
    );
  }

  Widget _sectionTitle(String title) => Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      );

  Widget _buildAccessDenied() => const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.lock_outline, size: 52, color: Colors.grey),
            SizedBox(height: 12),
            Text('Permission Denied',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text(
              'Salon Products Intelligence is restricted to salon owners and managers.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ],
        ),
      );

  Widget _buildError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _errorStatusCode == 403
                    ? Icons.lock_outline
                    : Icons.error_outline,
                size: 48,
                color: Colors.red,
              ),
              const SizedBox(height: 12),
              Text(
                _errorStatusCode == 403
                    ? 'Permission Denied'
                    : 'Failed to load data',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(_errorMessage ?? 'Unknown error',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              if (_errorStatusCode != 403)
                ElevatedButton.icon(
                  onPressed: () => _loadData(forceRefresh: false),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
            ],
          ),
        ),
      );
}

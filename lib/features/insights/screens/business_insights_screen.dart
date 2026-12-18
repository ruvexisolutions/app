import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';

typedef InsightsDataLoader = Future<Map<String, dynamic>> Function({
  required String period,
  String? startDate,
  String? endDate,
  String? branchId,
  bool forceRefresh,
});

class BusinessInsightsScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final InsightsDataLoader? testLoader;

  const BusinessInsightsScreen({
    super.key,
    required this.appState,
    this.testLoader,
  });

  @override
  State<BusinessInsightsScreen> createState() => _BusinessInsightsScreenState();
}

class _BusinessInsightsScreenState extends State<BusinessInsightsScreen> {
  static const List<Map<String, String>> _periodOptions = [
    {'id': 'today', 'label': 'Today'},
    {'id': 'yesterday', 'label': 'Yesterday'},
    {'id': 'this_week', 'label': 'This Week'},
    {'id': 'last_week', 'label': 'Last Week'},
    {'id': 'this_month', 'label': 'This Month'},
    {'id': 'last_month', 'label': 'Last Month'},
    {'id': 'custom', 'label': 'Custom'},
  ];

  String _selectedPeriod = 'this_month';
  String? _customStartDate;
  String? _customEndDate;
  String? _selectedBranchId;

  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  int? _errorStatusCode;
  Map<String, dynamic>? _payload;

  final NumberFormat _inr = NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    if (!widget.appState.canSwitchRoles) {
      _isLoading = false;
      return;
    }
    final activeId = widget.appState.activeBranch?.id ?? '';
    _selectedBranchId = activeId.isNotEmpty
        ? activeId
        : (widget.appState.userBranchId.isNotEmpty ? widget.appState.userBranchId : null);
    _loadData(forceRefresh: false);
  }

  Future<Map<String, dynamic>> _fetchCombined({bool forceRefresh = false}) async {
    if (widget.testLoader != null) {
      return widget.testLoader!(
        period: _selectedPeriod,
        startDate: _customStartDate,
        endDate: _customEndDate,
        branchId: _selectedBranchId,
        forceRefresh: forceRefresh,
      );
    }
    return widget.appState.api.generateBusinessInsights(
      period: _selectedPeriod,
      startDate: _customStartDate,
      endDate: _customEndDate,
      branchId: _selectedBranchId,
      forceRefresh: forceRefresh,
    );
  }

  Future<void> _loadData({bool forceRefresh = false}) async {
    if (!widget.appState.canSwitchRoles) return;
    if (_selectedPeriod == 'custom' && (_customStartDate == null || _customEndDate == null)) {
      setState(() {
        _isLoading = false;
        _isRefreshing = false;
        _errorMessage = 'Please select both start and end dates for a custom range.';
        _errorStatusCode = 400;
      });
      return;
    }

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
      final data = await _fetchCombined(forceRefresh: forceRefresh);
      if (!mounted) return;
      setState(() {
        _payload = data;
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
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unable to reach RUVEXI server. Check your network connection.';
        _errorStatusCode = null;
        _isLoading = false;
        _isRefreshing = false;
      });
    }
  }

  Future<void> _pickCustomDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now,
      builder: (ctx, child) => Theme(data: RuvexiTheme.darkTheme, child: child!),
    );
    if (picked == null) return;
    setState(() {
      _selectedPeriod = 'custom';
      _customStartDate = DateFormat('yyyy-MM-dd').format(picked.start);
      _customEndDate = DateFormat('yyyy-MM-dd').format(picked.end);
    });
    _loadData(forceRefresh: false);
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.appState.canSwitchRoles) {
      return Scaffold(
        backgroundColor: RuvexiTheme.background,
        appBar: AppBar(title: const Text('AI Business Insights')),
        body: _buildStateCard(
          icon: Icons.lock_outline_rounded,
          title: 'Permission Denied',
          subtitle: 'AI Business Insights are restricted to salon owners and authorized managers.',
          color: Colors.redAccent,
        ),
      );
    }

    return Scaffold(
      backgroundColor: RuvexiTheme.background,
      appBar: AppBar(
        title: const Text('AI Business Insights', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          IconButton(
            tooltip: 'Refresh Insights',
            icon: _isRefreshing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: RuvexiTheme.primaryAccent),
                  )
                : const Icon(Icons.refresh_rounded),
            onPressed: _isLoading || _isRefreshing ? null : () => _loadData(forceRefresh: true),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: RuvexiTheme.primaryAccent,
        onRefresh: () => _loadData(forceRefresh: true),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _buildHeaderContext(),
            const SizedBox(height: 12),
            _buildPeriodSelector(),
            const SizedBox(height: 16),
            if (_isLoading)
              _buildLoadingSkeleton()
            else if (_errorMessage != null)
              _buildErrorState()
            else if (_payload != null) ...[
              _buildQualityBanner(_payload!),
              _buildMetricsGrid(_payload!),
              const SizedBox(height: 18),
              _buildAISummaryCard(_payload!),
              const SizedBox(height: 18),
              _buildTrendsSection(_payload!),
              const SizedBox(height: 18),
              _buildServicesSection(_payload!),
              const SizedBox(height: 18),
              _buildBranchesSection(_payload!),
              const SizedBox(height: 18),
              _buildCustomerActivityCard(_payload!),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderContext() {
    final branchLabel = _selectedBranchId == null
        ? 'All Authorized Branches'
        : widget.appState.branches
            .firstWhere(
              (b) => b.id == _selectedBranchId,
              orElse: () => SalonBranch(id: _selectedBranchId!, name: _selectedBranchId!, address: ''),
            )
            .name;
    final generatedAt = _payload?['generatedAt']?.toString() ?? 'Pending';
    final periodMeta = (_payload?['period'] as Map?) ?? {};
    final compLabel = periodMeta['comparison_label']?.toString() ?? _selectedPeriod;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: RuvexiTheme.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: RuvexiTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.store_mall_directory_outlined, size: 16, color: RuvexiTheme.primaryAccent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${widget.appState.salonName.isNotEmpty ? widget.appState.salonName : "RUVEXI Salon"} • $branchLabel',
                  style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600, fontSize: 13),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Period: $compLabel',
            style: const TextStyle(color: RuvexiTheme.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            'Updated: $generatedAt',
            style: const TextStyle(color: RuvexiTheme.textSecondary, fontSize: 11),
          ),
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
          final selected = _selectedPeriod == id;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(opt['label']!),
              selected: selected,
              selectedColor: RuvexiTheme.primaryAccent.withValues(alpha: 0.22),
              backgroundColor: RuvexiTheme.card,
              side: BorderSide(color: selected ? RuvexiTheme.primaryAccent : RuvexiTheme.border),
              labelStyle: TextStyle(
                color: selected ? RuvexiTheme.primaryAccent : RuvexiTheme.textMuted,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                fontSize: 12,
              ),
              onSelected: (_) {
                if (id == 'custom') {
                  _pickCustomDateRange();
                } else {
                  setState(() {
                    _selectedPeriod = id;
                    _customStartDate = null;
                    _customEndDate = null;
                  });
                  _loadData(forceRefresh: false);
                }
              },
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return Column(
      children: List.generate(
        4,
        (_) => Container(
          height: 88,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: RuvexiTheme.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: RuvexiTheme.border),
          ),
          child: const Center(
            child: LinearProgressIndicator(
              color: RuvexiTheme.primaryAccent,
              backgroundColor: RuvexiTheme.surface,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    final isDenied = _errorStatusCode == 403 || _errorStatusCode == 401;
    final isBadRange = _errorStatusCode == 400;
    return _buildStateCard(
      icon: isDenied
          ? Icons.lock_outline_rounded
          : isBadRange
              ? Icons.date_range_outlined
              : Icons.cloud_off_rounded,
      title: isDenied
          ? 'Access Restricted'
          : isBadRange
              ? 'Invalid Date Range'
              : 'Unable to Load Insights',
      subtitle: _errorMessage ?? 'An unexpected error occurred.',
      color: isBadRange ? RuvexiTheme.goldAccent : Colors.redAccent,
      onRetry: isDenied ? null : () => _loadData(forceRefresh: false),
    );
  }

  Widget _buildStateCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    VoidCallback? onRetry,
  }) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: RuvexiTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RuvexiTheme.border),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40, color: color),
          const SizedBox(height: 12),
          Text(title, style: const TextStyle(color: Color(0xFF36251D), fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: RuvexiTheme.textMuted, fontSize: 13),
          ),
          if (onRetry != null) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: RuvexiTheme.primaryAccent,
                foregroundColor: const Color(0xFFF5ECE0),
              ),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Retry', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildQualityBanner(Map<String, dynamic> data) {
    final dq = (data['dataQuality'] as Map?) ?? {};
    final warnings = (dq['warnings'] as List?)?.map((e) => e.toString()).toList() ?? [];
    final metrics = (data['metrics'] as Map?) ?? {};
    final invCount = ((metrics['invoice_count'] as Map?)?['value'] as num?)?.toInt() ?? 0;

    if (invCount == 0) {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: RuvexiTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: RuvexiTheme.goldAccent.withValues(alpha: 0.45)),
        ),
        child: const Row(
          children: [
            Icon(Icons.info_outline_rounded, color: RuvexiTheme.goldAccent, size: 18),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'No paid invoices recorded in this period yet. Showing verified zero-value metrics.',
                style: TextStyle(color: RuvexiTheme.textMuted, fontSize: 12),
              ),
            ),
          ],
        ),
      );
    }

    if (warnings.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: RuvexiTheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: RuvexiTheme.border),
      ),
      child: Text(
        warnings.first,
        style: const TextStyle(color: RuvexiTheme.textSecondary, fontSize: 11),
      ),
    );
  }

  Widget _buildMetricsGrid(Map<String, dynamic> data) {
    final metrics = (data['metrics'] as Map?) ?? {};
    final cards = [
      metrics['net_collected'],
      metrics['gross_paid_sales'],
      metrics['total_refunds'],
      metrics['invoice_count'],
      metrics['average_invoice_value'],
    ].whereType<Map>().toList();

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: cards.map((m) {
        final label = m['label']?.toString() ?? '';
        final unit = m['unit']?.toString() ?? 'INR';
        final val = (m['value'] as num?)?.toDouble() ?? 0.0;
        final pct = (m['change_percent'] as num?)?.toDouble();
        final available = m['available'] != false;
        final formattedVal = !available
            ? 'N/A'
            : unit == 'INR'
                ? _inr.format(val)
                : val.toInt().toString();

        return SizedBox(
          width: (MediaQuery.of(context).size.width - 42) / 2,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: RuvexiTheme.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: RuvexiTheme.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(color: RuvexiTheme.textMuted, fontSize: 12)),
                const SizedBox(height: 6),
                Text(
                  formattedVal,
                  style: const TextStyle(color: Color(0xFF36251D), fontSize: 20, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  pct == null ? 'No prior baseline' : '${pct >= 0 ? "+" : ""}${pct.toStringAsFixed(1)}% vs prior',
                  style: TextStyle(
                    color: pct == null
                        ? RuvexiTheme.textSecondary
                        : pct >= 0
                            ? RuvexiTheme.primaryAccent
                            : Colors.orangeAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildAISummaryCard(Map<String, dynamic> data) {
    final aiStatus = data['aiStatus']?.toString() ?? 'unavailable';
    final aiMessage = data['aiMessage']?.toString();
    final ai = data['aiInsights'] as Map?;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: RuvexiTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RuvexiTheme.primaryAccent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome_rounded, color: RuvexiTheme.primaryAccent, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'AI Executive Summary',
                  style: TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: RuvexiTheme.primaryAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'AI Advisory',
                  style: TextStyle(color: RuvexiTheme.primaryAccent, fontSize: 10, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (aiStatus != 'available' || ai == null)
            Text(
              aiMessage ??
                  (aiStatus == 'disabled'
                      ? 'AI insights are currently disabled in server configuration. Verified metrics remain active above.'
                      : aiStatus == 'timeout'
                          ? 'AI provider timed out. Verified deterministic metrics remain active above.'
                          : 'AI commentary is temporarily unavailable. Verified deterministic metrics remain active above.'),
              style: const TextStyle(color: RuvexiTheme.textMuted, fontSize: 13),
            )
          else ...[
            Text(
              ai['executive_summary']?.toString() ?? '',
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 12),
            ...((ai['observations'] as List?) ?? []).whereType<Map>().map((obs) {
              final sentiment = obs['sentiment']?.toString() ?? 'neutral';
              final icon = sentiment == 'positive'
                  ? Icons.trending_up_rounded
                  : sentiment == 'attention'
                      ? Icons.warning_amber_rounded
                      : Icons.insights_rounded;
              final col = sentiment == 'positive'
                  ? RuvexiTheme.primaryAccent
                  : sentiment == 'attention'
                      ? RuvexiTheme.goldAccent
                      : RuvexiTheme.textMuted;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 16, color: col),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        obs['text']?.toString() ?? '',
                        style: const TextStyle(color: RuvexiTheme.textMuted, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              );
            }),
            const Divider(color: RuvexiTheme.border, height: 20),
            const Text(
              'Recommended Actions',
              style: TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            ...((ai['recommendations'] as List?) ?? []).whereType<Map>().map((rec) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '• ${rec['action'] ?? ''}',
                        style: const TextStyle(color: Color(0xFF36251D), fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      if ((rec['rationale'] ?? '').toString().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(left: 10, top: 2),
                          child: Text(
                            rec['rationale'].toString(),
                            style: const TextStyle(color: RuvexiTheme.textSecondary, fontSize: 11),
                          ),
                        ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildTrendsSection(Map<String, dynamic> data) {
    final trends = ((data['dailyTrends'] as List?) ?? []).whereType<Map>().toList();
    final maxNet = trends.fold<double>(
      1.0,
      (prev, e) {
        final v = (e['net_collected'] as num?)?.toDouble() ?? 0.0;
        return v > prev ? v : prev;
      },
    );
    final displayTrends = trends.length > 10 ? trends.sublist(trends.length - 10) : trends;

    return _buildSectionCard(
      title: 'Daily Net Sales & Booking Trends',
      child: displayTrends.isEmpty
          ? const Text('No trend data for this period.', style: TextStyle(color: RuvexiTheme.textMuted, fontSize: 12))
          : Column(
              children: displayTrends.map((d) {
                final date = d['date']?.toString() ?? '';
                final net = (d['net_collected'] as num?)?.toDouble() ?? 0.0;
                final bookings = (d['booking_count'] as num?)?.toInt() ?? 0;
                final ratio = (net / maxNet).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 76,
                        child: Text(
                          date.length >= 10 ? date.substring(5) : date,
                          style: const TextStyle(color: RuvexiTheme.textSecondary, fontSize: 11),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 10,
                            backgroundColor: RuvexiTheme.surface,
                            color: RuvexiTheme.primaryAccent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 90,
                        child: Text(
                          '${_inr.format(net)} · ${bookings}b',
                          textAlign: TextAlign.right,
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 11, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
    );
  }

  Widget _buildServicesSection(Map<String, dynamic> data) {
    final sp = (data['servicePerformance'] as Map?) ?? {};
    final top = ((sp['top_services'] as List?) ?? []).whereType<Map>().toList();
    final declining = ((sp['declining_services'] as List?) ?? []).whereType<Map>().toList();

    return _buildSectionCard(
      title: 'Service Performance',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (top.isEmpty)
            const Text('No paid service sales in this period.', style: TextStyle(color: RuvexiTheme.textMuted, fontSize: 12))
          else
            ...top.take(5).map((s) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s['service_name']?.toString() ?? '',
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '${s['quantity_sold']} sold • ${_inr.format((s['sales_amount'] as num?)?.toDouble() ?? 0)}',
                        style: const TextStyle(color: RuvexiTheme.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                )),
          if (declining.isNotEmpty) ...[
            const Divider(color: RuvexiTheme.border, height: 18),
            const Text('Declining Activity', style: TextStyle(color: RuvexiTheme.goldAccent, fontSize: 12, fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            ...declining.take(3).map((s) => Text(
                  '• ${s['service_name']} (${s['change_percent'] ?? 0}% vs prior)',
                  style: const TextStyle(color: RuvexiTheme.textMuted, fontSize: 12),
                )),
          ],
        ],
      ),
    );
  }

  Widget _buildBranchesSection(Map<String, dynamic> data) {
    final bc = (data['branchComparisons'] as Map?) ?? {};
    final branches = ((bc['branches'] as List?) ?? []).whereType<Map>().toList();
    final isScoped = data['isBranchScopedManager'] == true;
    final canCompare = bc['comparison_available'] == true && !isScoped;

    return _buildSectionCard(
      title: isScoped ? 'Assigned Branch Performance' : 'Branch Comparisons',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (canCompare) ...[
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All Branches'),
                  selected: _selectedBranchId == null,
                  onSelected: (_) {
                    setState(() => _selectedBranchId = null);
                    _loadData(forceRefresh: false);
                  },
                ),
                ...branches.map((b) {
                  final bid = b['branch_id']?.toString() ?? '';
                  return ChoiceChip(
                    label: Text(b['branch_name']?.toString() ?? bid),
                    selected: _selectedBranchId == bid,
                    onSelected: (_) {
                      setState(() => _selectedBranchId = bid);
                      _loadData(forceRefresh: false);
                    },
                  );
                }),
              ],
            ),
            const SizedBox(height: 10),
          ],
          if (branches.isEmpty)
            const Text('No branch activity recorded.', style: TextStyle(color: RuvexiTheme.textMuted, fontSize: 12))
          else
            ...branches.map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          b['branch_name']?.toString() ?? '',
                          style: const TextStyle(color: Color(0xFF36251D), fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                      Text(
                        '${_inr.format((b['net_collected'] as num?)?.toDouble() ?? 0)} • ${b['booking_count']} bookings',
                        style: const TextStyle(color: RuvexiTheme.textMuted, fontSize: 12),
                      ),
                    ],
                  ),
                )),
        ],
      ),
    );
  }

  Widget _buildCustomerActivityCard(Map<String, dynamic> data) {
    final ct = (data['customerTrends'] as Map?) ?? {};
    return _buildSectionCard(
      title: 'Customer Activity Summary (Aggregated)',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _miniStat('New Customers', '${ct['new_customers'] ?? 0}'),
          _miniStat('Returning', '${ct['returning_customers'] ?? 0}'),
          _miniStat('Unique Visitors', '${ct['total_visiting_customers'] ?? 0}'),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String val) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(val, style: const TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.w800)),
        Text(label, style: const TextStyle(color: RuvexiTheme.textMuted, fontSize: 11)),
      ],
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: RuvexiTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: RuvexiTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: Color(0xFF36251D), fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';

/// S2-03 AI Customer Intelligence Screen.
///
/// Displays:
/// - Segment overview cards (total / loyal / high-value / at-risk / inactive)
/// - Segment breakdown chips
/// - Retention at-risk and inactive lists
/// - Popular services
/// - AI-generated executive summary and recommendations (graceful fallback)
///
/// Access: Salon owner / manager only (canSwitchRoles == true).
/// Privacy: No PII displayed from AI fields.

typedef CustomerDataLoader = Future<Map<String, dynamic>> Function({
  String? periodStart,
  String? periodEnd,
  String? branchId,
  bool forceRefresh,
});

class CustomerIntelligenceScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final CustomerDataLoader? testLoader;

  const CustomerIntelligenceScreen({
    super.key,
    required this.appState,
    this.testLoader,
  });

  @override
  State<CustomerIntelligenceScreen> createState() =>
      _CustomerIntelligenceScreenState();
}

class _CustomerIntelligenceScreenState
    extends State<CustomerIntelligenceScreen> {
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
    if (forceRefresh) {
      setState(() => _isRefreshing = true);
    } else {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _errorStatusCode = null;
      });
    }

    try {
      final Map<String, dynamic> result;
      if (widget.testLoader != null) {
        result = await widget.testLoader!(
          branchId: (widget.appState.activeBranch?.id.isNotEmpty == true)
              ? widget.appState.activeBranch!.id
              : (widget.appState.userBranchId.isNotEmpty ? widget.appState.userBranchId : null),
          forceRefresh: forceRefresh,
        );
      } else {
        result = await widget.appState.api.generateCustomerIntelligence(
          branchId: (widget.appState.activeBranch?.id.isNotEmpty == true)
              ? widget.appState.activeBranch!.id
              : (widget.appState.userBranchId.isNotEmpty ? widget.appState.userBranchId : null),
          forceRefresh: forceRefresh,
        );
      }
      if (mounted) {
        setState(() {
          _payload = result;
          _isLoading = false;
          _isRefreshing = false;
          _errorMessage = null;
        });
      }
    } on RuvexiApiException catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.message;
          _errorStatusCode = e.statusCode;
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load customer intelligence. Please retry.';
          _isLoading = false;
          _isRefreshing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: RuvexiTheme.background,
      appBar: AppBar(
        title: const Text('Customer Intelligence'),
        actions: [
          if (_payload != null && !_isRefreshing)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Refresh',
              onPressed: () => _loadData(forceRefresh: true),
            ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (!widget.appState.canSwitchRoles) {
      return _buildAccessDenied();
    }
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return _buildError();
    }
    if (_payload == null) {
      return const Center(child: Text('No data available.'));
    }
    return RefreshIndicator(
      onRefresh: () => _loadData(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isRefreshing) const LinearProgressIndicator(),
          _buildOverviewCards(),
          const SizedBox(height: 16),
          _buildSegmentChips(),
          const SizedBox(height: 16),
          _buildRetentionSection(),
          const SizedBox(height: 16),
          _buildPopularServices(),
          const SizedBox(height: 16),
          _buildAISection(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  // ── Overview cards ────────────────────────────────────────────────────────

  Widget _buildOverviewCards() {
    final overview = (_payload!['overview'] as Map<String, dynamic>?) ?? {};
    final total = overview['total_customers'] as int? ?? 0;
    final withVisits = overview['total_with_paid_invoices'] as int? ?? 0;
    final newInPeriod = overview['new_customers_period'] as int? ?? 0;
    final returning = overview['returning_customers_period'] as int? ?? 0;

    final segments = (overview['segments'] as List<dynamic>?) ?? [];
    int segCount(String name) {
      for (final item in segments) {
        if (item is Map && item['segment'] == name) {
          return (item['count'] as int?) ?? 0;
        }
      }
      return 0;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Customer Overview'),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _statCard('Total', '$total', Icons.people, Colors.blueGrey)),
          const SizedBox(width: 8),
          Expanded(child: _statCard('With Visits', '$withVisits', Icons.how_to_reg, Colors.teal)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _statCard('New (Period)', '$newInPeriod', Icons.person_add, Colors.green)),
          const SizedBox(width: 8),
          Expanded(child: _statCard('Returning', '$returning', Icons.repeat, Colors.indigo)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _statCard('At Risk', '${segCount('at_risk')}', Icons.warning_amber, Colors.orange)),
          const SizedBox(width: 8),
          Expanded(child: _statCard('Inactive', '${segCount('inactive')}', Icons.person_off, Colors.red)),
        ]),
      ],
    );
  }

  Widget _statCard(String label, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(width: 10),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
              Text(value,
                  style: const TextStyle(
                      fontSize: 20, fontWeight: FontWeight.bold)),
            ]),
          ),
        ]),
      ),
    );
  }

  // ── Segment chips ─────────────────────────────────────────────────────────

  Widget _buildSegmentChips() {
    final overview = (_payload!['overview'] as Map<String, dynamic>?) ?? {};
    final segments = (overview['segments'] as List<dynamic>?) ?? [];
    if (segments.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Segment Breakdown'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: segments
              .where((s) => ((s as Map)['count'] as int? ?? 0) > 0)
              .map((s) {
            final m = s as Map<String, dynamic>;
            final seg = m['segment'] as String? ?? '';
            final count = m['count'] as int? ?? 0;
            final pct = (m['percentage'] as num?)?.toStringAsFixed(1) ?? '0';
            return Chip(
              label: Text('$seg  $count ($pct%)'),
              backgroundColor: _segmentColor(seg).withValues(alpha: 0.15),
              labelStyle: TextStyle(
                  color: _segmentColor(seg), fontWeight: FontWeight.w600),
            );
          }).toList(),
        ),
      ],
    );
  }

  Color _segmentColor(String seg) {
    switch (seg) {
      case 'loyal':
        return Colors.purple;
      case 'high_value':
        return Colors.amber.shade800;
      case 'regular':
        return Colors.teal;
      case 'new':
        return Colors.green;
      case 'at_risk':
        return Colors.orange;
      case 'inactive':
        return Colors.red;
      case 'recovered':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  // ── Retention section ─────────────────────────────────────────────────────

  Widget _buildRetentionSection() {
    final retention = (_payload!['retention'] as Map<String, dynamic>?) ?? {};
    final atRisk = (retention['at_risk'] as List<dynamic>?) ?? [];
    final inactive = (retention['inactive'] as List<dynamic>?) ?? [];
    if (atRisk.isEmpty && inactive.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Retention Alert'),
        if (atRisk.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text('At Risk (${atRisk.length})',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: Colors.orange)),
          const SizedBox(height: 4),
          ...atRisk.take(5).map((r) => _retentionRow(r as Map, Colors.orange)),
        ],
        if (inactive.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text('Inactive (${inactive.length})',
              style: const TextStyle(
                  fontWeight: FontWeight.w600, color: Colors.red)),
          const SizedBox(height: 4),
          ...inactive.take(5).map((r) => _retentionRow(r as Map, Colors.red)),
        ],
      ],
    );
  }

  Widget _retentionRow(Map r, Color color) {
    final recency = r['recency_days'] as int? ?? 0;
    final visits = r['paid_visit_count'] as int? ?? 0;
    final net = (r['net_collected'] as num?)?.toDouble() ?? 0.0;
    final services = (r['top_services'] as List<dynamic>?)?.take(2).join(', ') ?? '';
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 3),
      child: ListTile(
        dense: true,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(Icons.person, color: color, size: 18),
        ),
        title: Text('Last visit: $recency days ago',
            style: TextStyle(fontWeight: FontWeight.w600, color: color)),
        subtitle: Text(
            '$visits visits · ${_inr.format(net)} net${services.isNotEmpty ? ' · $services' : ''}',
            style: const TextStyle(fontSize: 12)),
      ),
    );
  }

  // ── Popular services ──────────────────────────────────────────────────────

  Widget _buildPopularServices() {
    final services = (_payload!['popularServices'] as List<dynamic>?) ?? [];
    if (services.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Popular Services'),
        const SizedBox(height: 8),
        ...services.take(8).map((s) {
          final m = s as Map<String, dynamic>;
          final name = m['service_name'] as String? ?? '';
          final booked = m['times_booked'] as int? ?? 0;
          final unique = m['unique_customers'] as int? ?? 0;
          final revenue = (m['gross_revenue'] as num?)?.toDouble() ?? 0.0;
          return ListTile(
            dense: true,
            title: Text(name,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
                '$booked bookings · $unique customers · ${_inr.format(revenue)}',
                style: const TextStyle(fontSize: 12)),
            leading: const Icon(Icons.spa, color: Colors.teal, size: 20),
          );
        }),
      ],
    );
  }

  // ── AI insights ────────────────────────────────────────────────────────────

  Widget _buildAISection() {
    final aiInsights =
        (_payload!['aiInsights'] as Map<String, dynamic>?);
    final aiAvailable = (_payload!['aiAvailable'] as bool?) ?? false;
    final aiError = _payload!['aiError'] as String?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('AI Customer Insights'),
        const SizedBox(height: 8),
        if (!aiAvailable && aiError != null)
          _aiUnavailableBanner(aiError)
        else if (aiInsights != null)
          _buildAIInsightsCard(aiInsights),
      ],
    );
  }

  Widget _aiUnavailableBanner(String error) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.orange.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Row(children: [
        const Icon(Icons.info_outline, color: Colors.orange),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            'AI insights temporarily unavailable. Deterministic metrics above are always live.',
            style: TextStyle(color: Colors.orange.shade700, fontSize: 13),
          ),
        ),
      ]),
    );
  }

  Widget _buildAIInsightsCard(Map<String, dynamic> ai) {
    final summary = ai['executive_summary'] as String? ?? '';
    final retention = ai['retention_insight'] as String? ?? '';
    final recommendations =
        (ai['recommendations'] as List<dynamic>?) ?? [];
    final disclaimer = ai['disclaimer'] as String? ?? '';

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.auto_awesome, color: Colors.purple, size: 20),
            const SizedBox(width: 8),
            const Text('AI Summary',
                style:
                    TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          ]),
          const SizedBox(height: 10),
          Text(summary, style: const TextStyle(fontSize: 14, height: 1.5)),
          if (retention.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Retention Insight',
                style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.orange.shade700)),
            const SizedBox(height: 4),
            Text(retention,
                style: const TextStyle(fontSize: 13, height: 1.4)),
          ],
          if (recommendations.isNotEmpty) ...[
            const SizedBox(height: 14),
            const Text('Recommendations',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            const SizedBox(height: 6),
            ...recommendations.take(4).map((r) {
              final rm = r as Map<String, dynamic>;
              final action = rm['action'] as String? ?? '';
              final rationale = rm['rationale'] as String? ?? '';
              final priority = rm['priority'] as String? ?? 'medium';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Icon(_priorityIcon(priority),
                      size: 16, color: _priorityColor(priority)),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(action,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13)),
                          Text(rationale,
                              style: const TextStyle(
                                  fontSize: 12, color: Colors.grey)),
                        ]),
                  ),
                ]),
              );
            }),
          ],
          if (disclaimer.isNotEmpty) ...[
            const Divider(height: 20),
            Text(disclaimer,
                style:
                    const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ]),
      ),
    );
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  Widget _sectionTitle(String title) => Text(
        title,
        style: const TextStyle(
            fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 0.3),
      );

  IconData _priorityIcon(String p) {
    switch (p) {
      case 'high':
        return Icons.priority_high;
      case 'low':
        return Icons.arrow_downward;
      default:
        return Icons.radio_button_checked;
    }
  }

  Color _priorityColor(String p) {
    switch (p) {
      case 'high':
        return Colors.red;
      case 'low':
        return Colors.green;
      default:
        return Colors.orange;
    }
  }

  Widget _buildAccessDenied() => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.lock_outline, size: 56, color: Colors.grey),
          const SizedBox(height: 12),
          const Text('Customer Intelligence',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          const Text(
            'Available to salon owners and managers only.',
            style: TextStyle(color: Colors.grey),
            textAlign: TextAlign.center,
          ),
        ]),
      );

  Widget _buildError() => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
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
                  ? 'Access Denied'
                  : 'Failed to load data',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(_errorMessage ?? 'Unknown error',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 20),
            if (_errorStatusCode != 403)
              ElevatedButton.icon(
                onPressed: () => _loadData(forceRefresh: false),
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
          ]),
        ),
      );
}

import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';

typedef AppointmentDataLoader = Future<Map<String, dynamic>> Function({
  required String period,
  String? startDate,
  String? endDate,
  String? branchId,
  int horizonDays,
  bool forceRefresh,
});

/// S2-04 AI Appointment Intelligence Screen.
///
/// Owner/Manager only (`appState.canSwitchRoles == true`).
/// Displays deterministic appointment overview, peak-hour & weekday patterns,
/// cancellation & confirmed no-show intelligence (separating unknown outcomes),
/// deterministic demand forecast (7d / 14d / 30d) with sufficiency indicator,
/// chair-window capacity & limitations, and AI scheduling recommendations.
class AppointmentIntelligenceScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final AppointmentDataLoader? testLoader;

  const AppointmentIntelligenceScreen({
    super.key,
    required this.appState,
    this.testLoader,
  });

  @override
  State<AppointmentIntelligenceScreen> createState() =>
      _AppointmentIntelligenceScreenState();
}

class _AppointmentIntelligenceScreenState
    extends State<AppointmentIntelligenceScreen> {
  static const List<Map<String, String>> _periodOptions = [
    {'id': 'today', 'label': 'Today'},
    {'id': 'this_week', 'label': 'This Week'},
    {'id': 'this_month', 'label': 'This Month'},
    {'id': 'last_month', 'label': 'Last Month'},
  ];

  String _selectedPeriod = 'this_month';
  int _selectedHorizon = 7;
  String? _selectedBranchId;

  bool _isLoading = true;
  bool _isRefreshing = false;
  String? _errorMessage;
  int? _errorStatusCode;
  Map<String, dynamic>? _payload;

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
          branchId: _selectedBranchId,
          horizonDays: _selectedHorizon,
          forceRefresh: forceRefresh,
        );
      } else {
        result = await widget.appState.api.generateAppointmentIntelligence(
          period: _selectedPeriod,
          branchId: _selectedBranchId,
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
            'Unable to load appointment intelligence. Check your network connection.';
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
        appBar: AppBar(title: const Text('Appointment Intelligence')),
        body: _buildAccessDenied(),
      );
    }

    return Scaffold(
      backgroundColor: RuvexiTheme.background,
      appBar: AppBar(
        title: const Text('Appointment Intelligence'),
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
      return const Center(child: Text('No appointment data available.'));
    }

    return RefreshIndicator(
      onRefresh: () => _loadData(forceRefresh: true),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_isRefreshing) const LinearProgressIndicator(),
          _buildPeriodSelector(),
          const SizedBox(height: 14),
          _buildOverviewSection(),
          const SizedBox(height: 16),
          _buildPeakHourSection(),
          const SizedBox(height: 16),
          _buildCancellationAndNoShowSection(),
          const SizedBox(height: 16),
          _buildForecastSection(),
          const SizedBox(height: 16),
          _buildCapacitySection(),
          const SizedBox(height: 16),
          _buildBranchAndServiceSection(),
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
    final scheduled = ov['active_scheduled_demand'] as int? ?? 0;
    final created = ov['total_created_in_period'] as int? ?? 0;
    final completed = ov['completed_count'] as int? ?? 0;
    final pending = ov['pending_count'] as int? ?? 0;
    final cancelled = ov['cancelled_count'] as int? ?? 0;
    final noShows = ov['confirmed_no_show_count'] as int? ?? 0;
    final rescheduled = ov['rescheduled_count'] as int? ?? 0;
    final futureBooked = ov['future_booked_count'] as int? ?? 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle('Appointment Overview'),
        const SizedBox(height: 8),
        if (scheduled == 0 && cancelled == 0 && created == 0)
          _infoBanner('No appointment history found in this period.'),
        Row(children: [
          Expanded(
              child: _statCard(
                  'Scheduled', '$scheduled', Icons.event, Colors.teal)),
          const SizedBox(width: 8),
          Expanded(
              child: _statCard('Created', '$created',
                  Icons.add_circle_outline, Colors.blue)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _statCard(
                  'Completed', '$completed', Icons.check_circle, Colors.green)),
          const SizedBox(width: 8),
          Expanded(
              child: _statCard(
                  'Pending', '$pending', Icons.schedule, Colors.amber.shade700)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _statCard(
                  'Cancelled', '$cancelled', Icons.cancel, Colors.orange)),
          const SizedBox(width: 8),
          Expanded(
              child: _statCard('No-Shows', '$noShows',
                  Icons.person_off_outlined, Colors.red)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
              child: _statCard('Rescheduled', '$rescheduled',
                  Icons.update, Colors.purple)),
          const SizedBox(width: 8),
          Expanded(
              child: _statCard('Future Booked', '$futureBooked',
                  Icons.upcoming, Colors.indigo)),
        ]),
      ],
    );
  }

  Widget _buildPeakHourSection() {
    final peaks = (_payload!['peakHours'] as List<dynamic>?) ?? [];
    final lows = (_payload!['lowDemandHours'] as List<dynamic>?) ?? [];
    final weekdays = (_payload!['weekdayDemand'] as List<dynamic>?) ?? [];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Peak-Hour & Weekday Demand'),
            const SizedBox(height: 8),
            Text(
              'Peak Hours: ${peaks.isNotEmpty ? peaks.join(', ') : 'None recorded'}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Low-Demand Windows: ${lows.isNotEmpty ? lows.take(4).join(', ') : 'None'}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            if (weekdays.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: weekdays.map((w) {
                  final m = w as Map<String, dynamic>;
                  final name = (m['weekday_name'] as String? ?? '').substring(0, 3);
                  final cnt = m['scheduled_count'] as int? ?? 0;
                  return Chip(
                    label: Text('$name: $cnt'),
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCancellationAndNoShowSection() {
    final ov = (_payload!['overview'] as Map<String, dynamic>?) ?? {};
    final cancelRate = ov['cancellation_rate_percent'];
    final noShowRate = ov['no_show_rate_percent'];
    final unknownOutcomes = ov['unknown_outcome_count'] as int? ?? 0;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Cancellation & No-Show Intelligence'),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Cancellation Rate: ${cancelRate != null ? '$cancelRate%' : 'N/A'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                Expanded(
                  child: Text(
                    'Confirmed No-Show: ${noShowRate != null ? '$noShowRate%' : 'N/A'}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            if (unknownOutcomes > 0) ...[
              const SizedBox(height: 6),
              Text(
                '$unknownOutcomes past appointment(s) have unrecorded outcomes (not classified as no-shows).',
                style: const TextStyle(fontSize: 12, color: Colors.orange),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildForecastSection() {
    final forecast = (_payload!['forecast'] as Map<String, dynamic>?) ?? {};
    final sufficient = forecast['sufficient_data'] as bool? ?? false;
    final predictedTotal = forecast['predicted_total_appointments'];
    final methodId = forecast['method_id'] as String? ?? 'statistical_baseline';
    final backtest = (forecast['backtest'] as Map<String, dynamic>?) ?? {};
    final limitations = (forecast['limitations'] as List<dynamic>?) ?? [];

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
                _sectionTitle('Demand Forecast (Estimate)'),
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
            if (!sufficient)
              _infoBanner(
                limitations.isNotEmpty
                    ? limitations.first.toString()
                    : 'Insufficient historical appointment data for forecast.',
              )
            else ...[
              Text(
                'Predicted Next $_selectedHorizon Days: ${predictedTotal ?? 0} appointments',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Method: $methodId',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              if (backtest['executed'] == true) ...[
                const SizedBox(height: 4),
                Text(
                  'Backtest MAE: ${backtest['mae']} · WAPE: ${backtest['wape_percent'] ?? 'N/A'}%',
                  style: const TextStyle(fontSize: 12, color: Colors.teal),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCapacitySection() {
    final cap = (_payload!['capacity'] as Map<String, dynamic>?) ?? {};
    final chairs = cap['configured_chairs'] as int? ?? 0;
    final bookedHrs = cap['booked_appointment_hours'] ?? 0;
    final utilPct = cap['chair_utilization_percent'];
    final conflicts = cap['staff_overlap_conflicts'] as int? ?? 0;
    final limitations = (cap['limitations'] as List<dynamic>?) ?? [];

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Capacity & Booking Gaps'),
            const SizedBox(height: 8),
            Text(
              'Chairs: $chairs · Booked Hours: $bookedHrs · Chair Utilization: ${utilPct != null ? '$utilPct%' : 'Unavailable'}',
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            if (conflicts > 0)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '$conflicts staff overlap conflict(s) detected.',
                  style: const TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
            if (limitations.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                limitations.first.toString(),
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBranchAndServiceSection() {
    final services = (_payload!['serviceTrends'] as List<dynamic>?) ?? [];
    if (services.isEmpty) return const SizedBox.shrink();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionTitle('Service Booking Trends'),
            const SizedBox(height: 8),
            ...services.take(5).map((s) {
              final m = s as Map<String, dynamic>;
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.content_cut, size: 18, color: Colors.teal),
                title: Text(m['service_name'] as String? ?? ''),
                subtitle: Text(
                    'Booked: ${m['scheduled_count']} · Completed: ${m['completed_count']} · Cancelled: ${m['cancelled_count']}'),
              );
            }),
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
        _sectionTitle('AI Scheduling Recommendations'),
        const SizedBox(height: 8),
        if (!aiAvailable || aiInsights == null)
          _infoBanner(
            'AI recommendations temporarily unavailable. Deterministic metrics and forecasts above are live.',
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
                          fontSize: 18, fontWeight: FontWeight.bold)),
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
              'Appointment Intelligence is restricted to salon owners and managers.',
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

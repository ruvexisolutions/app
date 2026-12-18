import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

/// S2-08 Owner/Manager-only AI Automated Marketing Campaigns Dashboard.
class MarketingCampaignDashboardScreen extends StatefulWidget {
  final RuvexiAppState? appState;
  final Future<Map<String, dynamic>> Function({String? branchId})? fetchOverviewOverride;
  final Future<Map<String, dynamic>> Function({String? branchId})? fetchCampaignsOverride;
  final Future<Map<String, dynamic>> Function(Map<String, dynamic> body)? createCampaignOverride;
  final Future<Map<String, dynamic>> Function(String id)? previewAudienceOverride;
  final Future<Map<String, dynamic>> Function(String id)? generateContentOverride;
  final Future<Map<String, dynamic>> Function(String id)? approveOverride;
  final Future<Map<String, dynamic>> Function(String id, {bool executeNow})? scheduleOverride;
  final Future<Map<String, dynamic>> Function(String id)? pauseOverride;
  final Future<Map<String, dynamic>> Function(String id)? cancelOverride;
  final Future<Map<String, dynamic>> Function(String id)? analyticsOverride;

  const MarketingCampaignDashboardScreen({
    super.key,
    this.appState,
    this.fetchOverviewOverride,
    this.fetchCampaignsOverride,
    this.createCampaignOverride,
    this.previewAudienceOverride,
    this.generateContentOverride,
    this.approveOverride,
    this.scheduleOverride,
    this.pauseOverride,
    this.cancelOverride,
    this.analyticsOverride,
  });

  @override
  State<MarketingCampaignDashboardScreen> createState() => _MarketingCampaignDashboardScreenState();
}

class _MarketingCampaignDashboardScreenState extends State<MarketingCampaignDashboardScreen> {
  final RuvexiApiClient _api = RuvexiApiClient();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _objectiveController = TextEditingController();

  bool _loading = true;
  String? _error;
  Map<String, dynamic> _overview = {};
  List<Map<String, dynamic>> _campaigns = [];
  Map<String, dynamic>? _selectedCampaign;
  Map<String, dynamic>? _audienceSummary;
  Map<String, dynamic>? _analytics;
  bool _busy = false;

  bool get _isOwnerOrManager {
    final role = widget.appState?.backendRole ?? 'OWNER';
    return const {'OWNER', 'SALON_MANAGER', 'MANAGER', 'ADMIN', 'MASTER_ADMIN'}.contains(role);
  }

  @override
  void initState() {
    super.initState();
    if (_isOwnerOrManager) {
      _loadDashboard();
    } else {
      _loading = false;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _objectiveController.dispose();
    super.dispose();
  }

  String? get _branchId {
    final activeId = widget.appState?.activeBranch?.id ?? '';
    if (activeId.isNotEmpty) return activeId;
    final raw = widget.appState?.userBranchId ?? '';
    return raw.isNotEmpty ? raw : null;
  }

  Future<void> _loadDashboard() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final ov = widget.fetchOverviewOverride != null
          ? await widget.fetchOverviewOverride!(branchId: _branchId)
          : await _api.fetchMarketingOverview(branchId: _branchId);
      final cmps = widget.fetchCampaignsOverride != null
          ? await widget.fetchCampaignsOverride!(branchId: _branchId)
          : await _api.fetchMarketingCampaigns(branchId: _branchId);
      final list = ((cmps['campaigns'] as List?) ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      setState(() {
        _overview = ov;
        _campaigns = list;
        _loading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Unable to load marketing campaigns.';
        _loading = false;
      });
    }
  }

  Future<void> _createCampaign() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    setState(() => _busy = true);
    try {
      final body = <String, dynamic>{
        'name': name,
        'category': 'reengagement',
        'objective': _objectiveController.text.trim(),
        if (_branchId != null) 'branchId': _branchId,
      };
      final created = widget.createCampaignOverride != null
          ? await widget.createCampaignOverride!(body)
          : await _api.createMarketingCampaign(body);
      _nameController.clear();
      _objectiveController.clear();
      setState(() {
        _selectedCampaign = created;
        _audienceSummary = null;
        _analytics = null;
        _busy = false;
      });
      await _loadDashboard();
    } catch (_) {
      setState(() {
        _error = 'Failed to create campaign.';
        _busy = false;
      });
    }
  }

  Future<void> _runAction(Future<void> Function() fn) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await fn();
    } catch (_) {
      setState(() => _error = 'Campaign action failed.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isOwnerOrManager) {
      return Scaffold(
        backgroundColor: const Color(0xFFF5ECE0),
        appBar: AppBar(backgroundColor: const Color(0xFFF5ECE0), title: const Text('AI Marketing')),
        body: const Center(
          child: Text('Access restricted to salon owners and authorized managers.', style: TextStyle(color: Colors.redAccent)),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5ECE0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5ECE0),
        title: const Text('AI Marketing Campaigns', style: TextStyle(color: Color(0xFF36251D), fontSize: 17)),
        iconTheme: const IconThemeData(color: Color(0xFF36251D)),
        actions: [
          if (_selectedCampaign != null)
            TextButton(
              onPressed: () => setState(() {
                _selectedCampaign = null;
                _audienceSummary = null;
                _analytics = null;
              }),
              child: const Text('All Campaigns', style: TextStyle(color: Color(0xFF36251D))),
            ),
          IconButton(icon: const Icon(Icons.refresh, color: Color(0xFF756257)), onPressed: _loadDashboard),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFF36251D)))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: Colors.redAccent)),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _loadDashboard, child: const Text('Retry')),
                    ],
                  ),
                )
              : _selectedCampaign != null
                  ? _buildCampaignDetail()
                  : _buildDashboardList(),
    );
  }

  Widget _buildDashboardList() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFE8D8C4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Color(0xFF9A8678)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statChip('Created', '${_overview['campaignsCreated'] ?? _campaigns.length}'),
              _statChip('Scheduled', '${_overview['campaignsScheduled'] ?? 0}'),
              _statChip('Completed', '${_overview['campaignsCompleted'] ?? 0}'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFE8D8C4),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Color(0xFF9A8678)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('New AI Campaign', style: TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextField(
                controller: _nameController,
                style: const TextStyle(color: Color(0xFF36251D)),
                decoration: const InputDecoration(
                  hintText: 'Campaign name (e.g. 60-Day Winback)',
                  hintStyle: TextStyle(color: Color(0xFF9A8678)),
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _objectiveController,
                style: const TextStyle(color: Color(0xFF36251D)),
                decoration: const InputDecoration(
                  hintText: 'Goal (e.g. Customers inactive for 60 days)',
                  hintStyle: TextStyle(color: Color(0xFF9A8678)),
                ),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                onPressed: _busy ? null : _createCampaign,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D), foregroundColor: const Color(0xFFF5ECE0)),
                child: const Text('Create Draft'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (_campaigns.isEmpty)
          const Center(child: Text('No marketing campaigns yet.', style: TextStyle(color: Color(0xFF756257))))
        else
          ..._campaigns.map((c) => Card(
                color: const Color(0xFFE8D8C4),
                child: ListTile(
                  title: Text((c['name'] ?? '').toString(), style: const TextStyle(color: Color(0xFF36251D))),
                  subtitle: Text('${c['category']} • ${c['status']}', style: const TextStyle(color: Color(0xFF756257), fontSize: 12)),
                  trailing: const Icon(Icons.chevron_right, color: Color(0xFF9A8678)),
                  onTap: () => setState(() => _selectedCampaign = c),
                ),
              )),
      ],
    );
  }

  Widget _statChip(String label, String val) {
    return Column(
      children: [
        Text(val, style: const TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Color(0xFF756257), fontSize: 11)),
      ],
    );
  }

  Widget _buildCampaignDetail() {
    final c = _selectedCampaign!;
    final cid = c['id'].toString();
    final status = (c['status'] ?? 'DRAFT').toString();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text((c['name'] ?? '').toString(), style: const TextStyle(color: Color(0xFF36251D), fontSize: 18, fontWeight: FontWeight.bold)),
        Text('Status: $status • Version: ${c['version'] ?? 1}', style: const TextStyle(color: Color(0xFF36251D), fontSize: 12)),
        const SizedBox(height: 12),
        if ((c['messageBody'] ?? '').toString().isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFEFE2D1), borderRadius: BorderRadius.circular(10)),
            child: Text((c['messageBody'] ?? '').toString(), style: const TextStyle(color: Color(0xFF36251D))),
          ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () => _runAction(() async {
                        final res = widget.previewAudienceOverride != null
                            ? await widget.previewAudienceOverride!(cid)
                            : await _api.previewCampaignAudience(cid);
                        setState(() => _audienceSummary = Map<String, dynamic>.from(res['summary'] as Map));
                      }),
              child: const Text('Preview Audience'),
            ),
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () => _runAction(() async {
                        final res = widget.generateContentOverride != null
                            ? await widget.generateContentOverride!(cid)
                            : await _api.generateCampaignContent(cid);
                        setState(() => _selectedCampaign = Map<String, dynamic>.from(res['campaign'] as Map));
                      }),
              child: const Text('Generate AI Copy'),
            ),
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () => _runAction(() async {
                        final res = widget.approveOverride != null
                            ? await widget.approveOverride!(cid)
                            : await _api.approveMarketingCampaign(cid);
                        setState(() => _selectedCampaign = res);
                      }),
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF36251D), foregroundColor: const Color(0xFFF5ECE0)),
              child: const Text('Approve Campaign'),
            ),
            if (status == 'APPROVED')
              ElevatedButton(
                onPressed: _busy
                    ? null
                    : () => _runAction(() async {
                          final res = widget.scheduleOverride != null
                              ? await widget.scheduleOverride!(cid, executeNow: true)
                              : await _api.scheduleOrRunMarketingCampaign(cid, executeNow: true);
                          if (res['campaign'] is Map) {
                            setState(() => _selectedCampaign = Map<String, dynamic>.from(res['campaign'] as Map));
                          }
                        }),
                child: const Text('Send Now'),
              ),
            if (status == 'SCHEDULED' || status == 'SENDING')
              ElevatedButton(
                onPressed: _busy
                    ? null
                    : () => _runAction(() async {
                          final res = widget.pauseOverride != null
                              ? await widget.pauseOverride!(cid)
                              : await _api.pauseMarketingCampaign(cid);
                          setState(() => _selectedCampaign = res);
                        }),
                child: const Text('Pause'),
              ),
            ElevatedButton(
              onPressed: _busy
                  ? null
                  : () => _runAction(() async {
                        final res = widget.analyticsOverride != null
                            ? await widget.analyticsOverride!(cid)
                            : await _api.fetchMarketingCampaignAnalytics(cid);
                        setState(() => _analytics = res);
                      }),
              child: const Text('View Analytics'),
            ),
          ],
        ),
        if (_audienceSummary != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFE8D8C4), borderRadius: BorderRadius.circular(10)),
            child: Text(
              'Audience Preview: Eligible ${_audienceSummary!['eligibleCount'] ?? 0} / Matching ${_audienceSummary!['totalMatching'] ?? 0} (Suppressed: ${_audienceSummary!['suppressedCount'] ?? 0})',
              style: const TextStyle(color: Color(0xFF36251D)),
            ),
          ),
        ],
        if (_analytics != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFE8D8C4), borderRadius: BorderRadius.circular(10)),
            child: Text(
              'Analytics: Accepted ${_analytics!['acceptedByProvider'] ?? 0}, Delivered ${_analytics!['delivered'] ?? 0}, Failed ${_analytics!['failed'] ?? 0}',
              style: const TextStyle(color: Color(0xFF36251D)),
            ),
          ),
        ],
      ],
    );
  }
}

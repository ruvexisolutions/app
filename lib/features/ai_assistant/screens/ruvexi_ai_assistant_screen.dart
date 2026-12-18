import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';

typedef AssistantCapabilitiesLoader = Future<Map<String, dynamic>> Function({
  String? branchId,
});

typedef AssistantChatSender = Future<Map<String, dynamic>> Function({
  required String message,
  String? conversationId,
  String? branchId,
});

class _ChatTurn {
  final String role; // 'user' | 'assistant' | 'error'
  final String text;
  final List<dynamic> facts;
  final List<dynamic> observations;
  final List<dynamic> recommendations;
  final List<dynamic> limitations;
  final List<dynamic> usedTools;
  final String? aiStatus;
  final String? retryMessage;

  _ChatTurn({
    required this.role,
    required this.text,
    this.facts = const [],
    this.observations = const [],
    this.recommendations = const [],
    this.limitations = const [],
    this.usedTools = const [],
    this.aiStatus,
    this.retryMessage,
  });
}

/// S2-06 RUVEXI AI Assistant Screen.
///
/// Owner/Manager only (`appState.canSwitchRoles == true`).
/// Renders suggested questions, multi-turn conversational chat,
/// verified facts badges, forecasts (explicitly labeled as estimates),
/// recommendations with supporting metric IDs, and error/retry states.
class RuvexiAIAssistantScreen extends StatefulWidget {
  final RuvexiAppState appState;
  final AssistantCapabilitiesLoader? testCapabilitiesLoader;
  final AssistantChatSender? testChatSender;

  const RuvexiAIAssistantScreen({
    super.key,
    required this.appState,
    this.testCapabilitiesLoader,
    this.testChatSender,
  });

  @override
  State<RuvexiAIAssistantScreen> createState() =>
      _RuvexiAIAssistantScreenState();
}

class _RuvexiAIAssistantScreenState extends State<RuvexiAIAssistantScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _loadingCaps = true;
  bool _sending = false;
  bool _aiEnabled = true;
  String? _conversationId;
  List<String> _suggestedQuestions = const [];
  final List<_ChatTurn> _turns = [];

  @override
  void initState() {
    super.initState();
    if (!widget.appState.canSwitchRoles) {
      _loadingCaps = false;
      return;
    }
    _loadCapabilities();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  String? get _branchId {
    final activeId = widget.appState.activeBranch?.id ?? '';
    if (activeId.isNotEmpty) return activeId;
    return widget.appState.userBranchId.isNotEmpty
        ? widget.appState.userBranchId
        : null;
  }

  Future<void> _loadCapabilities() async {
    try {
      final res = widget.testCapabilitiesLoader != null
          ? await widget.testCapabilitiesLoader!(branchId: _branchId)
          : await widget.appState.api
              .fetchAssistantCapabilities(branchId: _branchId);
      if (!mounted) return;
      setState(() {
        _aiEnabled = (res['aiEnabled'] as bool?) ?? true;
        _suggestedQuestions =
            ((res['suggestedQuestions'] as List<dynamic>?) ?? [])
                .map((e) => e.toString())
                .toList();
        _loadingCaps = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadingCaps = false;
        _suggestedQuestions = const [
          'How is my salon performing this month?',
          'Which customer segments need retention attention?',
          'What is the appointment forecast for next week?',
          'Which salon products are low on stock?',
        ];
      });
    }
  }

  Future<void> _sendMessage(String text) async {
    final clean = text.trim();
    if (clean.isEmpty || _sending) return;

    setState(() {
      _sending = true;
      _turns.add(_ChatTurn(role: 'user', text: clean));
      _controller.clear();
    });
    _scrollToBottom();

    try {
      final res = widget.testChatSender != null
          ? await widget.testChatSender!(
              message: clean,
              conversationId: _conversationId,
              branchId: _branchId,
            )
          : await widget.appState.api.sendAssistantChatMessage(
              message: clean,
              conversationId: _conversationId,
              branchId: _branchId,
            );
      if (!mounted) return;
      setState(() {
        _conversationId = res['conversationId'] as String?;
        _turns.add(
          _ChatTurn(
            role: 'assistant',
            text: res['answer'] as String? ?? '',
            facts: (res['facts'] as List<dynamic>?) ?? const [],
            observations: (res['observations'] as List<dynamic>?) ?? const [],
            recommendations:
                (res['recommendations'] as List<dynamic>?) ?? const [],
            limitations: (res['limitations'] as List<dynamic>?) ?? const [],
            usedTools: (res['usedTools'] as List<dynamic>?) ?? const [],
            aiStatus: res['aiStatus'] as String?,
          ),
        );
        _sending = false;
      });
    } on RuvexiApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _turns.add(_ChatTurn(
          role: 'error',
          text: e.message,
          retryMessage: e.statusCode == 403 ? null : clean,
        ));
        _sending = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _turns.add(_ChatTurn(
          role: 'error',
          text: 'Unable to reach RUVEXI AI Assistant. Please retry.',
          retryMessage: clean,
        ));
        _sending = false;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _resetConversation() {
    setState(() {
      _conversationId = null;
      _turns.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.appState.canSwitchRoles) {
      return Scaffold(
        backgroundColor: RuvexiTheme.background,
        appBar: AppBar(title: const Text('RUVEXI AI Assistant')),
        body: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline, size: 52, color: Colors.grey),
              SizedBox(height: 12),
              Text('Permission Denied',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 6),
              Text(
                'RUVEXI AI Assistant is restricted to salon owners and managers.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: RuvexiTheme.background,
      appBar: AppBar(
        title: const Text('RUVEXI AI Assistant'),
        actions: [
          if (_turns.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep_outlined),
              tooltip: 'Clear conversation',
              onPressed: _sending ? null : _resetConversation,
            ),
        ],
      ),
      body: Column(
        children: [
          if (!_aiEnabled)
            Container(
              width: double.infinity,
              color: Colors.orange.withValues(alpha: 0.15),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: const Text(
                'AI narrative generation is currently disabled; verified backend figures remain available.',
                style: TextStyle(fontSize: 12),
              ),
            ),
          Expanded(
            child: _loadingCaps
                ? const Center(child: CircularProgressIndicator())
                : _turns.isEmpty
                    ? _buildEmptyHome()
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _turns.length + (_sending ? 1 : 0),
                        itemBuilder: (ctx, i) {
                          if (i == _turns.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2),
                                  ),
                                  SizedBox(width: 10),
                                  Text('Analyzing verified salon data...'),
                                ],
                              ),
                            );
                          }
                          return _buildTurnBubble(_turns[i]);
                        },
                      ),
          ),
          _buildInputBar(),
        ],
      ),
    );
  }

  Widget _buildEmptyHome() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Row(
          children: [
            Icon(Icons.auto_awesome, color: Colors.purple, size: 26),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Ask RUVEXI AI Assistant',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        const Text(
          'Evidence-backed business, customer, appointment, and salon products intelligence — read-only and grounded in your live salon records.',
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 16),
        const Text('Suggested Questions',
            style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ..._suggestedQuestions.map(
          (q) => Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.chat_bubble_outline,
                  size: 18, color: Colors.teal),
              title: Text(q, style: const TextStyle(fontSize: 13)),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () => _sendMessage(q),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTurnBubble(_ChatTurn turn) {
    if (turn.role == 'user') {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12, left: 48),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: RuvexiTheme.primaryAccent.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(turn.text, style: const TextStyle(fontSize: 14)),
        ),
      );
    }

    if (turn.role == 'error') {
      return Card(
        color: Colors.red.withValues(alpha: 0.1),
        margin: const EdgeInsets.only(bottom: 12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(turn.text,
                  style: const TextStyle(color: Colors.red, fontSize: 13)),
              if (turn.retryMessage != null)
                TextButton.icon(
                  onPressed: () => _sendMessage(turn.retryMessage!),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Retry'),
                ),
            ],
          ),
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 14, right: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(turn.text, style: const TextStyle(fontSize: 14, height: 1.45)),
            if (turn.facts.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('Verified Facts',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: turn.facts.map((f) {
                  final fm = f as Map<String, dynamic>;
                  final isEst = fm['is_estimate'] == true;
                  return Chip(
                    label: Text(
                      '${fm['label']}: ${fm['formatted_value']}${isEst ? ' (Est.)' : ''}',
                      style: const TextStyle(fontSize: 11),
                    ),
                    visualDensity: VisualDensity.compact,
                  );
                }).toList(),
              ),
            ],
            if (turn.recommendations.isNotEmpty) ...[
              const SizedBox(height: 10),
              const Text('Recommendations',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              ...turn.recommendations.map((r) {
                final rm = r as Map<String, dynamic>;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• ${rm['text']}',
                      style: const TextStyle(fontSize: 12)),
                );
              }),
            ],
            if (turn.limitations.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Note: ${turn.limitations.join(' ')}',
                style: const TextStyle(fontSize: 11, color: Colors.orange),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildInputBar() {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                enabled: !_sending,
                textInputAction: TextInputAction.send,
                onSubmitted: _sendMessage,
                decoration: InputDecoration(
                  hintText: 'Ask about revenue, customers, bookings, or stock...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.send_rounded),
              tooltip: 'Send',
              onPressed: _sending ? null : () => _sendMessage(_controller.text),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

class AIReceptionistInboxScreen extends StatefulWidget {
  final RuvexiAppState? appState;
  final Future<Map<String, dynamic>> Function({String? branchId, String? controlMode})? fetchConversationsOverride;
  final Future<Map<String, dynamic>> Function(String conversationId)? fetchDetailOverride;
  final Future<Map<String, dynamic>> Function(String conversationId)? takeoverOverride;
  final Future<Map<String, dynamic>> Function(String conversationId)? resumeAiOverride;
  final Future<Map<String, dynamic>> Function(String conversationId, String message)? replyOverride;

  const AIReceptionistInboxScreen({
    super.key,
    this.appState,
    this.fetchConversationsOverride,
    this.fetchDetailOverride,
    this.takeoverOverride,
    this.resumeAiOverride,
    this.replyOverride,
  });

  @override
  State<AIReceptionistInboxScreen> createState() => _AIReceptionistInboxScreenState();
}

class _AIReceptionistInboxScreenState extends State<AIReceptionistInboxScreen> {
  final RuvexiApiClient _api = RuvexiApiClient();
  final TextEditingController _replyController = TextEditingController();

  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _conversations = [];
  Map<String, dynamic>? _selectedDetail;
  bool _actionBusy = false;

  @override
  void initState() {
    super.initState();
    _loadInbox();
  }

  @override
  void dispose() {
    _replyController.dispose();
    super.dispose();
  }

  Future<void> _loadInbox() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final activeId = widget.appState?.activeBranch?.id ?? '';
      final rawBranch = activeId.isNotEmpty ? activeId : (widget.appState?.userBranchId ?? '');
      final branchId = rawBranch.isNotEmpty ? rawBranch : null;
      final res = widget.fetchConversationsOverride != null
          ? await widget.fetchConversationsOverride!(branchId: branchId)
          : await _api.fetchReceptionistConversations(branchId: branchId);
      final rawList = (res['conversations'] as List?) ?? [];
      setState(() {
        _conversations = rawList.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Unable to load AI Receptionist inbox.';
        _loading = false;
      });
    }
  }

  Future<void> _openConversation(String id) async {
    setState(() {
      _actionBusy = true;
      _error = null;
    });
    try {
      final detail = widget.fetchDetailOverride != null
          ? await widget.fetchDetailOverride!(id)
          : await _api.fetchReceptionistConversationDetail(id);
      setState(() {
        _selectedDetail = detail;
        _actionBusy = false;
      });
    } catch (e) {
      setState(() {
        _error = 'Unable to load conversation detail.';
        _actionBusy = false;
      });
    }
  }

  Future<void> _toggleTakeoverOrResume(String id, String controlMode) async {
    setState(() => _actionBusy = true);
    try {
      if (controlMode == 'human') {
        if (widget.resumeAiOverride != null) {
          await widget.resumeAiOverride!(id);
        } else {
          await _api.resumeAiReceptionistConversation(id);
        }
      } else {
        if (widget.takeoverOverride != null) {
          await widget.takeoverOverride!(id);
        } else {
          await _api.takeoverReceptionistConversation(id);
        }
      }
      await _openConversation(id);
      await _loadInbox();
    } catch (e) {
      setState(() {
        _error = 'Failed to update conversation control mode.';
        _actionBusy = false;
      });
    }
  }

  Future<void> _sendReply(String id) async {
    final text = _replyController.text.trim();
    if (text.isEmpty) return;
    setState(() => _actionBusy = true);
    try {
      if (widget.replyOverride != null) {
        await widget.replyOverride!(id, text);
      } else {
        await _api.sendReceptionistStaffReply(id, text);
      }
      _replyController.clear();
      await _openConversation(id);
    } catch (e) {
      setState(() {
        _error = 'Failed to send staff reply.';
        _actionBusy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5ECE0),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5ECE0),
        title: const Text('AI Receptionist Inbox', style: TextStyle(color: Color(0xFF36251D), fontSize: 17)),
        iconTheme: const IconThemeData(color: Color(0xFF36251D)),
        actions: [
          if (_selectedDetail != null)
            TextButton(
              onPressed: () => setState(() => _selectedDetail = null),
              child: const Text('All Chats', style: TextStyle(color: Color(0xFF36251D))),
            ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Color(0xFF756257)),
            onPressed: _loadInbox,
          ),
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
                      ElevatedButton(onPressed: _loadInbox, child: const Text('Retry')),
                    ],
                  ),
                )
              : _selectedDetail != null
                  ? _buildDetailView()
                  : _buildInboxList(),
    );
  }

  Widget _buildInboxList() {
    if (_conversations.isEmpty) {
      return const Center(
        child: Text('No customer receptionist conversations yet.', style: TextStyle(color: Color(0xFF756257))),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _conversations.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final c = _conversations[index];
        final isHuman = c['controlMode'] == 'human' || c['state'] == 'AWAITING_HUMAN';
        final unread = (c['unreadCount'] as num?)?.toInt() ?? 0;
        final channel = (c['channel'] ?? 'webchat').toString();
        return InkWell(
          onTap: () => _openConversation(c['id'].toString()),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFE8D8C4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: isHuman ? Colors.amber.withOpacity(0.5) : Color(0xFF9A8678)),
            ),
            child: Row(
              children: [
                Icon(
                  channel == 'whatsapp' ? Icons.chat_rounded : Icons.language_rounded,
                  color: channel == 'whatsapp' ? const Color(0xFF36251D) : Colors.lightBlueAccent,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            (c['customerName'] ?? 'Guest Visitor').toString(),
                            style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 8),
                          if (isHuman)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text('Handoff', style: TextStyle(color: Colors.amber, fontSize: 10)),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        (c['lastMessagePreview'] ?? '').toString(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Color(0xFF756257), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                if (unread > 0)
                  CircleAvatar(
                    radius: 11,
                    backgroundColor: const Color(0xFF36251D),
                    child: Text('$unread', style: const TextStyle(color: Color(0xFFF5ECE0), fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailView() {
    final conv = Map<String, dynamic>.from(_selectedDetail!['conversation'] as Map);
    final messages = (_selectedDetail!['messages'] as List?) ?? [];
    final appointments = (_selectedDetail!['appointments'] as List?) ?? [];
    final convId = conv['id'].toString();
    final controlMode = (conv['controlMode'] ?? 'ai').toString();

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: const Color(0xFFE8D8C4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text((conv['customerName'] ?? 'Guest Visitor').toString(), style: const TextStyle(color: Color(0xFF36251D), fontWeight: FontWeight.bold)),
                  Text('${conv['channel']} • ${conv['state']}', style: const TextStyle(color: Color(0xFF756257), fontSize: 12)),
                ],
              ),
              ElevatedButton(
                onPressed: _actionBusy ? null : () => _toggleTakeoverOrResume(convId, controlMode),
                style: ElevatedButton.styleFrom(
                  backgroundColor: controlMode == 'human' ? const Color(0xFF36251D) : Colors.amber,
                  foregroundColor: const Color(0xFFF5ECE0),
                ),
                child: Text(controlMode == 'human' ? 'Resume AI' : 'Take Over'),
              ),
            ],
          ),
        ),
        if (appointments.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            color: const Color(0xFFEFE2D1),
            child: Text(
              'Latest Appointment: ${appointments.first['serviceName']} (${appointments.first['date']} ${appointments.first['startTime']}) • ${appointments.first['status']}',
              style: const TextStyle(color: Color(0xFF36251D), fontSize: 12),
            ),
          ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: messages.length,
            itemBuilder: (_, idx) {
              final m = Map<String, dynamic>.from(messages[idx] as Map);
              final isCustomer = m['senderType'] == 'customer';
              return Align(
                alignment: isCustomer ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isCustomer ? const Color(0xFFE8D8C4) : const Color(0xFFEFE2D1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text((m['content'] ?? '').toString(), style: const TextStyle(color: Color(0xFF36251D))),
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _replyController,
                  style: const TextStyle(color: Color(0xFF36251D)),
                  decoration: const InputDecoration(
                    hintText: 'Reply as salon staff...',
                    hintStyle: TextStyle(color: Color(0xFF9A8678)),
                    filled: true,
                    fillColor: Color(0xFFE8D8C4),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: _actionBusy ? null : () => _sendReply(convId),
                icon: const Icon(Icons.send_rounded, color: Color(0xFF36251D)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/features/ai_receptionist/screens/ai_receptionist_inbox_screen.dart';

void main() {
  testWidgets('AIReceptionistInboxScreen displays inbox, handoff badge, detail, takeover and resume', (tester) async {
    String currentMode = 'human';
    final conversations = [
      {
        'id': 'rcp_1',
        'channel': 'whatsapp',
        'customerName': 'Aarav',
        'lastMessagePreview': 'I want to talk to a person',
        'controlMode': currentMode,
        'state': 'AWAITING_HUMAN',
        'unreadCount': 2,
      }
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: AIReceptionistInboxScreen(
          fetchConversationsOverride: ({String? branchId, String? controlMode}) async => {
            'conversations': [
              {...conversations.first, 'controlMode': currentMode},
            ],
          },
          fetchDetailOverride: (id) async => {
            'conversation': {...conversations.first, 'controlMode': currentMode},
            'messages': [
              {'id': 'm1', 'senderType': 'customer', 'content': 'I want to talk to a person'},
            ],
            'appointments': [
              {'id': 'apt_1', 'serviceName': 'Haircut', 'date': '2026-12-02', 'startTime': '17:00', 'status': 'confirmed'},
            ],
          },
          resumeAiOverride: (id) async {
            currentMode = 'ai';
            return {'controlMode': 'ai'};
          },
          takeoverOverride: (id) async {
            currentMode = 'human';
            return {'controlMode': 'human'};
          },
          replyOverride: (id, msg) async => {'status': 'ok'},
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aarav'), findsOneWidget);
    expect(find.text('Handoff'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);

    await tester.tap(find.text('Aarav'));
    await tester.pumpAndSettle();

    expect(find.text('Resume AI'), findsOneWidget);
    expect(find.textContaining('Latest Appointment: Haircut'), findsOneWidget);

    await tester.tap(find.text('Resume AI'));
    await tester.pumpAndSettle();

    expect(find.text('Take Over'), findsOneWidget);
  });

  testWidgets('AIReceptionistInboxScreen shows error state and retry button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AIReceptionistInboxScreen(
          fetchConversationsOverride: ({String? branchId, String? controlMode}) async {
            throw Exception('network error');
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unable to load AI Receptionist inbox.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}

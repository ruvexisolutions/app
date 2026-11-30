import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/ai_assistant/screens/ruvexi_ai_assistant_screen.dart';

void main() {
  testWidgets(
      'Receptionist is denied RUVEXI AI Assistant and never triggers loader',
      (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_RECEPTIONIST';
    var loaderCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        home: RuvexiAIAssistantScreen(
          appState: state,
          testCapabilitiesLoader: ({String? branchId}) async {
            loaderCalled = true;
            return {};
          },
          testChatSender: ({
            required String message,
            String? conversationId,
            String? branchId,
          }) async {
            loaderCalled = true;
            return {};
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(loaderCalled, isFalse);
    expect(find.text('Permission Denied'), findsOneWidget);
  });

  testWidgets(
      'Owner sees suggested questions, submits question, and views verified facts & recommendations',
      (tester) async {
    final state = RuvexiAppState();
    state.backendRole = 'SALON_MANAGER';
    state.salonName = 'Glow Studio';

    await tester.pumpWidget(
      MaterialApp(
        home: RuvexiAIAssistantScreen(
          appState: state,
          testCapabilitiesLoader: ({String? branchId}) async {
            return {
              'aiEnabled': true,
              'suggestedQuestions': [
                'How is my salon performing this month?',
                'Which products are low on stock?',
              ],
            };
          },
          testChatSender: ({
            required String message,
            String? conversationId,
            String? branchId,
          }) async {
            return {
              'conversationId': 'conv_123',
              'messageId': 'msg_456',
              'answer':
                  'Your salon collected ₹25,000 net this month across 18 paid invoices.',
              'facts': [
                {
                  'metric_id': 'net_collected',
                  'label': 'Net Collected',
                  'value': 25000.0,
                  'formatted_value': '₹25,000.00',
                  'is_estimate': false,
                }
              ],
              'observations': ['Sales are steady.'],
              'recommendations': [
                {
                  'text': 'Focus on retaining at-risk Hair Spa clients.',
                  'supporting_metric_ids': ['net_collected'],
                  'priority': 'high',
                }
              ],
              'limitations': [],
              'usedTools': ['get_business_overview'],
              'aiStatus': 'success',
            };
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Ask RUVEXI AI Assistant'), findsOneWidget);
    expect(find.text('How is my salon performing this month?'), findsOneWidget);

    await tester.tap(find.text('How is my salon performing this month?'));
    await tester.pumpAndSettle();

    expect(
      find.text(
          'Your salon collected ₹25,000 net this month across 18 paid invoices.'),
      findsOneWidget,
    );
    expect(find.text('Verified Facts'), findsOneWidget);
    expect(find.text('Net Collected: ₹25,000.00'), findsOneWidget);
    expect(find.text('Recommendations'), findsOneWidget);
  });
}

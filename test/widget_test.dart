import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/core/theme/ruvexi_theme.dart';
import 'package:ruvexi_mobile/features/appointments/screens/appointments_screen.dart';
import 'package:ruvexi_mobile/features/auth/screens/login_screen.dart';
import 'package:ruvexi_mobile/features/crm/screens/customers_crm_screen.dart';
import 'package:ruvexi_mobile/main.dart';
import 'package:ruvexi_mobile/shared/widgets/salon_onboarding_sheet.dart';

void main() {
  testWidgets('RuvexiApp starts up cleanly with dark theme', (WidgetTester tester) async {
    await tester.pumpWidget(const RuvexiApp());
    await tester.pump(const Duration(seconds: 12));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(MaterialApp), findsOneWidget);
  });

  testWidgets('RuvexiAppState starts empty with zero fabricated business records', (WidgetTester tester) async {
    final state = RuvexiAppState();
    expect(state.customers, isEmpty);
    expect(state.appointments, isEmpty);
    expect(state.catalog, isEmpty);
    expect(state.staff, isEmpty);
    expect(state.invoices, isEmpty);
  });

  testWidgets('LoginScreen renders with empty credential fields', (WidgetTester tester) async {
    final state = RuvexiAppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: RuvexiTheme.darkTheme,
        home: LoginScreen(appState: state),
      ),
    );
    await tester.pump();

    expect(find.byType(LoginScreen), findsOneWidget);
    final textFields = tester.widgetList<TextField>(find.byType(TextField)).toList();
    expect(textFields.length, greaterThanOrEqualTo(2));
    for (final tf in textFields) {
      expect(tf.controller?.text ?? '', isEmpty);
    }
  });

  testWidgets('SalonOnboardingSheet has no prefilled sample service or price values', (WidgetTester tester) async {
    final state = RuvexiAppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: RuvexiTheme.darkTheme,
        home: Scaffold(
          body: SalonOnboardingSheet(appState: state),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Signature Haircut & Styling'), findsNothing);
    expect(find.text('450'), findsNothing);
    expect(find.text('Priya Sharma'), findsNothing);
  });

  testWidgets('CustomersCrmScreen and AppointmentsScreen render empty states cleanly', (WidgetTester tester) async {
    final state = RuvexiAppState();
    await tester.pumpWidget(
      MaterialApp(
        theme: RuvexiTheme.darkTheme,
        home: Scaffold(
          body: CustomersCrmScreen(appState: state),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(CustomersCrmScreen), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: RuvexiTheme.darkTheme,
        home: Scaffold(
          body: AppointmentsCalendarScreen(appState: state),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(AppointmentsCalendarScreen), findsOneWidget);
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/services/screens/services_screen.dart';

void main() {
  testWidgets('ServicesPricingScreen search bar filters services and clears cleanly', (tester) async {
    final state = RuvexiAppState()
      ..userRole = 'Owner'
      ..backendRole = 'SALON_MANAGER';
    final branch = SalonBranch(id: 'brn_1', name: 'Flagship');
    state.branches.add(branch);
    state.activeBranch = branch;
    state.catalog.addAll([
      ServiceItem(
        id: 'srv_1',
        name: 'Moroccan Hair Spa',
        price: 1800,
        durationMinutes: 60,
        category: 'Hair',
      ),
      ServiceItem(
        id: 'srv_2',
        name: 'Gel Manicure',
        price: 1200,
        durationMinutes: 45,
        category: 'Nails',
      ),
    ]);

    await tester.pumpWidget(
      MaterialApp(
        home: ServicesPricingScreen(appState: state),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Moroccan Hair Spa'), findsOneWidget);
    expect(find.text('Gel Manicure'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Hair Spa');
    await tester.pump();
    expect(find.text('Moroccan Hair Spa'), findsOneWidget);
    expect(find.text('Gel Manicure'), findsNothing);

    await tester.enterText(find.byType(TextField), 'Nonexistent');
    await tester.pump();
    expect(find.text('Clear Search'), findsOneWidget);

    await tester.tap(find.text('Clear Search'));
    await tester.pump();
    expect(find.text('Moroccan Hair Spa'), findsOneWidget);
    expect(find.text('Gel Manicure'), findsOneWidget);

    await tester.tap(find.text('Homecare Products'));
    await tester.pumpAndSettle();
    expect(find.text('Add Homecare Product'), findsOneWidget);
  });
}

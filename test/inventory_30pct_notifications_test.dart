import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/network/ruvexi_api_client.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';
import 'package:ruvexi_mobile/features/overview/screens/overview_screen.dart';
import 'package:ruvexi_mobile/features/staff_portal/screens/staff_more_screen.dart';

class _FakeInventoryApiClient extends RuvexiApiClient {
  final Map<String, int> stockById = {};
  final Map<String, int> baselineById = {};

  @override
  Future<String?> getToken() async => 'test_token';

  @override
  Future<Map<String, dynamic>> adjustInventoryStock(
    String itemId,
    int change, {
    String reason = 'manual_adjustment',
  }) async {
    final nextStock = ((stockById[itemId] ?? 0) + change).clamp(0, 999999);
    stockById[itemId] = nextStock;
    final prevBase = baselineById[itemId] ?? nextStock;
    final nextBase = nextStock > prevBase ? nextStock : prevBase;
    baselineById[itemId] = nextBase;
    return {
      'id': itemId,
      'currentStock': nextStock,
      'baselineStock': nextBase,
    };
  }

  @override
  Future<Map<String, dynamic>> createInvoice(Map<String, dynamic> data) async =>
      Map<String, dynamic>.from(data)..['id'] = 'inv_test_1';

  @override
  Future<Map<String, dynamic>> updateAppointmentStatus(String id, String status) async =>
      {'id': id, 'status': status};

  @override
  Future<Map<String, dynamic>> fetchBootstrap({String? branchId}) =>
      Future.error('offline_test');

  @override
  Future<List<dynamic>> fetchExpenses({String? branchId}) =>
      Future.error('offline_test');

  @override
  Future<List<dynamic>> fetchBranches() => Future.error('offline_test');
}

void main() {
  test('InventoryItem triggers running-out-of-stock alert strictly below 30% of baseline', () {
    final item = InventoryItem(
      id: 'inv_1',
      name: 'Keratin Serum',
      sizeVolume: '100 ml',
      category: 'Hair Care',
      stock: 100,
      baselineStock: 100,
      minAlert: 5,
      unit: 'ml',
      price: 500,
    );

    expect(item.stockPercentage, 100);
    expect(item.isLowStock, isFalse);

    item.stock = 30;
    expect(item.stockPercentage, 30);
    expect(item.isLowStock, isFalse);

    item.stock = 29;
    expect(item.stockPercentage, 29);
    expect(item.isLowStock, isTrue);
    expect(
      item.runningOutOfStockMessage,
      'Keratin Serum is running out of stock (29% left — 29 ml remaining)',
    );

    final legacyLow = InventoryItem.fromJson({
      'id': 'inv_legacy',
      'name': 'Classic Pomade',
      'currentStock': 3,
      'minThreshold': 5,
      'unit': 'jars',
    });
    expect(legacyLow.isLowStock, isTrue);
    expect(legacyLow.runningOutOfStockMessage, contains('running out of stock'));
  });

  testWidgets(
    'POS product deduction & stock adjustment below 30% surface in Notifications & Overview badge',
    (tester) async {
      final api = _FakeInventoryApiClient();
      api.stockById['inv_serum'] = 10;
      api.baselineById['inv_serum'] = 10;

      final state = RuvexiAppState(apiClient: api)
        ..userRole = 'Owner'
        ..backendRole = 'SALON_MANAGER';
      final branch = SalonBranch(id: 'brn_1', name: 'Flagship');
      state.branches.add(branch);
      state.activeBranch = branch;

      final serum = InventoryItem(
        id: 'inv_serum',
        name: 'Keratin Serum',
        sizeVolume: '100 ml',
        category: 'Homecare',
        stock: 10,
        baselineStock: 10,
        minAlert: 2,
        unit: 'bottles',
        price: 800,
      );
      state.inventory.add(serum);

      // Adjust to 3 bottles (30%) -> NOT running out of stock
      await state.adjustInventoryStock(serum.id, 3);
      expect(serum.stock, 3);
      expect(state.lowStockInventoryCount, 0);

      // Restock back to 10, then sell 8 via POS completePayment -> 2 bottles (20% < 30%)
      await state.adjustInventoryStock(serum.id, 10);
      expect(serum.stock, 10);
      expect(state.lowStockInventoryCount, 0);

      state.posCart.add(CartItem(product: serum, type: 'product', quantity: 8));
      await state.completePayment(amount: 6400, method: 'UPI');

      expect(serum.stock, 2);
      expect(serum.isLowStock, isTrue);
      expect(state.lowStockInventoryCount, 1);

      // Verify Overview badge shows '1' and tapping bell opens running-out-of-stock modal
      await tester.pumpWidget(
        MaterialApp(
          home: OverviewDashboardScreen(appState: state),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1'), findsWidgets);

      await tester.tap(find.byIcon(Icons.notifications_none_rounded));
      await tester.pumpAndSettle();

      expect(find.text('RUNNING OUT OF STOCK (<30%)'), findsOneWidget);
      expect(find.text('Keratin Serum is running out of stock'), findsOneWidget);
      expect(find.text('20% left (2 bottles)'), findsOneWidget);
    },
  );

  testWidgets(
    'StaffMoreScreen Notifications sheet lists running-out-of-stock alerts below 30%',
    (tester) async {
      final api = _FakeInventoryApiClient();
      final state = RuvexiAppState(apiClient: api)
        ..userRole = 'Receptionist'
        ..backendRole = 'SALON_RECEPTIONIST';
      final branch = SalonBranch(id: 'brn_1', name: 'Flagship');
      state.branches.add(branch);
      state.activeBranch = branch;

      final serum = InventoryItem(
        id: 'inv_serum',
        name: 'Keratin Serum',
        sizeVolume: '100 ml',
        category: 'Homecare',
        stock: 2,
        baselineStock: 10,
        minAlert: 2,
        unit: 'bottles',
        price: 800,
      );
      state.inventory.add(serum);

      await tester.pumpWidget(
        MaterialApp(
          home: StaffMoreScreen(appState: state),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Notifications'));
      await tester.pumpAndSettle();

      expect(find.text('Salon Floor Alerts'), findsOneWidget);
      expect(find.text(serum.runningOutOfStockMessage), findsOneWidget);
      expect(find.text('Running out (<30%)'), findsOneWidget);
    },
  );
}

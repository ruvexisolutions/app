import 'package:flutter_test/flutter_test.dart';
import 'package:ruvexi_mobile/core/state/ruvexi_state.dart';

void main() {
  test('visibleCustomers excludes salon staff and signed-in team users while keeping legitimate clients', () {
    final state = RuvexiAppState()
      ..currentUserName = 'Darshan Urs'
      ..currentUserEmail = 'darshan.owner@lumiere.com';

    final branch = SalonBranch(id: 'brn_1', name: 'Flagship');
    state.branches.add(branch);
    state.activeBranch = branch;

    state.staff.addAll([
      StaffMember(
        id: 'stf_1',
        name: 'Riya Stylist',
        role: 'Senior Stylist',
        phone: '+91 98765 02222',
        email: 'riya.stylist@lumiere.com',
        branchId: branch.id,
      ),
      StaffMember(
        id: 'stf_2',
        name: 'Kabir Therapist',
        role: 'Therapist',
        phone: '',
        email: '',
        branchId: branch.id,
      ),
    ]);

    state.customers.addAll([
      Customer(
        id: 'cst_staff_phone',
        name: 'Riya S',
        phone: '9876502222',
        email: '',
        visitsCount: 1,
        totalSpent: 0,
        branchId: branch.id,
      ),
      Customer(
        id: 'cst_staff_email',
        name: 'Team Guest',
        phone: '9111122222',
        email: 'riya.stylist@lumiere.com',
        visitsCount: 1,
        totalSpent: 0,
        branchId: branch.id,
      ),
      Customer(
        id: 'cst_owner_name',
        name: 'Darshan Urs',
        phone: '+919845099999',
        email: '',
        visitsCount: 1,
        totalSpent: 0,
        branchId: branch.id,
      ),
      Customer(
        id: 'cst_contactless_staff',
        name: 'Kabir Therapist',
        phone: '',
        email: '',
        visitsCount: 1,
        totalSpent: 0,
        branchId: branch.id,
      ),
      Customer(
        id: 'cst_real_client_same_name',
        name: 'Riya Stylist',
        phone: '+91 99887 76655',
        email: 'real.client@example.com',
        visitsCount: 3,
        totalSpent: 4500,
        branchId: branch.id,
      ),
      Customer(
        id: 'cst_real_client',
        name: 'Ananya Sharma',
        phone: '+91 90000 12345',
        email: 'ananya@example.com',
        visitsCount: 2,
        totalSpent: 2100,
        branchId: branch.id,
      ),
    ]);

    final visibleIds = state.visibleCustomers.map((c) => c.id).toSet();
    expect(visibleIds, equals({'cst_real_client_same_name', 'cst_real_client'}));
  });
}

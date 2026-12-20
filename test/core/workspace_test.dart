import 'package:flutter_test/flutter_test.dart';

import 'package:tmdealer_mobile/features/auth/domain/auth_models.dart';
import 'package:tmdealer_mobile/features/workspace/domain/workspace_models.dart';

void main() {
  test('commercial roles receive only their mobile sections', () {
    const manufacturer = CurrentUser(id: 1, phone: '+99365000000', role: 'manufacturer', organizations: [OrganizationSummary(id: 1, name: 'Factory')]);
    const retailer = CurrentUser(id: 2, phone: '+99365000001', role: 'retailer', organizations: [OrganizationSummary(id: 2, name: 'Shop')]);
    const buyer = CurrentUser(id: 3, phone: '+99365000002');

    expect(roleForUser(manufacturer), MobileRole.manufacturer);
    expect(sectionsFor(MobileRole.manufacturer).any((item) => item.section == WorkspaceSection.products), isTrue);
    expect(sectionsFor(MobileRole.retailer).any((item) => item.section == WorkspaceSection.products), isFalse);
    expect(roleForUser(retailer), MobileRole.retailer);
    expect(roleForUser(buyer), MobileRole.buyer);
    expect(sectionsFor(MobileRole.buyer).any((item) => item.section == WorkspaceSection.scan), isTrue);
  });

  test('organization manufacturer role overrides top-level admin role', () {
    const adminOfManufacturer = CurrentUser(
      id: 4,
      phone: '+99365000003',
      role: 'admin',
      organizations: [OrganizationSummary(id: 4, name: 'TMDealer Test Manufacturer', role: 'manufacturer')],
    );

    expect(roleForUser(adminOfManufacturer), MobileRole.manufacturer);
    expect(sectionsFor(roleForUser(adminOfManufacturer)).map((item) => item.title), containsAll(<String>[
      'products',
      'qr',
      'warehouse',
      'packaging',
      'transfers',
      'history',
    ]));
  });
}

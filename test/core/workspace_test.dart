import 'dart:convert';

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
    expect(sectionsFor(MobileRole.retailer).any((item) => item.section == WorkspaceSection.transfers), isTrue);
    expect(sectionsFor(MobileRole.retailer).any((item) => item.section == WorkspaceSection.scan), isFalse);
    expect(sectionsFor(MobileRole.retailer).map((item) => item.title), [
      'overview',
      'profile',
      'received',
      'transfers',
      'sales',
      'history',
    ]);
  });

  test('central administrator is not assigned a mobile workspace', () {
    final administrator = CurrentUser.fromJson(const {'id': 9, 'phone': '+99365000009', 'is_superuser': true});
    expect(roleForUser(administrator), MobileRole.restricted);
    final sections = sectionsFor(roleForUser(administrator)).map((item) => item.section);
    expect(sections, [WorkspaceSection.profile]);
  });

  test('organization type overrides top-level admin role', () {
    const adminOfManufacturer = CurrentUser(
      id: 4,
      phone: '+99365000003',
      role: 'admin',
      organizations: [OrganizationSummary(id: 4, name: 'TMDealer Test Manufacturer', kind: 'MANUFACTURER', role: 'admin')],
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

  test('does not infer a role from an organization name', () {
    const user = CurrentUser(
      id: 5,
      phone: '+99365000004',
      role: 'admin',
      organizations: [OrganizationSummary(id: 5, name: 'TMDealer Test Manufacturer')],
    );

    expect(roleForUser(user), MobileRole.restricted);
  });

  test('supports nested membership organizations and case-insensitive roles', () {
    final user = CurrentUser.fromJson(jsonDecode('''
      {
        "id": 6,
        "phone": "+99365000005",
        "memberships": [
          {
            "role": "ADMIN",
            "organization": {
              "id": 6,
              "name": "Dealer",
              "organization_type": "DeAlEr"
            }
          }
        ]
      }
    ''') as Map<String, dynamic>);

    expect(user.role, 'ADMIN');
    expect(user.organizationRole, 'DeAlEr');
    expect(roleForUser(user), MobileRole.dealer);
  });

  test('parses the actual profile organization_type separately from membership role', () {
    final user = CurrentUser.fromJson(jsonDecode('''
      {
        "id": 4,
        "phone": "+99365000003",
        "role": "admin",
        "organizations": [
          {
            "id": 4,
            "name": "TMDealer Test Manufacturer",
            "organization_type": "manufacturer",
            "role": "admin"
          }
        ]
      }
    ''') as Map<String, dynamic>);

    expect(user.role, 'admin');
    expect(user.organizations.single.organizationType, 'manufacturer');
    expect(user.organizations.single.role, 'admin');
    expect(roleForUser(user), MobileRole.manufacturer);
    expect(sectionsFor(roleForUser(user)).map((item) => item.title), containsAll(<String>[
      'products',
      'qr',
      'warehouse',
      'packaging',
      'transfers',
      'history',
    ]));
  });
}

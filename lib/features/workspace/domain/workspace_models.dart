import '../../auth/domain/auth_models.dart';

enum MobileRole { administrator, manufacturer, dealer, retailer, buyer, restricted }

MobileRole roleForUser(CurrentUser user) {
  if (user.isSuperuser) return MobileRole.administrator;
  final organizationalRoles = <String?>[
    user.organizationRole,
    ...user.organizations.map((organization) => organization.role),
    ...user.organizations.map((organization) => organization.organizationType),
  ];
  for (final role in organizationalRoles) {
    final resolved = _roleFromValue(role);
    if (resolved != null) return resolved;
  }
  return _roleFromValue(user.role) ?? (user.organizations.isEmpty ? MobileRole.buyer : MobileRole.restricted);
}

MobileRole? _roleFromValue(String? value) {
  final normalized = (value ?? '').trim().toLowerCase();
  if (normalized.contains('manufacturer') || normalized.contains('производ')) return MobileRole.manufacturer;
  if (normalized.contains('dealer') || normalized.contains('дилер')) return MobileRole.dealer;
  if (normalized.contains('retail') || normalized.contains('рознич')) return MobileRole.retailer;
  if (normalized.contains('buyer') || normalized.contains('покуп')) return MobileRole.buyer;
  return null;
}

enum WorkspaceSection { overview, products, qr, warehouse, packaging, transfers, sales, history, scan, profile, admin }

class WorkspaceItem {
  const WorkspaceItem({required this.section, required this.title, required this.endpoint});
  final WorkspaceSection section;
  final String title;
  final String endpoint;
}

List<WorkspaceItem> sectionsFor(MobileRole role) {
  switch (role) {
    case MobileRole.administrator:
      return const [
        WorkspaceItem(section: WorkspaceSection.overview, title: 'overview', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.profile, title: 'profile', endpoint: '/auth/profile/'),
        WorkspaceItem(section: WorkspaceSection.qr, title: 'qr', endpoint: '/qr/requests/'),
        WorkspaceItem(section: WorkspaceSection.warehouse, title: 'warehouse', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.history, title: 'history', endpoint: '/history/'),
        WorkspaceItem(section: WorkspaceSection.admin, title: 'admin', endpoint: '/admin/users/'),
      ];
    case MobileRole.manufacturer:
      return const [
        WorkspaceItem(section: WorkspaceSection.overview, title: 'overview', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.profile, title: 'profile', endpoint: '/auth/profile/'),
        WorkspaceItem(section: WorkspaceSection.products, title: 'products', endpoint: '/products/'),
        WorkspaceItem(section: WorkspaceSection.qr, title: 'qr', endpoint: '/qr/requests/'),
        WorkspaceItem(section: WorkspaceSection.warehouse, title: 'warehouse', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.packaging, title: 'packaging', endpoint: '/packaging/groups/'),
        WorkspaceItem(section: WorkspaceSection.transfers, title: 'transfers', endpoint: '/sales/transfers/'),
        WorkspaceItem(section: WorkspaceSection.history, title: 'history', endpoint: '/history/'),
      ];
    case MobileRole.dealer:
      return sectionsFor(MobileRole.manufacturer);
    case MobileRole.retailer:
      return const [
        WorkspaceItem(section: WorkspaceSection.overview, title: 'overview', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.profile, title: 'profile', endpoint: '/auth/profile/'),
        WorkspaceItem(section: WorkspaceSection.warehouse, title: 'received', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.transfers, title: 'transfers', endpoint: '/sales/transfers/'),
        WorkspaceItem(section: WorkspaceSection.scan, title: 'scan', endpoint: '/sales/scan/'),
        WorkspaceItem(section: WorkspaceSection.sales, title: 'sales', endpoint: '/sales/transfers/'),
        WorkspaceItem(section: WorkspaceSection.history, title: 'history', endpoint: '/history/'),
      ];
    case MobileRole.buyer:
      return const [
        WorkspaceItem(section: WorkspaceSection.overview, title: 'overview', endpoint: '/auth/profile/'),
        WorkspaceItem(section: WorkspaceSection.scan, title: 'scan', endpoint: '/qr/lookup/'),
        WorkspaceItem(section: WorkspaceSection.history, title: 'history', endpoint: '/history/'),
        WorkspaceItem(section: WorkspaceSection.profile, title: 'profile', endpoint: '/auth/profile/'),
      ];
    case MobileRole.restricted:
      return const [WorkspaceItem(section: WorkspaceSection.profile, title: 'profile', endpoint: '/auth/profile/')];
  }
}

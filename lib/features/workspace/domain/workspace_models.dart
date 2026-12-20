import '../../auth/domain/auth_models.dart';

enum MobileRole { manufacturer, dealer, retailer, buyer, restricted }

MobileRole roleForUser(CurrentUser user) {
  final value = (user.role ?? '').toLowerCase();
  if (value.contains('manufacturer') || value.contains('производ')) return MobileRole.manufacturer;
  if (value.contains('dealer') || value.contains('дилер')) return MobileRole.dealer;
  if (value.contains('retail') || value.contains('рознич')) return MobileRole.retailer;
  if (value.contains('buyer') || value.contains('покуп')) return MobileRole.buyer;
  return user.organizations.isEmpty ? MobileRole.buyer : MobileRole.restricted;
}

enum WorkspaceSection { overview, products, qr, warehouse, packaging, transfers, sales, history, scan, profile }

class WorkspaceItem {
  const WorkspaceItem({required this.section, required this.title, required this.endpoint});
  final WorkspaceSection section;
  final String title;
  final String endpoint;
}

List<WorkspaceItem> sectionsFor(MobileRole role) {
  switch (role) {
    case MobileRole.manufacturer:
    case MobileRole.dealer:
      return const [
        WorkspaceItem(section: WorkspaceSection.overview, title: 'overview', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.products, title: 'products', endpoint: '/products/'),
        WorkspaceItem(section: WorkspaceSection.qr, title: 'qr', endpoint: '/qr/requests/'),
        WorkspaceItem(section: WorkspaceSection.warehouse, title: 'warehouse', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.packaging, title: 'packaging', endpoint: '/packaging/groups/'),
        WorkspaceItem(section: WorkspaceSection.transfers, title: 'transfers', endpoint: '/sales/transfers/'),
        WorkspaceItem(section: WorkspaceSection.history, title: 'history', endpoint: '/history/'),
        WorkspaceItem(section: WorkspaceSection.profile, title: 'profile', endpoint: '/auth/profile/'),
      ];
    case MobileRole.retailer:
      return const [
        WorkspaceItem(section: WorkspaceSection.overview, title: 'overview', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.warehouse, title: 'received', endpoint: '/warehouse/'),
        WorkspaceItem(section: WorkspaceSection.sales, title: 'sales', endpoint: '/sales/transfers/'),
        WorkspaceItem(section: WorkspaceSection.history, title: 'history', endpoint: '/history/'),
        WorkspaceItem(section: WorkspaceSection.profile, title: 'profile', endpoint: '/auth/profile/'),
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

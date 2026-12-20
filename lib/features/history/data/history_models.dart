class HistoryFilter {
  const HistoryFilter({this.from, this.to, this.operation = '', this.product = '', this.organization = '', this.category = '', this.subcategory = '', this.status = ''});
  final String? from;
  final String? to;
  final String operation;
  final String product;
  final String organization;
  final String category;
  final String subcategory;
  final String status;
}

List<Map<String, dynamic>> filterHistory(Iterable<Map<String, dynamic>> rows, HistoryFilter filter) {
  final from = _ashgabatBoundary(filter.from, endOfDay: false);
  final toExclusive = _ashgabatBoundary(filter.to, endOfDay: true);
  return rows.where((row) {
    final created = '${row['created_at'] ?? ''}';
    final createdAt = DateTime.tryParse(created)?.toUtc();
    final action = '${row['action'] ?? row['operation'] ?? row['event'] ?? ''}';
    final product = '${row['product'] ?? ''}';
    final organization = '${row['organization'] ?? row['details'] ?? ''}';
    final status = '${row['status'] ?? ''}';
    final category = '${row['category'] ?? ''}';
    final subcategory = '${row['subcategory'] ?? ''}';
    final inDateRange = createdAt == null ||
        ((from == null || !createdAt.isBefore(from)) && (toExclusive == null || createdAt.isBefore(toExclusive)));
    return inDateRange &&
        (filter.operation.isEmpty || action == filter.operation) &&
        (filter.product.isEmpty || product == filter.product) &&
        (filter.organization.isEmpty || organization.contains(filter.organization)) &&
        (filter.category.isEmpty || category == filter.category) &&
        (filter.subcategory.isEmpty || subcategory == filter.subcategory) &&
        (filter.status.isEmpty || status == filter.status);
  }).toList(growable: false);
}

DateTime? _ashgabatBoundary(String? date, {required bool endOfDay}) {
  if (date == null || date.isEmpty) return null;
  final parsed = DateTime.tryParse('${date}T00:00:00+05:00');
  return parsed?.toUtc().add(endOfDay ? const Duration(days: 1) : Duration.zero);
}

String historyActionKey(Map<String, dynamic> row) => '${row['action'] ?? row['operation'] ?? row['event'] ?? 'unknown'}';

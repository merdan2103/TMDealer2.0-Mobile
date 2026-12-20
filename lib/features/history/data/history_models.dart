class HistoryFilter {
  const HistoryFilter({this.from, this.to, this.operation = '', this.product = '', this.organization = '', this.status = ''});
  final String? from;
  final String? to;
  final String operation;
  final String product;
  final String organization;
  final String status;
}

List<Map<String, dynamic>> filterHistory(Iterable<Map<String, dynamic>> rows, HistoryFilter filter) {
  return rows.where((row) {
    final created = '${row['created_at'] ?? ''}';
    final action = '${row['action'] ?? row['operation'] ?? row['event'] ?? ''}';
    final product = '${row['product'] ?? ''}';
    final organization = '${row['organization'] ?? row['details'] ?? ''}';
    final status = '${row['status'] ?? ''}';
    return (filter.from == null || filter.from!.isEmpty || created.compareTo(filter.from!) >= 0) &&
        (filter.to == null || filter.to!.isEmpty || created.compareTo('${filter.to!}T23:59:59.999') <= 0) &&
        (filter.operation.isEmpty || action == filter.operation) &&
        (filter.product.isEmpty || product == filter.product) &&
        (filter.organization.isEmpty || organization.contains(filter.organization)) &&
        (filter.status.isEmpty || status == filter.status);
  }).toList(growable: false);
}

String historyActionKey(Map<String, dynamic> row) => '${row['action'] ?? row['operation'] ?? row['event'] ?? 'unknown'}';

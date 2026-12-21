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

String historyOperationKey(String value) {
  final normalized = value.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
  if (['sale', 'sold', 'completed_sale'].contains(normalized)) return 'sale';
  if (['reserve', 'reservation', 'sale_reserve', 'pending_purchase'].contains(normalized)) return 'reserve';
  if (['transfer', 'piece_transfer', 'item_transfer'].contains(normalized)) return 'transfer';
  if (['package_transfer', 'packaging_transfer', 'transfer_package'].contains(normalized)) return 'package_transfer';
  if (['receive', 'received', 'receipt', 'stock_receipt', 'goods_received'].contains(normalized)) return 'receive';
  if (['open', 'package_open', 'opening'].contains(normalized)) return 'open';
  if (['aggregate', 'aggregation', 'package_aggregate'].contains(normalized)) return 'aggregate';
  if (['repack', 'repackage', 'repackaging'].contains(normalized)) return 'repack';
  if (['split', 'package_split', 'separation'].contains(normalized)) return 'split';
  if (['return', 'returned', 'product_return'].contains(normalized)) return 'return';
  if (['confirm', 'confirm_purchase', 'purchase_confirm', 'purchase_confirmation'].contains(normalized)) return 'confirm_purchase';
  if (['create', 'package_create', 'packaging_create'].contains(normalized)) return 'create';
  if (['issue', 'qr_issue', 'qr_issuance'].contains(normalized)) return 'issue';
  return 'unknown';
}

String historyStatusKey(Object? value) {
  final normalized = '$value'.trim().toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
  if (['completed', 'complete', 'success', 'successful', 'done', 'accepted', 'sold'].contains(normalized)) return 'completed';
  if (['pending', 'awaiting', 'awaiting_confirmation', 'reserved', 'waiting'].contains(normalized)) return 'pending';
  if (['cancelled', 'canceled', 'cancel'].contains(normalized)) return 'cancelled';
  if (['rejected', 'declined', 'denied', 'refused'].contains(normalized)) return 'rejected';
  return 'unknown';
}

String formatHistoryDate(Object? value) {
  final parsed = DateTime.tryParse('$value');
  if (parsed == null) return '';
  final local = parsed.toLocal();
  String pad(int number) => number.toString().padLeft(2, '0');
  return '${pad(local.day)}.${pad(local.month)}.${local.year}, ${pad(local.hour)}:${pad(local.minute)}';
}

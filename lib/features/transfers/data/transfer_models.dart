class TransferFilter {
  const TransferFilter({this.status = '', this.source = '', this.target = '', this.product = '', this.from = '', this.to = ''});
  final String status;
  final String source;
  final String target;
  final String product;
  final String from;
  final String to;
}

List<Map<String, dynamic>> filterTransfers(Iterable<Map<String, dynamic>> rows, TransferFilter filter) {
  return rows.where((row) {
    final created = '${row['created_at'] ?? row['date'] ?? ''}';
    return (filter.status.isEmpty || '${row['status'] ?? ''}' == filter.status) &&
        (filter.source.isEmpty || '${row['source'] ?? ''}' == filter.source) &&
        (filter.target.isEmpty || '${row['target'] ?? ''}' == filter.target) &&
        (filter.product.isEmpty || '${row['product'] ?? ''}' == filter.product) &&
        (filter.from.isEmpty || created.compareTo(filter.from) >= 0) &&
        (filter.to.isEmpty || created.compareTo('${filter.to}T23:59:59.999') <= 0);
  }).toList(growable: false);
}

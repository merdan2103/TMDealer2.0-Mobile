class ProductFilter {
  const ProductFilter({this.query = '', this.category = '', this.locked = ''});
  final String query;
  final String category;
  final String locked;
}

List<Map<String, dynamic>> filterProducts(Iterable<Map<String, dynamic>> rows, ProductFilter filter) {
  final query = filter.query.trim().toLowerCase();
  return rows.where((row) {
    final category = row['category'] is Map<String, dynamic> ? '${(row['category'] as Map<String, dynamic>)['name'] ?? ''}' : '${row['category'] ?? ''}';
    final searchable = '${row['name'] ?? ''} ${row['name_ru'] ?? ''} ${row['name_tk'] ?? ''} ${row['sku'] ?? ''} ${row['barcode'] ?? ''}'.toLowerCase();
    final locked = row['locked'] == true;
    return (query.isEmpty || searchable.contains(query)) &&
        (filter.category.isEmpty || category == filter.category) &&
        (filter.locked.isEmpty || (filter.locked == 'locked') == locked);
  }).toList(growable: false);
}

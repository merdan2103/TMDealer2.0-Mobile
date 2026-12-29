import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/errors/api_error.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/data/organization_repository.dart';
import '../../auth/data/phone_input.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_text.dart';
import '../../history/data/history_models.dart';
import '../../history/data/history_repository.dart';
import '../../packaging/data/packaging_repository.dart';
import '../../products/data/product_models.dart';
import '../../products/data/product_repository.dart';
import '../../qr/data/qr_repository.dart';
import '../../qr/domain/qr_input.dart';
import '../../qr/domain/qr_token.dart';
import '../../sales/data/sales_repository.dart';
import '../../transfers/data/transfer_models.dart';
import '../../transfers/data/transfer_repository.dart';
import '../../warehouse/data/warehouse_repository.dart';
import '../domain/workspace_models.dart';

String mobileText(Object? value, [String fallback = '']) => value == null ? fallback : '$value';
int? mobileInt(Object? value) => value is num ? value.toInt() : int.tryParse('$value');
String mobileKey() => '${DateTime.now().microsecondsSinceEpoch}';

String _historyField(Map<String, dynamic> row, List<String> keys) {
  for (final key in keys) {
    final value = row[key];
    if (value == null) continue;
    if (value is String && value.trim().isEmpty) continue;
    return mobileText(value);
  }
  return '';
}

String _historyBuyer(Map<String, dynamic> row, BuildContext context) {
  final customer = row['customer'];
  if (customer is! Map<String, dynamic>) return '';
  final mode = mobileText(customer['mode']).toLowerCase();
  if (mode == 'anonymous') return AuthText.value(context, 'anonymous');
  final name = mobileText(customer['name']);
  final phone = mobileText(customer['phone']);
  if (mode == 'registered') {
    return [AuthText.value(context, 'registered'), name].where((value) => value.isNotEmpty).join(' · ');
  }
  return [name, phone].where((value) => value.isNotEmpty).join(' · ');
}

Widget historyDetails(BuildContext context, Map<String, dynamic> row) {
  final operation = AuthText.historyOperation(context, historyOperationKey(historyActionKey(row)));
  final product = _historyField(row, ['product', 'product_name']);
  final quantity = _historyField(row, ['quantity', 'count', 'units']);
  final parties = _historyField(row, ['details', 'organization', 'sender', 'recipient']);
  final buyer = _historyBuyer(row, context);
  final status = AuthText.historyStatus(context, historyStatusKey(row['status']));
  final date = formatHistoryDate(row['created_at']);
  final description = _historyField(row, ['description', 'note', 'message']);
  final lines = <String>[
    '${AuthText.value(context, 'operation')}: $operation',
    if (product.isNotEmpty) '${AuthText.value(context, 'productName')}: $product',
    if (quantity.isNotEmpty) '${AuthText.value(context, 'quantity')}: $quantity',
    if (parties.isNotEmpty) '${AuthText.value(context, 'source')}/${AuthText.value(context, 'target')}: $parties',
    if (buyer.isNotEmpty) '${AuthText.value(context, 'displayName')}: $buyer',
    '${AuthText.value(context, 'status')}: $status',
    if (date.isNotEmpty) '${AuthText.value(context, 'dateTime')}: $date',
    if (description.isNotEmpty && description != parties) '${AuthText.value(context, 'description')}: $description',
  ];
  return Text(lines.join('\n'));
}

List<Map<String, dynamic>> workspaceRowsFrom(Object? response) {
  if (response is List) return response.whereType<Map<String, dynamic>>().toList(growable: false);
  if (response is! Map<String, dynamic>) return const [];
  final value = response['results'] ?? response['items'] ?? response['data'] ?? response;
  if (value is List) return value.whereType<Map<String, dynamic>>().toList(growable: false);
  if (value is Map<String, dynamic>) return [value];
  return const [];
}

class FullOverviewPage extends ConsumerStatefulWidget {
  const FullOverviewPage({super.key, required this.user, this.onNavigate});
  final CurrentUser user;
  final ValueChanged<WorkspaceSection>? onNavigate;
  @override
  ConsumerState<FullOverviewPage> createState() => _FullOverviewPageState();
}

class _FullOverviewPageState extends ConsumerState<FullOverviewPage> {
  late Future<List<Map<String, dynamic>>> future;
  late final WarehouseInitialLoader _loader;
  @override
  void initState() {
    super.initState();
    _loader = ref.read(warehouseInitialLoaderProvider);
    future = _loadWarehouse();
  }
  Future<List<Map<String, dynamic>>> _loadWarehouse() => _loader.load(
        fetch: () => ref.read(fullWarehouseRepositoryProvider).summary(),
      );
  @override
  Widget build(BuildContext context) {
    if (roleForUser(widget.user) == MobileRole.buyer) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        Text(AuthText.value(context, 'overview'), style: Theme.of(context).textTheme.headlineSmall),
        ListTile(leading: const Icon(Icons.person), title: Text(widget.user.displayName), subtitle: Text(widget.user.phone)),
        if (widget.onNavigate != null) FilledButton.icon(onPressed: () => widget.onNavigate!(WorkspaceSection.scan), icon: const Icon(Icons.qr_code_scanner), label: Text(AuthText.value(context, 'scan'))),
      ]);
    }
    return FutureBuilder<List<Map<String, dynamic>>>(future: future, builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
    if (snapshot.hasError) return MobileErrorView(error: snapshot.error!, onRetry: () => setState(() => future = _loadWarehouse()));
    final rows = snapshot.data ?? const <Map<String, dynamic>>[];
    int sum(String key) => rows.fold(0, (total, row) => total + (mobileInt(row[key]) ?? 0));
    return RefreshIndicator(onRefresh: () async => setState(() => future = _loadWarehouse()), child: ListView(padding: const EdgeInsets.all(16), children: [
      Text(AuthText.value(context, 'overview'), style: Theme.of(context).textTheme.headlineSmall),
      Wrap(spacing: 8, runSpacing: 8, children: [MetricCard(AuthText.value(context, 'total'), sum('total')), MetricCard(AuthText.value(context, 'free'), sum('available')), MetricCard(AuthText.value(context, 'packed'), sum('packed')), MetricCard(AuthText.value(context, 'reserved'), sum('reserved'))]),
      const SizedBox(height: 16), Text(AuthText.value(context, 'warehouse'), style: Theme.of(context).textTheme.titleLarge),
      if (rows.isEmpty) Text(AuthText.value(context, 'empty')),
      ...rows.take(8).map((row) => ListTile(title: Text(mobileText(row['name'], AuthText.value(context, 'productName'))), subtitle: Text('${AuthText.value(context, 'free')}: ${row['available'] ?? 0} · ${AuthText.value(context, 'packed')}: ${row['packed'] ?? 0}'))),
      Wrap(spacing: 8, children: [if (widget.onNavigate != null) OutlinedButton(onPressed: () => widget.onNavigate!(WorkspaceSection.products), child: Text(AuthText.value(context, 'products'))), if (widget.onNavigate != null) OutlinedButton(onPressed: () => widget.onNavigate!(WorkspaceSection.warehouse), child: Text(AuthText.value(context, 'warehouse'))), if (widget.onNavigate != null) OutlinedButton(onPressed: () => widget.onNavigate!(WorkspaceSection.history), child: Text(AuthText.value(context, 'history')))]),
    ]));
    });
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard(this.label, this.value, {super.key});
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label), Text('$value', style: Theme.of(context).textTheme.headlineSmall)])));
}

class FullProductsPage extends ConsumerStatefulWidget {
  const FullProductsPage({super.key, required this.organizationId});
  final int? organizationId;
  @override
  ConsumerState<FullProductsPage> createState() => _FullProductsPageState();
}

class _FullProductsPageState extends ConsumerState<FullProductsPage> {
  List<Map<String, dynamic>> rows = [];
  List<Map<String, dynamic>> categories = [];
  List<Map<String, dynamic>> subcategories = [];
  String query = '';
  String category = '';
  String locked = '';
  Object? error;
  bool loading = true;
  @override
  void initState() { super.initState(); load(); }
  Future<void> load() async { try { final repo = ref.read(fullProductRepositoryProvider); final products = await repo.list(); List<Map<String, dynamic>> cats = []; List<Map<String, dynamic>> subs = []; try { cats = await repo.categories(); subs = await repo.subcategories(); } catch (_) {} if (mounted) setState(() { rows = products; categories = cats; subcategories = subs; loading = false; error = null; }); } catch (value) { if (mounted) setState(() { error = value; loading = false; }); } }
  List<Map<String, dynamic>> get visible => filterProducts(rows, ProductFilter(query: query, category: category, locked: locked));
  Future<void> edit([Map<String, dynamic>? row]) async { if (row?['locked'] == true) return details(row!); final body = await showDialog<Map<String, dynamic>>(context: context, builder: (_) => ProductEditor(product: row, categories: categories, subcategories: subcategories, barcodeLookup: (value) => ref.read(fullProductRepositoryProvider).barcodeLookup(value))); if (body == null) return; try { final repo = ref.read(fullProductRepositoryProvider); if (row == null) { if (widget.organizationId == null) return; await repo.create({...body, 'organization_id': widget.organizationId}, idempotencyKey: mobileKey()); } else { await repo.update(mobileInt(row['id'])!, body, idempotencyKey: mobileKey()); } await load(); } catch (value) { if (mounted) setState(() => error = value); } }
  Future<void> details(Map<String, dynamic> row) => showDialog<void>(context: context, builder: (_) => AlertDialog(title: Text(mobileText(row['name'])), content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${AuthText.value(context, 'sku')}: ${mobileText(row['sku'], '—')}'), Text('${AuthText.value(context, 'barcode')}: ${mobileText(row['barcode'], '—')}'), Text('${AuthText.value(context, 'quantity')}: ${mobileText(row['stock_quantity'], '0')}'), Text(row['locked'] == true ? AuthText.value(context, 'locked') : AuthText.value(context, 'available'))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'close')))]));
  @override
  Widget build(BuildContext context) { if (loading) return const Center(child: CircularProgressIndicator()); if (error != null && rows.isEmpty) return MobileErrorView(error: error!, onRetry: load); return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [Row(children: [Expanded(child: Text(AuthText.value(context, 'products'), style: Theme.of(context).textTheme.headlineSmall)), IconButton(onPressed: () => edit(), icon: const Icon(Icons.add))]), TextField(decoration: InputDecoration(labelText: AuthText.value(context, 'search')), onChanged: (value) => setState(() => query = value)), Wrap(spacing: 8, children: [DropdownButton<String>(value: category, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...categories.map((row) => DropdownMenuItem(value: mobileText(row['name']), child: Text(mobileText(row['name']))))], onChanged: (value) => setState(() => category = value ?? '')), DropdownButton<String>(value: locked, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), DropdownMenuItem(value: 'locked', child: Text(AuthText.value(context, 'locked'))), DropdownMenuItem(value: 'available', child: Text(AuthText.value(context, 'available')))], onChanged: (value) => setState(() => locked = value ?? ''))]), if (error != null) MobileErrorMessage(error: error!), if (visible.isEmpty) Text(AuthText.value(context, 'empty')), ...visible.map((row) => Card(child: ListTile(onTap: () => edit(row), title: Text(mobileText(row['name'], AuthText.value(context, 'productName'))), subtitle: Text('${mobileText(row['sku'], '—')} · ${mobileText(row['stock_quantity'], '0')}'), trailing: Icon(row['locked'] == true ? Icons.lock : Icons.chevron_right))))])); }
}

class ProductEditor extends StatefulWidget {
  const ProductEditor({super.key, this.product, required this.categories, this.subcategories = const [], this.barcodeLookup});
  final Map<String, dynamic>? product;
  final List<Map<String, dynamic>> categories;
  final List<Map<String, dynamic>> subcategories;
  final Future<Map<String, dynamic>> Function(String value)? barcodeLookup;
  @override
  State<ProductEditor> createState() => _ProductEditorState();
}
class _ProductEditorState extends State<ProductEditor> {
  late final TextEditingController name = TextEditingController(text: mobileText(widget.product?['name']));
  late final TextEditingController sku = TextEditingController(text: mobileText(widget.product?['sku']));
  late final TextEditingController barcode = TextEditingController(text: mobileText(widget.product?['barcode']));
  late final TextEditingController brand = TextEditingController(text: mobileText(widget.product?['brand']));
  late final TextEditingController description = TextEditingController(text: mobileText(widget.product?['description']));
  late final TextEditingController nameRu = TextEditingController(text: mobileText(widget.product?['name_ru']));
  late final TextEditingController nameTk = TextEditingController(text: mobileText(widget.product?['name_tk']));
  late final TextEditingController descriptionRu = TextEditingController(text: mobileText(widget.product?['description_ru']));
  late final TextEditingController descriptionTk = TextEditingController(text: mobileText(widget.product?['description_tk']));
  String unit = 'piece';
  String category = '';
  String subcategory = '';
  String? image;
  @override
  void initState() { super.initState(); unit = mobileText(widget.product?['unit'], 'piece'); final cat = widget.product?['category']; category = cat is Map<String, dynamic> ? mobileText(cat['id']) : mobileText(cat); final sub = widget.product?['subcategory']; subcategory = sub is Map<String, dynamic> ? mobileText(sub['id']) : mobileText(sub); final images = widget.product?['images']; if (images is List && images.isNotEmpty && images.first is Map<String, dynamic>) image = mobileText((images.first as Map<String, dynamic>)['url']); }
  @override
  void dispose() { name.dispose(); nameRu.dispose(); nameTk.dispose(); description.dispose(); descriptionRu.dispose(); descriptionTk.dispose(); sku.dispose(); barcode.dispose(); brand.dispose(); super.dispose(); }
  Future<void> pick() async { final file = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 85); if (file == null) return; final bytes = await file.readAsBytes(); if (mounted) setState(() => image = 'data:${file.mimeType ?? 'image/jpeg'};base64,${base64Encode(bytes)}'); }
  Future<void> lookupBarcode() async {
    final value = barcode.text.trim();
    if (value.isEmpty || widget.barcodeLookup == null) return;
    try {
      final result = await widget.barcodeLookup!(value);
      if (!mounted) return;
      setState(() {
        if (name.text.trim().isEmpty) name.text = mobileText(result['name']);
        if (brand.text.trim().isEmpty) brand.text = mobileText(result['brand']);
        if (sku.text.trim().isEmpty) sku.text = mobileText(result['sku']);
        if (description.text.trim().isEmpty) description.text = mobileText(result['description']);
      });
    } catch (_) {}
  }
  @override
  Widget build(BuildContext context) { final filteredSubcategories = widget.subcategories.where((row) => mobileText(row['category_id']) == category).toList(growable: false); return AlertDialog(title: Text(AuthText.value(context, widget.product == null ? 'create' : 'edit')), content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: name, decoration: InputDecoration(labelText: AuthText.value(context, 'productName'))), TextField(controller: nameRu, decoration: InputDecoration(labelText: AuthText.value(context, 'nameRu'))), TextField(controller: nameTk, decoration: InputDecoration(labelText: AuthText.value(context, 'nameTk'))), TextField(controller: sku, decoration: InputDecoration(labelText: AuthText.value(context, 'sku'))), Row(children: [Expanded(child: TextField(controller: barcode, decoration: InputDecoration(labelText: AuthText.value(context, 'barcode')))), IconButton(onPressed: widget.barcodeLookup == null ? null : lookupBarcode, icon: const Icon(Icons.search), tooltip: AuthText.value(context, 'lookup'))]), TextField(controller: brand, decoration: InputDecoration(labelText: AuthText.value(context, 'brand'))), TextField(controller: description, decoration: InputDecoration(labelText: AuthText.value(context, 'description')), maxLines: 3), TextField(controller: descriptionRu, decoration: InputDecoration(labelText: AuthText.value(context, 'descriptionRu')), maxLines: 2), TextField(controller: descriptionTk, decoration: InputDecoration(labelText: AuthText.value(context, 'descriptionTk')), maxLines: 2), DropdownButtonFormField<String>(value: category.isEmpty ? null : category, items: widget.categories.map((row) => DropdownMenuItem(value: mobileText(row['id']), child: Text(mobileText(row['name'])))).toList(), onChanged: (value) => setState(() { category = value ?? ''; subcategory = ''; }), decoration: InputDecoration(labelText: AuthText.value(context, 'category'))), DropdownButtonFormField<String>(value: subcategory.isEmpty ? null : subcategory, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...filteredSubcategories.map((row) => DropdownMenuItem(value: mobileText(row['id']), child: Text(mobileText(row['name']))))], onChanged: category.isEmpty ? null : (value) => setState(() => subcategory = value ?? ''), decoration: InputDecoration(labelText: AuthText.value(context, 'subcategory'))), DropdownButtonFormField<String>(value: unit, items: const [DropdownMenuItem(value: 'piece', child: Text('piece')), DropdownMenuItem(value: 'kg', child: Text('kg')), DropdownMenuItem(value: 'l', child: Text('l')), DropdownMenuItem(value: 'm', child: Text('m')), DropdownMenuItem(value: 'box', child: Text('box'))], onChanged: (value) => setState(() => unit = value ?? 'piece'), decoration: InputDecoration(labelText: AuthText.value(context, 'unit'))), TextButton.icon(onPressed: pick, icon: const Icon(Icons.photo), label: Text(AuthText.value(context, 'productPhoto')))])), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'cancel'))), FilledButton(onPressed: () => Navigator.pop(context, {'name': name.text.trim(), 'name_ru': nameRu.text.trim(), 'name_tk': nameTk.text.trim(), 'sku': sku.text.trim(), 'barcode': barcode.text.trim(), 'brand': brand.text.trim(), 'description': description.text.trim(), 'description_ru': descriptionRu.text.trim(), 'description_tk': descriptionTk.text.trim(), 'category_id': category.isEmpty ? null : int.tryParse(category), 'subcategory_id': subcategory.isEmpty ? null : int.tryParse(subcategory), 'unit': unit, 'images': image == null ? [] : [{'url': image, 'alt_text': name.text.trim()}]}), child: Text(AuthText.value(context, 'save')))]); }
}

class FullWarehousePage extends ConsumerStatefulWidget { const FullWarehousePage({super.key}); @override ConsumerState<FullWarehousePage> createState() => _FullWarehousePageState(); }
class _FullWarehousePageState extends ConsumerState<FullWarehousePage> { List<Map<String, dynamic>> rows = []; String query = ''; String category = ''; String subcategory = ''; String availability = ''; Object? error; bool loading = true; Future<void>? _loadFuture; late final WarehouseInitialLoader _loader; WarehouseLoadDiagnostic? _diagnostic;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The first fetch reads Localizations.localeOf(context).
    if (_started) return;
    _started = true;
    _loader = ref.read(warehouseInitialLoaderProvider);
    load();
  }

  Future<void> load() {
    final current = _loadFuture;
    if (current != null) return current;
    final operation = _runLoad();
    late Future<void> guarded;
    guarded = operation.whenComplete(() {
      if (identical(_loadFuture, guarded)) _loadFuture = null;
    });
    _loadFuture = guarded;
    return guarded;
  }
  Future<void> _runLoad() async {
    if (!mounted) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final value = await _loader.load(
        onDiagnostic: (diagnostic) {
          if (kDebugMode) {
            debugPrint(
              'warehouse load: endpoint=${diagnostic.endpoint} '
              'kind=${diagnostic.kind?.name ?? (diagnostic.success ? 'success' : 'unknown')} '
              'status=${diagnostic.statusCode ?? 'transport'} attempt=${diagnostic.attempt}',
            );
          }
          if (mounted) setState(() => _diagnostic = diagnostic);
        },
        fetch: () {
        if (!mounted) return Future.value(const <Map<String, dynamic>>[]);
        final auth = ref.read(authControllerProvider);
        final api = ref.read(apiClientProvider);
        if (auth.status != AuthStatus.authenticated || auth.user == null || !api.hasToken) {
          throw const ApiError(kind: ApiErrorKind.unauthorized, message: 'Authentication is not ready');
        }
        return ref.read(fullWarehouseRepositoryProvider).summary(language: Localizations.localeOf(context).languageCode);
        },
      );
      if (mounted) setState(() {
        rows = value;
        loading = false;
        error = null;
        _diagnostic = null;
      });
    } catch (value) {
      if (mounted) setState(() {
        error = value;
        loading = false;
      });
    }
  }
  String? _diagnosticText() {
    final value = _diagnostic;
    if (value == null) return null;
    final kind = value.kind?.name ?? (value.success ? 'success' : 'unknown');
    return '${value.endpoint} · $kind · HTTP ${value.statusCode ?? 'transport'} · attempt ${value.attempt}';
  }
 @override Widget build(BuildContext context) { if (loading) return const Center(child: CircularProgressIndicator()); if (error != null && rows.isEmpty) return MobileErrorView(error: error!, onRetry: load, debugDetails: _diagnosticText()); final categories = rows.map((row) => mobileText(row['category'])).where((value) => value.isNotEmpty).toSet().toList(); final subcategories = rows.map((row) => mobileText(row['subcategory'])).where((value) => value.isNotEmpty).toSet().toList(); final visible = rows.where((row) => '${row['name'] ?? ''} ${row['sku'] ?? ''} ${row['barcode'] ?? ''}'.toLowerCase().contains(query.toLowerCase()) && (category.isEmpty || mobileText(row['category']) == category) && (subcategory.isEmpty || mobileText(row['subcategory']) == subcategory) && (availability.isEmpty || (availability == 'available' ? (mobileInt(row['available']) ?? 0) > 0 : (mobileInt(row['total']) ?? 0) == 0))).toList(growable: false); return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [Row(children: [Expanded(child: Text(AuthText.value(context, 'warehouse'), style: Theme.of(context).textTheme.headlineSmall)), IconButton(onPressed: load, icon: const Icon(Icons.refresh), tooltip: AuthText.value(context, 'refresh'))]), TextField(decoration: InputDecoration(labelText: AuthText.value(context, 'search')), onChanged: (value) => setState(() => query = value)), Wrap(spacing: 8, children: [DropdownButton<String>(value: category, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...categories.map((value) => DropdownMenuItem(value: value, child: Text(value)))], onChanged: (value) => setState(() { category = value ?? ''; subcategory = ''; })), DropdownButton<String>(value: subcategory, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...subcategories.map((value) => DropdownMenuItem(value: value, child: Text(value)))], onChanged: (value) => setState(() => subcategory = value ?? '')), DropdownButton<String>(value: availability, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), DropdownMenuItem(value: 'available', child: Text(AuthText.value(context, 'free'))), DropdownMenuItem(value: 'empty', child: Text(AuthText.value(context, 'empty')))], onChanged: (value) => setState(() => availability = value ?? ''))]), if (error != null) MobileErrorMessage(error: error!), if (visible.isEmpty) Text(AuthText.value(context, 'empty')), ...visible.map((row) => Card(child: ListTile(onTap: () => showDialog<void>(context: context, builder: (_) => AlertDialog(title: Text(mobileText(row['name'])), content: Text('${AuthText.value(context, 'total')}: ${row['total'] ?? 0}\n${AuthText.value(context, 'free')}: ${row['available'] ?? 0}\n${AuthText.value(context, 'packed')}: ${row['packed'] ?? 0}\n${AuthText.value(context, 'reserved')}: ${row['reserved'] ?? 0}'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'close')))])), title: Text(mobileText(row['name'], AuthText.value(context, 'productName'))), subtitle: Text('${AuthText.value(context, 'free')}: ${row['available'] ?? 0} · ${AuthText.value(context, 'packed')}: ${row['packed'] ?? 0} · ${AuthText.value(context, 'reserved')}: ${row['reserved'] ?? 0}'))))])); } }

class FullQrPage extends ConsumerStatefulWidget { const FullQrPage({super.key}); @override ConsumerState<FullQrPage> createState() => _FullQrPageState(); }
class _FullQrPageState extends ConsumerState<FullQrPage> {
  final adapter = DeviceQrInputAdapter();
  List<Map<String, dynamic>> requests = [];
  List<Map<String, dynamic>> products = [];
  Map<String, dynamic>? result;
  Object? error;
  String status = '';
  String product = '';
  int limit = 1000;

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { unawaited(adapter.dispose()); super.dispose(); }

  Future<void> load() async {
    try {
      final values = await Future.wait([
        ref.read(fullQrRepositoryProvider).requests(),
        ref.read(fullQrRepositoryProvider).eligibleProducts(),
        ref.read(fullQrRepositoryProvider).limits(),
      ]);
      if (mounted) setState(() {
        requests = values[0] as List<Map<String, dynamic>>;
        products = values[1] as List<Map<String, dynamic>>;
        limit = mobileInt((values[2] as Map<String, dynamic>)['max_request_quantity']) ?? 1000;
        error = null;
      });
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  Future<void> requestQr() async {
    final value = await showDialog<Map<String, dynamic>>(context: context, builder: (_) => QrRequestDialog(products: products, limit: limit));
    if (value == null) return;
    try {
      await ref.read(fullQrRepositoryProvider).request(productId: value['product_id'] as int, quantity: value['quantity'] as int, note: mobileText(value['note']), idempotencyKey: mobileKey());
      await load();
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  Future<void> lookup(String token) async {
    try {
      final normalized = normalizeQrToken(token);
      setState(() { result = null; error = null; });
      final value = await ref.read(fullQrRepositoryProvider).lookup(normalized);
      if (mounted) setState(() => result = value);
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  Future<void> input(Future<String?> Function() action) async {
    try {
      final value = await action();
      if (value != null) await lookup(value);
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  @override
  Widget build(BuildContext context) {
    final visible = requests.where((row) => (status.isEmpty || mobileText(row['status']) == status) && (product.isEmpty || mobileText((row['product'] as Map<String, dynamic>?)?['id']) == product)).toList(growable: false);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [Expanded(child: Text(AuthText.value(context, 'qrRequests'), style: Theme.of(context).textTheme.headlineSmall)), IconButton(onPressed: requestQr, icon: const Icon(Icons.add))]),
      Wrap(spacing: 8, children: [DropdownButton<String>(value: status, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...requests.map((row) => DropdownMenuItem(value: mobileText(row['status']), child: Text(mobileText(row['status']))))], onChanged: (value) => setState(() => status = value ?? '')), DropdownButton<String>(value: product, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...products.map((row) => DropdownMenuItem(value: mobileText(row['id']), child: Text(mobileText(row['name']))))], onChanged: (value) => setState(() => product = value ?? ''))]),
      if (error != null) MobileErrorMessage(error: error!),
      if (visible.isEmpty) Text(AuthText.value(context, 'empty')),
      ...visible.map((row) => Card(child: ListTile(title: Text(mobileText((row['product'] as Map<String, dynamic>?)?['name'], AuthText.value(context, 'productName'))), subtitle: Text('${AuthText.value(context, 'requested')}: ${row['requested_quantity'] ?? 0} · ${AuthText.value(context, 'issued')}: ${row['issued_quantity'] ?? 0} · ${mobileText(row['status'])}')))),
      const Divider(),
      Row(children: [Expanded(child: FilledButton.icon(onPressed: () => input(() => adapter.scanCamera(context)), icon: const Icon(Icons.camera_alt), label: Text(AuthText.value(context, 'scan')))), const SizedBox(width: 8), Expanded(child: OutlinedButton.icon(onPressed: () => input(adapter.pickImageFile), icon: const Icon(Icons.file_open), label: Text(AuthText.value(context, 'loadFile'))))]),
      if (result != null) Card(child: ListTile(title: Text(mobileText(result!['product_name'], AuthText.value(context, 'unknownQr'))), subtitle: Text(result!['authentic'] == true ? AuthText.value(context, 'available') : AuthText.value(context, 'unavailable')))),
    ]);
  }
}
class QrRequestDialog extends StatefulWidget { const QrRequestDialog({super.key, required this.products, required this.limit}); final List<Map<String, dynamic>> products; final int limit; @override State<QrRequestDialog> createState() => _QrRequestDialogState(); }
class _QrRequestDialogState extends State<QrRequestDialog> { int? product; final quantity = TextEditingController(text: '1'); final note = TextEditingController(); @override void dispose() { quantity.dispose(); note.dispose(); super.dispose(); } @override Widget build(BuildContext context) => AlertDialog(title: Text(AuthText.value(context, 'requestQr')), content: Column(mainAxisSize: MainAxisSize.min, children: [DropdownButtonFormField<int>(value: product, items: widget.products.map((row) => DropdownMenuItem(value: mobileInt(row['id']), child: Text(mobileText(row['name'])))).toList(), onChanged: (value) => setState(() => product = value), decoration: InputDecoration(labelText: AuthText.value(context, 'productName'))), TextField(controller: quantity, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: AuthText.value(context, 'quantity'))), TextField(controller: note, decoration: InputDecoration(labelText: AuthText.value(context, 'note')))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'cancel'))), FilledButton(onPressed: product == null ? null : () { final count = int.tryParse(quantity.text); if (count != null && count > 0 && count <= widget.limit) Navigator.pop(context, {'product_id': product, 'quantity': count, 'note': note.text}); }, child: Text(AuthText.value(context, 'send')))]); }

class FullPackagingPage extends ConsumerStatefulWidget { const FullPackagingPage({super.key, required this.organizationId}); final int? organizationId; @override ConsumerState<FullPackagingPage> createState() => _FullPackagingPageState(); }
class _FullPackagingPageState extends ConsumerState<FullPackagingPage> { List<Map<String, dynamic>> rows = []; String query = ''; String status = ''; Object? error; bool loading = true; @override void initState() { super.initState(); load(); } Future<void> load() async { try { final value = await ref.read(fullPackagingRepositoryProvider).instances(); if (mounted) setState(() { rows = value; loading = false; error = null; }); } catch (value) { if (mounted) setState(() { error = value; loading = false; }); } } List<Map<String, dynamic>> get visible => rows.where((row) { final package = row['packaging']; final name = package is Map<String, dynamic> ? mobileText(package['name']) : ''; return (query.isEmpty || name.toLowerCase().contains(query.toLowerCase()) || mobileText(row['product_id']).contains(query)) && (status.isEmpty || mobileText(row['status']) == status); }).toList(growable: false); Future<void> create() async { if (widget.organizationId == null) return; final value = await showDialog<Map<String, int>>(context: context, builder: (_) => const PackagingCreateDialog()); if (value == null) return; try { await ref.read(fullPackagingRepositoryProvider).create({'organization_id': widget.organizationId, 'product_id': value['product_id'], 'packaging_id': value['packaging_id'], 'count': value['count']}, idempotencyKey: mobileKey()); await load(); } catch (value) { if (mounted) setState(() => error = value); } } Future<void> showDetails(Map<String, dynamic> row) => showDialog<void>(context: context, builder: (_) { final children = (row['children'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().toList() ?? const <Map<String, dynamic>>[]; final contents = (row['qr_contents'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().toList() ?? const <Map<String, dynamic>>[]; return AlertDialog(title: Text(AuthText.value(context, 'contents')), content: Text('${AuthText.value(context, 'quantity')}: ${row['content_count'] ?? contents.length}\n${AuthText.value(context, 'packaging')}: ${children.length}'), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'close')))]); }); Future<void> showQr(Map<String, dynamic> row) async { final token = mobileText(row['token']); if (token.isEmpty) return; try { final bytes = await ref.read(fullPackagingRepositoryProvider).qrImage(token); if (!mounted) return; await showDialog<void>(context: context, builder: (_) => AlertDialog(title: Text(AuthText.value(context, 'packaging')), content: Image.memory(Uint8List.fromList(bytes)), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'close')))])); } catch (value) { if (mounted) setState(() => error = value); } } Future<void> operation(Map<String, dynamic> row, String value) async { if (value == 'qr') return showQr(row); final id = mobileInt(row['id']); if (id == null) return; final children = (row['children'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().map((item) => mobileInt(item['id'])).whereType<int>().toList() ?? const <int>[]; try { final repo = ref.read(fullPackagingRepositoryProvider); if (value == 'open') await repo.open(id, idempotencyKey: mobileKey()); if (value == 'aggregate' && children.isNotEmpty) await repo.aggregate(id, {'child_ids': children}, idempotencyKey: mobileKey()); if (value == 'split' && children.isNotEmpty) await repo.split(id, {'child_ids': children}, idempotencyKey: mobileKey()); await load(); } catch (value) { if (mounted) setState(() => error = value); } } Future<void> repack() async { if (widget.organizationId == null) return; final value = await showDialog<Map<String, dynamic>>(context: context, builder: (_) => const RepackDialog()); if (value == null) return; try { await ref.read(fullPackagingRepositoryProvider).repack({...value, 'organization_id': widget.organizationId}, idempotencyKey: mobileKey()); await load(); } catch (value) { if (mounted) setState(() => error = value); } } @override Widget build(BuildContext context) { if (loading) return const Center(child: CircularProgressIndicator()); if (error != null && rows.isEmpty) return MobileErrorView(error: error!, onRetry: load); return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [Row(children: [Expanded(child: Text(AuthText.value(context, 'packaging'), style: Theme.of(context).textTheme.headlineSmall)), IconButton(onPressed: create, icon: const Icon(Icons.add))]), TextField(decoration: InputDecoration(labelText: AuthText.value(context, 'search')), onChanged: (value) => setState(() => query = value)), Row(children: [DropdownButton<String>(value: status, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...rows.map((row) => DropdownMenuItem(value: mobileText(row['status']), child: Text(mobileText(row['status']))))], onChanged: (value) => setState(() => status = value ?? '')), const SizedBox(width: 8), TextButton.icon(onPressed: repack, icon: const Icon(Icons.recycling), label: Text(AuthText.value(context, 'repack')))]), if (error != null) MobileErrorMessage(error: error!), if (visible.isEmpty) Text(AuthText.value(context, 'empty')), ...visible.map((row) { final package = row['packaging']; final name = package is Map<String, dynamic> ? mobileText(package['name']) : mobileText(row['token']); return Card(child: ListTile(onTap: () => showDetails(row), title: Text(name), subtitle: Text('${mobileText(row['status'])} · ${AuthText.value(context, 'quantity')}: ${row['content_count'] ?? 0}'), trailing: PopupMenuButton<String>(onSelected: (value) => operation(row, value), itemBuilder: (_) => [PopupMenuItem(value: 'qr', child: Text(AuthText.value(context, 'qr'))), PopupMenuItem(value: 'open', child: Text(AuthText.value(context, 'open'))), PopupMenuItem(value: 'aggregate', child: Text(AuthText.value(context, 'aggregate'))), PopupMenuItem(value: 'split', child: Text(AuthText.value(context, 'split')))]))); })])); } }
class PackagingCreateDialog extends StatefulWidget { const PackagingCreateDialog({super.key}); @override State<PackagingCreateDialog> createState() => _PackagingCreateDialogState(); }
class _PackagingCreateDialogState extends State<PackagingCreateDialog> { final product = TextEditingController(); final type = TextEditingController(); final count = TextEditingController(text: '1'); @override void dispose() { product.dispose(); type.dispose(); count.dispose(); super.dispose(); } @override Widget build(BuildContext context) => AlertDialog(title: Text(AuthText.value(context, 'newPackaging')), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: product, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: AuthText.value(context, 'productName'))), TextField(controller: type, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: AuthText.value(context, 'packagingType'))), TextField(controller: count, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: AuthText.value(context, 'quantity')))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'cancel'))), FilledButton(onPressed: () { final p = int.tryParse(product.text); final t = int.tryParse(type.text); final c = int.tryParse(count.text); if (p != null && t != null && c != null && c > 0) Navigator.pop(context, {'product_id': p, 'packaging_id': t, 'count': c}); }, child: Text(AuthText.value(context, 'create')))]); }
class RepackDialog extends StatefulWidget { const RepackDialog({super.key}); @override State<RepackDialog> createState() => _RepackDialogState(); }
class _RepackDialogState extends State<RepackDialog> { final packaging = TextEditingController(); final product = TextEditingController(); final sources = TextEditingController(); @override void dispose() { packaging.dispose(); product.dispose(); sources.dispose(); super.dispose(); } @override Widget build(BuildContext context) => AlertDialog(title: Text(AuthText.value(context, 'repack')), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: packaging, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: AuthText.value(context, 'packagingType'))), TextField(controller: product, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: AuthText.value(context, 'productName'))), TextField(controller: sources, decoration: const InputDecoration(labelText: 'source_ids'))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'cancel'))), FilledButton(onPressed: () { final p = int.tryParse(packaging.text); final productId = int.tryParse(product.text); final ids = sources.text.split(',').map((value) => int.tryParse(value.trim())).whereType<int>().toList(); if (p != null && productId != null && ids.isNotEmpty) Navigator.pop(context, {'packaging_id': p, 'product_id': productId, 'source_ids': ids}); }, child: Text(AuthText.value(context, 'repack')))]); }

class FullTransfersPage extends ConsumerStatefulWidget { const FullTransfersPage({super.key, required this.user}); final CurrentUser user; @override ConsumerState<FullTransfersPage> createState() => _FullTransfersPageState(); }
class _FullTransfersPageState extends ConsumerState<FullTransfersPage> { List<Map<String, dynamic>> rows = []; List<Map<String, dynamic>> warehouse = []; List<Map<String, dynamic>> catalog = []; TransferFilter filter = const TransferFilter(); final from = TextEditingController(); final to = TextEditingController(); late final WarehouseInitialLoader _warehouseLoader; Object? error; bool loading = true; @override void initState() { super.initState(); _warehouseLoader = ref.read(warehouseInitialLoaderProvider); load(); } @override void dispose() { from.dispose(); to.dispose(); super.dispose(); } bool get canSend => roleForUser(widget.user) != MobileRole.retailer; Future<void> load() async { try { final values = await Future.wait([ref.read(fullTransferRepositoryProvider).list(), _warehouseLoader.load(fetch: () => ref.read(fullWarehouseRepositoryProvider).summary()), ref.read(organizationRepositoryProvider).catalog()]); if (mounted) setState(() { rows = values[0]; warehouse = values[1]; catalog = values[2]; loading = false; error = null; }); } catch (value) { if (mounted) setState(() { error = value; loading = false; }); } } List<Map<String, dynamic>> get visible => filterTransfers(rows, filter); Future<void> create() async { if (!canSend || widget.user.organizations.isEmpty) return; final source = widget.user.organizations.first; final sourceType = mobileText(source.organizationType); final sourceRows = warehouse.where((row) => mobileInt(row['org']) == source.id && (mobileInt(row['available']) ?? 0) > 0).toList(growable: false); final recipients = catalog.where((row) { final type = mobileText(row['organization_type']); return mobileInt(row['id']) != source.id && (sourceType == 'manufacturer' ? type == 'dealer' || type == 'retailer' : sourceType == 'dealer' && type == 'retailer'); }).toList(growable: false); final value = await showDialog<Map<String, dynamic>>(context: context, builder: (_) => TransferCreateDialog(products: sourceRows, recipients: recipients)); if (value == null) return; try { final packed = value.remove('packed') == true; if (packed) { await ref.read(fullTransferRepositoryProvider).packagingTransfer(value, idempotencyKey: mobileKey()); } else { await ref.read(fullTransferRepositoryProvider).create(value, idempotencyKey: mobileKey()); } await load(); } catch (value) { if (mounted) setState(() => error = value); } } @override Widget build(BuildContext context) { if (loading) return const Center(child: CircularProgressIndicator()); if (error != null && rows.isEmpty) return MobileErrorView(error: error!, onRetry: load); return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [Row(children: [Expanded(child: Text(AuthText.value(context, 'transfers'), style: Theme.of(context).textTheme.headlineSmall)), if (canSend) IconButton(onPressed: create, icon: const Icon(Icons.add))]), Column(children: [Row(children: [Expanded(child: TextField(controller: from, decoration: InputDecoration(labelText: AuthText.value(context, 'from')), onChanged: (value) => setState(() => filter = TransferFilter(status: filter.status, product: filter.product, source: filter.source, target: filter.target, from: value, to: to.text)))), const SizedBox(width: 8), Expanded(child: TextField(controller: to, decoration: InputDecoration(labelText: AuthText.value(context, 'to')), onChanged: (value) => setState(() => filter = TransferFilter(status: filter.status, product: filter.product, source: filter.source, target: filter.target, from: from.text, to: value))))]), Row(children: [DropdownButton<String>(value: filter.status, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...rows.map((row) => DropdownMenuItem(value: mobileText(row['status']), child: Text(mobileText(row['status']))))], onChanged: (value) => setState(() => filter = TransferFilter(status: value ?? '', product: filter.product, source: filter.source, target: filter.target, from: from.text, to: to.text))), DropdownButton<String>(value: filter.product, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...rows.map((row) => DropdownMenuItem(value: mobileText(row['product']), child: Text(mobileText(row['product']))))], onChanged: (value) => setState(() => filter = TransferFilter(status: filter.status, product: value ?? '', source: filter.source, target: filter.target, from: from.text, to: to.text)))])]), if (error != null) MobileErrorMessage(error: error!), if (visible.isEmpty) Text(AuthText.value(context, 'empty')), ...visible.map((row) => Card(child: ListTile(title: Text(mobileText(row['product'], AuthText.value(context, 'transfers'))), subtitle: Text('${mobileText(row['source'])} → ${mobileText(row['target'])} · ${mobileText(row['status'], AuthText.value(context, 'automaticAccepted'))}'), trailing: Text(mobileText(row['quantity'], '0')))))])); } }
class TransferCreateDialog extends StatefulWidget { const TransferCreateDialog({super.key, required this.products, required this.recipients}); final List<Map<String, dynamic>> products; final List<Map<String, dynamic>> recipients; @override State<TransferCreateDialog> createState() => _TransferCreateDialogState(); }
class _TransferCreateDialogState extends State<TransferCreateDialog> { String? product; String? recipient; bool packed = false; final quantity = TextEditingController(text: '1'); @override void dispose() { quantity.dispose(); super.dispose(); } @override Widget build(BuildContext context) { Map<String, dynamic>? row; for (final item in widget.products) { if ('${item['org']}:${item['id']}' == product) row = item; } final targetRecipient = recipient; return AlertDialog(title: Text(AuthText.value(context, 'newTransfer')), content: Column(mainAxisSize: MainAxisSize.min, children: [DropdownButtonFormField<String>(value: product, items: widget.products.map((item) => DropdownMenuItem(value: '${item['org']}:${item['id']}', child: Text(mobileText(item['name'])))).toList(), onChanged: (value) => setState(() => product = value), decoration: InputDecoration(labelText: AuthText.value(context, 'productName'))), DropdownButtonFormField<String>(value: recipient, items: widget.recipients.map((item) => DropdownMenuItem(value: mobileText(item['id']), child: Text(mobileText(item['name'])))).toList(), onChanged: (value) => setState(() => recipient = value), decoration: InputDecoration(labelText: AuthText.value(context, 'target'))), DropdownButtonFormField<bool>(value: packed, items: [DropdownMenuItem(value: false, child: Text(AuthText.value(context, 'products'))), DropdownMenuItem(value: true, child: Text(AuthText.value(context, 'packaging')))], onChanged: (value) => setState(() => packed = value ?? false), decoration: InputDecoration(labelText: AuthText.value(context, 'type'))), TextField(controller: quantity, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: AuthText.value(context, 'quantity')))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'cancel'))), FilledButton(onPressed: row == null || targetRecipient == null ? null : () { final count = int.tryParse(quantity.text); if (count == null || count < 1) return; final ids = product!.split(':'); final body = <String, dynamic>{'source_organization_id': mobileInt(row!['org']), 'target_organization_id': int.parse(targetRecipient), 'product_id': int.parse(ids.last), 'packed': packed}; if (packed) { final boxes = (row['boxes'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().take(count).toList() ?? const []; if (boxes.isEmpty) return; body.addAll({'packaging_ids': boxes.map((box) => mobileInt(box['id'])).whereType<int>().toList()}); } else { body['quantity'] = count; } Navigator.pop(context, body); }, child: Text(AuthText.value(context, 'send')))]); } }

class FullSalesPage extends ConsumerStatefulWidget { const FullSalesPage({super.key}); @override ConsumerState<FullSalesPage> createState() => _FullSalesPageState(); }
class _FullSalesPageState extends ConsumerState<FullSalesPage> {
  String? token;
  final name = TextEditingController();
  String phone = '';
  final adapter = DeviceQrInputAdapter();
  Map<String, dynamic>? card;
  List<Map<String, dynamic>> history = [];
  String mode = 'anonymous';
  Object? error;
  bool loading = true;
  @override void initState() { super.initState(); load(); }
  @override void dispose() { name.dispose(); unawaited(adapter.dispose()); super.dispose(); }
  Future<void> load() async { try { final value = await ref.read(fullHistoryRepositoryProvider).list(); if (mounted) setState(() { history = workspaceRowsFrom(value).where((row) => ['sale', 'reserve'].contains(historyActionKey(row))).toList(growable: false); loading = false; }); } catch (value) { if (mounted) setState(() { error = value; loading = false; }); } }
  Future<void> scan(String value) async { try { final normalized = normalizeQrToken(value); setState(() { token = normalized; card = null; error = null; }); final result = await ref.read(fullSalesRepositoryProvider).scan(normalized); if (mounted) setState(() => card = result); } catch (value) { if (mounted) setState(() => error = value); } }
  Future<void> input(Future<String?> Function() action) async { try { final value = await action(); if (value != null) await scan(value); } catch (value) { if (mounted) setState(() => error = value); } }
  Future<void> sell() async { if (card == null || token == null || (mode == 'personal_data' && normalizeTurkmenPhone(phone) == null)) return; try { final body = <String, dynamic>{'qr_token': token!, 'mode': mode, 'kind': card!['kind'] ?? 'item'}; if (mode == 'personal_data') body.addAll({'buyer_name': name.text.trim(), 'buyer_phone': normalizeTurkmenPhone(phone), 'buyer_consent': true}); await ref.read(fullSalesRepositoryProvider).create(body, idempotencyKey: mobileKey()); setState(() { card = null; token = null; }); await load(); } catch (value) { if (mounted) setState(() => error = value); } }
  @override Widget build(BuildContext context) { if (loading) return const Center(child: CircularProgressIndicator()); final phoneValid = normalizeTurkmenPhone(phone) != null; return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [Text(AuthText.value(context, 'salesHistory'), style: Theme.of(context).textTheme.headlineSmall), Row(children: [Expanded(child: FilledButton.icon(onPressed: () => input(() => adapter.scanCamera(context)), icon: const Icon(Icons.camera_alt), label: Text(AuthText.value(context, 'scan')))), const SizedBox(width: 8), Expanded(child: OutlinedButton.icon(onPressed: () => input(adapter.pickImageFile), icon: const Icon(Icons.file_open), label: Text(AuthText.value(context, 'loadFile'))))]), if (error != null) MobileErrorMessage(error: error!), if (card != null) Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(mobileText((card!['product'] as Map<String, dynamic>?)?['name'], AuthText.value(context, 'productName')), style: Theme.of(context).textTheme.titleLarge), Text('${AuthText.value(context, 'status')}: ${mobileText(card!['qr_status'], mobileText(card!['status']))}'), DropdownButton<String>(value: mode, items: [DropdownMenuItem(value: 'anonymous', child: Text(AuthText.value(context, 'anonymous'))), DropdownMenuItem(value: 'registered', child: Text(AuthText.value(context, 'registered'))), DropdownMenuItem(value: 'personal_data', child: Text(AuthText.value(context, 'personalData')))], onChanged: card!['can_sell'] == true ? (value) => setState(() => mode = value ?? 'anonymous') : null), if (mode == 'personal_data') ...[TextField(controller: name, decoration: InputDecoration(labelText: AuthText.value(context, 'displayName'))), TurkmenPhoneField(value: phone, labelText: AuthText.value(context, 'phoneHint'), onChanged: (value) => setState(() => phone = value), onInvalid: () {}),], FilledButton(onPressed: card!['can_sell'] == true && (mode != 'personal_data' || phoneValid) ? sell : null, child: Text(AuthText.value(context, 'sell')))]))), if (history.isEmpty) Text(AuthText.value(context, 'empty')), ...history.map((row) => ListTile(title: Text(mobileText(row['product'], AuthText.value(context, 'salesHistory'))), subtitle: Text('${AuthText.historyOperation(context, historyActionKey(row))} · ${AuthText.historyStatus(context, historyStatusKey(row['status']))} · ${formatHistoryDate(row['created_at'])}')))])); }
}

class FullHistoryPage extends ConsumerStatefulWidget { const FullHistoryPage({super.key}); @override ConsumerState<FullHistoryPage> createState() => _FullHistoryPageState(); }
class _FullHistoryPageState extends ConsumerState<FullHistoryPage> { List<Map<String, dynamic>> rows = []; List<Map<String, dynamic>> visible = []; final from = TextEditingController(); final to = TextEditingController(); String operation = ''; String product = ''; String status = ''; Object? error; bool loading = true; @override void initState() { super.initState(); load(); } @override void dispose() { from.dispose(); to.dispose(); super.dispose(); } Future<void> load() async { try { final response = await ref.read(fullHistoryRepositoryProvider).list(from: from.text, to: to.text); final value = workspaceRowsFrom(response); if (mounted) setState(() { rows = value; visible = filterHistory(value, HistoryFilter(from: from.text, to: to.text, operation: operation, product: product, status: status)); loading = false; error = null; }); } catch (value) { if (mounted) setState(() { error = value; loading = false; }); } } void apply() => setState(() => visible = filterHistory(rows, HistoryFilter(from: from.text, to: to.text, operation: operation, product: product, status: status))); @override Widget build(BuildContext context) { if (loading) return const Center(child: CircularProgressIndicator()); if (error != null && rows.isEmpty) return MobileErrorView(error: error!, onRetry: load); final operations = rows.map(historyActionKey).toSet().toList(); final products = rows.map((row) => mobileText(row['product'])).where((value) => value.isNotEmpty).toSet().toList(); final statuses = rows.map((row) => mobileText(row['status'])).where((value) => value.isNotEmpty).toSet().toList(); return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [Text(AuthText.value(context, 'history'), style: Theme.of(context).textTheme.headlineSmall), Row(children: [Expanded(child: TextField(controller: from, decoration: InputDecoration(labelText: AuthText.value(context, 'from')))), const SizedBox(width: 8), Expanded(child: TextField(controller: to, decoration: InputDecoration(labelText: AuthText.value(context, 'to'))))]), Wrap(spacing: 8, children: [DropdownButton<String>(value: operation, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...operations.map((value) => DropdownMenuItem(value: value, child: Text(AuthText.historyOperation(context, historyOperationKey(value)))))], onChanged: (value) { operation = value ?? ''; apply(); }), DropdownButton<String>(value: product, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...products.map((value) => DropdownMenuItem(value: value, child: Text(value)))], onChanged: (value) { product = value ?? ''; apply(); }), DropdownButton<String>(value: status, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...statuses.map((value) => DropdownMenuItem(value: value, child: Text(AuthText.historyStatus(context, historyStatusKey(value)))))], onChanged: (value) { status = value ?? ''; apply(); }), TextButton(onPressed: () { from.clear(); to.clear(); operation = ''; product = ''; status = ''; load(); }, child: Text(AuthText.value(context, 'reset'))), FilledButton(onPressed: load, child: Text(AuthText.value(context, 'filter')))]), if (error != null) MobileErrorMessage(error: error!), if (visible.isEmpty) Text(AuthText.value(context, 'empty')), ...visible.map((row) => Card(child: ListTile(onTap: () => showDialog<void>(context: context, builder: (_) => AlertDialog(title: Text(AuthText.historyOperation(context, historyOperationKey(historyActionKey(row)))), content: SingleChildScrollView(child: historyDetails(context, row)), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'close')))])), title: Text(AuthText.historyOperation(context, historyOperationKey(historyActionKey(row)))), subtitle: Text('${mobileText(row['product'])} · ${formatHistoryDate(row['created_at'])}'))))])); } }

class FullBuyerPage extends ConsumerStatefulWidget {
  const FullBuyerPage({super.key, this.startAction});
  final QrStartAction? startAction;
  @override ConsumerState<FullBuyerPage> createState() => _FullBuyerPageState();
}
class _FullBuyerPageState extends ConsumerState<FullBuyerPage> {
  final adapter = DeviceQrInputAdapter();
  String? token;
  Map<String, dynamic>? publicResult;
  Map<String, dynamic>? card;
  Object? error;
  @override void initState() { super.initState(); if (widget.startAction != null) WidgetsBinding.instance.addPostFrameCallback((_) => input(widget.startAction == QrStartAction.camera ? () => adapter.scanCamera(context) : adapter.pickImageFile)); }
  @override void dispose() { unawaited(adapter.dispose()); super.dispose(); }
  Future<void> lookup(String value) async { try { final normalized = normalizeQrToken(value); setState(() { token = normalized; publicResult = null; card = null; error = null; }); final publicValue = await ref.read(fullQrRepositoryProvider).lookup(normalized); Map<String, dynamic>? sale; try { sale = await ref.read(fullSalesRepositoryProvider).scan(normalized); } catch (_) {} if (mounted) setState(() { publicResult = publicValue; card = sale; }); } catch (value) { if (mounted) setState(() => error = value); } }
  Future<void> input(Future<String?> Function() action) async { try { final value = await action(); if (value != null) await lookup(value); } catch (value) { if (mounted) setState(() => error = value); } }
  Future<void> confirm() async { final sale = card?['sale']; final saleId = sale is Map<String, dynamic> ? mobileInt(sale['id']) : null; if (saleId == null || token == null) return; try { await ref.read(fullSalesRepositoryProvider).confirm(saleId, qrToken: token!, idempotencyKey: mobileKey()); await lookup(token!); } catch (value) { if (mounted) setState(() => error = value); } }
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [Text(AuthText.value(context, 'scan'), style: Theme.of(context).textTheme.headlineSmall), Row(children: [Expanded(child: FilledButton.icon(onPressed: () => input(() => adapter.scanCamera(context)), icon: const Icon(Icons.camera_alt), label: Text(AuthText.value(context, 'scan')))), const SizedBox(width: 8), Expanded(child: OutlinedButton.icon(onPressed: () => input(adapter.pickImageFile), icon: const Icon(Icons.file_open), label: Text(AuthText.value(context, 'loadFile'))))]), if (error != null) MobileErrorMessage(error: error!), if (publicResult != null) Card(child: ListTile(title: Text(mobileText(publicResult!['product_name'], AuthText.value(context, 'unknownQr'))), subtitle: Text(publicResult!['authentic'] == true ? AuthText.value(context, 'available') : AuthText.value(context, 'unavailable')))), if (card != null && card!['can_confirm'] == true) FilledButton(onPressed: confirm, child: Text(AuthText.value(context, 'confirmPurchase')))]);
}

final fullProductRepositoryProvider = Provider<ProductRepository>((ref) => ProductRepository(ref.watch(apiClientProvider)));
final fullWarehouseRepositoryProvider = Provider<WarehouseRepository>((ref) => WarehouseRepository(ref.watch(apiClientProvider)));
final warehouseInitialLoaderProvider = Provider<WarehouseInitialLoader>((ref) => WarehouseInitialLoader());
final fullPackagingRepositoryProvider = Provider<PackagingRepository>((ref) => PackagingRepository(ref.watch(apiClientProvider)));
final fullTransferRepositoryProvider = Provider<TransferRepository>((ref) => TransferRepository(ref.watch(apiClientProvider)));
final fullSalesRepositoryProvider = Provider<SalesRepository>((ref) => SalesRepository(ref.watch(apiClientProvider)));
final fullHistoryRepositoryProvider = Provider<HistoryRepository>((ref) => HistoryRepository(ref.watch(apiClientProvider)));
final fullQrRepositoryProvider = Provider<QrRepository>((ref) => QrRepository(ref.watch(apiClientProvider)));

final organizationRepositoryProvider = Provider<OrganizationRepository>((ref) => OrganizationRepository(ref.watch(apiClientProvider)));

class MobileErrorView extends StatelessWidget {
  const MobileErrorView({super.key, required this.error, required this.onRetry, this.debugDetails});
  final Object error;
  final VoidCallback onRetry;
  final String? debugDetails;
  @override
  Widget build(BuildContext context) => Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
    Text(AuthText.error(context, error)),
    if (kDebugMode && error is ApiError) Text('HTTP ${(error as ApiError).statusCode ?? 'transport'} · ${(error as ApiError).endpoint ?? 'unknown'}'),
    if (kDebugMode && debugDetails != null) Text(debugDetails!),
    FilledButton(onPressed: onRetry, child: Text(AuthText.value(context, 'retry'))),
  ]));
}
class MobileErrorMessage extends StatelessWidget { const MobileErrorMessage({super.key, required this.error}); final Object error; @override Widget build(BuildContext context) => Text(AuthText.error(context, error), style: TextStyle(color: Theme.of(context).colorScheme.error)); }

/// Mobile equivalent of the web PackagingPanel. It uses the grouped endpoint
/// so capacity, nested children and sent shipment history stay identical to web.
class FullPackagingParityPage extends ConsumerStatefulWidget {
  const FullPackagingParityPage({super.key, required this.organizationId});
  final int? organizationId;
  @override
  ConsumerState<FullPackagingParityPage> createState() => _FullPackagingParityPageState();
}

class _FullPackagingParityPageState extends ConsumerState<FullPackagingParityPage> {
  List<Map<String, dynamic>> groups = const [];
  List<Map<String, dynamic>> sent = const [];
  List<Map<String, dynamic>> products = const [];
  List<Map<String, dynamic>> types = const [];
  final selected = <int>{};
  Object? error;
  bool loading = true;
  bool _started = false;

  @override
  void initState() { super.initState(); }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    load();
  }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final packaging = ref.read(fullPackagingRepositoryProvider);
      final values = await Future.wait<dynamic>([
        packaging.groups(language: Localizations.localeOf(context).languageCode),
        packaging.types(),
        ref.read(fullProductRepositoryProvider).list(),
      ]);
      final groupResponse = values[0] as Map<String, dynamic>;
      if (mounted) setState(() {
        groups = (groupResponse['stock'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().toList(growable: false) ?? const [];
        sent = (groupResponse['sent'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().toList(growable: false) ?? const [];
        types = values[1] as List<Map<String, dynamic>>;
        products = values[2] as List<Map<String, dynamic>>;
        selected.clear();
        loading = false;
      });
    } catch (value) {
      if (mounted) setState(() { error = value; loading = false; });
    }
  }

  Future<void> create() async {
    if (widget.organizationId == null) return;
    final value = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (_) => PackagingParityCreateDialog(products: products, types: types),
    );
    if (value == null) return;
    try {
      await ref.read(fullPackagingRepositoryProvider).create({...value, 'organization_id': widget.organizationId}, idempotencyKey: mobileKey());
      await load();
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  Future<void> operate(int id, String operation, [List<int> childIds = const []]) async {
    try {
      final repository = ref.read(fullPackagingRepositoryProvider);
      if (operation == 'open') await repository.open(id, idempotencyKey: mobileKey());
      if (operation == 'aggregate') await repository.aggregate(id, {'child_ids': childIds}, idempotencyKey: mobileKey());
      if (operation == 'split') await repository.split(id, {'child_ids': childIds}, idempotencyKey: mobileKey());
      await load();
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  Future<void> repack() async {
    if (widget.organizationId == null || selected.isEmpty) return;
    final value = await showDialog<Map<String, int>>(
      context: context,
      builder: (_) => PackagingParityRepackDialog(products: products, types: types),
    );
    if (value == null) return;
    try {
      await ref.read(fullPackagingRepositoryProvider).repack({
        ...value,
        'organization_id': widget.organizationId,
        'source_ids': selected.toList(growable: false),
      }, idempotencyKey: mobileKey());
      await load();
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  Future<void> showQr(String token) async {
    try {
      final bytes = await ref.read(fullPackagingRepositoryProvider).qrImage(token);
      if (!mounted) return;
      await showDialog<void>(context: context, builder: (_) => AlertDialog(content: Image.memory(Uint8List.fromList(bytes)), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'close')))]));
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null && groups.isEmpty && sent.isEmpty) return MobileErrorView(error: error!, onRetry: load);
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [Expanded(child: Text(AuthText.value(context, 'packaging'), style: Theme.of(context).textTheme.headlineSmall)), IconButton(onPressed: create, icon: const Icon(Icons.add), tooltip: AuthText.value(context, 'create'))]),
        if (error != null) MobileErrorMessage(error: error!),
        ...groups.map((group) {
          final items = (group['items'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().toList(growable: false) ?? const <Map<String, dynamic>>[];
          return Card(
            child: ExpansionTile(
              title: Text('${mobileText(group['product'], AuthText.value(context, 'productName'))} · ${mobileText(group['type'])}'),
              subtitle: Text('${AuthText.value(context, 'quantity')}: ${group['capacity'] ?? 0} × ${items.length}'),
              children: items.map((item) {
                final id = mobileInt(item['id']);
                final children = (item['children'] as List<dynamic>?)
                        ?.whereType<Map<String, dynamic>>()
                        .map((value) => mobileInt(value['id']))
                        .whereType<int>()
                        .toList() ??
                    const <int>[];
                return ListTile(
                  leading: Checkbox(
                    value: id != null && selected.contains(id),
                    onChanged: id == null
                        ? null
                        : (value) => setState(() {
                            if (value == true) {
                              selected.add(id);
                            } else {
                              selected.remove(id);
                            }
                          }),
                  ),
                  title: Text('#${id ?? ''}'),
                  subtitle: Text('${mobileText(item['status'])} · ${AuthText.value(context, 'quantity')}: ${group['capacity'] ?? 0}'),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        onPressed: mobileText(item['token']).isEmpty
                            ? null
                            : () => showQr(mobileText(item['token'])),
                        icon: const Icon(Icons.qr_code),
                      ),
                      if (item['status'] == 'sealed')
                        IconButton(
                          onPressed: id == null ? null : () => operate(id, 'open'),
                          icon: const Icon(Icons.lock_open),
                        ),
                    ],
                  ),
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: Text(AuthText.value(context, 'contents')),
                      content: Text(
                        '${AuthText.value(context, 'quantity')}: ${item['content_count'] ?? group['capacity'] ?? 0}\n${AuthText.value(context, 'packaging')}: ${children.length}',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(AuthText.value(context, 'close')),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          );
        }),
        if (selected.isNotEmpty) Wrap(spacing: 8, children: [FilledButton(onPressed: selected.length > 1 ? () => operate(selected.first, 'aggregate', selected.skip(1).toList()) : null, child: Text(AuthText.value(context, 'aggregate'))), OutlinedButton(onPressed: repack, child: Text(AuthText.value(context, 'repack')))]),
        if (sent.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(AuthText.value(context, 'sentPackages'), style: Theme.of(context).textTheme.titleLarge),
          ...sent.map((shipment) => ListTile(title: Text('${shipment['product'] ?? ''} · ${shipment['recipient'] ?? ''}'), subtitle: Text('${shipment['reference'] ?? ''} · ${shipment['date'] ?? ''}'))),
        ],
        if (groups.isEmpty && sent.isEmpty) Text(AuthText.value(context, 'empty')),
      ]),
    );
  }
}

class PackagingParityCreateDialog extends StatefulWidget {
  const PackagingParityCreateDialog({super.key, required this.products, required this.types});
  final List<Map<String, dynamic>> products;
  final List<Map<String, dynamic>> types;
  @override State<PackagingParityCreateDialog> createState() => _PackagingParityCreateDialogState();
}

class _PackagingParityCreateDialogState extends State<PackagingParityCreateDialog> {
  String product = '';
  String type = '';
  final count = TextEditingController(text: '1');
  final capacity = TextEditingController();
  @override void dispose() { count.dispose(); capacity.dispose(); super.dispose(); }
  @override Widget build(BuildContext context) => AlertDialog(title: Text(AuthText.value(context, 'newPackaging')), content: Column(mainAxisSize: MainAxisSize.min, children: [DropdownButtonFormField<String>(value: product.isEmpty ? null : product, items: widget.products.map((row) => DropdownMenuItem(value: mobileText(row['id']), child: Text(mobileText(row['name'])))).toList(), onChanged: (value) => setState(() => product = value ?? ''), decoration: InputDecoration(labelText: AuthText.value(context, 'productName'))), DropdownButtonFormField<String>(value: type.isEmpty ? null : type, items: widget.types.map((row) => DropdownMenuItem(value: mobileText(row['id']), child: Text('${row['name'] ?? ''} · ${row['capacity'] ?? 1}'))).toList(), onChanged: (value) => setState(() => type = value ?? ''), decoration: InputDecoration(labelText: AuthText.value(context, 'packagingType'))), TextField(controller: capacity, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: AuthText.value(context, 'capacity'))), TextField(controller: count, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: AuthText.value(context, 'quantity')))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'cancel'))), FilledButton(onPressed: product.isEmpty || type.isEmpty ? null : () { final amount = int.tryParse(count.text); if (amount == null || amount < 1) return; Navigator.pop(context, {'product_id': int.parse(product), 'packaging_id': int.parse(type), 'count': amount, if (capacity.text.trim().isNotEmpty) 'capacity': int.parse(capacity.text)}); }, child: Text(AuthText.value(context, 'create')))]);
}

class PackagingParityRepackDialog extends StatefulWidget {
  const PackagingParityRepackDialog({super.key, required this.products, required this.types});
  final List<Map<String, dynamic>> products;
  final List<Map<String, dynamic>> types;
  @override State<PackagingParityRepackDialog> createState() => _PackagingParityRepackDialogState();
}

class FullHistoryParityPage extends ConsumerStatefulWidget {
  const FullHistoryParityPage({super.key});
  @override ConsumerState<FullHistoryParityPage> createState() => _FullHistoryParityPageState();
}

class _FullHistoryParityPageState extends ConsumerState<FullHistoryParityPage> {
  List<Map<String, dynamic>> rows = const [];
  List<Map<String, dynamic>> visible = const [];
  final from = TextEditingController();
  final to = TextEditingController();
  String operation = '';
  String product = '';
  String category = '';
  String subcategory = '';
  String status = '';
  Object? error;
  bool loading = true;

  @override
  void initState() { super.initState(); load(); }
  @override
  void dispose() { from.dispose(); to.dispose(); super.dispose(); }

  Future<void> load() async {
    setState(() { loading = true; error = null; });
    try {
      final response = await ref.read(fullHistoryRepositoryProvider).list(from: from.text, to: to.text);
      final value = workspaceRowsFrom(response);
      if (mounted) setState(() { rows = value; visible = _filter(value); loading = false; });
    } catch (value) { if (mounted) setState(() { error = value; loading = false; }); }
  }

  List<Map<String, dynamic>> _filter(Iterable<Map<String, dynamic>> value) => filterHistory(value, HistoryFilter(from: from.text, to: to.text, operation: operation, product: product, category: category, subcategory: subcategory, status: status));
  void apply() => setState(() => visible = _filter(rows));

  @override
  Widget build(BuildContext context) {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null && rows.isEmpty) return MobileErrorView(error: error!, onRetry: load);
    final operations = rows.map(historyActionKey).toSet().toList();
    final products = rows.map((row) => mobileText(row['product'])).where((value) => value.isNotEmpty).toSet().toList();
    final categories = rows.map((row) => mobileText(row['category'])).where((value) => value.isNotEmpty).toSet().toList();
    final subcategories = rows.map((row) => mobileText(row['subcategory'])).where((value) => value.isNotEmpty).toSet().toList();
    final statuses = rows.map((row) => mobileText(row['status'])).where((value) => value.isNotEmpty).toSet().toList();
    DropdownButton<String> dropdown(String value, List<String> values, String label, ValueChanged<String?> changed) => DropdownButton<String>(value: value, items: [DropdownMenuItem(value: '', child: Text(AuthText.value(context, 'all'))), ...values.map((item) => DropdownMenuItem(value: item, child: Text(label == AuthText.value(context, 'operation') ? AuthText.historyOperation(context, historyOperationKey(item)) : label == AuthText.value(context, 'status') ? AuthText.historyStatus(context, historyStatusKey(item)) : item)))], onChanged: changed, hint: Text(label));
    return RefreshIndicator(onRefresh: load, child: ListView(padding: const EdgeInsets.all(16), children: [
      Text(AuthText.value(context, 'history'), style: Theme.of(context).textTheme.headlineSmall),
      Row(children: [Expanded(child: TextField(controller: from, decoration: InputDecoration(labelText: AuthText.value(context, 'from')))), const SizedBox(width: 8), Expanded(child: TextField(controller: to, decoration: InputDecoration(labelText: AuthText.value(context, 'to'))))]),
      Wrap(spacing: 8, children: [dropdown(operation, operations, AuthText.value(context, 'operation'), (value) { operation = value ?? ''; apply(); }), dropdown(product, products, AuthText.value(context, 'productName'), (value) { product = value ?? ''; apply(); }), dropdown(category, categories, AuthText.value(context, 'category'), (value) { category = value ?? ''; apply(); }), dropdown(subcategory, subcategories, AuthText.value(context, 'subcategory'), (value) { subcategory = value ?? ''; apply(); }), dropdown(status, statuses, AuthText.value(context, 'status'), (value) { status = value ?? ''; apply(); }), TextButton(onPressed: () { from.clear(); to.clear(); operation = ''; product = ''; category = ''; subcategory = ''; status = ''; load(); }, child: Text(AuthText.value(context, 'reset'))), FilledButton(onPressed: load, child: Text(AuthText.value(context, 'filter')))]),
      if (error != null) MobileErrorMessage(error: error!),
      if (visible.isEmpty) Text(AuthText.value(context, 'empty')),
      ...visible.map((row) => Card(child: ListTile(title: Text(AuthText.historyOperation(context, historyOperationKey(historyActionKey(row)))), subtitle: Text('${mobileText(row['product'])} · ${formatHistoryDate(row['created_at'])}'), onTap: () => showDialog<void>(context: context, builder: (_) => AlertDialog(title: Text(AuthText.historyOperation(context, historyOperationKey(historyActionKey(row)))), content: SingleChildScrollView(child: historyDetails(context, row)), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'close')))]))))),
    ]));
  }
}

class _PackagingParityRepackDialogState extends State<PackagingParityRepackDialog> {
  String product = '';
  String type = '';
  @override Widget build(BuildContext context) => AlertDialog(title: Text(AuthText.value(context, 'repack')), content: Column(mainAxisSize: MainAxisSize.min, children: [DropdownButtonFormField<String>(value: product.isEmpty ? null : product, items: widget.products.map((row) => DropdownMenuItem(value: mobileText(row['id']), child: Text(mobileText(row['name'])))).toList(), onChanged: (value) => setState(() => product = value ?? ''), decoration: InputDecoration(labelText: AuthText.value(context, 'productName'))), DropdownButtonFormField<String>(value: type.isEmpty ? null : type, items: widget.types.map((row) => DropdownMenuItem(value: mobileText(row['id']), child: Text(mobileText(row['name'])))).toList(), onChanged: (value) => setState(() => type = value ?? ''), decoration: InputDecoration(labelText: AuthText.value(context, 'packagingType')))]), actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'cancel'))), FilledButton(onPressed: product.isEmpty || type.isEmpty ? null : () => Navigator.pop(context, {'product_id': int.parse(product), 'packaging_id': int.parse(type)}), child: Text(AuthText.value(context, 'repack')))]);
}

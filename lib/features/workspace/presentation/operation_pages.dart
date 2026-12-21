import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_error.dart';
import '../../../core/network/api_client.dart';
import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_text.dart';
import '../../history/data/history_repository.dart';
import '../../packaging/data/packaging_repository.dart';
import '../../products/data/product_repository.dart';
import '../../qr/data/qr_repository.dart';
import '../../qr/domain/qr_input.dart';
import '../../qr/domain/qr_token.dart';
import '../../sales/data/sales_repository.dart';
import '../../transfers/data/transfer_repository.dart';
import '../../warehouse/data/warehouse_repository.dart';
import '../domain/workspace_models.dart';
import 'workspace_pages.dart';
import 'admin_page.dart';

List<Map<String, dynamic>> rowsFrom(Object? response) {
  if (response is List) return response.whereType<Map<String, dynamic>>().toList(growable: false);
  if (response is! Map<String, dynamic>) return const [];
  final value = response['results'] ?? response['items'] ?? response['data'] ?? response;
  if (value is List) return value.whereType<Map<String, dynamic>>().toList(growable: false);
  if (value is Map<String, dynamic>) return [value];
  return const [];
}

class OperationPage extends StatelessWidget {
  const OperationPage({super.key, required this.section, required this.user, required this.onLogout, this.onNavigate});
  final WorkspaceSection section;
  final CurrentUser user;
  final VoidCallback onLogout;
  final ValueChanged<WorkspaceSection>? onNavigate;
  @override
  Widget build(BuildContext context) => switch (section) {
        WorkspaceSection.overview => FullOverviewPage(user: user, onNavigate: onNavigate),
        WorkspaceSection.products => FullProductsPage(organizationId: _organizationId(user)),
        WorkspaceSection.qr => const FullQrPage(),
        WorkspaceSection.warehouse => const FullWarehousePage(),
        WorkspaceSection.packaging => FullPackagingParityPage(organizationId: _organizationId(user)),
        WorkspaceSection.transfers => FullTransfersPage(user: user),
        WorkspaceSection.sales => const FullSalesPage(),
        WorkspaceSection.history => const FullHistoryParityPage(),
        WorkspaceSection.scan => const FullBuyerPage(),
        WorkspaceSection.admin => const AdminPage(),
        _ => const SizedBox.shrink(),
      };
}

int? _organizationId(CurrentUser user) => user.organizations.isEmpty ? null : user.organizations.first.id;

class ProductsPage extends ConsumerStatefulWidget {
  const ProductsPage({super.key, required this.organizationId});
  final int? organizationId;
  @override
  ConsumerState<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends ConsumerState<ProductsPage> {
  late Future<List<Map<String, dynamic>>> _future;
  @override
  void initState() { super.initState(); _reload(); }
  void _reload() => _future = ref.read(productRepositoryProvider).list();

  @override
  Widget build(BuildContext context) => _DataFrame(
        title: AuthText.value(context, 'products'),
        future: _future,
        onRetry: () => setState(_reload),
        action: FloatingActionButton(onPressed: () => _edit(context), child: const Icon(Icons.add)),
        builder: (items) => items.isEmpty ? ListView(padding: const EdgeInsets.all(16), children: [Text(AuthText.value(context, 'empty'))]) : ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, index) => Card(child: ListTile(
            title: Text('${items[index]['name'] ?? items[index]['title'] ?? 'Product ${index + 1}'}'),
            subtitle: Text(_categoryName(items[index]['category'])),
            trailing: IconButton(icon: const Icon(Icons.edit), onPressed: () => _edit(context, items[index])),
          )),
        ),
      );

  String _categoryName(Object? category) {
    if (category is Map<String, dynamic>) return '${category['name'] ?? ''}';
    return '${category ?? ''}';
  }

  Future<void> _edit(BuildContext context, [Map<String, dynamic>? product]) async {
    final name = TextEditingController(text: product?['name'] as String? ?? '');
    final description = TextEditingController(text: product?['description'] as String? ?? '');
    final result = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
          title: Text(product == null ? 'Создать товар' : 'Изменить товар'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: name, decoration: const InputDecoration(labelText: 'Название')), TextField(controller: description, decoration: const InputDecoration(labelText: 'Описание'))]),
          actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Отмена')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Сохранить'))],
        ));
    if (result != true || name.text.trim().isEmpty) return;
    final body = {'name': name.text.trim(), 'description': description.text.trim()};
    final repo = ref.read(productRepositoryProvider);
    if (product?['id'] is num) {
      await repo.update((product!['id'] as num).toInt(), body, idempotencyKey: _key());
    } else {
      if (widget.organizationId == null) return;
      await repo.create({...body, 'organization_id': widget.organizationId}, idempotencyKey: _key());
    }
    if (mounted) setState(_reload);
  }
}

class WarehousePage extends ConsumerWidget {
  const WarehousePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => FutureBuilder<List<Map<String, dynamic>>>(
        future: ref.read(warehouseRepositoryProvider).summary(language: Localizations.localeOf(context).languageCode),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (snapshot.hasError) return _ErrorView(error: snapshot.error!, onRetry: () => ref.invalidate(warehouseRepositoryProvider));
          final rows = snapshot.data ?? const <Map<String, dynamic>>[];
          return ListView(padding: const EdgeInsets.all(16), children: [Text(AuthText.value(context, 'warehouse'), style: Theme.of(context).textTheme.headlineSmall), if (rows.isEmpty) Text(AuthText.value(context, 'empty')), ...rows.map((row) => Card(child: ListTile(title: Text('${row['name'] ?? 'Товар'}'), subtitle: Text('free: ${row['available'] ?? 0}  packed: ${row['packed'] ?? 0}  reserved: ${row['reserved'] ?? 0}'))))]);
        },
      );
}

class PackagingPage extends ConsumerStatefulWidget {
  const PackagingPage({super.key, required this.organizationId});
  final int? organizationId;
  @override
  ConsumerState<PackagingPage> createState() => _PackagingPageState();
}

class _PackagingPageState extends ConsumerState<PackagingPage> {
  late Future<List<Map<String, dynamic>>> _future;
  @override
  void initState() { super.initState(); _reload(); }
  void _reload() => _future = ref.read(packagingRepositoryProvider).instances();
  @override
  Widget build(BuildContext context) => _DataFrame(title: AuthText.value(context, 'packaging'), future: _future, onRetry: () => setState(_reload), action: FloatingActionButton(onPressed: _create, child: const Icon(Icons.add)), builder: (items) => items.isEmpty ? ListView(padding: const EdgeInsets.all(16), children: [Text(AuthText.value(context, 'empty'))]) : ListView.builder(padding: const EdgeInsets.all(16), itemCount: items.length, itemBuilder: (_, index) {
        final item = items[index];
        final id = (item['id'] as num?)?.toInt();
        final packaging = item['packaging'];
        final packagingName = packaging is Map<String, dynamic> ? packaging['name'] : null;
        final children = (item['children'] as List<dynamic>?)?.whereType<Map<String, dynamic>>().map((child) => (child['id'] as num?)?.toInt()).whereType<int>().toList() ?? const <int>[];
        return Card(child: ListTile(title: Text('${packagingName ?? item['token'] ?? 'Упаковка'}'), subtitle: Text('${item['status'] ?? ''}  quantity: ${item['content_count'] ?? 0}'), trailing: id == null ? null : PopupMenuButton<String>(onSelected: (operation) => _operate(id, operation, children), itemBuilder: (_) => const [PopupMenuItem(value: 'open', child: Text('Вскрыть')), PopupMenuItem(value: 'aggregate', child: Text('Объединить')), PopupMenuItem(value: 'split', child: Text('Разделить'))])));
      }));
  Future<void> _create() async {
    if (widget.organizationId == null) return;
    final product = TextEditingController();
    final type = TextEditingController();
    final count = TextEditingController(text: '1');
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Новая упаковка'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: product, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ID товара')),
          TextField(controller: type, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ID типа упаковки')),
          TextField(controller: count, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Количество')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Отмена')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Создать')),
        ],
      ),
    );
    final productId = int.tryParse(product.text);
    final packagingId = int.tryParse(type.text);
    final quantity = int.tryParse(count.text);
    product.dispose();
    type.dispose();
    count.dispose();
    if (result != true || productId == null || packagingId == null || quantity == null || quantity < 1) return;
    await ref.read(packagingRepositoryProvider).create({
      'organization_id': widget.organizationId,
      'product_id': productId,
      'packaging_id': packagingId,
      'count': quantity,
    }, idempotencyKey: _key());
    if (mounted) setState(_reload);
  }
  Future<void> _operate(int id, String operation, List<int> childIds) async {
    final repo = ref.read(packagingRepositoryProvider);
    if (operation == 'open') await repo.open(id, idempotencyKey: _key());
    if (operation == 'aggregate' && childIds.isNotEmpty) await repo.aggregate(id, {'child_ids': childIds}, idempotencyKey: _key());
    if (operation == 'split' && childIds.isNotEmpty) await repo.split(id, {'child_ids': childIds}, idempotencyKey: _key());
    if (mounted) setState(_reload);
  }
}

class TransfersPage extends ConsumerStatefulWidget {
  const TransfersPage({super.key, required this.sourceOrganizationId});
  final int? sourceOrganizationId;
  @override
  ConsumerState<TransfersPage> createState() => _TransfersPageState();
}

class _TransfersPageState extends ConsumerState<TransfersPage> {
  final recipient = TextEditingController();
  final qr = TextEditingController();
  final product = TextEditingController();
  late Future<List<Map<String, dynamic>>> _future;
  @override
  void initState() { super.initState(); _reload(); }
  void _reload() => _future = ref.read(transferRepositoryProvider).list();
  @override
  void dispose() { recipient.dispose(); qr.dispose(); product.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => _DataFrame(title: AuthText.value(context, 'transfers'), future: _future, onRetry: () => setState(_reload), action: FloatingActionButton(onPressed: _create, child: const Icon(Icons.send)), builder: (items) => items.isEmpty ? ListView(padding: const EdgeInsets.all(16), children: [Text(AuthText.value(context, 'empty'))]) : ListView.builder(padding: const EdgeInsets.all(16), itemCount: items.length, itemBuilder: (_, i) => Card(child: ListTile(title: Text('${items[i]['product'] ?? items[i]['id'] ?? 'Передача'}'), subtitle: Text('${items[i]['status'] ?? 'accepted'}')))));
  Future<void> _create() async {
    if (widget.sourceOrganizationId == null) return;
    await showDialog<void>(context: context, builder: (_) => AlertDialog(title: const Text('Новая передача'), content: Column(mainAxisSize: MainAxisSize.min, children: [TextField(controller: product, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ID товара')), TextField(controller: recipient, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'ID получателя')), TextField(controller: qr, decoration: const InputDecoration(labelText: 'QR-коды через запятую'))]), actions: [FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Отмена')), FilledButton(onPressed: () async { final productId = int.tryParse(product.text); final targetId = int.tryParse(recipient.text); final tokens = qr.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList(); if (productId == null || targetId == null || tokens.isEmpty) return; await ref.read(transferRepositoryProvider).create({'source_organization_id': widget.sourceOrganizationId, 'target_organization_id': targetId, 'product_id': productId, 'qr_tokens': tokens}, idempotencyKey: _key()); if (mounted) Navigator.pop(context); if (mounted) setState(_reload); }, child: const Text('Передать'))]));
  }
}

class SalesPage extends ConsumerStatefulWidget {
  const SalesPage({super.key});
  @override
  ConsumerState<SalesPage> createState() => _SalesPageState();
}

class _SalesPageState extends ConsumerState<SalesPage> {
  final token = TextEditingController();
  Map<String, dynamic>? scanned;
  @override
  void dispose() { token.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [Text(AuthText.value(context, 'sales'), style: Theme.of(context).textTheme.headlineSmall), TextField(controller: token, decoration: const InputDecoration(labelText: 'QR token')), FilledButton(onPressed: _scan, child: const Text('Проверить')), if (scanned != null) ...[Card(child: ListTile(title: Text('${scanned!['product_name'] ?? scanned!['name'] ?? 'Товар'}'), subtitle: Text('${scanned!['status'] ?? ''}'))), FilledButton(onPressed: _sell, child: const Text('Продать'))]]);
  Future<void> _scan() async { if (token.text.trim().isEmpty) return; final normalized = normalizeQrToken(token.text); token.text = normalized; final value = await ref.read(salesRepositoryProvider).scan(normalized); if (mounted) setState(() => scanned = value); }
  Future<void> _sell() async { await ref.read(salesRepositoryProvider).create({'token': token.text.trim(), 'kind': 'item', 'anonymous': true}, idempotencyKey: _key()); if (mounted) setState(() => scanned = null); }
}

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) { final now = DateTime.now(); final from = now.subtract(const Duration(days: 30)); final format = (DateTime value) => '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}'; return FutureBuilder<Map<String, dynamic>>(future: ref.read(historyRepositoryProvider).list(from: format(from), to: format(now)), builder: (context, snapshot) { if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator()); if (snapshot.hasError) return _ErrorView(error: snapshot.error!, onRetry: () => ref.invalidate(historyRepositoryProvider)); final rows = rowsFrom(snapshot.data ?? const {}); return ListView.builder(padding: const EdgeInsets.all(16), itemCount: rows.length, itemBuilder: (_, i) => Card(child: ListTile(title: Text('${rows[i]['operation'] ?? rows[i]['event'] ?? 'Операция'}'), subtitle: Text('${rows[i]['created_at'] ?? rows[i]['date'] ?? ''}')))); }); }
}

class BuyerQrPage extends ConsumerStatefulWidget {
  const BuyerQrPage({super.key});
  @override
  ConsumerState<BuyerQrPage> createState() => _BuyerQrPageState();
}

class _BuyerQrPageState extends ConsumerState<BuyerQrPage> {
  final adapter = DeviceQrInputAdapter();
  final token = TextEditingController();
  Map<String, dynamic>? result;
  Object? error;
  @override
  void dispose() { unawaited(adapter.dispose()); token.dispose(); super.dispose(); }
  Future<void> _input(Future<String?> Function() action) async { try { final value = await action(); if (value != null && mounted) { token.text = value; await _lookup(value); } } catch (value) { if (mounted) setState(() => error = value); } }
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [FilledButton.icon(onPressed: () => _input(() => adapter.scanCamera(context)), icon: const Icon(Icons.camera_alt), label: const Text('Сканировать камерой')), OutlinedButton.icon(onPressed: () => _input(adapter.pickImageFile), icon: const Icon(Icons.file_open), label: const Text('Загрузить QR из файла')), TextField(controller: token, decoration: const InputDecoration(labelText: 'QR token')), FilledButton(onPressed: () => _lookup(token.text.trim()), child: const Text('Проверить')), if (error != null) Text('$error'), if (result != null) Card(child: ListTile(title: Text('${result!['product_name'] ?? result!['name'] ?? 'Результат проверки'}'), subtitle: Text('${result!['status'] ?? ''}'))), if (result?['sale_id'] is num) FilledButton(onPressed: () async { await ref.read(salesRepositoryProvider).confirm((result!['sale_id'] as num).toInt(), qrToken: token.text.trim(), idempotencyKey: _key()); }, child: const Text('Подтвердить покупку'))]);
  Future<void> _lookup(String value) async { if (value.isEmpty) return; final normalized = normalizeQrToken(value); token.text = normalized; final valueResult = await ref.read(qrRepositoryProvider).lookup(normalized); if (mounted) setState(() => result = valueResult); }
}

String _key() => '${DateTime.now().microsecondsSinceEpoch}';

final productRepositoryProvider = Provider<ProductRepository>((ref) => ProductRepository(ref.watch(apiClientProvider)));
final warehouseRepositoryProvider = Provider<WarehouseRepository>((ref) => WarehouseRepository(ref.watch(apiClientProvider)));
final packagingRepositoryProvider = Provider<PackagingRepository>((ref) => PackagingRepository(ref.watch(apiClientProvider)));
final transferRepositoryProvider = Provider<TransferRepository>((ref) => TransferRepository(ref.watch(apiClientProvider)));
final salesRepositoryProvider = Provider<SalesRepository>((ref) => SalesRepository(ref.watch(apiClientProvider)));
final historyRepositoryProvider = Provider<HistoryRepository>((ref) => HistoryRepository(ref.watch(apiClientProvider)));
final qrRepositoryProvider = Provider<QrRepository>((ref) => QrRepository(ref.watch(apiClientProvider)));

class _DataFrame extends StatelessWidget {
  const _DataFrame({required this.title, required this.future, required this.onRetry, required this.builder, this.action});
  final String title;
  final Future<List<Map<String, dynamic>>> future;
  final VoidCallback onRetry;
  final Widget Function(List<Map<String, dynamic>>) builder;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: Text(title)), body: FutureBuilder<List<Map<String, dynamic>>>(future: future, builder: (context, snapshot) { if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator()); if (snapshot.hasError) return _ErrorView(error: snapshot.error!, onRetry: onRetry); return builder(snapshot.data ?? const <Map<String, dynamic>>[]); }), floatingActionButton: action);
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final debug = error is ApiError ? error as ApiError : null;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(AuthText.error(context, error)),
          if (kDebugMode && debug != null) Text('HTTP ${debug.statusCode ?? 'transport'} · ${debug.endpoint ?? 'unknown'}'),
          FilledButton(onPressed: onRetry, child: Text(AuthText.value(context, 'retry'))),
        ],
      ),
    );
  }
}

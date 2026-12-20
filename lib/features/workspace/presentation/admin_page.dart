import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/presentation/auth_text.dart';

class AdminPage extends ConsumerStatefulWidget {
  const AdminPage({super.key});
  @override
  ConsumerState<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends ConsumerState<AdminPage> {
  int tab = 0;
  bool loading = true;
  Object? error;
  List<Map<String, dynamic>> users = const [];
  List<Map<String, dynamic>> organizations = const [];
  List<Map<String, dynamic>> applications = const [];

  @override
  void initState() { super.initState(); load(); }

  List<Map<String, dynamic>> rows(Map<String, dynamic> response) {
    final value = response['results'] ?? response['items'] ?? response;
    return value is List ? value.whereType<Map<String, dynamic>>().toList(growable: false) : const [];
  }

  Future<void> load() async {
    if (!mounted) return;
    setState(() { loading = true; error = null; });
    try {
      final api = ref.read(apiClientProvider);
      if (tab == 0) {
        users = rows(await api.get('/admin/users/?limit=20&offset=0'));
      } else if (tab == 1) {
        organizations = rows(await api.get('/admin/organizations/?limit=20&offset=0'));
      } else {
        applications = rows(await api.get('/commercial-applications/?offset=0&status=pending'));
      }
    } catch (value) {
      error = value;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<String?> reasonDialog() async {
    final controller = TextEditingController();
    final result = await showDialog<String>(context: context, builder: (context) => AlertDialog(
          title: Text(AuthText.value(context, 'adminReason')),
          content: TextField(controller: controller, minLines: 2, maxLines: 4),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text(AuthText.value(context, 'cancel'))),
            FilledButton(onPressed: () { if (controller.text.trim().length >= 10) Navigator.pop(context, controller.text.trim()); }, child: Text(AuthText.value(context, 'confirm'))),
          ],
        ));
    controller.dispose();
    return result;
  }

  Future<void> toggleUser(Map<String, dynamic> row) async {
    final id = (row['id'] as num?)?.toInt();
    if (id == null || row['is_superuser'] == true) return;
    final reason = await reasonDialog();
    if (reason == null) return;
    try {
      await ref.read(apiClientProvider).patch('/admin/users/$id/status/', {'is_active': row['is_active'] != true, 'reason': reason});
      await load();
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  Future<void> toggleOrganization(Map<String, dynamic> row) async {
    final id = (row['id'] as num?)?.toInt();
    if (id == null) return;
    try {
      await ref.read(apiClientProvider).patch('/admin/organizations/$id/', {'is_active': row['is_active'] != true});
      await load();
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  Future<void> review(Map<String, dynamic> row, String action) async {
    final id = (row['id'] as num?)?.toInt();
    if (id == null) return;
    final body = <String, dynamic>{'action': action};
    if (action == 'reject') {
      final reason = await reasonDialog();
      if (reason == null) return;
      body['reason'] = reason;
    }
    try {
      await ref.read(apiClientProvider).post('/commercial-applications/$id/review/', body);
      await load();
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  @override
  Widget build(BuildContext context) {
    final labels = [AuthText.value(context, 'adminUsersTab'), AuthText.value(context, 'adminOrgTab'), AuthText.value(context, 'adminApplicationsTab')];
    final empty = tab == 0 ? users.isEmpty : tab == 1 ? organizations.isEmpty : applications.isEmpty;
    return RefreshIndicator(
      onRefresh: load,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        Text(AuthText.value(context, 'admin'), style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        SegmentedButton<int>(segments: [for (var i = 0; i < labels.length; i++) ButtonSegment(value: i, label: Text(labels[i]))], selected: {tab}, onSelectionChanged: (value) { setState(() => tab = value.first); load(); }),
        if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(AuthText.error(context, error!), style: TextStyle(color: Theme.of(context).colorScheme.error))),
        if (loading) const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else if (tab == 0) ...users.map((row) => Card(child: ListTile(
              title: Text('${row['first_name'] ?? ''} ${row['last_name'] ?? ''}'.trim().isEmpty ? '${row['phone'] ?? ''}' : '${row['first_name'] ?? ''} ${row['last_name'] ?? ''}'),
              subtitle: Text('${row['phone'] ?? ''} · ${row['is_active'] == true ? AuthText.value(context, 'adminActive') : AuthText.value(context, 'adminBlocked')}'),
              trailing: row['is_superuser'] == true ? null : IconButton(icon: Icon(row['is_active'] == true ? Icons.block : Icons.restore), onPressed: () => toggleUser(row)),
            )))
        else if (tab == 1) ...organizations.map((row) => Card(child: ListTile(
              title: Text('${row['name'] ?? ''}'),
              subtitle: Text('${row['organization_type'] ?? ''} · ${row['is_active'] == true ? AuthText.value(context, 'adminOrgEnabled') : AuthText.value(context, 'adminOrgDisabled')}'),
              trailing: IconButton(icon: Icon(row['is_active'] == true ? Icons.pause : Icons.play_arrow), onPressed: () => toggleOrganization(row)),
            )))
        else ...applications.map((row) => Card(child: ListTile(
              title: Text('${row['name'] ?? row['applicant'] ?? ''}'),
              subtitle: Text('${row['organization_type'] ?? ''} · ${row['status'] ?? ''}'),
              trailing: Wrap(children: [
                IconButton(icon: const Icon(Icons.check), onPressed: () => review(row, 'approve')),
                IconButton(icon: const Icon(Icons.close), onPressed: () => review(row, 'reject')),
              ]),
            ))),
        if (!loading && empty) Padding(padding: const EdgeInsets.all(24), child: Text(AuthText.value(context, 'empty'))),
      ]),
    );
  }
}

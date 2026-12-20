import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_text.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key, required this.user, required this.onLocaleChanged});
  final CurrentUser user;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  late final TextEditingController firstName;
  late final TextEditingController lastName;
  late final TextEditingController email;
  bool saving = false;
  Object? error;

  @override
  void initState() {
    super.initState();
    firstName = TextEditingController(text: widget.user.firstName ?? '');
    lastName = TextEditingController(text: widget.user.lastName ?? '');
    email = TextEditingController(text: widget.user.email ?? '');
  }

  @override
  void dispose() {
    firstName.dispose();
    lastName.dispose();
    email.dispose();
    super.dispose();
  }

  String _organizationRole(BuildContext context, String? value) {
    final role = (value ?? '').toLowerCase();
    if (role.contains('manufacturer') || role.contains('производ')) return AuthText.value(context, 'roleManufacturer');
    if (role.contains('dealer') || role.contains('дилер')) return AuthText.value(context, 'roleDealer');
    if (role.contains('retail') || role.contains('рознич')) return AuthText.value(context, 'roleRetailer');
    if (role.contains('buyer') || role.contains('покуп')) return AuthText.value(context, 'roleBuyer');
    return value ?? '';
  }

  @override
  Future<void> save() async {
    if (firstName.text.trim().isEmpty || lastName.text.trim().isEmpty) {
      setState(() => error = const FormatException('name_required'));
      return;
    }
    setState(() { saving = true; error = null; });
    try {
      await ref.read(authControllerProvider.notifier).updateProfile(
            firstName: firstName.text.trim(), lastName: lastName.text.trim(), email: email.text.trim(),
          );
    } catch (value) {
      if (mounted) setState(() => error = value);
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(authControllerProvider).user ?? widget.user;
    return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(current.displayName, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            TextField(controller: firstName, decoration: InputDecoration(labelText: AuthText.value(context, 'firstName'))),
            const SizedBox(height: 8),
            TextField(controller: lastName, decoration: InputDecoration(labelText: AuthText.value(context, 'lastName'))),
            const SizedBox(height: 8),
            TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: AuthText.value(context, 'email'))),
            if (error != null) Text(AuthText.error(context, error!), style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 8),
            FilledButton(onPressed: saving ? null : save, child: Text(saving ? AuthText.value(context, 'loading') : AuthText.value(context, 'save'))),
            const Divider(height: 32),
            Text(current.phone),
            if (current.email?.isNotEmpty == true) Text(current.email!),
            if (current.isSuperuser) Text(AuthText.value(context, 'administrator')),
            ...current.organizations.map((organization) => ListTile(
                  title: Text(organization.name),
                  subtitle: Text('${AuthText.value(context, 'organizationRole')}: ${_organizationRole(context, organization.organizationType ?? organization.role)}'),
                )),
            OutlinedButton(onPressed: () => ref.read(authControllerProvider.notifier).logout(), child: Text(AuthText.value(context, 'logout'))),
          ],
        );
  }
}

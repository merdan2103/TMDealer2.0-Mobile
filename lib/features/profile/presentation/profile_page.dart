import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_text.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, required this.user, required this.onLocaleChanged});
  final CurrentUser user;
  final ValueChanged<Locale> onLocaleChanged;

  String _organizationRole(BuildContext context, String? value) {
    final role = (value ?? '').toLowerCase();
    if (role.contains('manufacturer') || role.contains('производ')) return AuthText.value(context, 'roleManufacturer');
    if (role.contains('dealer') || role.contains('дилер')) return AuthText.value(context, 'roleDealer');
    if (role.contains('retail') || role.contains('рознич')) return AuthText.value(context, 'roleRetailer');
    if (role.contains('buyer') || role.contains('покуп')) return AuthText.value(context, 'roleBuyer');
    return value ?? '';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(user.displayName, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(user.phone),
            if (user.email?.isNotEmpty == true) Text(user.email!),
            ...user.organizations.map((organization) => ListTile(
                  title: Text(organization.name),
                  subtitle: Text('${AuthText.value(context, 'organizationRole')}: ${_organizationRole(context, organization.organizationType ?? organization.role)}'),
                )),
            OutlinedButton(onPressed: () => ref.read(authControllerProvider.notifier).logout(), child: Text(AuthText.value(context, 'logout'))),
          ],
        );
}

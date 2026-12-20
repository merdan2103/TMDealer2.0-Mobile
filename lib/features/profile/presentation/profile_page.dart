import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_text.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, required this.user, required this.onLocaleChanged});
  final CurrentUser user;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(
          title: Text(AuthText.value(context, 'profile')),
          actions: [
            PopupMenuButton<Locale>(
              onSelected: onLocaleChanged,
              itemBuilder: (_) => const [
                PopupMenuItem(value: Locale('ru'), child: Text('Русский')),
                PopupMenuItem(value: Locale('tk'), child: Text('Türkmençe')),
                PopupMenuItem(value: Locale('en'), child: Text('English')),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text(user.displayName, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 12),
            Text(user.phone),
            if (user.email?.isNotEmpty == true) Text(user.email!),
            if (user.role?.isNotEmpty == true) Text(user.role!),
            ...user.organizations.map((organization) => ListTile(title: Text(organization.name), subtitle: Text(organization.kind ?? ''))),
            OutlinedButton(onPressed: () => ref.read(authControllerProvider.notifier).logout(), child: Text(AuthText.value(context, 'logout'))),
          ],
        ),
      );
}

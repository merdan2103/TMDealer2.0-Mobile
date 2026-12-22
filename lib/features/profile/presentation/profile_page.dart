import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_text.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key, required this.user, required this.onLocaleChanged, required this.onThemeChanged, this.openSessions = false});
  final CurrentUser user;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<ThemeMode> onThemeChanged;
  final bool openSessions;
  @override ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  late final TextEditingController firstName, lastName, email, country, region, city, address, postal;
  bool editing = false, saving = false, removeAvatar = false;
  ThemeMode selectedTheme = ThemeMode.system;
  String? avatarData;
  Object? error;
  List<UserSessionInfo> sessions = const [];
  bool sessionsLoading = false;

  @override
  void initState() {
    super.initState();
    final user = widget.user;
    firstName = TextEditingController(text: user.firstName ?? '');
    lastName = TextEditingController(text: user.lastName ?? '');
    email = TextEditingController(text: user.pendingEmail ?? user.email ?? '');
    country = TextEditingController(text: '${user.address['country'] ?? ''}');
    region = TextEditingController(text: '${user.address['region'] ?? ''}');
    city = TextEditingController(text: '${user.address['city'] ?? ''}');
    address = TextEditingController(text: '${user.address['line'] ?? ''}');
    postal = TextEditingController(text: '${user.address['postal'] ?? ''}');
    avatarData = user.avatarData;
    selectedTheme = switch (user.preferences['theme']) { 'light' => ThemeMode.light, 'dark' => ThemeMode.dark, _ => ThemeMode.system };
    if (widget.openSessions) WidgetsBinding.instance.addPostFrameCallback((_) => _loadSessions());
  }

  @override
  void dispose() { firstName.dispose(); lastName.dispose(); email.dispose(); country.dispose(); region.dispose(); city.dispose(); address.dispose(); postal.dispose(); super.dispose(); }

  String _organizationRole(BuildContext context, String? value) {
    final role = (value ?? '').toLowerCase();
    if (role.contains('manufacturer') || role.contains('производ')) return AuthText.value(context, 'roleManufacturer');
    if (role.contains('dealer') || role.contains('дилер')) return AuthText.value(context, 'roleDealer');
    if (role.contains('retail') || role.contains('рознич')) return AuthText.value(context, 'roleRetailer');
    if (role.contains('buyer') || role.contains('покуп')) return AuthText.value(context, 'roleBuyer');
    return value ?? '';
  }

  Future<void> _chooseAvatar() async {
    final source = await showModalBottomSheet<ImageSource>(context: context, builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(leading: const Icon(Icons.photo_library), title: Text(AuthText.value(context, 'gallery')), onTap: () => Navigator.pop(context, ImageSource.gallery)),
      ListTile(leading: const Icon(Icons.camera_alt), title: Text(AuthText.value(context, 'camera')), onTap: () => Navigator.pop(context, ImageSource.camera)),
    ])));
    if (source == null) return;
    final picked = await ImagePicker().pickImage(source: source, maxWidth: 1024, maxHeight: 1024, imageQuality: 90);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (bytes.length > 10 * 1024 * 1024) { if (mounted) setState(() => error = const FormatException('avatar_too_large')); return; }
    final extension = picked.name.toLowerCase().split('.').last;
    final mime = extension == 'png' ? 'png' : extension == 'webp' ? 'webp' : 'jpeg';
    setState(() { avatarData = 'data:image/$mime;base64,${base64Encode(bytes)}'; removeAvatar = false; editing = true; });
  }

  Future<void> _save() async {
    if (firstName.text.trim().isEmpty || lastName.text.trim().isEmpty) { setState(() => error = const FormatException('name_required')); return; }
    setState(() { saving = true; error = null; });
    try {
      await ref.read(authControllerProvider.notifier).updateProfile(
        firstName: firstName.text.trim(), lastName: lastName.text.trim(), email: email.text.trim(),
        address: {'country': country.text.trim(), 'region': region.text.trim(), 'city': city.text.trim(), 'line': address.text.trim(), 'postal': postal.text.trim()},
        avatarData: removeAvatar ? null : avatarData, removeAvatar: removeAvatar, preferences: {'theme': selectedTheme.name},
      );
      widget.onThemeChanged(selectedTheme);
      if (mounted) setState(() { editing = false; removeAvatar = false; });
    } catch (value) { if (mounted) setState(() => error = value); }
    finally { if (mounted) setState(() => saving = false); }
  }

  Future<void> _loadSessions() async {
    setState(() => sessionsLoading = true);
    try {
      final loaded = await ref.read(authRepositoryProvider).loadSessions();
      if (mounted) setState(() => sessions = loaded);
    } catch (value) { if (mounted) setState(() => error = value); }
    finally { if (mounted) setState(() => sessionsLoading = false); }
  }

  Future<void> _revokeSession(UserSessionInfo session) async {
    try {
      await ref.read(authRepositoryProvider).revokeSession(session.id);
      if (mounted) setState(() => sessions = sessions.where((item) => item.id != session.id).toList(growable: false));
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  Future<void> _revokeOthers() async {
    final confirmed = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(AuthText.value(context, 'activeSessions')),
      content: Text(AuthText.value(context, 'confirmOtherSessions')),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: Text(AuthText.value(context, 'cancel'))), FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(AuthText.value(context, 'endSessions')))],
    ));
    if (confirmed != true) return;
    try {
      await ref.read(authRepositoryProvider).revokeOtherSessions();
      if (mounted) setState(() => sessions = sessions.where((item) => item.current).toList(growable: false));
    } catch (value) { if (mounted) setState(() => error = value); }
  }

  String _sessionDate(DateTime? value) => value == null ? AuthText.value(context, 'notSpecified') : MaterialLocalizations.of(context).formatMediumDate(value.toLocal());

  Uint8List? _avatarBytes(String? data) { if (data == null || !data.contains(',')) return null; try { return base64Decode(data.split(',').last); } catch (_) { return null; } }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(authControllerProvider).user ?? widget.user;
    final avatar = _avatarBytes(avatarData ?? current.avatarData);
    return ListView(padding: const EdgeInsets.all(20), children: [
      Card(child: Padding(padding: const EdgeInsets.all(20), child: Row(children: [
        GestureDetector(onTap: editing ? _chooseAvatar : null, child: CircleAvatar(radius: 38, backgroundImage: avatar == null ? null : MemoryImage(avatar), child: avatar == null ? const Icon(Icons.person, size: 42) : null)),
        const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(current.displayName, style: Theme.of(context).textTheme.titleLarge), Text(_organizationRole(context, current.organizationRole ?? current.role)), const SizedBox(height: 8), LinearProgressIndicator(value: current.completionPercent / 100), Text('${current.completionPercent}%')])),
        IconButton(icon: Icon(editing ? Icons.close : Icons.edit), onPressed: () => setState(() => editing = !editing)),
      ]))),
      if (editing) ...[
        _field(firstName, 'firstName'), _field(lastName, 'lastName'), _field(email, 'email', type: TextInputType.emailAddress), _field(country, 'country'), _field(region, 'region'), _field(city, 'city'), _field(address, 'address'), _field(postal, 'postal'),
        DropdownButtonFormField<ThemeMode>(value: selectedTheme, decoration: InputDecoration(labelText: AuthText.value(context, 'theme')), items: [DropdownMenuItem(value: ThemeMode.system, child: Text(AuthText.value(context, 'themeSystem'))), DropdownMenuItem(value: ThemeMode.light, child: Text(AuthText.value(context, 'themeLight'))), DropdownMenuItem(value: ThemeMode.dark, child: Text(AuthText.value(context, 'themeDark')))], onChanged: (value) => setState(() => selectedTheme = value ?? ThemeMode.system)),
        Row(children: [OutlinedButton.icon(onPressed: _chooseAvatar, icon: const Icon(Icons.photo), label: Text(AuthText.value(context, 'changeAvatar'))), const SizedBox(width: 8), if (avatar != null) TextButton(onPressed: () => setState(() { avatarData = null; removeAvatar = true; }), child: Text(AuthText.value(context, 'removeAvatar')))]),
        if (error != null) Text(AuthText.error(context, error!), style: TextStyle(color: Theme.of(context).colorScheme.error)),
        Row(children: [Expanded(child: OutlinedButton(onPressed: saving ? null : () => setState(() { editing = false; error = null; }), child: Text(AuthText.value(context, 'cancel')))), const SizedBox(width: 8), Expanded(child: FilledButton(onPressed: saving ? null : _save, child: Text(saving ? AuthText.value(context, 'loading') : AuthText.value(context, 'save'))))]),
      ] else ...[
        _section(AuthText.value(context, 'profilePersonalData'), [Text('${current.firstName ?? ''} ${current.lastName ?? ''}')]),
        _section(AuthText.value(context, 'contactInfo'), [ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.phone), title: Text(current.phone), trailing: const Icon(Icons.verified, color: Colors.green)), ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.email), title: Text(current.email ?? AuthText.value(context, 'notSpecified')), subtitle: Text(AuthText.value(context, current.emailVerified ? 'verified' : current.email != null ? 'notVerified' : 'notSpecified'))), if (current.pendingEmail != null) ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.mark_email_unread_outlined), title: Text(current.pendingEmail!), subtitle: Text(AuthText.value(context, 'emailPending')))]),
        if (current.email != null && !current.emailVerified) Align(alignment: Alignment.centerLeft, child: OutlinedButton(onPressed: () => ref.read(authControllerProvider.notifier).requestEmailVerification(), child: Text(AuthText.value(context, 'verifyEmail')))),
        _section(AuthText.value(context, 'address'), [Text(([current.address['country'], current.address['region'], current.address['city'], current.address['line'], current.address['postal']].where((v) => '${v ?? ''}'.trim().isNotEmpty).join(', ')).isEmpty ? AuthText.value(context, 'notSpecified') : [current.address['country'], current.address['region'], current.address['city'], current.address['line'], current.address['postal']].where((v) => '${v ?? ''}'.trim().isNotEmpty).join(', '))]),
        if (current.organizations.isNotEmpty) _section(AuthText.value(context, 'organizations'), [for (final organization in current.organizations) ListTile(contentPadding: EdgeInsets.zero, title: Text(organization.name), subtitle: Text(_organizationRole(context, organization.organizationType ?? organization.role)))]),
        _section(AuthText.value(context, 'security'), [Text('${AuthText.value(context, 'phoneVerified')}: ${AuthText.value(context, 'verified')}'), Text('${AuthText.value(context, 'email')}: ${AuthText.value(context, current.emailVerified ? 'verified' : current.pendingEmail != null ? 'emailPending' : 'notVerified')}'), Text('${AuthText.value(context, 'lastLogin')}: ${_sessionDate(current.lastLogin)}'), const SizedBox(height: 8), OutlinedButton.icon(onPressed: sessionsLoading ? null : _loadSessions, icon: const Icon(Icons.devices), label: Text(AuthText.value(context, 'activeSessions'))), if (sessions.isNotEmpty) ...[for (final session in sessions) Card(child: ListTile(leading: Icon(session.platform?.toLowerCase().contains('android') == true ? Icons.phone_android : Icons.computer), title: Text([session.deviceName, session.platform, session.clientName].whereType<String>().where((value) => value.isNotEmpty).join(' · ')), subtitle: Text('${session.current ? AuthText.value(context, 'currentDevice') : ''}\n${AuthText.value(context, 'signedIn')}: ${_sessionDate(session.createdAt)}\n${AuthText.value(context, 'lastActivity')}: ${_sessionDate(session.lastActivityAt)}'), isThreeLine: true, trailing: session.current ? null : IconButton(icon: const Icon(Icons.logout), tooltip: AuthText.value(context, 'endSession'), onPressed: () => _revokeSession(session)))), OutlinedButton.icon(onPressed: _revokeOthers, icon: const Icon(Icons.logout), label: Text(AuthText.value(context, 'endOtherSessions')))],]),
      ],
      const SizedBox(height: 12), OutlinedButton(onPressed: () => ref.read(authControllerProvider.notifier).logout(), child: Text(AuthText.value(context, 'logout'))),
    ]);
  }

  Widget _field(TextEditingController controller, String key, {TextInputType? type}) => Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: controller, keyboardType: type, decoration: InputDecoration(labelText: AuthText.value(context, key))));
  Widget _section(String title, List<Widget> children) => Card(margin: const EdgeInsets.only(top: 12), child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.titleMedium), const SizedBox(height: 8), ...children])));
}

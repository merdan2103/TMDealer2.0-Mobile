import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_pages.dart';
import '../../auth/presentation/auth_text.dart';
import '../../workspace/domain/workspace_models.dart';
import '../../workspace/presentation/workspace_page.dart';

enum PublicSection { home, howItWorks, features, about, partners, contacts }

class PublicHomePage extends ConsumerWidget {
  const PublicHomePage({super.key, required this.onLocaleChanged, required this.onThemeChanged});
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<ThemeMode> onThemeChanged;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    return PublicVistaPage(section: PublicSection.home, user: user, onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged);
  }
}

class PublicVistaPage extends ConsumerWidget {
  const PublicVistaPage({super.key, required this.section, required this.user, required this.onLocaleChanged, required this.onThemeChanged});
  final PublicSection section;
  final CurrentUser? user;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<ThemeMode> onThemeChanged;
  bool get isHome => section == PublicSection.home;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authControllerProvider).user;
    final copy = PublicCopy.of(context, section);
    // Keep the compact public layout on phones and tablets; full desktop
    // navigation starts only when all links and account actions fit.
    final mobile = MediaQuery.sizeOf(context).width < 1100;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(fit: StackFit.expand, children: [
        const Positioned.fill(child: Image(image: AssetImage('assets/vista/ashgabat-mobile.webp'), fit: BoxFit.cover)),
        Positioned.fill(child: ColoredBox(color: Color(0x1FFFFFFF))),
        SafeArea(child: Column(children: [
          _PublicHeader(user: currentUser, section: section, mobile: mobile, onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged),
          Expanded(child: LayoutBuilder(builder: (context, constraints) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, mobile ? 12 : 24, 20, 12),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight - (mobile ? 12 : 24)),
              child: mobile
                  ? _MobileBody(copy: copy, isHome: isHome, onScan: () => _openQr(context), onUpload: () => _openQr(context))
                  : _DesktopBody(copy: copy, isHome: isHome, onScan: () => _openQr(context), onUpload: () => _openQr(context)),
            ),
          ))),
          _PublicFooter(label: copy.faq),
        ])),
      ]),
    );
  }

  void _openQr(BuildContext context) => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const PublicQrPage()));
}

class _PublicHeader extends ConsumerWidget {
  const _PublicHeader({required this.user, required this.section, required this.mobile, required this.onLocaleChanged, required this.onThemeChanged});
  final CurrentUser? user;
  final PublicSection section;
  final bool mobile;
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brand = Row(mainAxisSize: MainAxisSize.min, children: [
      Image.asset('assets/vista/logo.webp', width: mobile ? 40 : 46, height: mobile ? 40 : 46),
      const SizedBox(width: 8),
      const Text('TMDealer', style: TextStyle(fontFamily: 'Comfortaa', fontWeight: FontWeight.w700, fontSize: 20, color: Color(0xFF092439))),
    ]);
    final actions = Row(mainAxisSize: MainAxisSize.min, children: [
      PopupMenuButton<Locale>(
        tooltip: 'Language', padding: EdgeInsets.zero, onSelected: onLocaleChanged,
        itemBuilder: (_) => const [PopupMenuItem(value: Locale('ru'), child: Text('RU')), PopupMenuItem(value: Locale('tk'), child: Text('TM')), PopupMenuItem(value: Locale('en'), child: Text('EN'))],
        child: Text(Localizations.localeOf(context).languageCode == 'tk' ? 'TM' : Localizations.localeOf(context).languageCode.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF092439))),
      ),
      const SizedBox(width: 8),
      user == null
          ? FilledButton(onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => PhonePage(onLocaleChanged: onLocaleChanged, returnToPublic: true))), child: Text(_t(context, 'login')))
          : IconButton(tooltip: _t(context, 'accountMenu'), onPressed: () => _accountMenu(context, ref), icon: _Avatar(data: user!.avatarData, size: 40)),
    ]);
    final compactActions = Row(mainAxisSize: MainAxisSize.min, children: [
      PopupMenuButton<Locale>(
        tooltip: 'Language',
        onSelected: onLocaleChanged,
        padding: EdgeInsets.zero,
        itemBuilder: (_) => const [
          PopupMenuItem(value: Locale('ru'), child: Text('RU')),
          PopupMenuItem(value: Locale('tk'), child: Text('TM')),
          PopupMenuItem(value: Locale('en'), child: Text('EN')),
        ],
        child: Text(
          Localizations.localeOf(context).languageCode == 'tk'
              ? 'TM'
              : Localizations.localeOf(context).languageCode.toUpperCase(),
          style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF092439)),
        ),
      ),
      const SizedBox(width: 8),
      user == null
          ? FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 40),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => PhonePage(onLocaleChanged: onLocaleChanged, returnToPublic: true))),
              child: Text(_t(context, 'login')),
            )
          : IconButton(
              tooltip: _t(context, 'accountMenu'),
              onPressed: () => _accountMenu(context, ref),
              icon: _Avatar(data: user!.avatarData, size: 40),
            ),
    ]);
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: mobile ? 8 : 28, vertical: mobile ? 4 : 10),
      child: mobile
          ? Row(children: [
              IconButton(icon: const Icon(Icons.menu, color: Color(0xFF092439)), onPressed: () => _navigation(context)),
              Flexible(child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: brand))),
              const SizedBox(width: 4),
              compactActions,
            ])
          : Row(children: [
              brand,
              const Spacer(),
              _DesktopNav(section: section, onSelected: (value) => _openSection(context, value)),
              const SizedBox(width: 10),
              actions,
            ]),
    );
  }

  void _openSection(BuildContext context, PublicSection value) {
    if (value == section) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => PublicVistaPage(section: value, user: user, onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged)));
  }

  Future<void> _navigation(BuildContext context) async {
    final value = await showModalBottomSheet<PublicSection>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: PublicSection.values.map((item) => ListTile(
            selected: item == section,
            selectedTileColor: const Color(0xFFE2F3F1),
            selectedColor: const Color(0xFF005E55),
            title: Text(PublicCopy.label(context, item)),
            onTap: () => Navigator.pop(context, item),
          )).toList(),
        ),
      ),
    );
    if (!context.mounted || value == null || value == section) return;
    _openSection(context, value);
  }

  Future<void> _accountMenu(BuildContext context, WidgetRef ref) async {
    final action = await showModalBottomSheet<_AccountAction>(context: context, showDragHandle: true, builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(leading: _Avatar(data: user!.avatarData, size: 48), title: Text(user!.displayName, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(_roleLabel(context, user!))),
      const Divider(),
      ListTile(leading: const Icon(Icons.dashboard_outlined), title: Text(_t(context, 'accountCabinet')), onTap: () => Navigator.pop(context, _AccountAction.cabinet)),
      ListTile(leading: const Icon(Icons.person_outline), title: Text(_t(context, 'profile')), onTap: () => Navigator.pop(context, _AccountAction.profile)),
      ListTile(leading: const Icon(Icons.brightness_6_outlined), title: Text(_t(context, 'theme')), onTap: () => Navigator.pop(context, _AccountAction.theme)),
      ListTile(leading: const Icon(Icons.devices_outlined), title: Text(_t(context, 'activeSessions')), onTap: () => Navigator.pop(context, _AccountAction.sessions)),
      ListTile(leading: Icon(Icons.logout, color: Theme.of(context).colorScheme.error), title: Text(_t(context, 'logout'), style: TextStyle(color: Theme.of(context).colorScheme.error)), onTap: () => Navigator.pop(context, _AccountAction.logout)),
    ])));
    if (!context.mounted || action == null) return;
    switch (action) {
      case _AccountAction.cabinet:
        Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => WorkspacePage(user: user!, initialSection: WorkspaceSection.overview, onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged)));
      case _AccountAction.profile:
        Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => WorkspacePage(user: user!, initialSection: WorkspaceSection.profile, onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged)));
      case _AccountAction.sessions:
        Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => WorkspacePage(user: user!, initialSection: WorkspaceSection.profile, openSessions: true, onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged)));
      case _AccountAction.theme:
        final mode = await showModalBottomSheet<ThemeMode>(context: context, builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(leading: const Icon(Icons.light_mode_outlined), title: Text(_t(context, 'themeLight')), onTap: () => Navigator.pop(context, ThemeMode.light)),
          ListTile(leading: const Icon(Icons.dark_mode_outlined), title: Text(_t(context, 'themeDark')), onTap: () => Navigator.pop(context, ThemeMode.dark)),
          ListTile(leading: const Icon(Icons.settings_suggest_outlined), title: Text(_t(context, 'themeSystem')), onTap: () => Navigator.pop(context, ThemeMode.system)),
        ])));
        if (mode != null) onThemeChanged(mode);
      case _AccountAction.logout:
        await ref.read(authControllerProvider.notifier).logout();
    }
  }
}

enum _AccountAction { cabinet, profile, theme, sessions, logout }

class _DesktopNav extends StatelessWidget {
  const _DesktopNav({required this.section, required this.onSelected});
  final PublicSection section;
  final ValueChanged<PublicSection> onSelected;
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: PublicSection.values.map((item) => TextButton(onPressed: () => onSelected(item), child: Text(PublicCopy.label(context, item), style: TextStyle(fontWeight: item == section ? FontWeight.w800 : FontWeight.w600, color: const Color(0xFF092439))))).toList());
}

class _MobileBody extends StatelessWidget {
  const _MobileBody({required this.copy, required this.isHome, required this.onScan, required this.onUpload});
  final PublicCopy copy; final bool isHome; final VoidCallback onScan; final VoidCallback onUpload;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    if (isHome) ...[_VistaButton(label: copy.scan, icon: Icons.qr_code_scanner, onPressed: onScan), const SizedBox(height: 8), _VistaButton(label: copy.upload, icon: Icons.file_upload_outlined, outlined: true, onPressed: onUpload), const SizedBox(height: 10), AspectRatio(aspectRatio: 4 / 3, child: Image.asset('assets/vista/products-small.webp', fit: BoxFit.contain))],
    const SizedBox(height: 8), Text(copy.created, style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.3, color: Color(0xFF005E55))), const SizedBox(height: 10), _VistaTitle(copy: copy), const SizedBox(height: 14), Text(copy.description, style: const TextStyle(fontFamily: 'Inter', fontSize: 16, fontWeight: FontWeight.w600, height: 1.45, color: Color(0xFF092439))),
    if (!isHome) ...[const SizedBox(height: 18), _Details(text: copy.body)],
  ]);
}

class _DesktopBody extends StatelessWidget {
  const _DesktopBody({required this.copy, required this.isHome, required this.onScan, required this.onUpload});
  final PublicCopy copy; final bool isHome; final VoidCallback onScan; final VoidCallback onUpload;
  @override
  Widget build(BuildContext context) => Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(copy.created, style: const TextStyle(fontWeight: FontWeight.w700, letterSpacing: 1.3, color: Color(0xFF005E55))), const SizedBox(height: 10), _VistaTitle(copy: copy), const SizedBox(height: 14), Text(copy.description, style: const TextStyle(fontFamily: 'Inter', fontSize: 18, fontWeight: FontWeight.w600, height: 1.4, color: Color(0xFF092439))), if (isHome) ...[const SizedBox(height: 20), Row(children: [_VistaButton(label: copy.scan, icon: Icons.qr_code_scanner, onPressed: onScan, width: 210), const SizedBox(width: 10), _VistaButton(label: copy.upload, icon: Icons.file_upload_outlined, outlined: true, onPressed: onUpload, width: 210)])] else ...[const SizedBox(height: 18), _Details(text: copy.body)] ])), if (isHome) const SizedBox(width: 16), if (isHome) Expanded(child: AspectRatio(aspectRatio: 4 / 3, child: Image.asset('assets/vista/products-small.webp', fit: BoxFit.contain))),
  ]);
}

class _VistaTitle extends StatelessWidget {
  const _VistaTitle({required this.copy}); final PublicCopy copy;
  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 1100;
    final style = TextStyle(
      fontFamily: 'Comfortaa',
      fontSize: compact ? 34 : 42,
      height: 1.1,
      fontWeight: FontWeight.w700,
      color: const Color(0xFF092439),
      shadows: const [Shadow(color: Colors.white70, blurRadius: 3)],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(copy.title, softWrap: true, style: style),
        if (copy.accent.isNotEmpty) Text(copy.accent, softWrap: true, style: style.copyWith(color: const Color(0xFF005E55))),
      ],
    );
  }
}

class _Details extends StatelessWidget { const _Details({required this.text}); final String text; @override Widget build(BuildContext context) => Card(color: Colors.white.withOpacity(.72), child: Padding(padding: const EdgeInsets.all(16), child: Text(text, style: const TextStyle(fontFamily: 'Inter', fontSize: 15, height: 1.5, letterSpacing: .05, color: Color(0xFF092439))))); }

class _VistaButton extends StatelessWidget {
  const _VistaButton({required this.label, required this.icon, required this.onPressed, this.outlined = false, this.width});
  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool outlined;
  final double? width;

  @override
  Widget build(BuildContext context) {
    final child = Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 20), const SizedBox(width: 8), Flexible(child: Text(label, overflow: TextOverflow.ellipsis))]);
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(14));
    final textStyle = const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w700, height: 1.2, letterSpacing: .1);
    final button = outlined
        ? OutlinedButton(
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              backgroundColor: const Color.fromRGBO(255, 255, 255, .76),
              foregroundColor: const Color(0xFF092439),
              side: const BorderSide(color: Color(0xFF0D827A), width: 1.2),
              shape: shape,
              textStyle: textStyle,
            ),
            child: child,
          )
        : FilledButton(
            onPressed: onPressed,
            style: FilledButton.styleFrom(
              minimumSize: Size.zero,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              alignment: Alignment.center,
              backgroundColor: const Color.fromRGBO(0, 94, 85, .88),
              foregroundColor: Colors.white,
              shape: shape,
              textStyle: textStyle,
            ),
            child: child,
          );
    return SizedBox(width: width, height: 50, child: button);
  }
}
class _PublicFooter extends StatelessWidget {
  const _PublicFooter({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runAlignment: WrapAlignment.center,
          spacing: 24,
          runSpacing: 4,
          children: [
            const Text('© 2026 TMDealer', style: TextStyle(color: Color(0xFF092439), fontWeight: FontWeight.w600)),
            Text(label, style: const TextStyle(color: Color(0xFF092439), fontWeight: FontWeight.w600)),
          ],
        ),
      );
}

class _Avatar extends StatelessWidget { const _Avatar({required this.data, required this.size}); final String? data; final double size; @override Widget build(BuildContext context) { ImageProvider<Object>? image; final value = data ?? ''; if (value.startsWith('data:image/')) { final comma = value.indexOf(','); if (comma > 0) { try { image = MemoryImage(Uint8List.fromList(base64Decode(value.substring(comma + 1)))); } catch (_) {} } } return CircleAvatar(radius: size / 2, backgroundColor: const Color(0xFF1E293B), backgroundImage: image, child: image == null ? Icon(Icons.person_outline, size: size * .58, color: const Color(0xFFCBD5E1)) : null); } }

String _t(BuildContext context, String key) => AuthText.value(context, key);

String _roleLabel(BuildContext context, CurrentUser user) {
  final value = (user.organizationRole ?? user.role ?? '').toLowerCase();
  if (value.contains('manufacturer') || value.contains('производ')) return _t(context, 'roleManufacturer');
  if (value.contains('dealer') || value.contains('дилер')) return _t(context, 'roleDealer');
  if (value.contains('retail') || value.contains('рознич')) return _t(context, 'roleRetailer');
  if (value.contains('buyer') || value.contains('покуп')) return _t(context, 'roleBuyer');
  return 'TMDealer';
}

class PublicCopy {
  const PublicCopy({required this.created, required this.title, required this.accent, required this.description, required this.body, required this.scan, required this.upload, required this.faq});
  final String created, title, accent, description, body, scan, upload, faq;
  static String label(BuildContext context, PublicSection section) { final language = Localizations.localeOf(context).languageCode; const labels = {PublicSection.home: {'ru': 'Главная', 'tk': 'Baş sahypa', 'en': 'Home'}, PublicSection.howItWorks: {'ru': 'Как это работает', 'tk': 'Nähili işleýär', 'en': 'How it works'}, PublicSection.features: {'ru': 'Возможности', 'tk': 'Mümkinçilikler', 'en': 'Features'}, PublicSection.about: {'ru': 'О платформе', 'tk': 'Platforma barada', 'en': 'About the platform'}, PublicSection.partners: {'ru': 'Партнёры', 'tk': 'Hyzmatdaşlar', 'en': 'Partners'}, PublicSection.contacts: {'ru': 'Контакты', 'tk': 'Aragatnaşyk', 'en': 'Contact'}}; return labels[section]![language] ?? labels[section]!['en']!; }
  static PublicCopy of(BuildContext context, PublicSection section) { final language = Localizations.localeOf(context).languageCode; const values = {'ru': PublicCopy(created: 'СОЗДАНО В ТУРКМЕНИСТАНЕ', title: 'Проверяйте подлинность.', accent: 'Защищайте свой автомобиль.', description: 'Моторные масла, антифризы и фильтры. Проверяйте QR-код на упаковке перед покупкой.', body: 'TMDealer объединяет производителей, дилеров, продавцов и покупателей в единой системе прослеживаемости товаров.', scan: 'Сканировать QR-код', upload: 'Загрузить QR-код', faq: 'Частые вопросы'), 'tk': PublicCopy(created: 'TÜRKMENISTANDA ÖNDÜRILDI', title: 'Hakykylygyny barlaň.', accent: 'Awtoulagyňyzy goraň.', description: 'Motor ýaglary, antifrizler we süzgüçler. Satyn almazdan öň gaplamadaky QR kody barlaň.', body: 'TMDealer öndürijileri, dilerleri, satyjylary we alyjylary harytlaryň yzarlaýyş ulgamynda birleşdirýär.', scan: 'QR kody skanirle', upload: 'QR kody ýükle', faq: 'Köp soralýan soraglar'), 'en': PublicCopy(created: 'MADE IN TURKMENISTAN', title: 'Verify authenticity.', accent: 'Protect your vehicle.', description: 'Motor oils, antifreeze and filters. Check the QR code on the package before you buy.', body: 'TMDealer connects manufacturers, dealers, sellers and buyers in one product traceability platform.', scan: 'Scan QR code', upload: 'Upload QR code', faq: 'Frequently asked questions')}; final base = values[language] ?? values['en']!; if (section == PublicSection.home) return base; final descriptions = {PublicSection.howItWorks: {'ru': 'Производитель, дилер, продавец и покупатель работают последовательно.', 'tk': 'Öndüriji, diler, satyjy we alyjy yzygiderli işleýär.', 'en': 'Manufacturers, dealers, sellers and buyers work together step by step.'}, PublicSection.features: {'ru': 'Проверка QR, прослеживаемость, склад и безопасные продажи.', 'tk': 'QR barlagy, yzarlaýyş, ammar we howpsuz satuwlar.', 'en': 'QR verification, traceability, inventory and secure sales.'}, PublicSection.about: {'ru': 'Надёжная цифровая платформа для прозрачного товарооборота.', 'tk': 'Açyk haryt dolanyşygy üçin ygtybarly sanly platforma.', 'en': 'A reliable digital platform for transparent product movement.'}, PublicSection.partners: {'ru': 'Соединяем участников рынка и помогаем подтверждать подлинность.', 'tk': 'Bazar gatnaşyjylaryny birleşdirýäris we hakykylygy tassyklaýarys.', 'en': 'We connect market participants and help verify authenticity.'}, PublicSection.contacts: {'ru': 'Свяжитесь с командой TMDealer.', 'tk': 'TMDealer topary bilen habarlaşyň.', 'en': 'Contact the TMDealer team.'}}; return PublicCopy(created: base.created, title: label(context, section), accent: '', description: descriptions[section]![language] ?? descriptions[section]!['en']!, body: base.body, scan: base.scan, upload: base.upload, faq: base.faq); }
}


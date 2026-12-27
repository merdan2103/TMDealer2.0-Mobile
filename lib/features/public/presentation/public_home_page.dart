import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_pages.dart';
import '../../qr/domain/qr_input.dart';
import '../../workspace/domain/workspace_models.dart';
import '../../workspace/presentation/workspace_page.dart';

enum PublicSection { home, partners, about, howItWorks, features, contacts }

class _PublicCopy {
  const _PublicCopy({required this.menu, required this.login, required this.badge, required this.title, required this.accent, required this.subtitle, required this.benefits, required this.scanCamera, required this.loadFile, required this.menuOpen, required this.accountMenu, required this.account, required this.profile, required this.sessions, required this.logout, required this.theme, required this.light, required this.dark, required this.system, required this.partnersTitle, required this.partnersSubtitle, required this.partnerVerified, required this.aboutTitle, required this.aboutText, required this.howTitle, required this.howText, required this.featuresTitle, required this.featuresText, required this.contactsTitle, required this.contactsText, required this.writeEmail, required this.call, required this.scanResultTitle});
  final List<String> menu;
  final String login, badge, title, accent, subtitle, scanCamera, loadFile, menuOpen, accountMenu, account, profile, sessions, logout, theme, light, dark, system, partnersTitle, partnersSubtitle, partnerVerified, aboutTitle, aboutText, howTitle, howText, featuresTitle, featuresText, contactsTitle, contactsText, writeEmail, call, scanResultTitle;
  final List<List<String>> benefits;

  static _PublicCopy forLocale(Locale locale) {
    if (locale.languageCode == 'en') return const _PublicCopy(menu: ['Home', 'Partners', 'About', 'How it works', 'Features', 'Contacts'], login: 'Sign in', badge: 'TRUSTED PRODUCT VERIFICATION', title: 'Check the product.', accent: 'Trust your choice.', subtitle: 'Confirm product authenticity by QR code — quickly, conveniently and with confidence in its original origin.', scanCamera: 'Scan with camera', loadFile: 'Upload QR image', menuOpen: 'Open menu', accountMenu: 'Account menu', account: 'My account', profile: 'My profile', sessions: 'Active sessions', logout: 'Sign out', theme: 'Theme', light: 'Light', dark: 'Dark', system: 'System', partnersTitle: 'TMDealer Partners', partnersSubtitle: 'Manufacturers across industries use TMDealer to verify authenticity', partnerVerified: 'Verified partner', aboutTitle: 'One system for product authenticity', aboutText: 'TMDealer connects manufacturers, sellers and buyers in one system, helping verify product origin and protect it from counterfeits.', howTitle: 'How it works', howText: 'TMDealer records every step from manufacturer registration to buyer verification.', featuresTitle: 'Features', featuresText: 'All key product operations are available in one system — from manufacturer registration to buyer verification.', contactsTitle: 'Contact TMDealer', contactsText: 'If you want to connect your company to TMDealer or learn more about the platform, contact us.', writeEmail: 'Write an email', call: 'Call', scanResultTitle: 'Verify a product', benefits: [['Protection from counterfeits', 'Verify originality in one click.'], ['Fast verification', 'Get the result immediately after scanning.'], ['Confidence in supplies', 'Control authenticity throughout the B2B chain.']]);
    if (locale.languageCode == 'tk') return const _PublicCopy(menu: ['Baş sahypa', 'Hyzmatdaşlar', 'Platforma barada', 'Nähili işleýär', 'Mümkinçilikler', 'Habarlaşmak'], login: 'Girmek', badge: 'HARYTLARYŇ HAKYKYLYGYNY BARLAMAK', title: 'Harydy barlaň.', accent: 'Saýlawyňyza ynanyň.', subtitle: 'Harytlaryň hakykylygyny QR kody arkaly çalt, amatly we onuň asyl gelip çykyşyna ynam bilen tassyklaň.', scanCamera: 'Kamera bilen skanirlemek', loadFile: 'QR suratyny ýüklemek', menuOpen: 'Menýuny aç', accountMenu: 'Hasap menýusy', account: 'Şahsy kabinet', profile: 'Profil', sessions: 'Işjeň sessiýalar', logout: 'Çykmak', theme: 'Tema', light: 'Açyk', dark: 'Garaňky', system: 'Ulgam', partnersTitle: 'TMDealer Hyzmatdaşlary', partnersSubtitle: 'Dürli pudaklaryň öndürijileri hakykylygy tassyklamak üçin TMDealer-den peýdalanýarlar', partnerVerified: 'TMDealer hyzmatdaşy', aboutTitle: 'Harytlaryň hakykylygy üçin bitewi ulgam', aboutText: 'TMDealer öndürijileri, satyjylary we alyjylary bir ulgamda birleşdirip, harydyň gelip çykyşyny barlamaga we galplyklardan goramaga kömek edýär.', howTitle: 'Nähili işleýär', howText: 'TMDealer harydyň her tapgyryny öndürijiniň bellige almagyndan alyjynyň barlagyna çenli yzarlaýar.', featuresTitle: 'Mümkinçilikler', featuresText: 'Haryt bilen bagly ähli esasy amallar bir ulgamda — öndürijiniň bellige almagyndan alyjynyň barlagyna çenli.', contactsTitle: 'TMDealer bilen habarlaşyň', contactsText: 'Kompaniýaňyzy TMDealer ulgamyna birikdirmek ýa-da platforma barada has köp bilmek isleseňiz, biziň bilen habarlaşyň.', writeEmail: 'Email ýazmak', call: 'Jaň etmek', scanResultTitle: 'Harydy barlamak', benefits: [['Galplyklardan gorag', 'Asyl nusgalygyny bir gezek basyp barlaň.'], ['Çalt barlag', 'Skanirlemeden soň netijäni derrew alyň.'], ['Üpjinçilikde ynam', 'B2B zynjyrynyň ähli tapgyrlarynda hakykylyga gözegçilik ediň.']]);
    return const _PublicCopy(menu: ['Главная', 'Партнёры', 'О платформе', 'Как это работает', 'Возможности', 'Контакты'], login: 'Войти', badge: 'ПРОВЕРКА ПОДЛИННОСТИ ТОВАРОВ', title: 'Проверяйте товар.', accent: 'Доверяйте выбору.', subtitle: 'Подтверждайте подлинность товаров по QR-коду — быстро, удобно и с уверенностью в оригинальном происхождении.', scanCamera: 'Сканировать камерой', loadFile: 'Загрузить QR-файл', menuOpen: 'Открыть меню', accountMenu: 'Меню аккаунта', account: 'Личный кабинет', profile: 'Мой профиль', sessions: 'Активные сеансы', logout: 'Выйти', theme: 'Тема оформления', light: 'Светлая', dark: 'Тёмная', system: 'Системная', partnersTitle: 'Партнёры TMDealer', partnersSubtitle: 'Производители разных отраслей используют TMDealer для подтверждения подлинности', partnerVerified: 'Партнёр TMDealer', aboutTitle: 'Единая система подлинности товаров', aboutText: 'TMDealer связывает производителей, продавцов и покупателей в одной системе, помогая проверять происхождение товара и защищать его от подделок.', howTitle: 'Как это работает', howText: 'TMDealer сопровождает товар на каждом этапе — от регистрации до проверки покупателем.', featuresTitle: 'Возможности', featuresText: 'Все основные операции с товаром доступны в одной системе — от регистрации у производителя до проверки покупателем.', contactsTitle: 'Свяжитесь с TMDealer', contactsText: 'Если вы хотите подключить свою компанию к системе TMDealer или узнать больше о возможностях платформы, свяжитесь с нами.', writeEmail: 'Написать на email', call: 'Позвонить', scanResultTitle: 'Проверить товар', benefits: [['Защита от подделок', 'Проверяйте оригинальность в один клик.'], ['Быстрая проверка', 'Получайте результат сразу после сканирования.'], ['Уверенность в поставках', 'Контролируйте подлинность на всех этапах B2B-цепочки.']]);
  }
}

const _partnerNames = ['Mobil', 'Shell', 'Castrol', 'Liqui Moly', 'Archalyk', 'Taze Ay'];
const _partnerCategories = <String, List<String>>{
  'Mobil': ['Моторные масла и смазочные материалы', 'Motor ýaglary we çalgy materiallary', 'Motor oils and lubricants'],
  'Shell': ['Масла и технические жидкости', 'Ýaglar we tehniki suwuklyklar', 'Oils and technical fluids'],
  'Castrol': ['Моторные масла и автохимия', 'Motor ýaglary we awtokimiýa', 'Motor oils and automotive chemicals'],
  'Liqui Moly': ['Масла, присадки и автохимия', 'Ýaglar, goşundylar we awtokimiýa', 'Oils, additives and automotive chemicals'],
  'Archalyk': ['Питьевая вода', 'Agyz suwy', 'Drinking water'],
  'Taze Ay': ['Продукты питания', 'Azyk önümleri', 'Food products'],
};

class PublicHomePage extends ConsumerStatefulWidget {
  const PublicHomePage({super.key, required this.onLocaleChanged, required this.onThemeChanged});
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<ThemeMode> onThemeChanged;
  @override ConsumerState<PublicHomePage> createState() => _PublicHomePageState();
}

class _PublicHomePageState extends ConsumerState<PublicHomePage> {
  PublicSection _section = PublicSection.home;
  _PublicCopy get _copy => _PublicCopy.forLocale(Localizations.localeOf(context));

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authControllerProvider);
    final copy = _copy;
    return Scaffold(key: const Key('public-home-scaffold'), backgroundColor: Theme.of(context).scaffoldBackgroundColor, body: SafeArea(child: Column(children: [
      _PublicHeader(copy: copy, section: _section, user: auth.user, onSection: (value) => setState(() => _section = value), onLogin: _openLogin, onAccount: _openAccount, onTheme: _chooseTheme, onLocaleChanged: widget.onLocaleChanged),
      if (auth.status == AuthStatus.restoring) const LinearProgressIndicator(minHeight: 2),
      Expanded(child: SingleChildScrollView(key: const Key('public-home-scroll'), padding: const EdgeInsets.only(bottom: 28), child: _sectionBody(copy))),
    ])));
  }

  Widget _sectionBody(_PublicCopy copy) => switch (_section) {
    PublicSection.home => _home(copy),
    PublicSection.partners => _partners(copy),
    PublicSection.about => _cardsPage(copy, copy.aboutTitle, copy.aboutText, const [['Для производителей', 'Регистрация товаров и QR-кодов.'], ['Для продавцов', 'Контроль движения товара по цепочке поставок.'], ['Для покупателей', 'Быстрая проверка подлинности товара.']]),
    PublicSection.howItWorks => _stepsPage(copy),
    PublicSection.features => _cardsPage(copy, copy.featuresTitle, copy.featuresText, const [['Регистрация товаров', 'Создание понятной цифровой карточки товара.'], ['Генерация QR-кодов', 'Выпуск уникальных кодов для отдельных товаров.'], ['Проверка подлинности', 'Подтверждение зарегистрированной информации о товаре.'], ['Контроль цепочки поставок', 'Отслеживание движения между участниками цепочки.'], ['Учёт склада и упаковок', 'Управление единицами, упаковками и складскими операциями.'], ['История операций', 'Прозрачная история действий с товаром.']]),
    PublicSection.contacts => _contacts(copy),
  };

  Widget _home(_PublicCopy copy) => _PagePadding(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
    const SizedBox(height: 28),
    LayoutBuilder(builder: (context, constraints) => constraints.maxWidth > 760 ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(child: _heroText(copy)), const SizedBox(width: 24), Expanded(child: _heroImage())]) : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [_heroText(copy), const SizedBox(height: 20), _heroImage()])),
    const SizedBox(height: 24), Text(copy.scanResultTitle, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)), const SizedBox(height: 6), Text(Localizations.localeOf(context).languageCode == 'ru' ? 'Отсканируйте QR-код или загрузите изображение.' : Localizations.localeOf(context).languageCode == 'tk' ? 'QR kody skanirläň ýa-da suraty ýükläň.' : 'Scan a QR code or upload an image.'), const SizedBox(height: 12), _qrButtons(copy), const SizedBox(height: 22),
    ...copy.benefits.asMap().entries.map((entry) => Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(leading: CircleAvatar(backgroundColor: Theme.of(context).colorScheme.primaryContainer, child: Icon([Icons.shield_outlined, Icons.bolt, Icons.inventory_2_outlined][entry.key], color: Theme.of(context).colorScheme.primary)), title: Text(entry.value[0], style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(entry.value[1])))),
  ]));

  Widget _heroText(_PublicCopy copy) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(copy.badge, style: TextStyle(color: Theme.of(context).colorScheme.primary, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 1.2)), const SizedBox(height: 12), Text(copy.title, style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)), Text(copy.accent, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.primary)), const SizedBox(height: 14), Text(copy.subtitle, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.45))]);
  Widget _heroImage() => ClipRRect(borderRadius: BorderRadius.circular(24), child: Image.asset('assets/public/tmdealer-hero-box-phone.png', fit: BoxFit.cover, width: double.infinity));
  Widget _qrButtons(_PublicCopy copy) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [FilledButton.icon(onPressed: () => _openQr(QrStartAction.camera), icon: const Icon(Icons.camera_alt_outlined), label: Text(copy.scanCamera)), const SizedBox(height: 8), OutlinedButton.icon(onPressed: () => _openQr(QrStartAction.file), icon: const Icon(Icons.file_open_outlined), label: Text(copy.loadFile))]);

  Widget _partners(_PublicCopy copy) => _PagePadding(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const SizedBox(height: 28), _heading(copy.partnersTitle, copy.partnersSubtitle), const SizedBox(height: 18), ..._partnerNames.map((name) => Card(child: ListTile(leading: CircleAvatar(child: Text(name.substring(0, 1))), title: Text(name, style: const TextStyle(fontWeight: FontWeight.w700)), subtitle: Text(_partnerCategories[name]![Localizations.localeOf(context).languageCode == 'ru' ? 0 : Localizations.localeOf(context).languageCode == 'tk' ? 1 : 2]), trailing: Icon(Icons.verified, color: Theme.of(context).colorScheme.primary))),)]));
  Widget _cardsPage(_PublicCopy copy, String title, String text, List<List<String>> cards) => _PagePadding(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 28),
          _heading(title, text),
          const SizedBox(height: 18),
          ...cards.asMap().entries.map((entry) => Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Icon([Icons.verified_user_outlined, Icons.qr_code_2, Icons.visibility_outlined, Icons.route, Icons.inventory_2_outlined, Icons.history][entry.key % 6], color: Theme.of(context).colorScheme.primary),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(entry.value[0], style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(height: 4), Text(entry.value[1])])),
                  ]),
                ),
              )),
        ]),
      );

  Widget _stepsPage(_PublicCopy copy) {
    final language = Localizations.localeOf(context).languageCode;
    final steps = language == 'en'
        ? const [['The manufacturer registers the product', 'The product and its data are added to the TMDealer system.'], ['The QR code is applied to the package', 'A unique code is linked to the specific product.'], ['The product moves through the supply chain', 'Dealers and sellers record product movement.'], ['The buyer scans the code', 'The system confirms the authenticity of the registered product.']]
        : language == 'tk'
            ? const [['Öndüriji harydy bellige alýar', 'Haryt we onuň maglumatlary TMDealer ulgamyna girizilýär.'], ['QR kody gaplamada ýerleşdirilýär', 'Özboluşly kod belli bir haryt bilen baglanyşdyrylýar.'], ['Haryt üpjünçilik zynjyryndan geçýär', 'Dilerler we satyjylar harydyň hereketini belleýärler.'], ['Alyjy kody skanirleýär', 'Ulgam bellige alnan harydyň hakykylygyny tassyklaýar.']]
            : const [['Производитель регистрирует товар', 'Товар и его данные заносятся в систему TMDealer.'], ['QR-код наносится на упаковку', 'Уникальный код связывается с конкретным товаром.'], ['Товар проходит по цепочке поставок', 'Дилеры и продавцы фиксируют движение товара.'], ['Покупатель сканирует код', 'Система подтверждает подлинность зарегистрированного товара.']];
    return _PagePadding(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SizedBox(height: 28),
        _heading(copy.howTitle, copy.howText),
        const SizedBox(height: 18),
        ...steps.asMap().entries.map((entry) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                CircleAvatar(backgroundColor: Theme.of(context).colorScheme.primary, foregroundColor: Colors.white, child: Text('${entry.key + 1}'.padLeft(2, '0'))),
                const SizedBox(width: 14),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(entry.value[0], style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)), const SizedBox(height: 4), Text(entry.value[1])])),
              ]),
            )),
      ]),
    );
  }

  Widget _contacts(_PublicCopy copy) => _PagePadding(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 28),
          _heading(copy.contactsTitle, copy.contactsText),
          const SizedBox(height: 18),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SelectableText('tmdealer2103@gmail.com'),
                const SizedBox(height: 8),
                const SelectableText('+993 63 046040'),
                const SizedBox(height: 16),
                Wrap(spacing: 8, runSpacing: 8, children: [OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.email_outlined), label: Text(copy.writeEmail)), OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.phone_outlined), label: Text(copy.call))]),
              ]),
            ),
          ),
        ]),
      );
  Widget _heading(String title, String text) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface)), const SizedBox(height: 10), Text(text, style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.45))]);

  void _openQr(QrStartAction action) => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => PublicQrPage(startAction: action)));
  Future<void> _openLogin() => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => PublicAuthPage(onLocaleChanged: widget.onLocaleChanged)));

  Future<void> _openAccount() async {
    final action = await showModalBottomSheet<_AccountAction>(context: context, showDragHandle: true, builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [ListTile(leading: const Icon(Icons.dashboard_outlined), title: Text(_copy.account), onTap: () => Navigator.pop(context, _AccountAction.account)), ListTile(leading: const Icon(Icons.person_outline), title: Text(_copy.profile), onTap: () => Navigator.pop(context, _AccountAction.profile)), ListTile(leading: const Icon(Icons.devices_outlined), title: Text(_copy.sessions), onTap: () => Navigator.pop(context, _AccountAction.sessions)), ListTile(leading: const Icon(Icons.palette_outlined), title: Text(_copy.theme), onTap: () => Navigator.pop(context, _AccountAction.theme)), ListTile(leading: const Icon(Icons.logout), title: Text(_copy.logout), onTap: () => Navigator.pop(context, _AccountAction.logout))])));
    if (!mounted || action == null) return;
    final user = ref.read(authControllerProvider).user;
    if (action == _AccountAction.logout) { await ref.read(authControllerProvider.notifier).logout(); return; }
    if (action == _AccountAction.theme) { _chooseTheme(); return; }
    if (user == null) return;
    final section = action == _AccountAction.profile || action == _AccountAction.sessions ? WorkspaceSection.profile : WorkspaceSection.overview;
    Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => WorkspacePage(user: user, initialSection: section, openSessions: action == _AccountAction.sessions, onLocaleChanged: widget.onLocaleChanged, onThemeChanged: widget.onThemeChanged)));
  }

  Future<void> _chooseTheme() async {
    final mode = await showModalBottomSheet<ThemeMode>(context: context, showDragHandle: true, builder: (context) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [ListTile(title: Text(_copy.light), onTap: () => Navigator.pop(context, ThemeMode.light)), ListTile(title: Text(_copy.dark), onTap: () => Navigator.pop(context, ThemeMode.dark)), ListTile(title: Text(_copy.system), onTap: () => Navigator.pop(context, ThemeMode.system))])));
    if (mode != null && mounted) widget.onThemeChanged(mode);
  }
}

enum _AccountAction { account, profile, sessions, theme, logout }

class _PagePadding extends StatelessWidget {
  const _PagePadding({required this.child});
  final Widget child;
  @override Widget build(BuildContext context) => Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1100), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: child)));
}

class _PublicHeader extends StatelessWidget {
  const _PublicHeader({required this.copy, required this.section, required this.user, required this.onSection, required this.onLogin, required this.onAccount, required this.onTheme, required this.onLocaleChanged});
  final _PublicCopy copy;
  final PublicSection section;
  final CurrentUser? user;
  final ValueChanged<PublicSection> onSection;
  final VoidCallback onLogin, onAccount, onTheme;
  final ValueChanged<Locale> onLocaleChanged;
  @override
  Widget build(BuildContext context) => Material(
        elevation: 1,
        color: Theme.of(context).colorScheme.surface,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: LayoutBuilder(builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1400;
            final compact = constraints.maxWidth < 900;
            final languageSelector = _PublicLanguageSelector(onLocaleChanged: onLocaleChanged);
            final accountAction = user == null
                ? TextButton(onPressed: onLogin, style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)), child: Text(copy.login))
                : IconButton(tooltip: copy.accountMenu, onPressed: onAccount, icon: _avatar(user!));
            final firstRow = Row(children: [
              Image.asset('assets/public/logo.webp', width: 36, height: 36),
              const SizedBox(width: 8),
              Expanded(child: Text('TMDealer', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Theme.of(context).colorScheme.onSurface))),
              languageSelector,
              if (user == null && wide) IconButton(tooltip: copy.theme, onPressed: onTheme, icon: const Icon(Icons.palette_outlined)),
              accountAction,
            ]);
            final menuButton = Align(alignment: Alignment.centerLeft, child: IconButton(key: const Key('public-mobile-menu-toggle'), tooltip: copy.menuOpen, icon: const Icon(Icons.menu), onPressed: () => _showMenu(context)));
            if (wide) return Row(children: [
              Image.asset('assets/public/logo.webp', width: 36, height: 36),
              const SizedBox(width: 8),
              Expanded(child: _DesktopNav(copy: copy, section: section, onSection: onSection)),
              languageSelector,
              if (user == null) IconButton(tooltip: copy.theme, onPressed: onTheme, icon: const Icon(Icons.palette_outlined)),
              accountAction,
            ]);
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [firstRow, if (compact) menuButton else Align(alignment: Alignment.centerLeft, child: menuButton)]);
          }),
        ),
      );
  Future<void> _showMenu(BuildContext context) async {
    final selected = await showModalBottomSheet<PublicSection>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...List.generate(copy.menu.length, (index) => ListTile(selected: index == section.index, leading: Icon(index == 0 ? Icons.home_outlined : Icons.article_outlined), title: Text(copy.menu[index]), onTap: () => Navigator.pop(context, PublicSection.values[index]))),
              ListTile(leading: const Icon(Icons.palette_outlined), title: Text(copy.theme), onTap: () { Navigator.pop(context); onTheme(); }),
            ],
          ),
        ),
      ),
    );
    if (selected != null) onSection(selected);
  }
}

class _PublicLanguageSelector extends StatelessWidget {
  const _PublicLanguageSelector({required this.onLocaleChanged});
  final ValueChanged<Locale> onLocaleChanged;

  String _label(Locale locale) => switch (locale.languageCode) {
        'ru' => 'Ru',
        'tk' => 'Tm',
        _ => 'En',
      };

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    final color = Theme.of(context).colorScheme.onSurface;
    return PopupMenuButton<Locale>(
      key: const Key('public-language-selector'),
      tooltip: 'Language',
      onSelected: onLocaleChanged,
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(_label(locale), style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          const SizedBox(width: 2),
          Icon(Icons.keyboard_arrow_down, size: 18, color: color),
        ]),
      ),
      itemBuilder: (_) => const [
        PopupMenuItem(value: Locale('en'), child: Text('En')),
        PopupMenuItem(value: Locale('ru'), child: Text('Ru')),
        PopupMenuItem(value: Locale('tk'), child: Text('Tm')),
      ],
    );
  }
}

class _DesktopNav extends StatelessWidget {
  const _DesktopNav({required this.copy, required this.section, required this.onSection});
  final _PublicCopy copy;
  final PublicSection section;
  final ValueChanged<PublicSection> onSection;
  @override Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: List.generate(copy.menu.length, (index) => TextButton(onPressed: () => onSection(PublicSection.values[index]), style: TextButton.styleFrom(foregroundColor: index == section.index ? Theme.of(context).colorScheme.primary : null), child: Text(copy.menu[index]))));
}

Widget _avatar(CurrentUser user) { final data = user.avatarData; if (data != null && data.contains(',')) { try { return CircleAvatar(backgroundImage: MemoryImage(base64Decode(data.split(',').last))); } catch (_) {} } final name = user.displayName; return CircleAvatar(child: Text(name.isEmpty ? '?' : name.substring(0, 1).toUpperCase())); }

class PublicAuthPage extends ConsumerWidget {
  const PublicAuthPage({super.key, required this.onLocaleChanged});
  final ValueChanged<Locale> onLocaleChanged;
  @override Widget build(BuildContext context, WidgetRef ref) { ref.listen<AuthState>(authControllerProvider, (previous, next) { if (next.status == AuthStatus.authenticated && next.user != null && Navigator.of(context).canPop()) Navigator.of(context).pop(); }); final state = ref.watch(authControllerProvider); if (state.status == AuthStatus.otpRequested) return OtpPage(onLocaleChanged: onLocaleChanged); if (state.status == AuthStatus.restoring) return const Scaffold(body: Center(child: CircularProgressIndicator())); return PhonePage(onLocaleChanged: onLocaleChanged, error: state.error); }
}

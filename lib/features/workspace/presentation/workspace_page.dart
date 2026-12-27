import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/application/auth_controller.dart';
import '../../auth/domain/auth_models.dart';
import '../../auth/presentation/auth_text.dart';
import '../../profile/presentation/profile_page.dart';
import '../domain/workspace_models.dart';
import 'operation_pages.dart';

class WorkspacePage extends ConsumerStatefulWidget {
  const WorkspacePage({super.key, required this.user, required this.onLocaleChanged, this.initialSection = WorkspaceSection.overview, this.openSessions = false});
  final CurrentUser user;
  final ValueChanged<Locale> onLocaleChanged;
  final WorkspaceSection initialSection;
  final bool openSessions;
  @override
  ConsumerState<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends ConsumerState<WorkspacePage> {
  List<WorkspaceItem> get _sections => sectionsFor(roleForUser(widget.user));
  late WorkspaceSection _selected = widget.initialSection;
  WorkspaceItem get _item => _sections.firstWhere((item) => item.section == _selected, orElse: () => _sections.first);

  @override
  Widget build(BuildContext context) {
    ref.listen<AuthState>(authControllerProvider, (previous, next) {
      if (next.status != AuthStatus.authenticated && mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    });
    final wide = MediaQuery.sizeOf(context).width >= 720;
    final content = _WorkspaceContent(item: _item, user: widget.user, onLogout: () => ref.read(authControllerProvider.notifier).logout(), onNavigate: _select, openSessions: widget.openSessions);
    return Scaffold(
      key: const Key('workspace-scaffold'),
      appBar: AppBar(
        title: Text(AuthText.value(context, _item.title)),
        centerTitle: true,
        leading: Builder(
          builder: (context) => IconButton(
            key: const Key('open-app-drawer'),
            tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          _WorkspaceLanguageSelector(onLocaleChanged: widget.onLocaleChanged),
          IconButton(tooltip: AuthText.value(context, 'profile'), icon: const Icon(Icons.account_circle_outlined), onPressed: () => _select(WorkspaceSection.profile)),
        ],
      ),
      drawer: _WorkspaceDrawer(sections: _sections, selected: _selected, onSelected: _select),
      body: wide
          ? Row(children: [SizedBox(width: 240, child: _WorkspaceNavigation(sections: _sections, selected: _selected, onSelected: _select)), Expanded(child: content)])
          : content,
    );
  }

  void _select(WorkspaceSection section) {
    setState(() => _selected = section);
  }
}

class _WorkspaceNavigation extends StatelessWidget {
  const _WorkspaceNavigation({required this.sections, required this.selected, required this.onSelected});
  final List<WorkspaceItem> sections;
  final WorkspaceSection selected;
  final ValueChanged<WorkspaceSection> onSelected;
  @override
  Widget build(BuildContext context) => NavigationRail(
        selectedIndex: sections.indexWhere((item) => item.section == selected),
        onDestinationSelected: (index) => onSelected(sections[index].section),
        labelType: NavigationRailLabelType.all,
        destinations: sections.map((item) => NavigationRailDestination(icon: Icon(_workspaceIcon(item.section)), selectedIcon: Icon(_workspaceIcon(item.section)), label: Text(AuthText.value(context, item.title)))).toList(),
      );
}

IconData _workspaceIcon(WorkspaceSection section) => switch (section) {
      WorkspaceSection.overview => Icons.dashboard_outlined,
      WorkspaceSection.products => Icons.inventory_2_outlined,
      WorkspaceSection.qr => Icons.qr_code_2_outlined,
      WorkspaceSection.warehouse => Icons.warehouse_outlined,
      WorkspaceSection.packaging => Icons.all_inbox_outlined,
      WorkspaceSection.transfers => Icons.swap_horiz_outlined,
      WorkspaceSection.sales => Icons.point_of_sale_outlined,
      WorkspaceSection.history => Icons.history_outlined,
      WorkspaceSection.scan => Icons.qr_code_scanner_outlined,
      WorkspaceSection.profile => Icons.person_outline,
    };

class _WorkspaceDrawer extends StatelessWidget {
  const _WorkspaceDrawer({required this.sections, required this.selected, required this.onSelected});
  final List<WorkspaceItem> sections;
  final WorkspaceSection selected;
  final ValueChanged<WorkspaceSection> onSelected;
  @override
  Widget build(BuildContext context) => Drawer(
        child: ListView(
          children: sections
              .map(
                (item) => ListTile(
                  selected: item.section == selected,
                  selectedTileColor: Theme.of(context).colorScheme.primaryContainer,
                  selectedColor: Theme.of(context).colorScheme.onPrimaryContainer,
                  leading: Icon(_workspaceIcon(item.section)),
                  title: Text(AuthText.value(context, item.title)),
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelected(item.section);
                  },
                ),
              )
              .toList(),
        ),
      );
}

class _WorkspaceContent extends ConsumerWidget {
  const _WorkspaceContent({required this.item, required this.user, required this.onLogout, required this.onNavigate, required this.openSessions});
  final WorkspaceItem item;
  final CurrentUser user;
  final VoidCallback onLogout;
  final ValueChanged<WorkspaceSection> onNavigate;
  final bool openSessions;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (item.section == WorkspaceSection.profile) return ProfilePage(user: user, openSessions: openSessions);
    return OperationPage(section: item.section, user: user, onLogout: onLogout, onNavigate: onNavigate);
  }
}

class _WorkspaceLanguageSelector extends StatelessWidget {
  const _WorkspaceLanguageSelector({required this.onLocaleChanged});
  final ValueChanged<Locale> onLocaleChanged;

  String _label(Locale locale) => switch (locale.languageCode) {
        'ru' => 'Ru',
        'tk' => 'Tm',
        _ => 'En',
      };

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context);
    return PopupMenuButton<Locale>(
      key: const Key('workspace-language-selector'),
      tooltip: 'Language',
      padding: EdgeInsets.zero,
      onSelected: onLocaleChanged,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(mainAxisSize: MainAxisSize.min, children: [Text(_label(locale), style: const TextStyle(fontWeight: FontWeight.w700)), const SizedBox(width: 2), const Icon(Icons.keyboard_arrow_down, size: 18)]),
      ),
      itemBuilder: (_) => const [PopupMenuItem(value: Locale('en'), child: Text('En')), PopupMenuItem(value: Locale('ru'), child: Text('Ru')), PopupMenuItem(value: Locale('tk'), child: Text('Tm'))],
    );
  }
}

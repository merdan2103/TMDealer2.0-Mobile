import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';
import '../domain/auth_models.dart';
import 'auth_text.dart';
import '../../workspace/presentation/workspace_page.dart';
import '../../workspace/presentation/workspace_pages.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key, required this.onLocaleChanged, required this.onThemeChanged});
  final ValueChanged<Locale> onLocaleChanged;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    if (state.status == AuthStatus.restoring) return const Center(child: CircularProgressIndicator());
    if (state.user?.isSuperuser == true) {
      return PhonePage(onLocaleChanged: onLocaleChanged, error: const MobileAdminAccessException());
    }
    if (state.status == AuthStatus.authenticated && state.user != null) return WorkspacePage(user: state.user!, onLocaleChanged: onLocaleChanged, onThemeChanged: onThemeChanged);
    if (state.status == AuthStatus.otpRequested) return OtpPage(onLocaleChanged: onLocaleChanged);
    return PhonePage(onLocaleChanged: onLocaleChanged, error: state.error);
  }
}

class _PageFrame extends StatelessWidget {
  const _PageFrame({required this.title, required this.onLocaleChanged, required this.child});
  final String title;
  final ValueChanged<Locale> onLocaleChanged;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(title, style: const TextStyle(fontFamily: 'Comfortaa', fontSize: 20, fontWeight: FontWeight.w700, height: 1.14, letterSpacing: -.5)),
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
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) => Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: constraints.maxWidth > 640 ? 640 : constraints.maxWidth),
                child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: child),
              ),
            ),
          ),
        ),
      );
}

class PhonePage extends ConsumerStatefulWidget {
  const PhonePage({super.key, required this.onLocaleChanged, this.error, this.returnToPublic = false});
  final ValueChanged<Locale> onLocaleChanged;
  final Object? error;
  final bool returnToPublic;
  @override
  ConsumerState<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends ConsumerState<PhonePage> {
  final _phone = TextEditingController();
  bool _busy = false;
  @override
  void dispose() { _phone.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    if (widget.returnToPublic) {
      ref.listen<AuthState>(authControllerProvider, (previous, next) {
        if (!mounted) return;
        final route = ModalRoute.of(context)!;
        if (next.status == AuthStatus.otpRequested && previous?.status != AuthStatus.otpRequested && route.isCurrent) {
          Navigator.of(context).push<void>(MaterialPageRoute(
            builder: (_) => OtpPage(onLocaleChanged: widget.onLocaleChanged),
          )).then((_) {
            if (mounted) ref.read(authControllerProvider.notifier).cancelOtp();
          });
        } else if (next.status == AuthStatus.authenticated) {
          Navigator.of(context).popUntil((r) => r == route);
          if (mounted && Navigator.of(context).canPop()) Navigator.of(context).pop();
        } else if (next.status == AuthStatus.signedOut && previous?.status == AuthStatus.otpRequested) {
          Navigator.of(context).popUntil((r) => r == route);
        }
      });
    }
    final error = widget.returnToPublic ? ref.watch(authControllerProvider).error : widget.error;
    return _PageFrame(
        title: AuthText.value(context, 'phoneTitle'),
        onLocaleChanged: widget.onLocaleChanged,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: InputDecoration(labelText: AuthText.value(context, 'phoneHint'))),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(AuthText.error(context, error), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : () async {
              setState(() => _busy = true);
              await ref.read(authControllerProvider.notifier).requestOtp(_phone.text.trim());
              if (mounted) setState(() => _busy = false);
            },
            child: Text(_busy ? AuthText.value(context, 'loading') : AuthText.value(context, 'sendCode')),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => Navigator.of(context).push<void>(MaterialPageRoute(builder: (_) => const PublicQrPage())),
            child: Text(AuthText.value(context, 'publicQr')),
          ),
        ]),
      );
  }
}

class PublicQrPage extends StatelessWidget {
  const PublicQrPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AuthText.value(context, 'scan'))),
        body: const FullBuyerPage(),
      );
}

class OtpPage extends ConsumerStatefulWidget {
  const OtpPage({super.key, required this.onLocaleChanged});
  final ValueChanged<Locale> onLocaleChanged;
  @override
  ConsumerState<OtpPage> createState() => _OtpPageState();
}

class _OtpPageState extends ConsumerState<OtpPage> {
  final _code = TextEditingController();
  Timer? _timer;
  bool _busy = false;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _syncTimer();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _syncTimer());
  }

  void _syncTimer() {
    final expiresAt = ref.read(authControllerProvider).expiresAt;
    final seconds = expiresAt == null ? 0 : expiresAt.difference(DateTime.now()).inSeconds.clamp(0, 3600);
    if (mounted) setState(() => _seconds = seconds);
  }

  @override
  void dispose() { _timer?.cancel(); _code.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    return _PageFrame(
      title: AuthText.value(context, 'otpTitle'),
      onLocaleChanged: widget.onLocaleChanged,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(state.phone),
        const SizedBox(height: 12),
        TextField(controller: _code, keyboardType: TextInputType.number, maxLength: 6, decoration: const InputDecoration(labelText: 'OTP')),
        if (state.error != null) Text(AuthText.error(context, state.error!), style: TextStyle(color: Theme.of(context).colorScheme.error)),
        const SizedBox(height: 8),
        FilledButton(
          onPressed: _busy ? null : () async {
            setState(() => _busy = true);
            await ref.read(authControllerProvider.notifier).verifyOtp(_code.text.trim());
            if (mounted) setState(() => _busy = false);
          },
          child: Text(_busy ? AuthText.value(context, 'loading') : AuthText.value(context, 'verify')),
        ),
        TextButton(
          onPressed: !_busy && _seconds == 0 ? () async {
            setState(() => _busy = true);
            await ref.read(authControllerProvider.notifier).requestOtp(state.phone);
            if (!mounted) return;
            _busy = false;
            _syncTimer();
          } : null,
          child: Text(_seconds == 0 ? AuthText.value(context, 'resend') : '${AuthText.value(context, 'resend')} ($_seconds)'),
        ),
      ]),
    );
  }
}

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key, required this.user, required this.onLocaleChanged});
  final CurrentUser user;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _PageFrame(
        title: AuthText.value(context, 'profile'),
        onLocaleChanged: onLocaleChanged,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(user.displayName, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 12),
          Text(user.phone),
          if (user.email?.isNotEmpty == true) Text(user.email!),
          if (user.role?.isNotEmpty == true) Text(user.role!),
          const SizedBox(height: 16),
          Text(AuthText.value(context, 'profile'), style: Theme.of(context).textTheme.titleMedium),
          ...user.organizations.map((organization) => ListTile(title: Text(organization.name), subtitle: Text(organization.kind ?? ''))),
          const SizedBox(height: 16),
          OutlinedButton(onPressed: () => ref.read(authControllerProvider.notifier).logout(), child: Text(AuthText.value(context, 'logout'))),
        ]),
      );
}

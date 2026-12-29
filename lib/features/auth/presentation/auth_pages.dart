import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/auth_controller.dart';
import '../data/otp_sms_service.dart';
import '../data/phone_input.dart';
import '../domain/auth_models.dart';
import 'auth_text.dart';
import '../../workspace/presentation/workspace_page.dart';
import '../../workspace/presentation/workspace_pages.dart';
import '../../qr/domain/qr_input.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key, required this.onLocaleChanged});
  final ValueChanged<Locale> onLocaleChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(authControllerProvider);
    if (state.status == AuthStatus.restoring) return const Center(child: CircularProgressIndicator());
    if (state.user?.isSuperuser == true) {
      return PhonePage(onLocaleChanged: onLocaleChanged, error: const MobileAdminAccessException());
    }
    if (state.status == AuthStatus.authenticated && state.user != null) return WorkspacePage(user: state.user!, onLocaleChanged: onLocaleChanged);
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
          title: Text(title),
          actions: [
            PopupMenuButton<Locale>(
              tooltip: 'Language',
              padding: EdgeInsets.zero,
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8), child: Text(switch (Localizations.localeOf(context).languageCode) { 'ru' => 'Ru', 'tk' => 'Tm', _ => 'En' }, style: const TextStyle(fontWeight: FontWeight.w700))),
              onSelected: onLocaleChanged,
              itemBuilder: (_) => const [
                PopupMenuItem(value: Locale('en'), child: Text('En')),
                PopupMenuItem(value: Locale('ru'), child: Text('Ru')),
                PopupMenuItem(value: Locale('tk'), child: Text('Tm')),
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
  const PhonePage({super.key, required this.onLocaleChanged, this.error});
  final ValueChanged<Locale> onLocaleChanged;
  final Object? error;
  @override
  ConsumerState<PhonePage> createState() => _PhonePageState();
}

class _PhonePageState extends ConsumerState<PhonePage> {
  String _phone = '';
  bool _phoneInvalid = false;
  bool _busy = false;

  @override
  Widget build(BuildContext context) {
    return _PageFrame(
        title: AuthText.value(context, 'phoneTitle'),
        onLocaleChanged: widget.onLocaleChanged,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          TurkmenPhoneField(
            value: _phone,
            labelText: AuthText.value(context, 'phoneHint'),
            onChanged: (value) => setState(() { _phone = value; _phoneInvalid = false; }),
            onInvalid: () => setState(() => _phoneInvalid = true),
          ),
          if (_phoneInvalid) ...[
            const SizedBox(height: 8),
            Text(AuthText.value(context, 'phoneInvalid'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          if (widget.error != null) ...[
            const SizedBox(height: 12),
            Text(AuthText.error(context, widget.error!), style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy || normalizeTurkmenPhone(_phone) == null ? null : () async {
              setState(() => _busy = true);
              await ref.read(authControllerProvider.notifier).requestOtp(normalizeTurkmenPhone(_phone)!);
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
  const PublicQrPage({super.key, this.startAction});
  final QrStartAction? startAction;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(AuthText.value(context, 'scan'))),
        body: FullBuyerPage(startAction: startAction),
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
  final _sms = OtpSmsService();
  bool _busy = false;
  int _seconds = 0;

  @override
  void initState() {
    super.initState();
    _syncTimer();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _syncTimer());
    _sms.listen(_onSmsMessage);
    unawaited(_startSmsConsent());
  }

  void _syncTimer() {
    final seconds = otpResendSecondsRemaining(ref.read(authControllerProvider).resendAvailableAt, DateTime.now());
    if (mounted) setState(() => _seconds = seconds);
  }

  void _onSmsMessage(String code) {
    if (!mounted) return;
    _code.value = TextEditingValue(text: code, selection: TextSelection.collapsed(offset: code.length));
  }

  Future<void> _startSmsConsent() async {
    await _sms.startUserConsent();
  }

  Future<void> _stopSmsConsent() => _sms.stop();

  Future<void> _resend(String phone) async {
    if (_busy) return;
    setState(() => _busy = true);
    await _stopSmsConsent();
    await ref.read(authControllerProvider.notifier).requestOtp(phone);
    if (!mounted) return;
    _syncTimer();
    if (ref.read(authControllerProvider).status == AuthStatus.otpRequested) await _startSmsConsent();
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _leaveOtp() async {
    await _stopSmsConsent();
    if (mounted) ref.read(authControllerProvider.notifier).cancelOtp();
  }

  @override
  void dispose() { _timer?.cancel(); unawaited(_sms.stop()); _code.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authControllerProvider);
    return WillPopScope(
      onWillPop: () async { await _leaveOtp(); return true; },
      child: _PageFrame(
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
            onPressed: _seconds == 0 && !_busy ? () => _resend(state.phone) : null,
            child: Text(_busy ? AuthText.value(context, 'loading') : _seconds == 0 ? AuthText.value(context, 'resend') : '${AuthText.value(context, 'resend')} ($_seconds)'),
          ),
          TextButton(onPressed: _busy ? null : _leaveOtp, child: Text(AuthText.value(context, 'changeNumber'))),
        ]),
      ),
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

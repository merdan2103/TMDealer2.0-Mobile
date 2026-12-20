import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

class AppLocalizations {
  static const supportedLocales = [Locale('ru'), Locale('tk'), Locale('en')];
  static const delegates = <LocalizationsDelegate<dynamic>>[
    _MaterialLocalizationsDelegate(),
    _CupertinoLocalizationsDelegate(),
    _WidgetsLocalizationsDelegate(),
  ];
}

class _MaterialLocalizationsDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _MaterialLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => const ['ru', 'tk', 'en'].contains(locale.languageCode);

  @override
  Future<MaterialLocalizations> load(Locale locale) {
    final sourceLocale = locale.languageCode == 'tk' ? const Locale('ru') : locale;
    return GlobalMaterialLocalizations.delegate.load(sourceLocale);
  }

  @override
  bool shouldReload(_MaterialLocalizationsDelegate old) => false;
}

class _CupertinoLocalizationsDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const _CupertinoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => const ['ru', 'tk', 'en'].contains(locale.languageCode);

  @override
  Future<CupertinoLocalizations> load(Locale locale) {
    final sourceLocale = locale.languageCode == 'tk' ? const Locale('ru') : locale;
    return GlobalCupertinoLocalizations.delegate.load(sourceLocale);
  }

  @override
  bool shouldReload(_CupertinoLocalizationsDelegate old) => false;
}

class _WidgetsLocalizationsDelegate extends LocalizationsDelegate<WidgetsLocalizations> {
  const _WidgetsLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => const ['ru', 'tk', 'en'].contains(locale.languageCode);

  @override
  Future<WidgetsLocalizations> load(Locale locale) {
    final sourceLocale = locale.languageCode == 'tk' ? const Locale('ru') : locale;
    return GlobalWidgetsLocalizations.delegate.load(sourceLocale);
  }

  @override
  bool shouldReload(_WidgetsLocalizationsDelegate old) => false;
}

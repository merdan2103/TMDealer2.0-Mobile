import 'package:flutter/widgets.dart';

class AuthText {
  static String value(BuildContext context, String key) {
    final language = Localizations.localeOf(context).languageCode;
    const values = <String, Map<String, String>>{
      'phoneTitle': {'ru': 'Вход в TMDealer', 'tk': 'TMDealer-e giriş', 'en': 'Sign in to TMDealer'},
      'phoneHint': {'ru': 'Номер телефона', 'tk': 'Telefon belgisi', 'en': 'Phone number'},
      'sendCode': {'ru': 'Получить код', 'tk': 'Kody al', 'en': 'Send code'},
      'otpTitle': {'ru': 'Введите код из SMS', 'tk': 'SMS kody giriziň', 'en': 'Enter SMS code'},
      'verify': {'ru': 'Подтвердить', 'tk': 'Tassykla', 'en': 'Verify'},
      'resend': {'ru': 'Отправить код повторно', 'tk': 'Kody täzeden iber', 'en': 'Resend code'},
      'profile': {'ru': 'Профиль', 'tk': 'Profil', 'en': 'Profile'},
      'logout': {'ru': 'Выйти', 'tk': 'Çyk', 'en': 'Log out'},
      'loading': {'ru': 'Загрузка…', 'tk': 'Ýüklenýär…', 'en': 'Loading…'},
    };
    return values[key]?[language] ?? values[key]?['en'] ?? key;
  }

  static String error(BuildContext context, Object error) {
    final language = Localizations.localeOf(context).languageCode;
    const fallback = {'ru': 'Не удалось выполнить запрос.', 'tk': 'Isleg ýerine ýetirilmedi.', 'en': 'The request could not be completed.'};
    return fallback[language] ?? fallback['en']!;
  }
}

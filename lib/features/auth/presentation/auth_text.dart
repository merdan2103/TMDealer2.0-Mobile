import 'package:flutter/widgets.dart';

import '../../../core/errors/api_error.dart';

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
    final kind = error is ApiError ? error.kind : ApiErrorKind.unknown;
    const messages = <ApiErrorKind, Map<String, String>>{
      ApiErrorKind.validation: {'ru': 'Неверный или просроченный код.', 'tk': 'Nädogry ýa-da möhleti geçen kod.', 'en': 'The code is invalid or expired.'},
      ApiErrorKind.rateLimited: {'ru': 'Слишком много запросов. Попробуйте позже.', 'tk': 'Artykmaç isleg. Soňrak synanyşyň.', 'en': 'Too many requests. Try again later.'},
      ApiErrorKind.unauthorized: {'ru': 'Сессия недействительна. Войдите снова.', 'tk': 'Sessiýa nädogry. Täzeden giriň.', 'en': 'The session is invalid. Sign in again.'},
      ApiErrorKind.unavailable: {'ru': 'Сервис временно недоступен.', 'tk': 'Hyzmat wagtlaýyn elýeter däl.', 'en': 'The service is temporarily unavailable.'},
      ApiErrorKind.unknown: {'ru': 'Не удалось выполнить запрос.', 'tk': 'Isleg ýerine ýetirilmedi.', 'en': 'The request could not be completed.'},
    };
    final localized = messages[kind] ?? messages[ApiErrorKind.unknown]!;
    return localized[language] ?? localized['en']!;
  }
}

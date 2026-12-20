# TMDealer 2.0 Mobile

Кроссплатформенное приложение TMDealer 2.0 для Android и iOS в одном репозитории.

## Статус

Мобильный клиент содержит рабочие Android-сценарии для пяти кабинетов, OTP,
восстановления сессии, склада, QR, упаковок, передач, продаж, истории,
администрирования и локализации. Источник функциональных контрактов — текущий
web/backend TMDealer 2.0.

Приложение будет работать только с актуальным API TMDealer 2.0. Старый TMDealer,
`tmdealer.fsp.pe`, существующий Android-репозиторий, рабочая база и VPS не входят
в область проекта.

## Область приложения

В приложение входят кабинеты производителя, дилера, розничного продавца,
покупателя и центрального администратора. Реализованы OTP-вход, профиль,
организации, товары, QR с камерой/файлом и публичной проверкой, склад,
упаковки и вложенность, передачи, продажи, подтверждение покупки, история,
административные вкладки и локализация RU/TK/EN.

## Документы

- [Архитектура](docs/MOBILE_ARCHITECTURE.md)
- [Контракт API](docs/API_CONTRACT.md)
- [Дорожная карта](docs/MOBILE_ROADMAP.md)
- [Решения и открытые вопросы](docs/DECISIONS.md)

## Структура каркаса

`lib/app` содержит запуск, маршрутизацию, тему и локали; `lib/core` —
конфигурацию окружений, typed API errors, HTTP client и secure token storage;
`lib/features` содержит рабочие экраны и API-репозитории, а `test/core` и
`test/widget_test.dart` покрывают контракты, роли, QR, склад и retry-сценарии.

## Запуск и проверки

Требуется Flutter stable с Dart 3.3+:

```bash
flutter pub get
flutter run --dart-define=TMDEALER_API_BASE_URL=https://<approved-api-host>/api
flutter analyze
flutter test
flutter build apk --debug
```

Не помещайте реальные URL с чувствительными параметрами, токены, OTP или signing
keys в Git. Адрес API передаётся через `--dart-define` или CI-конфигурацию.

## Аудит web → mobile

Подробная таблица соответствия, найденные расхождения и ограничения находятся в
[docs/WEB_MOBILE_AUDIT.md](docs/WEB_MOBILE_AUDIT.md). Нативный XLSX export из web
пока не добавлен в mobile, потому что для него требуется отдельный Android-safe
share/file dependency; фильтры истории и серверный диапазон дат уже совпадают.

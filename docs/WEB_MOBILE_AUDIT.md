# TMDealer web → mobile functional audit

Дата аудита: 2026-12-21. Источником истины являются `frontend/src` и актуальные
маршруты `backend/accounts/urls.py` и `backend/products/urls.py` в репозитории
TMDealer 2.0. Сравнение выполнено по API-контрактам и сценариям, а не только по
названиям экранов.

| Функция | Веб-реализация | Мобильная реализация | Статус | Отсутствующий или неправильный код | Необходимые изменения |
|---|---|---|---|---|---|
| OTP-вход | `request-otp`, `verify-otp`, нормализация телефона сервером | `AuthController`, secure storage | Исправлено | Профиль не обновлялся после редактирования | Добавлен PATCH профиля и сохранение сессии |
| Восстановление/выход | localStorage и profile-загрузка, выход очищает два ключа | Keychain/Keystore через `flutter_secure_storage` | Исправлено | 401 во время рабочего запроса не очищал токен | `ApiClient` уведомляет `AuthController` о 401 и очищает storage |
| Ошибки сети | UI показывает ошибку и повторяет запрос вручную | typed `ApiError`, warehouse automatic retry | Исправлено | Текст ошибки API терялся | Из JSON-ответа извлекаются `error`, `detail`, `message` |
| Роли | меню зависит от `is_superuser` и типов организаций | `sectionsFor` строит меню по профилю | Исправлено | administrator отсутствовал, у retail seller не было transfers/scanner | Добавлена роль administrator, меню розницы синхронизировано |
| Товары | каталог, категории, зависимые подкатегории, barcode lookup, locked cards | каталог, фильтры, локализованный редактор, barcode lookup и locked details | Исправлено | Ранее отсутствовали локализованные поля и lookup-кнопка | Добавлены локализованные поля, зависимая подкатегория и заполнение карточки по barcode lookup |
| Склад | `/warehouse/?lang`, поиск, категория, подкатегория, остаток, резерв, упаковки | initial loader, retry, search, остатки и reserve | Исправлено | Не было фильтров и кнопки refresh | Добавлены фильтры и явное обновление. Запрос начинается после `didChangeDependencies` |
| QR-заявки | организация подаёт заявку, administrator одобряет и выпускает | заявки производителя/dealer | Исправлено | POST ожидал массив, API возвращает объект | Repository переведён на object response |
| QR-сканирование | камера, файл, public lookup, seller scan | camera route, image picker, protected scan | Исправлено | Без входа не было точки входа | Добавлен экран public QR verification из PhonePage |
| QR-группы | public lookup возвращает только product/kind/authentic | buyer screen показывает public result и отдельно пытается seller card | Исправлено | В публичном состоянии нельзя показывать внутренний статус | Публичный блок использует только `product_name`, `kind`, `authentic` |
| Передачи | unit/package transfer, allowed routes, preview, automatic accepted | repositories и transfer screen | Исправлено | Retail menu отсутствовал и мог показывать кнопку создания | Добавлены retail read-only пункт, role guard и фильтрация допустимых направлений. Сервер остаётся источником окончательной проверки |
| Упаковки | mass create, capacity/count, groups, nesting, open, aggregate, split, repack, sent shipment, print | grouped stock, capacity/count, nesting, open, aggregate, split, repack, QR image и sent shipment | Исправлено | Старый экран использовал только instances | Экран переведён на `/packaging/groups/`; партии, вложенность, операции и переданные упаковки синхронизированы с API |
| Продажи | anonymous, registered pending, personal data with consent, buyer confirm, sold, seller history | seller scan/sell/history and buyer confirm | Реализовано | Нет отдельного status label для всех серверных enum | Добавить локализованные labels в следующем UI pass |
| История | date range Asia/Ashgabat, category/subcategory/product/action/status, XLSX | date range, category/subcategory/product/action/status, Ashgabat boundaries | Частично исправлено | Нативный XLSX экспорт не входит в текущий mobile dependency set | Добавлены все серверные фильтры и включён весь конечный день Ашхабада. XLSX остаётся отдельным packaging/share шагом без изменения backend |
| Профиль | profile GET/PATCH, organizations, role, language, logout | profile, organizations, logout | Исправлено | PATCH ранее отсутствовал | Добавлен редактируемый профиль и сохранение языка |
| Администрирование | users, organizations, applications, audit tabs | отдельный admin section | Исправлено | administrator ранее исключался из модели ролей | Добавлен базовый admin экран с user/org/application actions |
| Локализация | RU/TK/EN в веб-компонентах | RU/TK/EN `AuthText`, Flutter delegates | Исправлено | язык не сохранялся, часть рабочих полей была жёстко зашита | Добавлена persistence языка и ключи профиля/admin |

## Проверки

Проверки выполняются в GitHub Actions на ветке `codex/mobile-full-workflow`, так
как Flutter SDK отсутствует в серверной рабочей копии. Обязательные команды
`flutter pub get`, `flutter analyze --no-pub`, `flutter test`, обе APK-сборки и
`git diff --check` запускаются workflow. Existing analyzer info/warnings не
скрываются.

## Ограничения аудита

Backend, база и web-код не изменялись. Веб-компонент `PartnershipsPanel.tsx`
существует в исходниках, но не подключён в текущей навигации `App.tsx`, поэтому
он не считается доступным пользовательским сценарием веб-версии. Mobile не
добавляет самостоятельную partnership-навигацию.

# API-контракт мобильного приложения

## 1. Фактическая база анализа

Контракт проверен по актуальному `/opt/tmdealer2/backend` и frontend веб-версии.
Base URL текущего production: `https://tmdealer.nstruebel.com/api/`; в мобильном
приложении он должен приходить из build flavor/configuration и не быть единственным
зашитым адресом. API не имеет `/v1/` версии, OpenAPI-схемы и единого error code
контракта — это риски, которые нужно закрыть до production mobile release.

Все защищённые endpoint’ы используют `Authorization: Token <token>`.
Публичные QR lookup/verify не требуют токена. POST-команды должны передавать
`Idempotency-Key` и повторять его при сетевой неопределённости.

## 2. Аутентификация

| Метод и путь | Доступ | Тело/результат | Фактические ошибки |
|---|---|---|---|
| `POST /auth/request-otp/` | public | `{phone}` → `expires_in: 300` | 400, 429, 503 |
| `POST /auth/verify-otp/` | public | `{phone, code}` → `token`, user, `is_new_user` | 400, 403, 429 |
| `GET /auth/profile/` | token | profile + active organizations/memberships | 401 |
| `PATCH /auth/profile/` | token | first/last name, email; возвращает profile | 400, 401 |

OTP: код 6 цифр, срок 5 минут, до 5 попыток, request throttle и SMS gateway.
Мобильный клиент не должен логировать номер, OTP или token. Logout в текущем
backend удаляет локальный token на web-клиенте, но серверный revoke endpoint не
выделен — это вопрос контракта.

## 3. Кабинеты и организации

| Путь | Назначение |
|---|---|
| `GET/POST /organizations/` | список/заявка создания организации; сервер решает права и тип |
| `GET /organizations/catalog/` | доступный каталог организаций |
| `GET/POST /partnerships/` | список/создание партнёрств по правам |
| `GET/POST /partnership-invitations/` | приглашения |
| `POST /partnership-invitations/<id>/respond/` | accepted/rejected/cancelled |
| `GET /partnership-history/` | история партнёрства |
| `GET /commercial-applications/` | коммерческие заявки текущего пользователя |

`/admin/*`, admin organization/member/audit/partnership endpoints и выпуск QR
для центрального администратора в мобильный продукт не включаются. Мобильный
клиент не доверяет локальному списку ролей: каждый mutating request проверяется
server-side.

## 4. Товары и QR

| Путь | Доступ | Операции |
|---|---|---|
| `GET /categories/` | token | активные категории |
| `GET /subcategories/?category=<id>` | token | подкатегории выбранной категории |
| `POST /subcategories/` | manager/admin организации | создать общую подкатегорию |
| `GET /products/` | token | видимый каталог; `source_products=1` для дилерского источника |
| `POST /products/` | manufacturer/dealer manager | создать карточку |
| `GET/PATCH/DELETE /products/<id>/` | token + ownership | читать/изменять/удалять по server rules; QR-lock запрещает изменение |
| `GET /products/barcode-lookup/?barcode=` | token | lookup внешних каталогов; не источник истины |
| `GET/POST /qr/requests/` | manufacturer/dealer | заявка и список своих заявок |
| `GET /qr/eligible-products/` | manufacturer/dealer | товары, для которых можно просить QR |
| `GET /qr/limits/` | token | `{max_request_quantity: 1000}` |
| `GET /qr/lookup/<token>/` | public | минимальная публичная проверка |
| `GET /qr/verify/<token>/` | public | HTML verification для QR URL |

`/qr/admin/*` (review, batch list, codes, print) не используется мобильным
приложением. Мобильный экран QR показывает заявки и выпущенные партии только
через разрешённые не-admin данные, если такой endpoint будет согласован.

## 5. Склад, упаковки и передачи

| Путь | Назначение |
|---|---|
| `GET /warehouse/?lang=` | остатки, free/packed/reserved, доступные организации |
| `GET /packaging/types/` | активные типы упаковок |
| `GET/POST /packaging/instances/` | список/массовое создание упаковок |
| `POST /packaging/instances/<id>/{open,aggregate,split}/` | вскрытие, объединение, разделение |
| `POST /packaging/repack/` | атомарная переупаковка source_ids |
| `GET /packaging/stock/?product_id=&organization_id=` | баланс и движения |
| `GET /packaging/groups/?lang=` | склад упаковок и отправленные партии |
| `POST /packaging/transfers/` | передача упаковок; automatic acceptance |
| `GET /packaging/qr/<token>/` | PNG QR-изображение упаковки |
| `GET /packaging/verify/<token>/` | публичная проверка упаковки |
| `GET /sales/transfers/` | полученные QR/package transfers |
| `POST /sales/transfers/` | передача штучных QR |

Передача выполняется только по server разрешённым направлениям. Мобильный UX не
должен показывать собственную организацию как recipient и не должен создавать
ручную приёмку, потому что текущий backend принимает передачу автоматически.

## 6. Продажи и история

| Путь | Назначение |
|---|---|
| `GET /sales/scan/<token>/` | карточка штучного QR или упаковки |
| `POST /sales/` | anonymous/registered/personal_data sale; `kind=package` для упаковки |
| `POST /sales/<sale_id>/confirm/` | покупатель подтверждает тем же QR token |
| `POST /sales/reservations/expire/` | admin-only cleanup; не добавлять в customer navigation |
| `GET /history/?from=YYYY-MM-DD&to=YYYY-MM-DD` | история с календарными границами Asia/Ashgabat |

Для registered sale продавец не назначает покупателя заранее. Резерв создаётся
до подтверждения, а покупатель должен быть авторизован и отсканировать тот же
штучный QR или QR всей упаковки. Для personal-data mode обязательны consent,
name и phone. Мобильное приложение не должно считать локальное сканирование
продажей.

## 7. Ошибки и ограничения контракта

Фактические ответы используют смесь `error` строк, HTTP status и иногда пустого
тела. До UI-реализации нужно согласовать стабильный envelope:

```json
{
  "error": {
    "code": "capacity_exceeded",
    "message": "...",
    "field_errors": {}
  },
  "request_id": "..."
}
```

Пока этого нет, data-layer обязан сохранять HTTP status и raw error, а UI
показывает локализованный fallback по status/code. Не показывать пользователю
сырой traceback, QR token, OTP или внутренний ID.

Открытые обязательные вопросы API: versioning/OpenAPI, token revoke/refresh,
pagination для history/warehouse, серверный typed filter contract, media upload,
унифицированные error codes, server-side mobile capability endpoint, фоновые
резервы, лимиты request body и список разрешённых recipients.

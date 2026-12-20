# Дорожная карта TMDealer 2.0 Mobile

Порядок ниже предполагает согласование архитектуры и API до первого production
экрана. Каждый этап завершается тестами на Android и iOS, проверкой offline/
online и review прав ролей.

## Этап 0 — согласование контракта

Результат: утверждены Flutter, minimum OS, base URL/config flavors, API version,
error envelope, token lifecycle, pagination, date/timezone, idempotency и правила
offline mutation queue. Без этого не начинать UI.

## Этап 1 — каркас и доступ

Flutter shell, темы, RU/TK/EN, responsive shell для phone/tablet, secure token
store, OTP request/verify, profile, organizations switcher, auth/role guards,
network error states и logout.

Критерий: новый buyer входит по OTP, коммерческий пользователь видит только
свою роль, token не попадает в logs/storage/cache.

## Этап 2 — каталог и склад

Categories/subcategories, products, organization context, source product for
dealer, warehouse summary, free/packed/reserved indicators. Сначала read-only,
затем create/edit только до server QR-lock.

Критерий: роли и видимость совпадают с web API, мобильный каталог не позволяет
изменить карточку после выпуска QR.

## Этап 3 — QR и упаковки

Public lookup, authenticated scan card, camera route, image file route, packaging
list/create, aggregate, split, open, repack, QR image preview. Добавить local
scan state reset, cancellation, no-token logging and idempotency retry.

Критерий: реальные QR PNG и камера, nested packaging, capacity errors, слабая
сеть и потеря ответа не создают дубль.

## Этап 4 — передачи

Recipient filtering by server-visible allowed direction, piece/package transfer,
automatic acceptance UI, preview состава, operation reference and retry queue.

Критерий: manufacturer → dealer/retailer и dealer → retailer проходят, другие
направления недоступны в UI и отвергаются API; retailer не получает форму
исходящей передачи, если backend запрещает её.

## Этап 5 — продажи и подтверждение

Anonymous, registered and consented personal-data flows; sealed package sale,
open package sale, buyer confirmation with same QR, reservation status and
conflict UI.

Критерий: конкурентное подтверждение имеет одного победителя, повторная продажа
запрещена, expired reservation показывает безопасное повторение.

## Этап 6 — история и offline

Server date filters, role-scoped history, operation details, cached read-only
views, retry queue for idempotent commands, offline banner and recovery. XLSX
может оставаться web-only до согласования mobile share/export requirement.

Критерий: границы локальных суток совпадают с web/API, offline не создаёт
воображаемого движения, повтор payload не создаёт двойную операцию.

## Этап 7 — quality gate

Unit/domain tests, repository contract tests against isolated PostgreSQL/API,
widget tests, integration tests, Android/iOS physical camera, file formats,
slow-network/fault injection, accessibility, localization review and tablet
layouts. Проверить Android back, iOS swipe-back, lifecycle, permission revoke и
background/foreground.

## Этап 8 — pilot readiness

Threat model, secret scan, dependency/license review, crash redaction, signed
builds from CI, store metadata, privacy text, support runbook and rollback plan.
Публикационные файлы Google Play/App Store создаются только отдельным этапом
после приёмки и разрешения владельца.

## Параллельные правила каждого этапа

- API errors and permissions are tested directly, not only through UI.
- All mutation commands have an explicit idempotency/retry decision.
- No production secrets, signing keys, tokens, real phone numbers or database
  dumps enter Git.
- No changes to `/opt/tmdealer2`, web backend, VPS or working database are part
  of this repository's workflow.

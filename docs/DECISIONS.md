# Архитектурные решения и вопросы TMDealer 2.0 Mobile

Статусы: **предложено** — требуется согласование; **принято** — можно считать
ограничением проекта; **открыто** — блокирует реализацию соответствующего этапа.

| ID | Статус | Решение |
|---|---|---|
| D-001 | принято | Отдельный репозиторий `merdan2103/TMDealer2.0-Mobile`; одна кодовая база Android+iOS; второй iOS-репозиторий не создаётся. |
| D-002 | принято | Не использовать старый TMDealer, `tmdealer.fsp.pe`, старый Android-репозиторий или его код/структуру/решения. |
| D-003 | принято | Веб-версия TMDealer 2.0 и её API — единственный business source of truth; backend, рабочая БД и VPS не изменяются из mobile проекта. |
| D-004 | предложено | Выбрать Flutter. React Native остаётся альтернативой до отдельного согласования команды и framework. |
| D-005 | предложено | Слои feature/data-domain-presentation, Riverpod-like state management, typed routing и repository interfaces. |
| D-006 | предложено | Минимум Android API 26 и iOS 15; техническую поддержку Flutter API 24+ не использовать как обязательный product minimum без решения владельца. |
| D-007 | принято | Кабинет центрального администратора, `/api/admin/*` и `/api/qr/admin/*` не входят в приложение. |
| D-008 | предложено | Token хранить только Keychain/Keystore-backed secure storage; не использовать обычные preferences для token. |
| D-009 | предложено | Кэшировать только read-only данные; mutation retry делать тем же body и тем же Idempotency-Key. Никаких локальных «успешных» продаж или передач. |
| D-010 | принято | Интерфейс и ошибки поддерживают русский, туркменский и английский; язык сохраняется отдельно от server profile. |
| D-011 | открыто | Нужен стабильный API version (`/api/v1` или negotiated header) и OpenAPI schema. |
| D-012 | открыто | Нужны typed error codes/envelope вместо смешения строк `error` и status-only responses. |
| D-013 | открыто | Нужен token lifecycle: revoke/logout, срок действия, восстановление сессии и политика нескольких устройств. |
| D-014 | открыто | Нужны серверные pagination/filter contracts для warehouse/history и единый timezone metadata contract. |
| D-015 | открыто | Нужен согласованный mobile endpoint/capability для видимых QR-заявок без central-admin данных. |
| D-016 | открыто | Нужен формальный фоновой процесс истечения purchase reservations; текущая web API имеет safe cleanup endpoint и проверку при подтверждении, но не mobile scheduler. |
| D-017 | открыто | Утвердить правила offline queue для каждой команды, срок хранения pending command и UX ручного разбора конфликтов. |
| D-018 | открыто | Утвердить min OS, модели телефонов/планшетов, доступность камеры, iOS signing и Android signing вне Git. |
| D-019 | открыто | Утвердить, нужен ли в mobile экспорт XLSX или история остаётся с web-only экспортом. |
| D-020 | принято | До согласования архитектуры не создавать рабочие экраны, native build files, migrations, store files или backend changes. |

## Вопросы перед стартом реализации

1. Разрешается ли использовать current production base URL только через secure
   environment configuration, а для dev/stage подготовить отдельные URL?
2. Будет ли backend опубликован с OpenAPI/versioned contract до mobile этапа 1?
3. Какой точный срок жизни mobile token и что происходит при logout на другом
   устройстве?
4. Должен ли mobile поддерживать заявки/партнёрства организаций, или только
   четыре товарных кабинета и покупательский flow?
5. Какой offline scope приемлем: только read cache или очередь отдельных
   idempotent commands?
6. Какой minimum OS и список устройств является обязательным для пилота?
7. Нужны ли push notifications, или mobile начинает с pull/refresh и SMS OTP?
8. Нужно ли отправлять crash/analytics telemetry; если да, какие поля строго
   запрещены и где будет хранение?
9. Кто выполняет ручную проверку камерой, печатью и локализацией TK?
10. Какие критерии приёмки разрешают перейти к store signing и публикации?

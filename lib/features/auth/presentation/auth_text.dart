import 'package:flutter/widgets.dart';

import '../../../core/errors/api_error.dart';
import '../domain/auth_models.dart';
import '../../qr/domain/qr_errors.dart';
import '../../qr/domain/qr_token.dart';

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
      'profilePersonalData': {'ru': 'Личные данные', 'tk': 'Şahsy maglumatlar', 'en': 'Personal data'},
      'contactInfo': {'ru': 'Контактная информация', 'tk': 'Habarlaşmak maglumatlary', 'en': 'Contact information'},
      'address': {'ru': 'Адрес', 'tk': 'Salgysy', 'en': 'Address'},
      'country': {'ru': 'Страна', 'tk': 'Ýurt', 'en': 'Country'},
      'city': {'ru': 'Город / населённый пункт', 'tk': 'Şäher / ilatly ýer', 'en': 'City / locality'},
      'camera': {'ru': 'Камера', 'tk': 'Kamera', 'en': 'Camera'},
      'gallery': {'ru': 'Галерея', 'tk': 'Galereýa', 'en': 'Gallery'},
      'changeAvatar': {'ru': 'Изменить фото', 'tk': 'Suraty üýtget', 'en': 'Change photo'},
      'removeAvatar': {'ru': 'Удалить фото', 'tk': 'Suraty aýyr', 'en': 'Remove photo'},
      'notSpecified': {'ru': 'Не указано', 'tk': 'Görkezilmedi', 'en': 'Not specified'},
      'emailPending': {'ru': 'Ожидает подтверждения', 'tk': 'Tassyklama garaşýar', 'en': 'Awaiting confirmation'},
      'verifyEmail': {'ru': 'Отправить письмо подтверждения', 'tk': 'Tassyklama hatyny iber', 'en': 'Send confirmation email'},
      'security': {'ru': 'Безопасность аккаунта', 'tk': 'Hasap howpsuzlygy', 'en': 'Account security'},
      'phoneVerified': {'ru': 'Телефон подтверждён', 'tk': 'Telefon tassyklandy', 'en': 'Phone verified'},
      'firstName': {'ru': 'Имя', 'tk': 'Ady', 'en': 'First name'},
      'lastName': {'ru': 'Фамилия', 'tk': 'Familiýasy', 'en': 'Last name'},
      'email': {'ru': 'Электронная почта', 'tk': 'Elektron poçta', 'en': 'Email address'},
      'mobileAdminBlocked': {'ru': 'Вход Администратора доступен только в веб-версии TMDealer', 'tk': 'Administrator girişi diňe TMDealer web wersiýasynda elýeterlidir', 'en': 'Administrator access is available only in the TMDealer web version'},
      'confirm': {'ru': 'Подтвердить', 'tk': 'Tassykla', 'en': 'Confirm'},
      'logout': {'ru': 'Выйти', 'tk': 'Çyk', 'en': 'Log out'},
      'retry': {'ru': 'Повторить', 'tk': 'Gaýtadan synanyş', 'en': 'Retry'},
      'empty': {'ru': 'Данных пока нет', 'tk': 'Maglumat ýok', 'en': 'No data yet'},
      'overview': {'ru': 'Обзор', 'tk': 'Syn', 'en': 'Overview'},
      'products': {'ru': 'Мои товары', 'tk': 'Harytlarym', 'en': 'My products'},
      'qr': {'ru': 'QR-коды', 'tk': 'QR kodlar', 'en': 'QR codes'},
      'warehouse': {'ru': 'Склад', 'tk': 'Ammar', 'en': 'Warehouse'},
      'received': {'ru': 'Полученные товары', 'tk': 'Alnan harytlar', 'en': 'Received goods'},
      'packaging': {'ru': 'Упаковки', 'tk': 'Gaplar', 'en': 'Packages'},
      'transfers': {'ru': 'Передачи', 'tk': 'Geçirimler', 'en': 'Transfers'},
      'sales': {'ru': 'Продажи', 'tk': 'Satyşlar', 'en': 'Sales'},
      'history': {'ru': 'История', 'tk': 'Taryh', 'en': 'History'},
      'scan': {'ru': 'Проверить QR', 'tk': 'QR barla', 'en': 'Check QR'},
      'publicQr': {'ru': 'Проверить QR без входа', 'tk': 'Girmezden QR barla', 'en': 'Verify QR without signing in'},
      'cameraPermission': {'ru': 'Разрешите доступ к камере в настройках Android и нажмите «Повторить».', 'tk': 'Android sazlamalarynda kamera rugsadyny beriň we «Gaýtadan synanyş» düwmesine basyň.', 'en': 'Allow camera access in Android settings, then tap Retry.'},
      'cameraUnavailable': {'ru': 'Камера недоступна. Проверьте разрешение и попробуйте ещё раз.', 'tk': 'Kamera elýeterli däl. Rugsady barlap, täzeden synanyşyň.', 'en': 'The camera is unavailable. Check permission and try again.'},
      'imageUnreadable': {'ru': 'Не удалось прочитать выбранное изображение.', 'tk': 'Saýlanan suraty okap bolmady.', 'en': 'The selected image could not be read.'},
      'qrNoCode': {'ru': 'На изображении QR-код не найден.', 'tk': 'Suratda QR kod tapylmady.', 'en': 'No QR code was found in the image.'},
      'loading': {'ru': 'Загрузка…', 'tk': 'Ýüklenýär…', 'en': 'Loading…'},
      'refresh': {'ru': 'Обновить', 'tk': 'Täzelemek', 'en': 'Refresh'},
      'search': {'ru': 'Поиск', 'tk': 'Gözleg', 'en': 'Search'},
      'filter': {'ru': 'Фильтр', 'tk': 'Süzgüç', 'en': 'Filter'},
      'all': {'ru': 'Все', 'tk': 'Hemmesi', 'en': 'All'},
      'create': {'ru': 'Создать', 'tk': 'Döret', 'en': 'Create'},
      'edit': {'ru': 'Изменить', 'tk': 'Üýtget', 'en': 'Edit'},
      'view': {'ru': 'Просмотр', 'tk': 'Görmek', 'en': 'View'},
      'close': {'ru': 'Закрыть', 'tk': 'Ýap', 'en': 'Close'},
      'save': {'ru': 'Сохранить', 'tk': 'Ýatda sakla', 'en': 'Save'},
      'cancel': {'ru': 'Отмена', 'tk': 'Ýatyr', 'en': 'Cancel'},
      'details': {'ru': 'Подробности', 'tk': 'Jikme-jik maglumat', 'en': 'Details'},
      'productName': {'ru': 'Название товара', 'tk': 'Harydyň ady', 'en': 'Product name'},
      'displayName': {'ru': 'Имя покупателя', 'tk': 'Alyjynyň ady', 'en': 'Buyer name'},
      'productPhoto': {'ru': 'Фотография товара', 'tk': 'Harydyň suraty', 'en': 'Product photo'},
      'status': {'ru': 'Статус', 'tk': 'Ýagdaý', 'en': 'Status'},
      'type': {'ru': 'Тип', 'tk': 'Görnüş', 'en': 'Type'},
      'category': {'ru': 'Категория', 'tk': 'Kategoriýa', 'en': 'Category'},
      'subcategory': {'ru': 'Подкатегория', 'tk': 'Kiçi kategoriýa', 'en': 'Subcategory'},
      'sku': {'ru': 'Артикул', 'tk': 'SKU', 'en': 'SKU'},
      'barcode': {'ru': 'Штрихкод', 'tk': 'Ştrih-kod', 'en': 'Barcode'},
      'brand': {'ru': 'Бренд', 'tk': 'Brend', 'en': 'Brand'},
      'description': {'ru': 'Описание', 'tk': 'Beýan', 'en': 'Description'},
      'dateTime': {'ru': 'Дата и время', 'tk': 'Sene we wagt', 'en': 'Date and time'},
      'nameRu': {'ru': 'Название (русский)', 'tk': 'Ady (rusça)', 'en': 'Name (Russian)'},
      'nameTk': {'ru': 'Название (туркменский)', 'tk': 'Ady (türkmençe)', 'en': 'Name (Turkmen)'},
      'descriptionRu': {'ru': 'Описание (русский)', 'tk': 'Beýan (rusça)', 'en': 'Description (Russian)'},
      'descriptionTk': {'ru': 'Описание (туркменский)', 'tk': 'Beýan (türkmençe)', 'en': 'Description (Turkmen)'},
      'unit': {'ru': 'Единица', 'tk': 'Ölçeg birligi', 'en': 'Unit'},
      'quantity': {'ru': 'Количество', 'tk': 'Mukdar', 'en': 'Quantity'},
      'total': {'ru': 'Всего', 'tk': 'Jemi', 'en': 'Total'},
      'free': {'ru': 'Свободно', 'tk': 'Boş', 'en': 'Free'},
      'packed': {'ru': 'В упаковках', 'tk': 'Gaplanan', 'en': 'Packed'},
      'reserved': {'ru': 'Резерв', 'tk': 'Ätiýaç', 'en': 'Reserved'},
      'locked': {'ru': 'Заблокирован', 'tk': 'Gulplandy', 'en': 'Locked'},
      'available': {'ru': 'Доступен', 'tk': 'Elýeterli', 'en': 'Available'},
      'qrRequests': {'ru': 'Заявки на QR', 'tk': 'QR arzalary', 'en': 'QR requests'},
      'requestQr': {'ru': 'Запросить QR', 'tk': 'QR soramak', 'en': 'Request QR'},
      'requested': {'ru': 'Запрошено', 'tk': 'Soraldy', 'en': 'Requested'},
      'issued': {'ru': 'Выпущено', 'tk': 'Çykaryldy', 'en': 'Issued'},
      'note': {'ru': 'Комментарий', 'tk': 'Bellik', 'en': 'Note'},
      'loadFile': {'ru': 'Загрузить QR из файла', 'tk': 'QR faýldan ýükle', 'en': 'Load QR from file'},
      'lookup': {'ru': 'Проверить QR', 'tk': 'QR barla', 'en': 'Check QR'},
      'unknownQr': {'ru': 'QR-код не зарегистрирован.', 'tk': 'QR kod hasaba alynmandyr.', 'en': 'QR code is not registered.'},
      'qrEmpty': {'ru': 'QR-код пустой.', 'tk': 'QR kod boş.', 'en': 'The QR code is empty.'},
      'qrInvalidFormat': {'ru': 'Неверный формат QR-кода.', 'tk': 'QR kodyň görnüşi nädogry.', 'en': 'The QR code format is invalid.'},
      'qrWrongSite': {'ru': 'QR-код принадлежит другому сайту.', 'tk': 'QR kod başga saýta degişlidir.', 'en': 'The QR code belongs to another site.'},
      'qrNotFound': {'ru': 'QR-код не зарегистрирован в TMDealer.', 'tk': 'QR kod TMDealer-de hasaba alynmandyr.', 'en': 'The QR code is not registered in TMDealer.'},
      'newPackaging': {'ru': 'Новая упаковка', 'tk': 'Täze gap', 'en': 'New package'},
      'capacity': {'ru': 'Вместимость', 'tk': 'Sygyjylyk', 'en': 'Capacity'},
      'sentPackages': {'ru': 'Переданные упаковки', 'tk': 'Geçirilen gaplar', 'en': 'Sent packages'},
      'packagingType': {'ru': 'Тип упаковки', 'tk': 'Gapyň görnüşi', 'en': 'Package type'},
      'open': {'ru': 'Вскрыть', 'tk': 'Aç', 'en': 'Open'},
      'aggregate': {'ru': 'Объединить', 'tk': 'Birleşdir', 'en': 'Combine'},
      'split': {'ru': 'Разделить', 'tk': 'Böl', 'en': 'Split'},
      'repack': {'ru': 'Переупаковать', 'tk': 'Gaýtadan gapla', 'en': 'Repack'},
      'contents': {'ru': 'Содержимое', 'tk': 'Mazmuny', 'en': 'Contents'},
      'newTransfer': {'ru': 'Новая передача', 'tk': 'Täze geçirim', 'en': 'New transfer'},
      'source': {'ru': 'Отправитель', 'tk': 'Iberiji', 'en': 'Sender'},
      'target': {'ru': 'Получатель', 'tk': 'Alyjy', 'en': 'Recipient'},
      'automaticAccepted': {'ru': 'Принято автоматически', 'tk': 'Awtomatiki kabul edildi', 'en': 'Automatically accepted'},
      'send': {'ru': 'Передать', 'tk': 'Geçir', 'en': 'Send'},
      'salesHistory': {'ru': 'Продажи', 'tk': 'Satyşlar', 'en': 'Sales'},
      'anonymous': {'ru': 'Анонимная продажа', 'tk': 'Anonim satuw', 'en': 'Anonymous sale'},
      'registered': {'ru': 'Продажа зарегистрированному покупателю', 'tk': 'Hasaba alnan alyja satuw', 'en': 'Registered buyer sale'},
      'personalData': {'ru': 'Продажа с данными покупателя', 'tk': 'Alyjynyň maglumatlary bilen satuw', 'en': 'Sale with buyer data'},
      'sell': {'ru': 'Продать', 'tk': 'Sat', 'en': 'Sell'},
      'confirmPurchase': {'ru': 'Это моя покупка', 'tk': 'Bu meniň satyn alşym', 'en': 'This is my purchase'},
      'pendingConfirmation': {'ru': 'Ожидает подтверждения', 'tk': 'Tassyklama garaşýar', 'en': 'Awaiting confirmation'},
      'sold': {'ru': 'Продано', 'tk': 'Satylan', 'en': 'Sold'},
      'unavailable': {'ru': 'Недоступно', 'tk': 'Elýeterli däl', 'en': 'Unavailable'},
      'from': {'ru': 'С даты', 'tk': 'Başlangyç', 'en': 'From'},
      'to': {'ru': 'По дату', 'tk': 'Soňky sene', 'en': 'To'},
      'operation': {'ru': 'Операция', 'tk': 'Amal', 'en': 'Operation'},
      'reset': {'ru': 'Сбросить', 'tk': 'Arassala', 'en': 'Reset'},
      'organizations': {'ru': 'Организации', 'tk': 'Guramalar', 'en': 'Organizations'},
      'organizationRole': {'ru': 'Роль в организации', 'tk': 'Guramadaky rol', 'en': 'Organization role'},
      'roleManufacturer': {'ru': 'Производитель', 'tk': 'Öndüriji', 'en': 'Manufacturer'},
      'roleDealer': {'ru': 'Дилер', 'tk': 'Diler', 'en': 'Dealer'},
      'roleRetailer': {'ru': 'Розничный продавец', 'tk': 'Bölek satyjy', 'en': 'Retailer'},
      'roleBuyer': {'ru': 'Покупатель', 'tk': 'Alyjy', 'en': 'Buyer'},
      'operation_transfer': {'ru': 'Передача', 'tk': 'Geçirim', 'en': 'Transfer'},
      'operation_legacy': {'ru': 'Архивное движение', 'tk': 'Arhiw hereketi', 'en': 'Archived movement'},
      'operation_sale': {'ru': 'Продажа', 'tk': 'Satuw', 'en': 'Sale'},
      'operation_reserve': {'ru': 'Резерв продажи', 'tk': 'Satuw rezerwi', 'en': 'Sale reservation'},
      'operation_package_transfer': {'ru': 'Передача упаковки', 'tk': 'Gap geçirmesi', 'en': 'Package transfer'},
      'operation_create': {'ru': 'Создание упаковки', 'tk': 'Gap döretmek', 'en': 'Package creation'},
      'operation_open': {'ru': 'Вскрытие упаковки', 'tk': 'Gap açmak', 'en': 'Package opening'},
      'operation_aggregate': {'ru': 'Объединение упаковок', 'tk': 'Gaplary birleşdirmek', 'en': 'Package aggregation'},
      'operation_split': {'ru': 'Разделение упаковки', 'tk': 'Gaby bölmek', 'en': 'Package split'},
      'operation_repack': {'ru': 'Переупаковка', 'tk': 'Gaýtadan gaplamak', 'en': 'Repackaging'},
      'operation_issue': {'ru': 'Выпуск QR', 'tk': 'QR çykarmak', 'en': 'QR issuance'},
      'operation_receive': {'ru': 'Получение товара', 'tk': 'Harydy kabul etmek', 'en': 'Goods received'},
      'operation_return': {'ru': 'Возврат', 'tk': 'Gaýtaryş', 'en': 'Return'},
      'operation_confirm_purchase': {'ru': 'Подтверждение покупки', 'tk': 'Satyn alşy tassyklamak', 'en': 'Purchase confirmation'},
      'operation_unknown': {'ru': 'Операция', 'tk': 'Amal', 'en': 'Operation'},
      'status_completed': {'ru': 'Выполнено', 'tk': 'Ýerine ýetirildi', 'en': 'Completed'},
      'status_pending': {'ru': 'Ожидает подтверждения', 'tk': 'Tassyklama garaşýar', 'en': 'Awaiting confirmation'},
      'status_cancelled': {'ru': 'Отменено', 'tk': 'Ýatyryldy', 'en': 'Cancelled'},
      'status_rejected': {'ru': 'Отклонено', 'tk': 'Ret edildi', 'en': 'Rejected'},
      'status_unknown': {'ru': 'Не определён', 'tk': 'Näbelli', 'en': 'Unknown'},
    };
    return values[key]?[language] ?? values[key]?['en'] ?? key;
  }

  static String operation(BuildContext context, String key) => value(context, 'operation_$key');

  static String historyOperation(BuildContext context, String raw) => operation(context, switch (raw) {
    'sale' => 'sale',
    'reserve' => 'reserve',
    'transfer' => 'transfer',
    'package_transfer' => 'package_transfer',
    'receive' => 'receive',
    'open' => 'open',
    'aggregate' => 'aggregate',
    'repack' => 'repack',
    'split' => 'split',
    'return' => 'return',
    'confirm_purchase' => 'confirm_purchase',
    'create' => 'create',
    'issue' => 'issue',
    _ => 'unknown',
  });

  static String historyStatus(BuildContext context, String raw) => value(context, switch (raw) {
    'completed' => 'status_completed',
    'pending' => 'status_pending',
    'cancelled' => 'status_cancelled',
    'rejected' => 'status_rejected',
    _ => 'status_unknown',
  });

  static String error(BuildContext context, Object error) {
    final language = Localizations.localeOf(context).languageCode;
    if (error is QrInputException) {
      return value(context, switch (error.code) {
        QrInputError.cameraPermission => 'cameraPermission',
        QrInputError.cameraUnavailable => 'cameraUnavailable',
        QrInputError.imageUnreadable => 'imageUnreadable',
        QrInputError.noCode => 'qrNoCode',
      });
    }
    if (error is QrTokenException) {
      return value(context, switch (error.code) {
        QrTokenError.empty => 'qrEmpty',
        QrTokenError.invalidFormat => 'qrInvalidFormat',
        QrTokenError.wrongSite => 'qrWrongSite',
      });
    }
    if (error is MobileAdminAccessException) return value(context, 'mobileAdminBlocked');
    if (error is ApiError && error.statusCode == 404 &&
        (error.endpoint?.contains('/qr/lookup/') == true || error.endpoint?.contains('/sales/scan/') == true)) {
      return value(context, 'qrNotFound');
    }
    final kind = error is ApiError ? error.kind : ApiErrorKind.unknown;
    const messages = <ApiErrorKind, Map<String, String>>{
      ApiErrorKind.network: {'ru': 'Нет соединения с интернетом.', 'tk': 'Internet birikmesi ýok.', 'en': 'No internet connection.'},
      ApiErrorKind.timeout: {'ru': 'Сервер не ответил вовремя.', 'tk': 'Serwer wagtynda jogap bermedi.', 'en': 'The server did not respond in time.'},
      ApiErrorKind.validation: {'ru': 'Проверьте введённые данные.', 'tk': 'Girizilen maglumatlary barlaň.', 'en': 'Check the entered data.'},
      ApiErrorKind.forbidden: {'ru': 'Недостаточно прав для этого действия.', 'tk': 'Bu hereket üçin hukuk ýok.', 'en': 'You do not have permission for this action.'},
      ApiErrorKind.notFound: {'ru': 'Данные не найдены.', 'tk': 'Maglumat tapylmady.', 'en': 'Data was not found.'},
      ApiErrorKind.conflict: {'ru': 'Операция конфликтует с текущим состоянием.', 'tk': 'Amal häzirki ýagdaý bilen gapma-garşy.', 'en': 'The operation conflicts with the current state.'},
      ApiErrorKind.rateLimited: {'ru': 'Слишком много запросов. Попробуйте позже.', 'tk': 'Artykmaç isleg. Soňrak synanyşyň.', 'en': 'Too many requests. Try again later.'},
      ApiErrorKind.unauthorized: {'ru': 'Сессия недействительна. Войдите снова.', 'tk': 'Sessiýa nädogry. Täzeden giriň.', 'en': 'The session is invalid. Sign in again.'},
      ApiErrorKind.unavailable: {'ru': 'Сервис временно недоступен.', 'tk': 'Hyzmat wagtlaýyn elýeter däl.', 'en': 'The service is temporarily unavailable.'},
      ApiErrorKind.unknown: {'ru': 'Не удалось выполнить запрос.', 'tk': 'Isleg ýerine ýetirilmedi.', 'en': 'The request could not be completed.'},
    };
    final localized = messages[kind] ?? messages[ApiErrorKind.unknown]!;
    return localized[language] ?? localized['en']!;
  }
}

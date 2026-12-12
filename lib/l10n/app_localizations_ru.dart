// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appName => 'Filmbuster';

  @override
  String get modeDemo => 'Demo';

  @override
  String get modeCinema => 'Cinema';

  @override
  String get modeDemoSwitching => 'Demo, переключение';

  @override
  String get modeCinemaSwitching => 'Cinema, переключение';

  @override
  String get modeCinemaNotConnected => 'Cinema, сервер не подключён';

  @override
  String get modeDemoSelectedHint => 'Открытые фильмы, работающие офлайн';

  @override
  String get modeDemoSwitchHint =>
      'Переключает в офлайн-режим Demo и возвращает на Главную';

  @override
  String get modeCinemaSwitchHint =>
      'Подключается к вашему серверу. Возвращает на Главную';

  @override
  String get modeCinemaNotConnectedHint => 'Открывает настройки сервера';

  @override
  String modeCinemaConnectedHint(String host) {
    return 'Подключено к $host';
  }

  @override
  String get modeCinemaConnectedNoHostHint => 'Подключено к вашему серверу';

  @override
  String get tabHome => 'Главная';

  @override
  String get tabSearch => 'Поиск';

  @override
  String get navAbout => 'О приложении';

  @override
  String get actionRetry => 'Повторить';

  @override
  String get actionTryAgain => 'Попробовать снова';

  @override
  String get actionCancel => 'Отмена';

  @override
  String get actionBack => 'Назад';

  @override
  String get actionClose => 'Закрыть';

  @override
  String get actionGotIt => 'Понятно';

  @override
  String get actionPlay => 'Смотреть';

  @override
  String get actionRemove => 'Удалить';

  @override
  String get bannerReconnecting => 'Переподключение к серверу…';

  @override
  String get bannerOffline =>
      'Нет подключения. Показаны ранее загруженные данные.';

  @override
  String get bannerServerSettings => 'Настройки сервера';

  @override
  String get bannerBackOnline => 'Соединение восстановлено';

  @override
  String get consentTitle => 'Перед входом в Cinema';

  @override
  String get consentWhatTitle => 'Что делает Cinema';

  @override
  String get consentWhatBody =>
      'Cinema подключает Filmbuster к серверу, который вы запускаете сами. Сведения о фильмах и площадки просмотра приходят из TMDB через ваш сервер. Фильмы воспроизводятся из источников вашего сервера: открытые фильмы, фильмы из общественного достояния и ваша личная медиатека.';

  @override
  String get consentYouDecideTitle => 'Что смотреть, решаете вы';

  @override
  String get consentYouDecideBody =>
      'Воспроизводите со своего сервера и из личной медиатеки только материалы, к которым у вас есть право доступа. Просмотр материалов без такого права может быть незаконным там, где вы живёте.';

  @override
  String get consentNoContentTitle => 'Filmbuster не предоставляет контент';

  @override
  String get consentNoContentBody =>
      'Приложение не ищет копии фильмов или сторонние потоки и не размещает медиафайлы. Оно воспроизводит только то, что предоставляет ваш сервер.';

  @override
  String get consentServerSeesTitle => 'Что видит сервер';

  @override
  String get consentServerSeesBody =>
      'Ваш сервер видит, что вы просматриваете и воспроизводите, а также сетевой адрес этого устройства. TMDB получает запросы вашего сервера о фильмах и площадках просмотра. Постеры и фотографии загружаются прямо с серверов изображений TMDB, поэтому TMDB тоже видит сетевой адрес этого устройства. Открытые фильмы идут напрямую с видеосервера Blender Foundation, он видит сетевой адрес устройства. Приложение ничего не отправляет разработчику.';

  @override
  String get consentGoingBackTitle => 'Как вернуться';

  @override
  String get consentGoingBackBody =>
      'Вернуться в Demo можно в любой момент переключателем Demo / Cinema рядом с логотипом. Прогресс в Demo сохранится.';

  @override
  String get consentStayInDemo => 'Остаться в Demo';

  @override
  String get consentContinue => 'Понимаю, продолжить';

  @override
  String get selfHostTitle => 'Cinema работает на вашем сервере';

  @override
  String get selfHostStep1 =>
      '1. Запустите сервер Filmbuster на домашнем компьютере.';

  @override
  String get selfHostStep2 =>
      '2. Откройте страницу Filmbuster, которую отдаёт ваш сервер.';

  @override
  String get selfHostStep3 => '3. Выберите там режим Cinema.';

  @override
  String get selfHostGuideLink => 'Открыть руководство по установке';

  @override
  String get selfHostAppsLink => 'Скачать приложения для Android и macOS';

  @override
  String get connectTitle => 'Подключите сервер';

  @override
  String get connectSameOriginBody =>
      'Подключение к серверу Filmbuster, с которого открыта эта страница.';

  @override
  String get connectEnterAddressBody =>
      'Введите адрес вашего сервера Filmbuster. Он должен быть доступен с этого устройства.';

  @override
  String get connectServerAddressLabel => 'Адрес сервера';

  @override
  String get connectServerAddressHint => 'https://media.home.arpa';

  @override
  String get connectServerAddressHelper =>
      'Используйте https. Обычный http работает только для адресов в домашней сети.';

  @override
  String get connectAction => 'Подключить';

  @override
  String get connectBackToDemo => 'Вернуться в Demo';

  @override
  String get connectGuideLink => 'Как настроить сервер';

  @override
  String get connectStepReaching => 'Подключение к серверу';

  @override
  String get connectStepCapabilities => 'Проверка возможностей';

  @override
  String connectAnnounceConnected(String host) {
    return 'Подключено к $host';
  }

  @override
  String get probeUnreachableTitle => 'Не удаётся связаться с сервером';

  @override
  String get probeUnreachableBody =>
      'Проверьте адрес и убедитесь, что сервер запущен. На телефоне проверьте, что вы в той же сети или подключены к VPN.';

  @override
  String get probeTlsTitle => 'Сертификат сервера не доверен';

  @override
  String get probeTlsBody =>
      'Соединение остановлено ради безопасности. Установите действительный сертификат на сервер или добавьте его в доверенные на устройстве.';

  @override
  String get probeLocalNetworkTitle => 'Нет доступа к локальной сети';

  @override
  String get probeLocalNetworkBody =>
      'Разрешите Filmbuster доступ к локальной сети в Настройках › Конфиденциальность и безопасность и попробуйте снова.';

  @override
  String get probePlainHttpTitle => 'Устройство блокирует обычный http';

  @override
  String get probePlainHttpBody => 'Используйте https для этого сервера.';

  @override
  String get probeWrongServiceTitle => 'Это не сервер Filmbuster';

  @override
  String get probeWrongServiceBody =>
      'По этому адресу ответил другой сервис. Проверьте порт и путь.';

  @override
  String get probeVersionTooOldTitle => 'Сервер нужно обновить';

  @override
  String probeVersionTooOldBody(String version) {
    return 'Приложению требуется сервер версии 1.2 или новее. Ваш сервер сообщает $version.';
  }

  @override
  String get probeOlderVersionFallback => 'более старую версию';

  @override
  String get probeRefusedDeviceTitle => 'Сервер отклонил это устройство';

  @override
  String get probeRefusedDeviceBody =>
      'Сервер принимает подключения только из своей сети. Подключитесь через домашнюю сеть или VPN.';

  @override
  String get probeOfflineTitle => 'Нет подключения к сети';

  @override
  String get probeOfflineBody =>
      'Подключите устройство к сети и попробуйте снова.';

  @override
  String get aboutTitle => 'О приложении';

  @override
  String get aboutServerTitle => 'Сервер';

  @override
  String get aboutServerNoAddress => 'Адрес сервера не задан.';

  @override
  String get aboutServerConnected => 'Подключено';

  @override
  String aboutServerConnectedWithFeatures(String features) {
    return 'Подключено · $features';
  }

  @override
  String get aboutServerNotConnected => 'Не подключено';

  @override
  String get aboutServerChange => 'Сменить сервер';

  @override
  String get aboutServerSwitchToDemo => 'Перейти в Demo';

  @override
  String get homeContinueWatching => 'Продолжить просмотр';

  @override
  String detailResumeFrom(String time) {
    return 'Продолжить с $time';
  }

  @override
  String detailResumeSemantic(String title, String time) {
    return 'Продолжить «$title» с $time';
  }

  @override
  String get detailStartOver => 'Сначала';

  @override
  String detailStartOverSemantic(String title) {
    return 'Начать «$title» сначала';
  }

  @override
  String get detailOtherSources => 'Другие источники';

  @override
  String get detailChooseSourceTitle => 'Выберите источник';

  @override
  String get detailConvertedForDevice => 'Адаптируется для устройства';

  @override
  String get detailWhereToWatchTitle => 'Где посмотреть';

  @override
  String detailRegionButton(String region) {
    return 'Регион: $region';
  }

  @override
  String get detailChooseRegionTitle => 'Выберите регион';

  @override
  String get detailFilterRegionsHint => 'Поиск региона';

  @override
  String get detailProviderStream => 'Подписка';

  @override
  String get detailProviderFree => 'Бесплатно';

  @override
  String get detailProviderAds => 'С рекламой';

  @override
  String get detailProviderRent => 'Аренда';

  @override
  String get detailProviderBuy => 'Покупка';

  @override
  String get detailSeeAllOnTmdb => 'Все варианты на TMDB';

  @override
  String get detailJustWatchAttribution =>
      'Данные о доступности предоставлены JustWatch';

  @override
  String detailNotAvailableInRegion(String region) {
    return 'Недоступно для просмотра в регионе $region.';
  }

  @override
  String get detailChangeRegion => 'Сменить регион';

  @override
  String get detailWatchProvidersError =>
      'Не удалось загрузить площадки просмотра.';

  @override
  String get detailWatchTrailer => 'Смотреть трейлер';

  @override
  String get playerQualityTitle => 'Качество';

  @override
  String get playerQualityAuto => 'Авто';

  @override
  String get playerQuality1080p => '1080p (8 Мбит/с)';

  @override
  String get playerQuality720p => '720p (4 Мбит/с)';

  @override
  String get playerQuality480p => '480p (1,5 Мбит/с)';

  @override
  String get playerAudioTitle => 'Аудио';

  @override
  String get playerSubtitlesTitle => 'Субтитры';

  @override
  String get playerSubtitlesOff => 'Выкл.';

  @override
  String get playerVrLabel => 'VR';

  @override
  String get playerPipLabel => 'Картинка в картинке';

  @override
  String get playerFullscreenLabel => 'На весь экран';

  @override
  String get playerExitFullscreenLabel => 'Выйти из полноэкранного режима';

  @override
  String get playerWaitingFileReady => 'Подготовка файла…';

  @override
  String get playerWaitingNetwork => 'Ожидание сети…';

  @override
  String get playerReconnecting => 'Переподключение…';

  @override
  String get playerErrorTitle => 'Ошибка воспроизведения';
}

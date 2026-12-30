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
  String get selfHostAppsLink => 'Собрать приложения для Android и macOS';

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
  String get serverAddressEmpty => 'Введите адрес сервера.';

  @override
  String get serverAddressMalformed =>
      'Это не похоже на веб-адрес. Пример: https://media.home.arpa';

  @override
  String get serverAddressPublicHttp =>
      'Для серверов вне домашней сети нужен https.';

  @override
  String get serverAddressQuery => 'Уберите всё после ? или #.';

  @override
  String get serverFeatureOpenMovies => 'Открытые фильмы';

  @override
  String get serverFeaturePublicDomain => 'Общественное достояние';

  @override
  String get serverFeatureLibrary => 'Медиатека';

  @override
  String get serverFeatureCatalogue => 'Каталог TMDB';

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

  @override
  String get modeGroupLabel => 'Режим приложения';

  @override
  String get commonLoading => 'Загрузка';

  @override
  String get commonNoPoster => 'Нет постера';

  @override
  String get commonGoBack => 'Вернуться';

  @override
  String metaMinutes(int minutes) {
    return '$minutes мин';
  }

  @override
  String get carouselPosition => 'Фильм на витрине';

  @override
  String carouselSlide(int index, int count) {
    return '$index из $count';
  }

  @override
  String get carouselPause => 'Остановить витрину';

  @override
  String get carouselResume => 'Запустить витрину';

  @override
  String get carouselPrevious => 'Предыдущий фильм';

  @override
  String get carouselNext => 'Следующий фильм';

  @override
  String carouselOpenFilm(String title) {
    return 'Открыть «$title»';
  }

  @override
  String carouselShowFilm(String title) {
    return 'Показать «$title»';
  }

  @override
  String get homeFilmDetails => 'Подробнее';

  @override
  String get homeNext => 'Далее';

  @override
  String fileSizeMegabytes(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return '$countString МБ';
  }

  @override
  String fileSizeGigabytes(double count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String countString = countNumberFormat.format(count);

    return '$countString ГБ';
  }

  @override
  String get homeRefresh => 'Обновить каталог';

  @override
  String get homeOpenMovies => 'Открытые фильмы';

  @override
  String get homePopular => 'Популярное';

  @override
  String get homeTopRated => 'Высокий рейтинг';

  @override
  String get homeTrending => 'В тренде сегодня';

  @override
  String get homeEmptyTitle => 'Пока показывать нечего';

  @override
  String get homeEmptyBody => 'Каталог пришёл пустым. Попробуйте чуть позже.';

  @override
  String get searchTitle => 'Поиск';

  @override
  String get searchHint => 'Название фильма';

  @override
  String get searchSubmit => 'Найти';

  @override
  String get searchClear => 'Очистить';

  @override
  String get searchReset => 'Очистить поиск';

  @override
  String get searchUnavailable => 'Поиск недоступен';

  @override
  String get searchEmptyBody => 'Введите название фильма';

  @override
  String get searchNoResultsTitle => 'Ничего не найдено';

  @override
  String get searchNoResultsBody => 'Проверьте название или введите другое.';

  @override
  String searchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Найдено $count фильма',
      many: 'Найдено $count фильмов',
      few: 'Найдено $count фильма',
      one: 'Найден $count фильм',
    );
    return '$_temp0';
  }

  @override
  String get searchNeedsServerTitle => 'Подключите сервер, чтобы искать';

  @override
  String get searchNeedsServerBody =>
      'Адрес сервера Filmbuster можно ввести на Главной.';

  @override
  String get detailNoOverview => 'Описания нет.';

  @override
  String get detailCrewTitle => 'Команда фильма';

  @override
  String get detailCastAndCrewTitle => 'Актёры и команда';

  @override
  String get detailSimilarTitle => 'Похожие фильмы';

  @override
  String get detailSourcesUnavailable => 'Источники недоступны.';

  @override
  String get detailNoSources => 'Для этого фильма пока нет источников.';

  @override
  String get detailRetrySources => 'Загрузить источники снова';

  @override
  String detailLicenseLink(String name) {
    return 'Лицензия: $name';
  }

  @override
  String detailSourceLink(String name) {
    return 'Источник: $name';
  }

  @override
  String get attributionModified => 'Постер и кадр обрезаны и масштабированы.';

  @override
  String get personFilmography => 'Фильмография';

  @override
  String get personNoFilms => 'Фильмы не указаны.';

  @override
  String get playerPlay => 'Воспроизвести';

  @override
  String get playerPause => 'Пауза';

  @override
  String get playerSeek => 'Перемотка';

  @override
  String playerSkipBack(int seconds) {
    return 'Назад на $seconds секунд';
  }

  @override
  String playerSkipForward(int seconds) {
    return 'Вперёд на $seconds секунд';
  }

  @override
  String playerElapsed(String position, String duration) {
    return '$position из $duration';
  }

  @override
  String get playerShowControls => 'Показать управление';

  @override
  String playerQualityButton(String quality) {
    return 'Качество: $quality';
  }

  @override
  String playerTrackNumber(int number) {
    return 'Дорожка $number';
  }

  @override
  String playerTrackLanguage(String language) {
    return 'Язык: $language';
  }

  @override
  String get playerLoading => 'Загрузка фильма';

  @override
  String get playerBuffering => 'Буферизация…';

  @override
  String get playerErrorNoSource =>
      'Для этого фильма нет подходящего источника.';

  @override
  String get playerErrorNoUrl => 'Сервер не вернул адрес для этого источника.';

  @override
  String get playerErrorNeverStarted =>
      'Источник не запустился. Попробуйте другой.';

  @override
  String get playerErrorSourceStalled =>
      'Источник перестал отвечать. Попробуйте другой.';

  @override
  String get playerErrorStalled =>
      'Плеер перестал отвечать. Подключаемся снова.';

  @override
  String playerErrorQualitySwitch(String quality) {
    return 'Смена не удалась. Сохранено $quality';
  }

  @override
  String get playerErrorLoad => 'Не удалось загрузить фильм';

  @override
  String get vrChooseEnvironment => 'Выберите обстановку';

  @override
  String get vrBlackScreen => 'Чёрный экран';

  @override
  String get vrSpatial => 'Пространство';

  @override
  String get vrEnter => 'Войти в VR';

  @override
  String get vrDimming => 'Затемнение фона';

  @override
  String get vrBright => 'Светло';

  @override
  String get vrDark => 'Темно';

  @override
  String get vrRecenter => 'Центр';

  @override
  String vrDimmingLevel(int percent) {
    return 'Затемнение: $percent%';
  }

  @override
  String get vrHoldToExit => 'Удерживайте для выхода…';

  @override
  String get vrCameraPermission =>
      'Нужен доступ к камере. Нажмите, чтобы открыть настройки.';

  @override
  String get aboutDataSourceTitle => 'Источник данных';

  @override
  String get aboutTmdbLink => 'Сайт The Movie Database';

  @override
  String get aboutOpenMoviesTitle => 'Открытые фильмы';

  @override
  String get aboutOpenMoviesBody =>
      'Фильмы Blender Foundation воспроизводятся из открытых публикаций. Постеры и кадры обрезаны и масштабированы.';

  @override
  String aboutDirectedBy(String name) {
    return 'Режиссёр — $name';
  }

  @override
  String get aboutSourceLink => 'Источник';

  @override
  String aboutLicenseLink(String name) {
    return 'Лицензия $name';
  }

  @override
  String get aboutLicensesTitle => 'Лицензии';

  @override
  String get aboutOpenSourceLicenses => 'Лицензии открытого ПО';

  @override
  String aboutVersion(String version, String build) {
    return 'Версия $version ($build)';
  }

  @override
  String get aboutDiagnosticsTitle => 'Диагностика';

  @override
  String get aboutDiagnosticsBody =>
      'Последние записи журнала хранятся только на этом устройстве. Скопируйте их, чтобы приложить к сообщению об ошибке.';

  @override
  String get aboutCopyLog => 'Скопировать журнал';

  @override
  String get aboutLogCopied => 'Журнал скопирован';

  @override
  String get aboutLogEmpty => 'Журнал пуст';

  @override
  String get aboutLogCopyFailed => 'Не удалось скопировать журнал';

  @override
  String get failureNetwork =>
      'Не удалось подключиться к серверу. Проверьте соединение.';

  @override
  String get failureTimeout =>
      'Сервер слишком долго не отвечает. Попробуйте снова.';

  @override
  String get failureServer => 'Ошибка сервера. Попробуйте позже.';

  @override
  String get failureForbidden => 'Сервер отказал в доступе.';

  @override
  String get failureNotFound => 'Здесь ничего не найдено.';

  @override
  String get failureMovieNotFound => 'Фильм не найден.';

  @override
  String get failurePersonNotFound => 'Человек не найден.';

  @override
  String get failureValidation =>
      'Неверный запрос. Проверьте введённые данные.';

  @override
  String get failureParsing => 'Неожиданный ответ сервера.';

  @override
  String get failureUnknown => 'Что-то пошло не так. Попробуйте снова.';

  @override
  String get genreAction => 'Боевик';

  @override
  String get genreAdventure => 'Приключения';

  @override
  String get genreAnimation => 'Анимация';

  @override
  String get genreComedy => 'Комедия';

  @override
  String get genreCrime => 'Криминал';

  @override
  String get genreDocumentary => 'Документальный';

  @override
  String get genreDrama => 'Драма';

  @override
  String get genreFamily => 'Семейный';

  @override
  String get genreFantasy => 'Фэнтези';

  @override
  String get genreHistory => 'История';

  @override
  String get genreHorror => 'Ужасы';

  @override
  String get genreMusic => 'Музыка';

  @override
  String get genreMystery => 'Детектив';

  @override
  String get genreRomance => 'Мелодрама';

  @override
  String get genreScienceFiction => 'Фантастика';

  @override
  String get genreTvMovie => 'Телефильм';

  @override
  String get genreThriller => 'Триллер';

  @override
  String get genreWar => 'Военный';

  @override
  String get genreWestern => 'Вестерн';

  @override
  String get genreShort => 'Короткометражный';

  @override
  String get jobDirector => 'Режиссёр';

  @override
  String get jobScreenplay => 'Сценарий';

  @override
  String get jobWriter => 'Сценарист';

  @override
  String get jobProducer => 'Продюсер';

  @override
  String get jobExecutiveProducer => 'Исполнительный продюсер';

  @override
  String get jobOriginalMusicComposer => 'Композитор';

  @override
  String get jobDirectorofPhotography => 'Оператор';

  @override
  String get jobEditor => 'Монтаж';

  @override
  String get jobNovel => 'Автор романа';

  @override
  String get jobStory => 'Автор сюжета';

  @override
  String get jobCharacters => 'Автор персонажей';

  @override
  String get departmentActing => 'Актёр';

  @override
  String get departmentDirecting => 'Режиссёр';

  @override
  String get departmentWriting => 'Сценарист';

  @override
  String get departmentProduction => 'Продюсер';

  @override
  String get departmentSound => 'Звук';

  @override
  String get departmentCamera => 'Оператор';

  @override
  String get departmentEditing => 'Монтаж';

  @override
  String playerSeconds(int seconds) {
    return '$seconds с';
  }

  @override
  String get vrTitle => 'VR-кинотеатр';

  @override
  String get vrGestureHint =>
      'Наклон — перемотка · Двойной тап — центр · Удержание — выход';

  @override
  String get vrBlackScreenHint =>
      'Полностью тёмный зал для максимального контраста';

  @override
  String get vrSpatialHint => 'Окружение с камеры вокруг экрана';

  @override
  String get searchRecentTitle => 'Недавние запросы';

  @override
  String get searchClearHistory => 'Очистить';

  @override
  String searchCorrectedNotice(String query) {
    return 'Показаны результаты для «$query»';
  }

  @override
  String get searchVoiceLabel => 'Голосовой поиск';

  @override
  String get searchKeyboardLabel => 'Экранная клавиатура';

  @override
  String get keyboardSpace => 'Пробел';

  @override
  String get keyboardClear => 'Очистить';

  @override
  String get keyboardBackspace => 'Удалить';

  @override
  String get voiceSearchTitle => 'Голосовой поиск';

  @override
  String get voiceSearchHint => 'Назовите фильм…';

  @override
  String get voiceSearchListening => 'Слушаю…';

  @override
  String get voiceSearchRequestingPermission => 'Запрос доступа к микрофону…';

  @override
  String get voiceSearchProcessing => 'Распознаю…';

  @override
  String get voiceSearchNoSpeech => 'Речь не распознана. Попробуйте снова.';

  @override
  String get voiceSearchPermissionDenied =>
      'Для голосового поиска нужен доступ к микрофону.';

  @override
  String get voiceSearchUnavailable =>
      'Голосовой поиск недоступен на этом устройстве. Воспользуйтесь текстовым поиском.';

  @override
  String get voiceSearchError => 'Ошибка распознавания речи. Попробуйте снова.';

  @override
  String get voiceSearchStop => 'Стоп';

  @override
  String get voiceSearchApply => 'Найти';

  @override
  String get voiceSearchPrivacyNote =>
      'Аудио обрабатывается системным сервисом распознавания речи и не сохраняется.';

  @override
  String get tabFavorites => 'Избранное';

  @override
  String get tabHistory => 'История';

  @override
  String get tabSettings => 'Настройки';

  @override
  String get favoritesTitle => 'Избранное';

  @override
  String get favoritesAdd => 'В избранное';

  @override
  String get favoritesRemove => 'Убрать из избранного';

  @override
  String get favoritesEmptyTitle => 'Пока пусто';

  @override
  String get favoritesEmptyBody =>
      'Нажмите на сердце на странице фильма, чтобы сохранить его здесь.';

  @override
  String get historyTitle => 'История просмотра';

  @override
  String get historyClear => 'Очистить историю';

  @override
  String get historyEmptyTitle => 'История пуста';

  @override
  String get historyEmptyBody =>
      'Просмотренные фильмы появятся здесь, чтобы их можно было продолжить с нужного момента.';

  @override
  String get historyRemove => 'Удалить из истории';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsLanguageTitle => 'Язык';

  @override
  String get settingsLanguageDescription => 'Выберите язык интерфейса.';

  @override
  String get settingsLanguageSystem => 'Как в системе';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageRu => 'Русский';

  @override
  String get settingsPlaybackTitle => 'Воспроизведение';

  @override
  String get settingsAutoplayShowcase => 'Автосмена фильмов на витрине';

  @override
  String get settingsReducedMotion => 'Уменьшить анимации';

  @override
  String get settingsServerTitle => 'Сервер Кинотеатра';

  @override
  String get playerStageConnecting => 'Подключение к серверу…';

  @override
  String get playerStagePreparing => 'Подготовка видеопотока…';

  @override
  String get playerStageBuffering => 'Буферизация первых кадров…';

  @override
  String get playerStageReady => 'Запуск фильма…';

  @override
  String get playerFactEyebrow => 'Знаете ли вы?';

  @override
  String get playerFactSourceKinopoisk => 'Кинопоиск';

  @override
  String get playerFactSourceImdb => 'IMDb';

  @override
  String get playerFactSourceWikipedia => 'Факты о фильме';

  @override
  String get playerFactSourceTmdb => 'О фильме';

  @override
  String get playerAirPlayLabel => 'AirPlay';

  @override
  String get playerAmbientBlurOn => 'Подсветка фона вкл.';

  @override
  String get playerAmbientBlurOff => 'Подсветка фона выкл.';
}

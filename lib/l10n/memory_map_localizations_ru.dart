// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class MemoryMapLocalizationsRu extends MemoryMapLocalizations {
  MemoryMapLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get backupFileNameLabel => 'моя_резервная_копия';

  @override
  String get travelBookPageBackgroundTitle => 'Цвет фона';

  @override
  String get travelBookPageBackgroundHelp =>
      'Задаёт цвет фона для всех страниц книги.';

  @override
  String get travelBookTextColorTitle => 'Цвет текста';

  @override
  String get travelBookTextColorHelp =>
      'Перед сохранением сочетаний с низкой контрастностью появляется предупреждение.';

  @override
  String get travelBookCustomColorLabel => 'Свой цвет';

  @override
  String get travelBookTextContrastBlocked =>
      'Текст на этом фоне трудно читать. Выберите более контрастное сочетание.';

  @override
  String get travelBookTextContrastUseAnyway => 'Всё равно выбрать';

  @override
  String get travelBookTextContrastWarningTitle =>
      'Низкая контрастность текста';

  @override
  String get travelBookTextContrastWarningBody =>
      'Этот цвет может затруднить чтение в предпросмотре, PDF и при печати. Если продолжить, будет использован именно выбранный цвет.';

  @override
  String get travelBookEditorShowStepTextTitle => 'Показывать только фото';

  @override
  String get travelBookEditorShowStepTextSubtitle =>
      'На страницах воспоминаний будут только фотографии.';

  @override
  String get travelBookEditorShowWeatherTitle => 'Показывать погоду';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'стран',
      many: 'стран',
      few: 'страны',
      one: 'страна',
    );
    return '$_temp0';
  }

  @override
  String atlasCountDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'направлений',
      many: 'направлений',
      few: 'направления',
      one: 'направление',
    );
    return '$_temp0';
  }

  @override
  String atlasCountPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'мест',
      many: 'мест',
      few: 'места',
      one: 'место',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing =>
      'Разрешите доступ к геоданным фотографий для автоматического подбора мест.';

  @override
  String get aboutTitle => 'О Travel Archive';

  @override
  String get aboutEyebrow => 'ЛИЧНОЕ, ЛОКАЛЬНОЕ, ВАШЕ';

  @override
  String get aboutHeroTitle => 'Ваши места, ваша история.';

  @override
  String get aboutHeroBody =>
      'Travel Archive объединяет открытые вами места с фотографиями и воспоминаниями. Создайте свою карту, переживите путешествия заново и превратите воспоминания в личные книги о поездках.';

  @override
  String get aboutPromiseBody =>
      'Для новых карт и онлайн-информации о местах нужен интернет.';

  @override
  String get aboutTrustSectionTitle => 'Ваши воспоминания под вашим контролем';

  @override
  String get aboutNoAccountTitle => 'Без учётной записи';

  @override
  String get aboutNoAccountBody =>
      'Пользуйтесь Travel Archive без регистрации и указания электронной почты.';

  @override
  String get aboutNoTrackingTitle => 'Без рекламы';

  @override
  String get aboutNoTrackingBody =>
      'Мы не показываем рекламу и не создаём поведенческие профили для рекламных целей.';

  @override
  String get aboutOfflineFirstTitle => 'С вами и без интернета';

  @override
  String get aboutOfflineFirstBody =>
      'Открывайте сохранённые воспоминания, поездки и книги без интернета. Загруженные карты доступны офлайн.';

  @override
  String get aboutDataStorageTitle => 'Воспоминания на вашем устройстве';

  @override
  String get aboutDataStorageBody =>
      'Ваши воспоминания и добавленные фотографии хранятся на вашем устройстве. Мы не храним ваш архив на наших серверах.';

  @override
  String get aboutBackupTitle => 'Ваша копия — ваш выбор';

  @override
  String get aboutBackupBody =>
      'Зашифрованная резервная копия создаётся на устройстве. Только вы решаете, где её сохранить.';

  @override
  String get aboutRecoveryNoteTitle => 'Храните резервную копию';

  @override
  String get aboutRecoveryNoteBody =>
      'Без аккаунта мы не сможем восстановить ваш архив с сервера. Создайте резервную копию перед сменой устройства или удалением приложения.';

  @override
  String get aboutInformationSectionTitle => 'Информация и поддержка';

  @override
  String get aboutWebsite => 'Сайт';

  @override
  String get aboutPrivacyRequests => 'Запросы по конфиденциальности';

  @override
  String get aboutPrivacyPolicy => 'Политика конфиденциальности';

  @override
  String get aboutTerms => 'Условия использования';

  @override
  String get aboutOpenSourceLicenses => 'Лицензии';

  @override
  String get aboutSupport => 'Поддержка приложения';

  @override
  String get aboutLegalNotConfigured => 'Будет доступно в публичной версии';

  @override
  String get aboutLegalUnavailableBadge => 'Не опубликовано';

  @override
  String get aboutSupportUnavailableTitle => 'Данные для поддержки скопированы';

  @override
  String get aboutSupportUnavailableMessage =>
      'Вставьте версию приложения в обращение в поддержку.';

  @override
  String aboutVersionBuild(String version, String build) {
    return 'Версия $version · Сборка $build';
  }

  @override
  String get addMemoryAddTagHint => 'Добавить тег…';

  @override
  String get addMemoryCamera => 'Камера';

  @override
  String get addMemoryChangeDate => 'Изменить';

  @override
  String get addMemoryDetailsSection => 'Подробности';

  @override
  String get addMemoryContentRequired =>
      'Добавьте заметку или фотографию, чтобы сохранить это воспоминание.';

  @override
  String addMemoryError(Object error) {
    return 'Ошибка: $error';
  }

  @override
  String get addMemoryGallery => 'Галерея';

  @override
  String get addMemoryNoteHint =>
      'Опишите воспоминание, добавьте заметки или мысли…';

  @override
  String get addMemoryPhotoHelper =>
      'Добавьте одну или несколько фотографий, чтобы сделать запись полноценной.';

  @override
  String get addMemoryPhotoWillBeRemoved =>
      'Эта фотография будет удалена после сохранения.';

  @override
  String get addMemoryPhotos => 'Фото';

  @override
  String get addMemoryRating => 'Оценка:';

  @override
  String get memoryDetailNotesSection => 'Заметки';

  @override
  String get memoryDetailRating => 'Оценка';

  @override
  String get addMemorySave => 'Сохранить';

  @override
  String get addMemorySaved => 'Воспоминание сохранено';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропущено $count дубликата фотографии.',
      many: 'Пропущено $count дубликатов фотографий.',
      few: 'Пропущено $count дубликата фотографий.',
      one: 'Пропущен $count дубликат фотографии.',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => 'Сохранить черновик воспоминания?';

  @override
  String get addMemoryUnsavedBody =>
      'Есть изменения, которые ещё не сохранены.';

  @override
  String get addMemoryKeepDraft => 'Сохранить черновик';

  @override
  String get addMemoryDiscardChanges => 'Отменить изменения';

  @override
  String get addMemorySelectedLocation => 'Выбранное место';

  @override
  String get addMemoryStorySection => 'История';

  @override
  String get addMemorySubtitle => 'Добавьте историю, детали и фотографии.';

  @override
  String get addMemorySuggestedTags => 'Предлагаемые теги';

  @override
  String get addMemoryTagsSection => 'Теги';

  @override
  String get addMemoryTitle => 'Добавить воспоминание';

  @override
  String get addMemoryTitleHint => 'Название';

  @override
  String get addPoiAdded => 'Место добавлено';

  @override
  String get addPoiCategory => 'Категория';

  @override
  String get addPoiCategorySelect => 'Выберите категорию';

  @override
  String get addPoiCoordinatesHint => 'Введите корректные широту и долготу.';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      'Координаты должны находиться в пределах выбранного направления.';

  @override
  String get addPoiCoordinatesSuggestion =>
      'Совет: координаты можно скопировать из Google Maps.';

  @override
  String get addPoiCoordinatesTitle => 'Координаты';

  @override
  String get addPoiLatitude => 'Широта';

  @override
  String get addPoiLongitude => 'Долгота';

  @override
  String get addPoiNameHint => 'Например: Моё любимое кафе';

  @override
  String get addPoiNameLabel => 'Название места *';

  @override
  String get addPoiNameRequired => 'Сначала введите название места.';

  @override
  String get addPoiTitle => 'Добавить новое место';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => 'Что входит в резервную копию';

  @override
  String get backupContentsSummary =>
      'В одну резервную копию входят воспоминания, фото, поездки и книги путешествий.';

  @override
  String get backupCreate => 'Создать копию';

  @override
  String get backupCreateNew => 'Создать новую копию';

  @override
  String get backupCreated => 'Резервная копия создана';

  @override
  String get backupDatabase => 'База данных';

  @override
  String get backupDatabaseValue => 'Все воспоминания и места';

  @override
  String get backupEstimatedSize => 'Примерный размер';

  @override
  String get backupFailed => 'Не удалось создать копию';

  @override
  String get backupSave => 'Сохранить в «Файлы»';

  @override
  String get backupSaved => 'Резервная копия сохранена';

  @override
  String get backupSaveFailed => 'Не удалось сохранить резервную копию.';

  @override
  String backupFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count файла',
      many: '$count файлов',
      few: '$count файла',
      one: '$count файл',
    );
    return '$_temp0';
  }

  @override
  String get backupInfo =>
      'Создайте локальную резервную копию воспоминаний и фотографий. Сохраните её на устройстве или в другом надёжном месте.';

  @override
  String get backupHeroTitle => 'Сохраните воспоминания рядом';

  @override
  String get backupHeroBody =>
      'Резервная копия готовится на этом устройстве. Ничего не отправляется, пока вы сами не выберете, куда её сохранить или передать.';

  @override
  String get backupLocalOnly =>
      'Резервные копии остаются на этом устройстве, пока вы сами ими не поделитесь.';

  @override
  String get backupSecurityTitle => 'Защитить паролем';

  @override
  String get backupSecuritySubtitle =>
      'Зашифруйте копию паролем, который знаете только вы.';

  @override
  String get backupRestoreSectionTitle => 'Восстановить из копии';

  @override
  String get backupRestoreSectionSubtitle =>
      'Выберите незашифрованную копию .zip или защищённую паролем копию .mmbak.';

  @override
  String get backupCancelledTitle => 'Создание копии отменено';

  @override
  String get backupCancelledBody =>
      'Резервная копия не создана. Вы можете повторить попытку в любое время.';

  @override
  String get backupEstimateUnavailable =>
      'Сейчас не удалось оценить размер резервной копии.';

  @override
  String backupInvalid(Object error) {
    return 'Недопустимая резервная копия: $error';
  }

  @override
  String get backupNotesBody =>
      '• В копию входят воспоминания, фото и данные о поездках\n• Если нужна вторая копия, сохраните ZIP в облаке\n• При восстановлении текущие данные сохраняются, новые добавляются, а дубликаты остаются в одном экземпляре\n• Копии остаются локальными, пока вы сами ими не поделитесь';

  @override
  String get backupNotesTitle => 'Примечания';

  @override
  String get backupPhotos => 'Фото';

  @override
  String get backupRestoreButton => 'Выбрать копию';

  @override
  String get backupEncryptedSummary =>
      'Прочитать эту копию сможет только тот, кто знает пароль. Если пароль забыть, открыть копию будет невозможно.';

  @override
  String get backupRestoreComplete => 'Восстановление завершено';

  @override
  String get backupRestoreConfirmTitle => 'Восстановить резервную копию?';

  @override
  String get backupRestoreDone =>
      'Резервная копия объединена с текущими данными. Существующие данные сохранены.';

  @override
  String backupRestoreExported(Object date) {
    return 'Экспортировано: $date';
  }

  @override
  String get backupRestoreFailed => 'Не удалось восстановить';

  @override
  String backupRestorePhotos(int count) {
    return 'Фото: $count';
  }

  @override
  String backupRestoreSize(Object size) {
    return 'Размер: $size';
  }

  @override
  String get backupRestoreStarting => 'Начинаем восстановление…';

  @override
  String backupRestoreSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Импортировано $count нового фото. Существующие данные сохранены, дубликаты пропущены.',
      many:
          'Импортировано $count новых фото. Существующие данные сохранены, дубликаты пропущены.',
      few:
          'Импортировано $count новых фото. Существующие данные сохранены, дубликаты пропущены.',
      one:
          'Импортировано $count новое фото. Существующие данные сохранены, дубликаты пропущены.',
    );
    return '$_temp0';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return 'Добавлено: воспоминаний — $memories, мест — $places, фото — $photos. Дубликатов безопасно объединено: $duplicates.';
  }

  @override
  String get backupRestoreWarning =>
      'Существующие данные сохранятся. Новые воспоминания, места, посещения и медиа будут объединены с ними, а дубликаты останутся только в одном экземпляре.';

  @override
  String get backupRestoring => 'Восстановление…';

  @override
  String get backupShare => 'Поделиться копией';

  @override
  String backupShareText(Object size) {
    return 'Моя резервная копия Travel Archive — $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Размер: $size · $count фото',
      many: 'Размер: $size · $count фото',
      few: 'Размер: $size · $count фото',
      one: 'Размер: $size · $count фото',
    );
    return '$_temp0';
  }

  @override
  String get backupStarting => 'Начинаем резервное копирование…';

  @override
  String get backupSubject => 'Резервная копия Travel Archive';

  @override
  String get backupTitle => 'Резервная копия';

  @override
  String get backupUnknown => 'Неизвестно';

  @override
  String get createMemoryFromPhotos => 'Создать из фотографий';

  @override
  String get createMemoryFromPhotosSubtitle =>
      'Выберите фотографии и проверьте места съёмки.';

  @override
  String get createMemoryManual => 'Добавить воспоминание';

  @override
  String get createMemoryManualSubtitle =>
      'Выберите место, затем добавьте детали воспоминания.';

  @override
  String get createMemorySheetSubtitle =>
      'Начните с фотографий или добавьте воспоминание о месте.';

  @override
  String get createMemorySheetTitle => 'Создать воспоминание';

  @override
  String get commonCancel => 'Отмена';

  @override
  String get commonDelete => 'Удалить';

  @override
  String get connectivityOfflineBanner =>
      'Нет подключения: сохранённые данные доступны. Для новых мест нужен интернет.';

  @override
  String get commonEnable => 'Включить';

  @override
  String get commonError => 'Ошибка';

  @override
  String get commonLoading => 'Загрузка…';

  @override
  String get commonOpen => 'Открыть';

  @override
  String get photoAttributionDetails => 'Информация о фото';

  @override
  String get photoAttributionInlineAction => 'Сведения об изображении';

  @override
  String get photoAttributionSource => 'Источник';

  @override
  String get photoAttributionFile => 'Файл';

  @override
  String get photoAttributionCreator => 'Автор';

  @override
  String get photoAttributionCredit => 'Авторство';

  @override
  String get photoAttributionLicense => 'Лицензия';

  @override
  String photoAttributionOpenSource(String source) {
    return 'Открыть на $source';
  }

  @override
  String get photoAttributionOpenLicense => 'Открыть лицензию';

  @override
  String get commonRetry => 'Повторить';

  @override
  String get commonSettings => 'Настройки';

  @override
  String get commonSomethingWentWrong => 'Что-то пошло не так';

  @override
  String get commonTryAgainLater => 'Повторите попытку через минуту.';

  @override
  String get commonViewAll => 'Показать все';

  @override
  String get countryLoadingDestinationsSubtitle =>
      'Загружаются направления в этой стране.';

  @override
  String get countryLoadingPlacesTitle => 'Загрузка мест…';

  @override
  String get countryMapCountryNotFound => 'Страна не найдена';

  @override
  String get countryMapLoadFailedTapRetry =>
      'Не удалось загрузить места. Нажмите, чтобы повторить.';

  @override
  String get countryMapMarkedVisited => 'Отмечено как посещённое';

  @override
  String countryMapDestinationsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Загружено $count направления',
      many: 'Загружено $count направлений',
      few: 'Загружено $count направления',
      one: 'Загружено $count направление',
    );
    return '$_temp0';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return 'Показано $visible из $total направлений';
  }

  @override
  String get countryMapUnmarked => 'Отметка «Посещено» снята';

  @override
  String get countryNoDestinationsLoadedSubtitle =>
      'Попробуйте снова загрузить направления в этой стране.';

  @override
  String get countryNoDestinationsLoadedTitle => 'Направления пока недоступны';

  @override
  String get countryNotVisitedState => 'Не посещено';

  @override
  String get countryRefreshingPlaces => 'Обновление мест…';

  @override
  String get countryUnknown => 'Страна недоступна';

  @override
  String get countryVisitedState => 'Посещено';

  @override
  String get drilldownEmptySubtitle =>
      'Добавьте ещё несколько воспоминаний, и этот раздел начнёт заполняться.';

  @override
  String get drilldownEmptyTitle => 'Результатов пока нет';

  @override
  String get drilldownMemoryDestinationsTitle => 'Направления с воспоминаниями';

  @override
  String get drilldownMemoryCountriesTitle => 'Страны с воспоминаниями';

  @override
  String get drilldownMemoryDetailsTitle => 'Воспоминание';

  @override
  String get drilldownPhotosTitle => 'Фото';

  @override
  String get drilldownPlannedCountriesTitle => 'Запланированные страны';

  @override
  String get drilldownPlannedPlacesTitle => 'Запланированные места';

  @override
  String get drilldownStoryFallback =>
      'Для этого воспоминания пока нет заметок.';

  @override
  String get drilldownVisitedDestinationsTitle => 'Посещённые направления';

  @override
  String get drilldownVisitedCountriesTitle => 'Посещённые страны';

  @override
  String get drilldownVisitedPlacesTitle => 'Посещённые места';

  @override
  String get drilldownWishlistCountriesTitle => 'Страны, куда хочется';

  @override
  String get drilldownWishlistPlacesTitle => 'Места, куда хочется';

  @override
  String get globe3dOpen => 'Открыть';

  @override
  String get globe3dSelectedCountryHint =>
      'Откройте, чтобы посмотреть направления';

  @override
  String get globeMarkCountryVisited => 'Отметить страну как посещённую';

  @override
  String get globeMarkVisited => 'Отметить как посещённое';

  @override
  String get globeSearchCountryHint => 'Искать страны';

  @override
  String get homeAddMemory => 'Добавить воспоминание';

  @override
  String get homeBackupTooltip => 'Резервная копия';

  @override
  String get homeContinueDiscoverLabel => 'ИССЛЕДУЙТЕ';

  @override
  String get homeContinueDiscoverSubtitle =>
      'Посмотрите места рядом и сохраните следующее.';

  @override
  String get homeContinueDiscoverTitle => 'Места вокруг вас';

  @override
  String get homeContinueDraftLabel => 'ЧЕРНОВИК';

  @override
  String get homeContinueDraftSubtitle =>
      'Вас ждёт незавершённое воспоминание.';

  @override
  String get homeContinueDraftTitle => 'Завершите черновик';

  @override
  String get homeContinueLastCountryLabel => 'ПОСЛЕДНЯЯ СТРАНА';

  @override
  String get homeContinueLastCountrySubtitle =>
      'Откройте страну, которую вы исследовали.';

  @override
  String get homeContinueLastCountryTitle => 'Продолжить исследование';

  @override
  String get homeContinueLastVisitedLabel => 'Последнее место';

  @override
  String get homeContinueLastVisitedSubtitle =>
      'Откройте последнее просмотренное место.';

  @override
  String get homeContinueLastVisitedTitle => 'Продолжить исследование';

  @override
  String get homeEmptySubtitle =>
      'Добавьте первое воспоминание или исследуйте места рядом.';

  @override
  String get homeEmptyTitle => 'Начните свою карту путешествий';

  @override
  String get homeDraftCompactSubtitle =>
      'Продолжите редактировать незавершённое воспоминание.';

  @override
  String get homeDraftCompactTitle => 'Продолжить черновик';

  @override
  String get homeEditorialGreeting => 'Здравствуйте';

  @override
  String get homeEditorialSubtitle =>
      'Воспоминания, места и поездки — на одном экране.';

  @override
  String get homeExploreNearby => 'Посмотреть рядом';

  @override
  String get homeGreetingAfternoon => 'Добрый день';

  @override
  String get homeGreetingEvening => 'Добрый вечер';

  @override
  String get homeGreetingMorning => 'Доброе утро';

  @override
  String get homeImportTooltip => 'Импорт';

  @override
  String get homeHeroEmptyCta => 'Создать из фотографий';

  @override
  String get homeHeroEmptySubtitle =>
      'Выберите фотографии или добавьте место, чтобы начать.';

  @override
  String get homeHeroEmptyTitle => 'Воспоминаний пока нет';

  @override
  String get homeHeroLatestBadge => 'Последнее воспоминание';

  @override
  String get homeHeroViewMemory => 'Открыть воспоминание';

  @override
  String get homeInsightActiveDays30 => 'Активные дни\n(30 дн.)';

  @override
  String get homeInsightDestinationsExplored => 'Посещённые\nнаправления';

  @override
  String get homeInsightCountriesVisited => 'Страны\nпосещено';

  @override
  String get homeInsightMostActiveMonth => 'Самый активный\nмесяц';

  @override
  String get homeInsightMostVisited => 'Чаще всего\nпосещали';

  @override
  String get homeInsightSectionTitle => 'Кратко о путешествиях';

  @override
  String get homeInsightTopContinent => 'Главный\nконтинент';

  @override
  String get continentEurope => 'Европа';

  @override
  String get continentAsia => 'Азия';

  @override
  String get continentAfrica => 'Африка';

  @override
  String get continentNorthAmerica => 'Северная Америка';

  @override
  String get continentSouthAmerica => 'Южная Америка';

  @override
  String get continentOceania => 'Океания';

  @override
  String get homeInsightTotalMemories => 'Всего\nвоспоминаний';

  @override
  String get homeInsightTripsPlanned => 'Поездок\nзапланировано';

  @override
  String get homeNearbyCardTitle => 'Интересные места поблизости';

  @override
  String homeNearbyCountSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count места рядом',
      many: '$count мест рядом',
      few: '$count места рядом',
      one: '$count место рядом',
    );
    return '$_temp0';
  }

  @override
  String get homeNearbyCtaEnable => 'Включить';

  @override
  String get homeNearbyCtaExplore => 'Открыть';

  @override
  String get homeNearbyCtaSettings => 'Настройки';

  @override
  String get homeNearbyDeniedForever =>
      'Разрешите доступ к геопозиции в настройках, чтобы видеть места поблизости.';

  @override
  String get homeNearbyDiscoverSubtitle => 'Посмотрите, что находится рядом';

  @override
  String get homeNearbyEnableSubtitle =>
      'Включите геопозицию, чтобы видеть места поблизости';

  @override
  String get homeQuickActionAddMemory => 'Добавить воспоминание';

  @override
  String get homeQuickActionImport => 'Импорт';

  @override
  String get homeQuickActionNearby => 'Рядом';

  @override
  String get homeRecentMemoriesTitle => 'Недавние воспоминания';

  @override
  String get homeRecentEmptySubtitle =>
      'Добавьте первое воспоминание — оно появится здесь.';

  @override
  String get homeRecentEmptyTitle => 'Воспоминаний пока нет';

  @override
  String get homeSearchTooltip => 'Поиск';

  @override
  String get homeSettingsTooltip => 'Настройки';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '+$count в этом месяце';
  }

  @override
  String get homeStatMemoriesTitle => 'Воспоминания';

  @override
  String get homeStatMemoriesTotal => 'Всего воспоминаний';

  @override
  String homeStatDestinationsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count направления',
      many: '$count направлений',
      few: '$count направления',
      one: '$count направление',
    );
    return '$_temp0';
  }

  @override
  String get homeStatPlacesTitle => 'Посещённые места';

  @override
  String get homeStatPlacesUnit => 'страны';

  @override
  String get homeStatsInsightsAction => 'Статистика';

  @override
  String get homeInsightCardThisMonthTitle => 'В этом месяце';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'воспоминания',
      many: 'воспоминаний',
      few: 'воспоминания',
      one: 'воспоминание',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => 'Добавлено в ваш архив';

  @override
  String get homeInsightCardNoNewMemories =>
      'В этом месяце воспоминаний не добавлено';

  @override
  String get homeInsightCardTopDestinationTitle =>
      'Направление с наибольшим числом воспоминаний';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count воспоминания',
      many: '$count воспоминаний',
      few: '$count воспоминания',
      one: '1 воспоминание',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => 'Исследованный мир';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return 'Исследовано: $percent%';
  }

  @override
  String get homeSuggestionDraftTitle => 'Черновик воспоминания';

  @override
  String get homeSuggestionDraftHeadline => 'Завершите воспоминание';

  @override
  String get homeSuggestionDraftSubtitle =>
      'Продолжите с того места, где остановились.';

  @override
  String get homeSuggestionOnThisDayTitle => 'В этот день';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years лет назад';
  }

  @override
  String get homeSuggestionTravelBookTitle => 'Книга путешествий';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Для книги готово $count воспоминания',
      many: 'Для книги готовы $count воспоминаний',
      few: 'Для книги готовы $count воспоминания',
      one: 'Для книги готово $count воспоминание',
    );
    return '$_temp0';
  }

  @override
  String get homeSuggestionImportTitle => 'Из ваших фотографий';

  @override
  String get homeSuggestionImportHeadline => 'Создайте новое воспоминание';

  @override
  String get homeSuggestionImportSubtitle =>
      'Выберите фотографии из медиатеки и проверьте места съёмки.';

  @override
  String get homeSuggestionFirstTitle => 'Первое воспоминание';

  @override
  String get homeSuggestionFirstHeadline => 'Начните с фотографий';

  @override
  String get homeSuggestionFirstSubtitle =>
      'Выберите фотографии и проверьте места съёмки.';

  @override
  String get homeSuggestionCta => 'Открыть';

  @override
  String get homeAtlasTitle => 'Ваши следы по всему миру';

  @override
  String get homeAtlasSubtitle =>
      'Исследуйте посещённые места и планируйте новые маршруты.';

  @override
  String get homeAtlasCta => 'Открыть карту';

  @override
  String get homeAtlasMetricCountries => 'Страны';

  @override
  String get homeAtlasMetricDestinations => 'Направления';

  @override
  String get homeAtlasMetricPlaces => 'Места';

  @override
  String get homeAtlasMetricExplored => 'Исследовано';

  @override
  String get homeTravelBookCalloutCta => 'Открыть поездки';

  @override
  String get homeTravelBookCalloutSubtitle =>
      'Соберите свои воспоминания в личную книгу путешествий.';

  @override
  String get homeTravelBookCalloutTitle => 'Книга путешествий';

  @override
  String get homeTravelBooksTitle => 'Книги путешествий';

  @override
  String get homeTravelBookOpen => 'Открыть книгу';

  @override
  String get homeTravelBooksAll => 'Все книги';

  @override
  String get homeTravelBookEmptyTitle => 'Книг путешествий пока нет';

  @override
  String get homeTravelBookEmptySubtitle =>
      'Превратите поездку в книгу, к которой приятно возвращаться.';

  @override
  String get homeTravelBookCreate => 'Создать книгу';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count страницы',
      many: '$count страниц',
      few: '$count страницы',
      one: '$count страница',
      zero: 'Нет страниц',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle =>
      'Все ваши путешествия — в одном месте.';

  @override
  String get travelBooksLibraryEmptyTitle => 'Книг путешествий пока нет';

  @override
  String get travelBooksLibraryEmptySubtitle =>
      'Создайте книгу из поездки — она появится здесь.';

  @override
  String get travelBooksSearchHint => 'Поиск книг путешествий';

  @override
  String get travelBooksSearchEmptyTitle => 'Подходящих книг путешествий нет';

  @override
  String get travelBooksSearchEmptySubtitle =>
      'Попробуйте другое название или очистите поиск.';

  @override
  String get homeTravelProgressDestinations => 'Направления';

  @override
  String get homeTravelProgressCountriesVisited => 'Посещённые страны';

  @override
  String get homeTravelProgressMemories => 'Воспоминания';

  @override
  String get homeTravelProgressPlanned => 'Запланировано';

  @override
  String get homeTravelProgressTitle => 'Ваши путешествия';

  @override
  String homeWishlistDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count направления',
      many: '$count направлений',
      few: '$count направления',
      one: '$count направление',
    );
    return '$_temp0';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+ ещё $count направления',
      many: '+ ещё $count направлений',
      few: '+ ещё $count направления',
      one: '+ ещё $count направление',
    );
    return '$_temp0';
  }

  @override
  String get homeWishlistTitle => 'Хочу посетить';

  @override
  String importAlbumSuffix(Object albumName) {
    return 'из альбома «$albumName»';
  }

  @override
  String get importRecentAlbum => 'Недавние';

  @override
  String get importChooseLocationFirst =>
      'Выберите место перед созданием воспоминания.';

  @override
  String get importChooseManually => 'Выбрать вручную';

  @override
  String get importChoosePhotosSubtitle =>
      'Выберите фотографии, которые вместе составят воспоминание.';

  @override
  String get importChoosePhotosTitle => 'Выберите фото';

  @override
  String get importChoosePlace => 'Подтвердите место';

  @override
  String get importClear => 'Очистить';

  @override
  String get searchClear => 'Очистить поиск';

  @override
  String get importContinueToAddMemory =>
      'Продолжить редактирование воспоминания';

  @override
  String get importLocal => 'На устройстве';

  @override
  String get importManagePhotoSelection => 'Изменить выбранные фото';

  @override
  String get importLimitedPhotoAccessHint =>
      'Показаны только разрешённые вами фотографии. Вы можете изменить выбор здесь в любое время.';

  @override
  String get importManual => 'Вручную';

  @override
  String get importManualPickerCountries => 'Страны';

  @override
  String get importManualPickerHint => 'Поиск стран, направлений и мест';

  @override
  String get importManualPickerNoResults => 'Подходящих мест нет.';

  @override
  String get importManualPickerOnlinePlaces => 'Места из интернета';

  @override
  String get importManualPickerDestinations => 'Направления';

  @override
  String get importManualPickerPois => 'Места';

  @override
  String get importManualPickerSubtitle =>
      'Выберите страну, направление или место для этого воспоминания.';

  @override
  String get importManualPickerTitle => 'Выберите место';

  @override
  String get importMatchErrorTitle => 'Не удалось загрузить места поблизости';

  @override
  String get importMatched => 'Найдено совпадение';

  @override
  String get importMatchingPlaces => 'Ищем места поблизости…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return 'На этих фотографиях $count мест. Выбранное место будет применено ко всему воспоминанию.';
  }

  @override
  String get importMetaDefaultDate => 'Дата по умолчанию';

  @override
  String get importMetaGpsPhotos => 'Фото с геолокацией';

  @override
  String get importMetaPhotos => 'Фото';

  @override
  String get importMixedLocationsWarning =>
      'На этих фото несколько мест. Сначала предлагается первое, но можно выбрать другое.';

  @override
  String get importNoGpsSubtitle =>
      'В этих фотографиях нет данных о местоположении. Выберите место воспоминания, чтобы продолжить.';

  @override
  String get importNoGpsTitle => 'Местоположение не найдено';

  @override
  String get importNoPhotosInAlbum => 'В этом альбоме нет фотографий.';

  @override
  String get importNoPlacesInRadius =>
      'В выбранном радиусе ничего не найдено. Измените радиус или выберите место вручную.';

  @override
  String get importSomeSuggestionsUnavailable =>
      'Не удалось загрузить некоторые места поблизости. Место можно выбрать вручную.';

  @override
  String get importPermissionSubtitle =>
      'Выберите, к каким фотографиям сможет обращаться Travel Archive. Данные фотографий обрабатываются на этом устройстве.';

  @override
  String get importPermissionTitle => 'Доступ к фотографиям';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрано: $count фото$albumSuffix',
      many: 'Выбрано: $count фото$albumSuffix',
      few: 'Выбрано: $count фото$albumSuffix',
      one: 'Выбрано: $count фото$albumSuffix',
    );
    return '$_temp0';
  }

  @override
  String get importPickManually => 'Выбрать вручную';

  @override
  String get importPreparing => 'Подготавливаем импорт…';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return 'Фото: $photos · Мест: $groups';
  }

  @override
  String get importReadError => 'Не удалось прочитать выбранные фотографии.';

  @override
  String get importSelectLocation => 'Выбрать место';

  @override
  String get importSelectedPhotos => 'Выбранные фотографии';

  @override
  String get importTitle => 'Импорт воспоминаний';

  @override
  String get importPromiseTitle => 'Возьмите свою историю с собой';

  @override
  String get importPromiseBody =>
      'Выберите важные фотографии. Travel Archive сначала проверит их, покажет будущие воспоминания и ничего не добавит без вашего подтверждения.';

  @override
  String get importTrustReview =>
      'Проверьте каждое воспоминание перед добавлением';

  @override
  String get importTrustDuplicates =>
      'Фотографии, которые уже есть в Travel Archive, будут пропущены';

  @override
  String get importTrustExistingSafe =>
      'Существующие воспоминания никогда не заменяются и не редактируются';

  @override
  String get importChooseSource => 'С чего начать?';

  @override
  String get importSourceSystemTitle => 'Выбрать фото';

  @override
  String get importSourceSystemSubtitle =>
      'Используйте приватный системный выбор фотографий';

  @override
  String get importSourceLibraryTitle => 'Открыть альбомы';

  @override
  String get importSourceLibrarySubtitle =>
      'Выберите альбом, диапазон дат или большую группу';

  @override
  String get importSourceFilesTitle => 'Выбрать изображения';

  @override
  String get importSourceFilesSubtitle =>
      'Откройте изображения из «Файлов» или подключённого сервиса';

  @override
  String get importPrivateProcessingNote =>
      'Даты, места и дубликаты проверяются на этом устройстве. Исходные файлы никогда не изменяются.';

  @override
  String get importHistoryAction => 'История импорта';

  @override
  String get importHistoryTitle => 'История импорта';

  @override
  String get importHistoryEmpty =>
      'Завершённые импорты появятся здесь вместе с результатом и безопасной возможностью отмены.';

  @override
  String importHistorySummary(int memories, int photos) {
    return 'Воспоминаний: $memories · Фото: $photos';
  }

  @override
  String get importHistoryUndone => 'Отменено';

  @override
  String get importLibraryAccessTitle => 'Открыть медиатеку';

  @override
  String get importLibraryAccessBody =>
      'Доступ используется только пока вы просматриваете здесь альбомы. Чтобы выбрать несколько фото без доступа к медиатеке, вернитесь назад.';

  @override
  String get importDateRangeAction => 'Диапазон дат';

  @override
  String get importSelectAlbumAction => 'Выбрать альбом';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return 'Фото $position, выбрано: $selected';
  }

  @override
  String get importAnalysisTitle => 'Проверяем фотографии';

  @override
  String get importAnalysisBody =>
      'Читаем даты и места, проверяем безопасность файлов и ищем фотографии, которые уже есть в Travel Archive.';

  @override
  String importAnalysisProgress(int completed, int total) {
    return 'Проверено: $completed из $total';
  }

  @override
  String get importPreviewTitle => 'Импорт готов к проверке';

  @override
  String get importPreviewBody =>
      'Настройте, как фотографии станут воспоминаниями, при желании выберите поездку и исключите всё лишнее.';

  @override
  String get importSummaryMemories => 'Будет создано воспоминаний';

  @override
  String get importSummaryNewPhotos => 'Новые фото';

  @override
  String get importSummaryDuplicates => 'Дубликаты пропущены';

  @override
  String get importSummaryStorage => 'Примерный объём';

  @override
  String get importGroupingTitle => 'Как объединить фото';

  @override
  String get importGroupingHelp =>
      'Рекомендуемые группы учитывают время и расстояние';

  @override
  String get importGroupingEvents => 'Предлагаемые события';

  @override
  String get importGroupingDays => 'Одно воспоминание в день';

  @override
  String get importGroupingIndividual => 'Одно воспоминание на фото';

  @override
  String get importDestinationTitle => 'Добавить в поездку';

  @override
  String get importNoTrip => 'Без поездки — оставить в «Воспоминаниях»';

  @override
  String get importNeedsAttention => 'Что стоит проверить';

  @override
  String importLowConfidenceDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Для $count фотографии используется дата файла: дата съёмки не найдена.',
      many:
          'Для $count фотографий используется дата файла: дата съёмки не найдена.',
      few:
          'Для $count фотографий используется дата файла: дата съёмки не найдена.',
      one:
          'Для $count фотографии используется дата файла: дата съёмки не найдена.',
    );
    return '$_temp0';
  }

  @override
  String importMissingLocations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото без геолокации. Его всё равно можно импортировать.',
      many: '$count фото без геолокации. Их всё равно можно импортировать.',
      few: '$count фото без геолокации. Их всё равно можно импортировать.',
      one: '$count фото без геолокации. Его всё равно можно импортировать.',
    );
    return '$_temp0';
  }

  @override
  String importUnsupportedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Не удастся безопасно прочитать $count файла. Они не будут импортированы.',
      many:
          'Не удастся безопасно прочитать $count файлов. Они не будут импортированы.',
      few:
          'Не удастся безопасно прочитать $count файла. Они не будут импортированы.',
      one:
          'Не удастся безопасно прочитать $count файл. Он не будет импортирован.',
    );
    return '$_temp0';
  }

  @override
  String get importPlannedMemories => 'Будущие воспоминания';

  @override
  String get importExistingSafeBody =>
      'Будут добавлены только отмеченные ниже группы. Текущие воспоминания не изменятся.';

  @override
  String importGroupPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count нового фото',
      many: '$count новых фото',
      few: '$count новых фото',
      one: '$count новое фото',
    );
    return '$_temp0';
  }

  @override
  String get importEditMemoryTitle => 'Проверьте воспоминание';

  @override
  String get importMemoryTitleLabel => 'Название (необязательно)';

  @override
  String get importMemoryDateLabel => 'Дата воспоминания';

  @override
  String get importUseSuggestedPlace => 'Использовать предложенное место';

  @override
  String importActionCount(int memories, int photos) {
    return 'Импорт: воспоминаний — $memories · фото — $photos';
  }

  @override
  String get importProgressTitle => 'Добавляем воспоминания';

  @override
  String importCommitProgress(int completed, int total) {
    return 'Создано: $completed из $total';
  }

  @override
  String get importCancelMeaning =>
      'Можно остановиться после текущего воспоминания. Уже добавленные останутся доступны, а затем импорт можно будет отменить на экране результата.';

  @override
  String get importCompleteTitle => 'Воспоминания добавлены';

  @override
  String get importPartialTitle => 'Импорт безопасно остановлен';

  @override
  String importCompleteSummary(int memories, int photos) {
    return 'Добавлено: воспоминаний — $memories, фото — $photos.';
  }

  @override
  String importDuplicatesSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Пропущено $count фотографии, которая уже была добавлена.',
      many: 'Пропущено $count фотографий, которые уже были добавлены.',
      few: 'Пропущены $count фотографии, которые уже были добавлены.',
      one: 'Пропущена $count фотография, которая уже была добавлена.',
    );
    return '$_temp0';
  }

  @override
  String importFailedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Не удалось добавить $count фотографии. Существующие воспоминания не изменены.',
      many:
          'Не удалось добавить $count фотографий. Существующие воспоминания не изменены.',
      few:
          'Не удалось добавить $count фотографии. Существующие воспоминания не изменены.',
      one:
          'Не удалось добавить $count фотографию. Существующие воспоминания не изменены.',
    );
    return '$_temp0';
  }

  @override
  String get importViewMemories => 'Открыть импортированные воспоминания';

  @override
  String get importUndoAction => 'Отменить этот импорт';

  @override
  String get importUndoing => 'Отменяем импорт…';

  @override
  String get importUndoComplete =>
      'Импортированные воспоминания перемещены в Корзину.';

  @override
  String importUndoProtected(int undone, int protected) {
    return 'Отменено воспоминаний: $undone. Изменённые или недоступные воспоминания сохранены: $protected.';
  }

  @override
  String get importMoreAction => 'Импортировать ещё';

  @override
  String get importErrorTooMany =>
      'Выбирайте не больше 4 999 фотографий за один раз.';

  @override
  String get importErrorTotalTooLarge =>
      'Этот набор слишком велик для безопасной подготовки. Выберите меньший альбом или диапазон дат.';

  @override
  String get importErrorBusy =>
      'Сейчас выполняется другая операция с данными. Повторите импорт после её завершения.';

  @override
  String get importErrorGeneric =>
      'Не удалось безопасно подготовить эти фотографии. Ничего не добавлено.';

  @override
  String get importErrorStorageUnknown =>
      'Не удалось проверить свободное место, поэтому импорт не начался. Освободите место и попробуйте снова.';

  @override
  String get importErrorStorageInsufficient =>
      'Для этого импорта недостаточно свободного места. Выберите меньше фотографий или освободите место.';

  @override
  String get importToday => 'Сегодня';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Продолжить с $count фото',
      many: 'Продолжить с $count фото',
      few: 'Продолжить с $count фото',
      one: 'Продолжить с 1 фото',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => 'Воспоминание не найдено.';

  @override
  String get memoryDetailOpenPlace => 'Открыть место';

  @override
  String get memoryFeedAll => 'Все';

  @override
  String get memoryFeedApply => 'Применить';

  @override
  String get memoryFeedClearFilter => 'Сбросить фильтр';

  @override
  String get memoryFeedEmpty => 'Воспоминаний пока нет';

  @override
  String get memoryFeedEmptySubtitle =>
      'Начните исследовать места и добавьте первое воспоминание.';

  @override
  String get memoryFeedEmptyTagged => 'Нет воспоминаний с этим тегом';

  @override
  String get memoryFeedFilterByTag => 'Фильтр по тегу';

  @override
  String get memoryFeedHighestRated => 'Сначала с высокой оценкой';

  @override
  String get memoryFeedNewestFirst => 'Сначала новые';

  @override
  String get memoryFeedOldestFirst => 'Сначала старые';

  @override
  String get memoryFeedSortBy => 'Сортировать по';

  @override
  String get memoryFeedTitle => 'Лента воспоминаний';

  @override
  String get memoriesFeedActionTitle => 'Воспоминания';

  @override
  String get memoriesFeedActionSubtitle =>
      'Просмотрите все сохранённые воспоминания.';

  @override
  String get memoriesFutureNoteTitle => 'Архив воспоминаний';

  @override
  String get memoriesFutureNoteSubtitle =>
      'Избранные воспоминания, альбомы и истории появятся здесь.';

  @override
  String get memoriesGalleryActionTitle => 'Фотогалерея';

  @override
  String get memoriesGalleryActionSubtitle =>
      'Просмотрите сохранённые фотографии.';

  @override
  String get memoriesSearchTooltip => 'Поиск воспоминаний';

  @override
  String get memoriesSubtitle =>
      'Воспоминания, фото, поездки, книги путешествий и статистика — вместе в одном личном архиве.';

  @override
  String get memoriesTitle => 'Архив';

  @override
  String get navAtlas => 'Атлас';

  @override
  String get navGlobe => 'Обзор';

  @override
  String get navHome => 'Главная';

  @override
  String get navMemories => 'Архив';

  @override
  String get navNearby => 'Рядом';

  @override
  String get navSearch => 'Поиск';

  @override
  String get navStats => 'Статистика';

  @override
  String get nearbyLoadingLocation => 'Определяем ваше местоположение…';

  @override
  String get nearbyOpenLocationSettings => 'Открыть настройки геолокации';

  @override
  String get nearbyRecenterTooltip => 'Вернуться к местоположению и обновить';

  @override
  String nearbyRefreshFailed(Object error) {
    return 'Не удалось обновить: $error';
  }

  @override
  String get nearbyPermissionUnavailable => 'Доступ к геопозиции отключён';

  @override
  String get nearbyGpsTimeout =>
      'Определение местоположения заняло больше времени, чем ожидалось. Подойдите к окну и попробуйте снова.';

  @override
  String get nearbyRefreshLocationFailed =>
      'Не удалось обновить местоположение.';

  @override
  String get nearbySheetAddMemory => 'Добавить воспоминание';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name уже сохранено.';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return 'Уже в списке желаний: $name';
  }

  @override
  String get nearbySheetCollapse => 'Свернуть';

  @override
  String get nearbySheetDirections => 'Маршрут';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      'Пеший маршрут откроется в другом картографическом приложении с вашим текущим местоположением и точкой назначения.';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return 'Не удалось построить маршрут: $error';
  }

  @override
  String get nearbySheetEmpty => 'Рядом ничего не найдено';

  @override
  String get nearbySheetExpand => 'Развернуть';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Найдено $count места',
      many: 'Найдено $count мест',
      few: 'Найдено $count места',
      one: 'Найдено 1 место',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => 'Воспоминание';

  @override
  String get nearbySheetNoMapsApp =>
      'Нет приложения карт для построения маршрута.';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return 'Не удалось открыть форму воспоминания: $error';
  }

  @override
  String get nearbySheetRefreshTooltip => 'Обновить места рядом';

  @override
  String get nearbySheetRetry => 'Повторить';

  @override
  String get nearbySheetSave => 'Сохранить';

  @override
  String nearbySheetSaveFailed(Object error) {
    return 'Не удалось сохранить: $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name сохранено.';
  }

  @override
  String get nearbySheetSavedAction => 'Сохранено';

  @override
  String get nearbySheetStatusMemory => 'Воспоминание';

  @override
  String get nearbySheetStatusWishlist => 'Хочу посетить';

  @override
  String get nearbySheetTitle => 'Места рядом';

  @override
  String get nearbySheetWishlist => 'Хочу посетить';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return 'Не удалось добавить в «Хочу посетить»: $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return 'Добавлено в список желаний: $name';
  }

  @override
  String get nearbySheetWishlistedAction => 'Хочу посетить';

  @override
  String get nearbyTitle => 'Рядом';

  @override
  String get nearbyAddPlace => 'Добавить место';

  @override
  String get nearbyHeadingMode => 'Режим направления';

  @override
  String get nearbySearchThisArea => 'Искать здесь';

  @override
  String get onThisDayEmptySubtitle =>
      'Когда вы добавите воспоминания, они будут появляться здесь в будущие годовщины.';

  @override
  String get onThisDayEmptyTitle => 'Нет воспоминаний об этом дне';

  @override
  String get onThisDayExploreAdd => 'Исследовать и добавить воспоминания';

  @override
  String get onThisDayTitle => 'В этот день';

  @override
  String get onboardingGetStarted => 'Начать';

  @override
  String get onboardingNext => 'Далее';

  @override
  String get onboardingPage1Subtitle =>
      'Отмечайте места, где вы были, и сохраняйте связанные с ними воспоминания.';

  @override
  String get onboardingPage1Title => 'Ваша жизнь на карте';

  @override
  String get onboardingPage2Subtitle =>
      'Находите места рядом, сохраняйте их или превращайте момент в воспоминание за несколько секунд.';

  @override
  String get onboardingPage2Title => 'Что находится рядом';

  @override
  String get onboardingPage3Subtitle =>
      'Всё остаётся на этом устройстве, пока вы сами не создадите резервную копию или не поделитесь данными.';

  @override
  String get onboardingPage3Title => 'Ваши воспоминания остаются личными';

  @override
  String get onboardingSkip => 'Пропустить';

  @override
  String get poiAddFirstMemory => 'Добавьте первое воспоминание об этом месте.';

  @override
  String get poiAddMemory => 'Добавить воспоминание';

  @override
  String get poiAddedByYou => 'Добавлено вами';

  @override
  String get poiDeletePlace => 'Переместить место в корзину?';

  @override
  String poiDeletePlaceMessage(Object name) {
    return 'Удалить «$name»? Все связанные воспоминания и фотографии будут потеряны.';
  }

  @override
  String get poiFromTouristDatabase => 'Из туристической базы';

  @override
  String get poiLoadingOnlineDetails => 'Загружаем данные из интернета…';

  @override
  String get poiLoadingDetails => 'Загружаем подробности…';

  @override
  String get poiMemories => 'Воспоминания';

  @override
  String get poiNoCachedDescriptionTitle =>
      'Описание этого места ещё не сохранено.';

  @override
  String get poiNoCachedDescriptionBody =>
      'Подключитесь к интернету, чтобы загрузить подробности из онлайн-источников.';

  @override
  String get poiNoMemoriesYet => 'Воспоминаний пока нет';

  @override
  String poiPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
      many: '$count фото',
      few: '$count фото',
      one: '1 фото',
    );
    return '$_temp0';
  }

  @override
  String get poiPlanned => 'Запланировано';

  @override
  String get poiQuickAdd => 'Быстро сохранить';

  @override
  String get poiReadMore => 'Читать дальше';

  @override
  String get poiShowLess => 'Свернуть';

  @override
  String get poiVisitPlanTitle => 'Посещения и планы';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name: $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return 'Нельзя изменить статус $currentStatus на $targetStatus.';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return 'С местом $placeName связаны воспоминания, поэтому его статус нельзя снять.';
  }

  @override
  String get poiTouristSpot => 'Достопримечательность';

  @override
  String get poiTypeFood => 'Еда';

  @override
  String get poiTypeGeneral => 'Другое';

  @override
  String get poiTypeLandmark => 'Достопримечательность';

  @override
  String get poiTypeMarket => 'Рынок';

  @override
  String get poiTypeMonument => 'Памятник';

  @override
  String get poiTypeMuseum => 'Музей';

  @override
  String get poiTypeNature => 'Природа';

  @override
  String get poiTypeOther => 'Другое';

  @override
  String get poiTypePark => 'Парк';

  @override
  String get poiTypePlaceMemoryAnchor => 'Место';

  @override
  String get poiTypeReligious => 'Религиозный объект';

  @override
  String get poiVisited => 'Посещено';

  @override
  String get poiWishlist => 'Хочу посетить';

  @override
  String get quickAddAutoTitleHint =>
      'Создаётся автоматически из названия места.';

  @override
  String get quickAddAddDetails => 'Добавить подробности';

  @override
  String get quickAddAutoTitleLabel => 'Сохранено как';

  @override
  String get quickAddChangePhoto => 'Изменить';

  @override
  String get quickAddChooseFromGallery => 'Выбрать из галереи';

  @override
  String get quickAddChoosePhoto => 'Добавить фото';

  @override
  String get quickAddDefaultTitle => 'Воспоминание';

  @override
  String get quickAddNoteHelper => 'Короткой заметки достаточно.';

  @override
  String get quickAddNoteHint => 'Добавьте заметку (необязательно)';

  @override
  String get quickAddNoteTitle => 'Что произошло?';

  @override
  String get quickAddPhotoHint => 'Добавить фото (необязательно)';

  @override
  String get quickAddPhotoTitle => 'Фото';

  @override
  String get quickAddRating => 'Оценка';

  @override
  String get quickAddRatingTitle => 'Быстрая оценка';

  @override
  String get quickAddRemovePhoto => 'Удалить фото';

  @override
  String get quickAddSaveMemory => 'Сохранить воспоминание';

  @override
  String get quickAddSaved => 'Воспоминание сохранено.';

  @override
  String get quickAddSaving => 'Сохраняем…';

  @override
  String get quickAddSubtitle =>
      'Сохраните момент сейчас, а подробности добавьте позже.';

  @override
  String get quickAddTags => 'Быстрые теги';

  @override
  String get quickAddTakePhoto => 'Снять фото';

  @override
  String get quickAddTitle => 'Быстрое сохранение';

  @override
  String get quickMemorySheetNoDestinations => 'Направления не найдены';

  @override
  String get quickMemorySheetNoPois => 'Места не найдены';

  @override
  String get quickMemorySheetSearchHint => 'Поиск направлений или мест';

  @override
  String get quickMemorySheetSelectLocationFirst =>
      'Сначала выберите страну или направление.';

  @override
  String get quickMemorySheetTitle => 'Добавить воспоминание';

  @override
  String get memoryPlacePickerPlaceTitle => 'Выберите место';

  @override
  String get memoryPlacePickerDestinationTitle => 'Выбрать направление';

  @override
  String get memoryPlacePickerCountryTitle => 'Выберите страну';

  @override
  String get memoryPlacePickerWorldSubtitle => 'Весь мир';

  @override
  String get quickMemorySheetWithoutPoi => 'Добавить без места';

  @override
  String get quickMemorySheetWithoutPoiHint =>
      'Выберите место, добавьте новое или продолжите без него.';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return 'Не удалось открыть место: $error';
  }

  @override
  String get searchCountriesLabel => 'Страны';

  @override
  String searchCountryNotFound(Object countryId) {
    return 'Страна $countryId не найдена';
  }

  @override
  String get searchDiscoveryTip => 'Ищем в архиве и на карте.';

  @override
  String get searchHint => 'Поиск воспоминаний, поездок, направлений и мест';

  @override
  String get searchLoad => 'Загрузить';

  @override
  String searchNoLocalResultsFor(Object query) {
    return 'Нет локальных результатов по запросу «$query»';
  }

  @override
  String searchNoResultsFor(Object query) {
    return 'По запросу «$query» ничего не найдено';
  }

  @override
  String get searchNoVisitedCountries => 'Посещённых стран пока нет';

  @override
  String get searchOpen => 'Открыть';

  @override
  String searchPlaceAdded(Object name) {
    return '$name добавлено.';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Загружено $count места.',
      many: 'Загружено $count мест.',
      few: 'Загружено $count места.',
      one: 'Загружено $count место.',
    );
    return 'Добавлено место: $name. $_temp0';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name уже существует.';
  }

  @override
  String get searchDestinationsLabel => 'Направления';

  @override
  String get searchPoisLabel => 'Места';

  @override
  String searchPopulation(Object population) {
    return 'Население: $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Стамбул';

  @override
  String get searchQuickChipMonument => 'Памятник';

  @override
  String get searchQuickChipMuseum => 'Музей';

  @override
  String get searchQuickChipParis => 'Париж';

  @override
  String get searchQuickChipTurkey => 'Турция';

  @override
  String get searchQuickSearch => 'Быстрый поиск';

  @override
  String get searchTitle => 'Поиск';

  @override
  String get searchRecentSearches => 'Недавние запросы';

  @override
  String get searchRemoveRecent => 'Удалить недавний запрос';

  @override
  String get searchStartExploring => 'Начните исследовать свою карту.';

  @override
  String get searchVisitedCountries => 'Посещённые страны';

  @override
  String searchVisitedCountriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Посещённые страны ($count)',
      many: 'Посещённые страны ($count)',
      few: 'Посещённые страны ($count)',
      one: 'Посещённая страна ($count)',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackup => 'Резервная копия';

  @override
  String get settingsContentSubtitle =>
      'Описания мест сначала показываются на выбранном языке приложения, а при его отсутствии — на английском.';

  @override
  String get settingsContentTitle => 'Язык контента';

  @override
  String get settingsDebugDatabase => 'Отладка базы данных';

  @override
  String get settingsGlobeDay => 'День';

  @override
  String get settingsGlobeNight => 'Ночь';

  @override
  String get settingsGlobeSubtitle =>
      'Выберите, в каком режиме открывать 3D-глобус: дневном или ночном.';

  @override
  String get settingsGlobeTitle => 'Вид глобуса';

  @override
  String get settingsImportMemories => 'Импорт воспоминаний';

  @override
  String get settingsLanguageChinese => 'Упрощённый китайский';

  @override
  String get settingsLanguageEnglish => 'Английский';

  @override
  String get settingsLanguageFrench => 'Французский';

  @override
  String get settingsLanguageGerman => 'Немецкий';

  @override
  String get settingsLanguageJapanese => 'Японский';

  @override
  String get settingsLanguageKorean => 'Корейский';

  @override
  String get settingsLanguagePortuguese => 'Португальский';

  @override
  String get settingsLanguageSpanish => 'Испанский';

  @override
  String get settingsLanguageSubtitle =>
      'Выберите «Системный» или один из поддерживаемых языков интерфейса.';

  @override
  String get settingsLanguageSystem => 'Системный';

  @override
  String get settingsLanguageTitle => 'Язык приложения';

  @override
  String get settingsLanguageTurkish => 'Турецкий';

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsToolsTitle => 'Инструменты';

  @override
  String get statsActivityTitle => 'Активность';

  @override
  String get statsDestinationsCount => 'Направления';

  @override
  String statsDestinationCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count направления',
      many: '$count направлений',
      few: '$count направления',
      one: '1 направление',
    );
    return '$_temp0';
  }

  @override
  String get statsCountriesCount => 'Страны';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '$visited из $total стран';
  }

  @override
  String get statsCoverageTitle => 'Охват';

  @override
  String get statsCurrentStreak => 'Текущая серия';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count дня',
      many: '$count дней',
      few: '$count дня',
      one: '1 день',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => 'Отладка базы данных';

  @override
  String get statsLongestStreak => 'Самая длинная серия';

  @override
  String get statsMemoriesCount => 'Воспоминания';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count воспоминания',
      many: '$count воспоминаний',
      few: '$count воспоминания',
      one: '1 воспоминание',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => 'По месяцам';

  @override
  String get statsMostActiveMonth => 'Лучший месяц';

  @override
  String get statsMostPhotographedTitle => 'Чаще всего на фото';

  @override
  String get statsNoMemoriesSubtitle =>
      'Добавьте воспоминания, чтобы увидеть активность и привычки в поездках.';

  @override
  String get statsNoMemoriesTitle => 'Здесь появится ваша статистика';

  @override
  String get statsOverviewTitle => 'Обзор';

  @override
  String statsPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
      many: '$count фото',
      few: '$count фото',
      one: '1 фото',
    );
    return '$_temp0';
  }

  @override
  String get statsPhotosCount => 'Фото';

  @override
  String statsPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count места',
      many: '$count мест',
      few: '$count места',
      one: '1 место',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => 'Места';

  @override
  String get statsPlanned => 'Запланировано';

  @override
  String get statsRecentlyVisited => 'Недавно посещённые';

  @override
  String get statsSettingsTooltip => 'Открыть настройки';

  @override
  String get statsStreaksTitle => 'Серии';

  @override
  String get statsThisMonth => 'В этом месяце';

  @override
  String get statsThisYear => 'В этом году';

  @override
  String get statsTitle => 'Статистика';

  @override
  String get statsTopCategoriesTitle => 'Популярные категории';

  @override
  String get statsTopDestinationsTab => 'Направления';

  @override
  String get statsTopListEmpty =>
      'Добавьте больше воспоминаний, чтобы увидеть рейтинг.';

  @override
  String get statsTopPlacesTab => 'Места';

  @override
  String get statsTopSpotsTitle => 'Любимые места';

  @override
  String get statsVisited => 'Посещено';

  @override
  String get statsWishlist => 'Хочу посетить';

  @override
  String get statsWorldCoverage => 'Охват мира';

  @override
  String get travelMapDetails => 'Подробнее';

  @override
  String get travelMapLoadingPois => 'Загружаем места…';

  @override
  String get travelMapPlaceNotFound => 'Место не найдено';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count места',
      many: '$count мест',
      few: '$count места',
      one: '1 место',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Загружено $count достопримечательности',
      many: 'Загружено $count достопримечательностей',
      few: 'Загружено $count достопримечательности',
      one: 'Загружена $count достопримечательность',
    );
    return '$_temp0';
  }

  @override
  String get travelMapSearchHint => 'Искать места';

  @override
  String get travelPlaceFilterAll => 'Все';

  @override
  String get destinationLoadingPlacesSubtitle =>
      'Загружаются места в этом направлении.';

  @override
  String get travelPlaceLoadingPoisTitle => 'Загружаем места…';

  @override
  String get travelPlaceNoPlacesFoundTitle => 'Места не найдены';

  @override
  String get travelPlaceNoPoisSubtitle =>
      'Доступных мест пока нет. Потяните вниз, чтобы обновить.';

  @override
  String get travelPlaceRefreshingPois => 'Обновляем места…';

  @override
  String get travelPlaceSearchHint => 'Искать места';

  @override
  String get destinationTitleFallback => 'Направление';

  @override
  String get commonCreate => 'Создать';

  @override
  String get commonEdit => 'Изменить';

  @override
  String get commonRemove => 'Убрать';

  @override
  String get commonSave => 'Сохранить';

  @override
  String get tripLabel => 'Поездка';

  @override
  String get tripsLabel => 'Поездки';

  @override
  String get tripNewDialogTitle => 'Новая поездка';

  @override
  String get tripEditDialogTitle => 'Изменить поездку';

  @override
  String get tripTitleHint => 'Название поездки';

  @override
  String get tripSelectTitle => 'Выбрать поездку';

  @override
  String get tripNew => 'Новая поездка';

  @override
  String get tripBrowse => 'Все поездки';

  @override
  String get tripRecent => 'Недавние поездки';

  @override
  String get tripsSearchHint => 'Поиск поездок';

  @override
  String get tripsEmptyTitle => 'Поездок пока нет';

  @override
  String get tripsEmptySubtitle =>
      'Создайте первую поездку, чтобы объединить воспоминания.';

  @override
  String get tripsSearchEmptyTitle => 'Подходящих поездок нет';

  @override
  String get tripsSearchEmptySubtitle =>
      'Попробуйте другое название или очистите поиск.';

  @override
  String get tripNoMemories => 'Воспоминаний пока нет';

  @override
  String get tripDeleteTitle => 'Переместить поездку в корзину?';

  @override
  String get tripDeleteBody =>
      'Поездка будет храниться в корзине 30 дней. Воспоминания останутся в вашей коллекции.';

  @override
  String get tripNotFound => 'Поездка не найдена';

  @override
  String get tripMemoriesTitle => 'Воспоминания';

  @override
  String get tripChangeCover => 'Изменить обложку';

  @override
  String tripCreatedOn(Object date) {
    return 'Создано $date';
  }

  @override
  String get tripCreateBook => 'Создать книгу путешествия';

  @override
  String get tripSummary => 'Итоги поездки';

  @override
  String get tripDateRange => 'Даты поездки';

  @override
  String get tripDateStart => 'Начало';

  @override
  String get tripDateEnd => 'Конец';

  @override
  String get tripEditMemories => 'Изменить воспоминания';

  @override
  String get tripMemoryRemoved => 'Воспоминание удалено из этой поездки.';

  @override
  String get tripAddExistingMemory => 'Добавить воспоминание';

  @override
  String get tripChooseMemory => 'Выберите воспоминание';

  @override
  String get tripChooseMemorySubtitle =>
      'Добавьте в поездку существующее воспоминание. Если оно относится к другой поездке, оно будет перемещено сюда.';

  @override
  String get tripMemoryAdded => 'Воспоминание добавлено в поездку.';

  @override
  String get tripNoAvailableMemories => 'Нет воспоминаний для добавления';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      'Все воспоминания из вашей библиотеки уже относятся к этой поездке.';

  @override
  String get tripNoPhotos => 'Фотографий поездки пока нет';

  @override
  String get tripCoverPickerTitle => 'Выберите обложку поездки';

  @override
  String get tripCoverPickerSubtitle =>
      'Выберите фотографию, уже используемую в этой поездке.';

  @override
  String get tripTravelBookSoon => 'Книга путешествия скоро появится здесь.';

  @override
  String get tripFilterEmpty =>
      'Для этого фильтра поездки воспоминаний пока нет.';

  @override
  String get tripFilterClear => 'Сбросить фильтр поездки';

  @override
  String get tripAllMemories => 'Все воспоминания';

  @override
  String get triplessMemories => 'Воспоминания без поездки';

  @override
  String get statsTopTripsTitle => 'Лучшие поездки';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count воспоминания',
      many: '$count воспоминаний',
      few: '$count воспоминания',
      one: '$count воспоминание',
    );
    return '$_temp0';
  }

  @override
  String tripPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фотографии',
      many: '$count фотографий',
      few: '$count фотографии',
      one: '$count фотография',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count места',
      many: '$count мест',
      few: '$count места',
      one: '$count место',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => 'Поделиться картой';

  @override
  String get shareMapFormatSection => 'Формат';

  @override
  String get shareMapThemeSection => 'Тема';

  @override
  String get shareMapLayersSection => 'Слои';

  @override
  String get shareMapStatsSection => 'Статистика';

  @override
  String get shareMapTitleSection => 'Заголовок';

  @override
  String get shareMapFormatPost => 'Публикация';

  @override
  String get shareMapFormatStory => 'История';

  @override
  String get shareMapThemeDark => 'Тёмная';

  @override
  String get shareMapThemeLight => 'Светлая';

  @override
  String get shareMapExplored => 'Исследовано';

  @override
  String get shareMapDefaultTitle => 'Моя карта путешествий';

  @override
  String get shareMapSave => 'Сохранить';

  @override
  String get shareMapShare => 'Поделиться';

  @override
  String get shareMapSavedToGallery => 'Сохранено в галерею';

  @override
  String get shareMapExportFailed =>
      'Не удалось экспортировать карту. Повторите попытку.';

  @override
  String get shareMapCtaTitle => 'Поделитесь картой путешествий';

  @override
  String get shareMapCtaSubtitle =>
      'Создайте постер с картой, которым можно поделиться';

  @override
  String get galleryTitle => 'Фотогалерея';

  @override
  String get galleryAllPhotos => 'Все фотографии';

  @override
  String get galleryAll => 'Все';

  @override
  String get galleryFilterCountry => 'Страна';

  @override
  String get galleryFilterDestination => 'Направление';

  @override
  String get galleryFilterPlace => 'Место';

  @override
  String get galleryFilterTrip => 'Поездка';

  @override
  String get galleryFilterSearchHint => 'Искать фильтры';

  @override
  String get galleryFilterNoResults => 'Подходящих вариантов нет.';

  @override
  String get galleryEmptyTitle => 'Фотографий пока нет';

  @override
  String get galleryEmptySubtitle =>
      'Добавьте фотографии к воспоминанию, чтобы увидеть их здесь.';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return 'Нет фотографий для $name';
  }

  @override
  String get galleryFilteredEmptySubtitle => 'Попробуйте другой фильтр.';

  @override
  String get galleryClearFilter => 'Сбросить фильтр';

  @override
  String get galleryLoadMoreFailed => 'Не удалось загрузить фотографии.';

  @override
  String get galleryViewerNotFound => 'Эта фотография больше недоступна.';

  @override
  String get galleryViewerInfo => 'Информация о фото';

  @override
  String get galleryViewerMemory => 'Воспоминание';

  @override
  String get galleryViewerExternalMapsMessage =>
      'Сохранённые координаты откроются в другом приложении карт за пределами Travel Archive.';

  @override
  String get galleryViewerShowOnMap => 'Показать на карте';

  @override
  String get galleryViewerMapAction => 'Открыть в картах';

  @override
  String get galleryViewerMapFailed => 'Не удалось открыть карты.';

  @override
  String get externalMapsDialogTitle => 'Открыть внешнее приложение карт?';

  @override
  String get offlineMapNotice =>
      'Вы просматриваете скачанную карту. Обновления из интернета не показаны.';

  @override
  String get travelBookPreviewTitle => 'Книга путешествия';

  @override
  String get travelBookEmptyTitle => 'В книге пока нет страниц';

  @override
  String get travelBookEmptySubtitle =>
      'Добавьте хотя бы одно воспоминание, чтобы превратить поездку в книгу.';

  @override
  String get travelBookSummaryTitle => 'Итоги поездки';

  @override
  String get travelBookMemories => 'Воспоминания';

  @override
  String get travelBookPhotos => 'Фото';

  @override
  String get travelBookPlaces => 'Места';

  @override
  String get travelBookCountries => 'Страны';

  @override
  String get travelBookSavePdf => 'Сохранить PDF';

  @override
  String get travelBookSharePdf => 'Поделиться PDF';

  @override
  String get travelBookSavingPdf => 'Подготавливаем PDF…';

  @override
  String get travelBookPdfSaved => 'PDF сохранён.';

  @override
  String get travelBookPdfFailed => 'Не удалось экспортировать PDF.';

  @override
  String get travelBookLoading => 'Создаём вашу книгу…';

  @override
  String get travelBookBackCover => 'Создано в Travel Archive';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return 'Страница $current из $total';
  }

  @override
  String get travelBookCreateTitle => 'Создать книгу путешествия';

  @override
  String get travelBookCreateFailed => 'Не удалось создать книгу путешествий.';

  @override
  String get travelBookJourneyMapTitle => 'Карта путешествия';

  @override
  String get travelBookUnavailableTitle => 'Книга путешествия недоступна';

  @override
  String get travelBookUnavailableSubtitle =>
      'Не удалось загрузить эту поездку для создания книги.';

  @override
  String get travelBookNoTripMemoriesTitle => 'В поездке пока нет воспоминаний';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      'Перед созданием книги добавьте в поездку хотя бы одно воспоминание.';

  @override
  String get travelBookBackToTrip => 'Вернуться к поездке';

  @override
  String get travelBookWizardChooseMemoriesTitle => 'Выбрать воспоминания';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      'Используйте все воспоминания или выберите нужные для книги.';

  @override
  String get travelBookWizardChooseThemeTitle => 'Выберите тему';

  @override
  String get travelBookWizardChooseThemeSubtitle =>
      'Выберите визуальный стиль будущей книги.';

  @override
  String get travelBookWizardPickCoverTitle => 'Выбрать обложку';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      'Выберите фото для обложки или позвольте Travel Archive выбрать его.';

  @override
  String get travelBookWizardAddSubtitleTitle => 'Добавьте подзаголовок';

  @override
  String get travelBookWizardAddSubtitleSubtitle =>
      'При желании добавьте короткий подзаголовок на обложку.';

  @override
  String get travelBookWizardMapPagesTitle => 'Страницы с картой';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      'Решите, добавлять ли в книгу автоматически созданные карты маршрута.';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return 'Воспоминаний: $memories · Доступно фото: $photos';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle =>
      'Использовать все воспоминания из поездки';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      'Выключите, чтобы выбрать для книги отдельные воспоминания.';

  @override
  String get travelBookWizardAllIncludedTitle => 'В книгу войдёт вся поездка';

  @override
  String get travelBookWizardAllIncludedSubtitle =>
      'Вы можете изменить выбор перед созданием книги.';

  @override
  String get travelBookWizardNoPhotosTitle => 'В выбранном нет фотографий';

  @override
  String get travelBookWizardNoPhotosSubtitle =>
      'Можно создать книгу сейчас, а обложку выбрать позже.';

  @override
  String get travelBookWizardCoverSubtitleLabel => 'Подзаголовок обложки';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      'Необязательно. Коротко передайте настроение, сезон или контекст.';

  @override
  String get travelBookWizardCoverSubtitleHint =>
      'Например: Тихая неделя у моря';

  @override
  String get travelBookWizardNoSubtitle => 'Без подзаголовка';

  @override
  String get travelBookWizardInsertMapPagesTitle => 'Добавлять умные карты';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      'Добавляйте карты маршрута, когда поездка охватывает достаточное расстояние.';

  @override
  String get travelBookWizardGenerationSummaryTitle => 'Что будет создано';

  @override
  String get travelBookWizardCoverAutoNoPhoto =>
      'Автоматически (фото не выбрано)';

  @override
  String get travelBookWizardCoverAuto => 'Автоматически';

  @override
  String get travelBookWizardCoverCustomPhoto => 'Своя фотография';

  @override
  String get travelBookWizardMapsEnabled => 'Включены';

  @override
  String get travelBookWizardMapsDisabled => 'Выключены';

  @override
  String get travelBookDatesUnavailable => 'Даты недоступны';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return 'Шаг $current из $total';
  }

  @override
  String get travelBookWizardBack => 'Назад';

  @override
  String get travelBookWizardNext => 'Далее';

  @override
  String get travelBookWizardCreateBook => 'Создать книгу';

  @override
  String get travelBookThemeMinimalName => 'Минимализм';

  @override
  String get travelBookThemeMinimalDescription =>
      'Чистый, современный и сдержанный стиль. Лучше всего подходит для книг, где главное — фотографии.';

  @override
  String get travelBookThemeVintageName => 'Винтаж';

  @override
  String get travelBookThemeVintageDescription =>
      'Более тёплый архивный стиль, с мягкими рамками и фактурой бумаги.';

  @override
  String get travelBookThemeModernMagazineName => 'Современный журнал';

  @override
  String get travelBookThemeModernMagazineDescription =>
      'Выразительный редакционный стиль с более высоким контрастом и смелой компоновкой.';

  @override
  String get travelBookAutomaticCoverTitle => 'Автоматическая обложка';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      'Используйте обложку поездки или позвольте Travel Archive выбрать фото.';

  @override
  String get travelBookSelectedMemoryPhoto => 'Выбранное фото воспоминания';

  @override
  String travelBookPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
      many: '$count фото',
      few: '$count фото',
      one: '$count фото',
    );
    return '$_temp0';
  }

  @override
  String travelBookMemoriesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрано $count воспоминания',
      many: 'Выбрано $count воспоминаний',
      few: 'Выбрано $count воспоминания',
      one: 'Выбрано 1 воспоминание',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => 'Изменить книгу путешествия';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Книга создана заново с $count предупреждениями.',
      many: 'Книга создана заново с $count предупреждениями.',
      few: 'Книга создана заново с $count предупреждениями.',
      one: 'Книга создана заново с $count предупреждением.',
      zero: 'Книга путешествий создана заново.',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed =>
      'Не удалось создать книгу путешествий заново.';

  @override
  String get travelBookReorderFailed => 'Не удалось изменить порядок страниц.';

  @override
  String get travelBookManualMemoryPageAdded =>
      'Страница воспоминания добавлена.';

  @override
  String get travelBookManualMapPageAdded => 'Страница с картой добавлена.';

  @override
  String get travelBookManualQuotePageAdded => 'Текстовая страница добавлена.';

  @override
  String get travelBookAddPageFailed => 'Не удалось добавить страницу.';

  @override
  String get travelBookAddQuotePageDialogTitle => 'Добавить текстовую страницу';

  @override
  String get travelBookAddQuotePageDialogHint => 'Напишите текст';

  @override
  String get travelBookAddQuotePlaceholder => 'Напишите текст.';

  @override
  String get travelBookProjectNotFoundTitle => 'Книга путешествий не найдена';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      'Возможно, этот проект был удалён или его создание не завершилось.';

  @override
  String get travelBookBackToTrips => 'Вернуться к поездкам';

  @override
  String get travelBookPagesTitle => 'Страницы';

  @override
  String get travelBookSavingOrder => 'Сохраняем порядок…';

  @override
  String get travelBookNoPagesGenerated => 'Страниц пока нет.';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count страницы',
      many: '$count страниц',
      few: '$count страницы',
      one: '$count страница',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => 'Карты включены';

  @override
  String get travelBookMapsOff => 'Карты выключены';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: 'Выбрано $memories воспоминания',
      many: 'Выбрано $memories воспоминаний',
      few: 'Выбрано $memories воспоминания',
      one: 'Выбрано 1 воспоминание',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: 'Готово $photos фото',
      many: 'Готово $photos фото',
      few: 'Готово $photos фото',
      one: 'Готово 1 фото',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories =>
      'Загружаем выбранные воспоминания и фото…';

  @override
  String get travelBookSourceMemoriesLoadFailed =>
      'Не удалось загрузить выбранные воспоминания.';

  @override
  String get travelBookRegenerateAll => 'Создать всё заново';

  @override
  String get travelBookAddPageTitle => 'Добавить страницу';

  @override
  String get travelBookAddPageButton => 'Добавить';

  @override
  String get travelBookExportPdf => 'Экспортировать в PDF';

  @override
  String get travelBookInspect => 'Проверить';

  @override
  String get travelBookManualTag => 'Своя страница';

  @override
  String get travelBookAddMemoryPageTitle => 'Страница воспоминания';

  @override
  String get travelBookAddMemoryPageSubtitle =>
      'Создайте страницу из одного из выбранных воспоминаний.';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle =>
      'В выбранных воспоминаниях нет фото для страницы.';

  @override
  String get travelBookAddMapPageTitle => 'Страница с картой';

  @override
  String get travelBookAddMapPageSubtitle =>
      'Добавьте обзор маршрута на основе выбранных воспоминаний.';

  @override
  String get travelBookAddMapPageDisabledSubtitle =>
      'Для страницы с картой нет координат.';

  @override
  String get travelBookAddQuotePageTitle => 'Текстовая страница';

  @override
  String get travelBookAddQuotePageSubtitle =>
      'Добавьте свободный текст между главами воспоминаний.';

  @override
  String get travelBookChooseMemory => 'Выбрать воспоминание';

  @override
  String get travelBookChoosePhoto => 'Выбрать фото';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return 'Место для фото $slot';
  }

  @override
  String get travelBookTapChoosePhoto => 'Нажмите, чтобы выбрать фото';

  @override
  String get travelBookUserSelectedPhoto => 'Фото, выбранное вами';

  @override
  String get travelBookGeneratedPhoto => 'Фото, выбранное автоматически';

  @override
  String get travelBookReset => 'Сбросить';

  @override
  String get travelBookPageInspectorTitle => 'Сведения о странице';

  @override
  String get travelBookTemplateSectionTitle => 'Шаблон';

  @override
  String get travelBookPhotosSectionTitle => 'Фото';

  @override
  String get travelBookTextSectionTitle => 'Текст';

  @override
  String get travelBookRemovePage => 'Удалить страницу';

  @override
  String get travelBookSaveChangesFailed =>
      'Не удалось сохранить изменения страницы.';

  @override
  String travelBookEditFieldTitle(Object field) {
    return 'Изменить: $field';
  }

  @override
  String get travelBookRemovePageTitle => 'Удалить страницу?';

  @override
  String get travelBookRemovePageSubtitle =>
      'Страница будет удалена из книги. Позже можно добавить новую.';

  @override
  String get travelBookTemplateCoverHero => 'Обложка с главным фото';

  @override
  String get travelBookTemplateSummary => 'Итоги';

  @override
  String get travelBookTemplateFullBleed => 'Фото на весь лист';

  @override
  String get travelBookTemplateHeroCaption => 'Главное фото с подписью';

  @override
  String get travelBookTemplateDuo => 'Два фото';

  @override
  String get travelBookTemplateQuad => 'Четыре фото';

  @override
  String get travelBookTemplateMap => 'Карта';

  @override
  String get travelBookTemplateQuote => 'Текст';

  @override
  String get travelBookTemplateBack => 'Задняя обложка';

  @override
  String get travelBookFieldTitle => 'Заголовок';

  @override
  String get travelBookFieldSubtitle => 'Подзаголовок';

  @override
  String get travelBookFieldDate => 'Дата';

  @override
  String get travelBookFieldNote => 'Заметка';

  @override
  String get travelBookFieldQuote => 'Текст';

  @override
  String get travelBookFieldLocation => 'Место';

  @override
  String get travelBookFieldBranding => 'Брендинг';

  @override
  String get travelBookStatusDraft => 'Черновик';

  @override
  String get travelBookStatusGenerating => 'Создаётся';

  @override
  String get travelBookStatusReady => 'Готово';

  @override
  String get travelBookStatusExporting => 'Экспортируется';

  @override
  String get travelBookStatusFailed => 'Ошибка';

  @override
  String get travelBookPageKindCover => 'Обложка';

  @override
  String get travelBookPageKindSummary => 'Итоги';

  @override
  String get travelBookPageKindMemory => 'Воспоминание';

  @override
  String get travelBookPageKindMap => 'Карта';

  @override
  String get travelBookPageKindQuote => 'Текст';

  @override
  String get travelBookPageKindBack => 'Задняя обложка';

  @override
  String get travelBookExportSaveSubtitle => 'Сохраните копию на устройстве.';

  @override
  String get travelBookExportShareSubtitle =>
      'Отправьте готовую книгу путешествий через другое приложение.';

  @override
  String get permissionLocationTitle => 'Доступ к геопозиции';

  @override
  String get permissionLocationWhy => 'Зачем нужна геопозиция:';

  @override
  String get permissionLocationNearby => 'Показывать места рядом';

  @override
  String get permissionLocationAccurateMemories =>
      'Сохранять воспоминания с точной геопозицией';

  @override
  String get permissionLocationFasterMemories =>
      'Помогать быстрее создавать воспоминания';

  @override
  String get permissionLocationPrivacy =>
      'Геопозиция используется на этом устройстве, чтобы показывать места рядом.';

  @override
  String get permissionNotNow => 'Не сейчас';

  @override
  String get permissionPhotoTitle => 'Доступ к фото';

  @override
  String get permissionPhotoWhy => 'Зачем нужен доступ к фото:';

  @override
  String get permissionPhotoImportPast =>
      'Импортировать выбранные фотографии из поездок';

  @override
  String get permissionPhotoAddToMemories =>
      'Добавлять фотографии к воспоминаниям';

  @override
  String get permissionPhotoBackupRestore =>
      'Добавлять фото при резервном копировании и восстановлении';

  @override
  String get permissionPhotoPrivacy =>
      'Фото остаются на этом устройстве, пока вы сами не создадите копию или не поделитесь ими.';

  @override
  String get countrySurfaceRegions => 'Регионы';

  @override
  String get countrySurfaceDestinations => 'Направления';

  @override
  String get travelMapGettingLocation => 'Определяем ваше местоположение…';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      'Вы находитесь за пределами выбранного направления. Нажмите и удерживайте карту, чтобы добавить место.';

  @override
  String travelMapNewPlacesFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Найдено $count нового места',
      many: 'Найдено $count новых мест',
      few: 'Найдено $count новых места',
      one: 'Найдено $count новое место',
    );
    return '$_temp0';
  }

  @override
  String get travelMapPoiAlreadySaved => 'Уже сохранено';

  @override
  String get commonUndo => 'Отменить';

  @override
  String get commonRedo => 'Повторить';

  @override
  String get commonClose => 'Закрыть';

  @override
  String get a11yPreviousPhoto => 'Предыдущее фото';

  @override
  String get a11yNextPhoto => 'Следующее фото';

  @override
  String get a11yZoomIn => 'Увеличить';

  @override
  String get a11yZoomOut => 'Уменьшить';

  @override
  String get a11yResetZoom => 'Сбросить масштаб';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current из $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return 'Масштаб $percent%';
  }

  @override
  String get a11yBrowseCountries => 'Просмотреть страны';

  @override
  String get a11yBrowseList => 'Просмотреть список';

  @override
  String get a11yShowOnMap => 'Показать на карте';

  @override
  String get a11yOpenCountry => 'Открыть страну';

  @override
  String get a11yMapView => 'Карта';

  @override
  String get a11yMapViewHint => 'Просмотреть места списком.';

  @override
  String get a11yExpandList => 'Развернуть список';

  @override
  String get a11yCollapseList => 'Свернуть список';

  @override
  String get a11yMoveUp => 'Переместить выше';

  @override
  String get a11yMoveDown => 'Переместить ниже';

  @override
  String get a11ySelected => 'Выбрано';

  @override
  String get a11yCountryListTitle => 'Страны';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count страны',
      many: '$count стран',
      few: '$count страны',
      one: '$count страна',
      zero: 'Нет стран',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => 'Исследуйте свой мир';

  @override
  String get atlasTopSubtitle => 'Ваши воспоминания оживают на карте.';

  @override
  String get atlasSearchTooltip => 'Поиск';

  @override
  String get atlasTuneTooltip => 'Изменить вид';

  @override
  String get atlasModeDay => 'Дневной режим';

  @override
  String get atlasModeNight => 'Ночной режим';

  @override
  String get atlasCountryCta => 'Исследовать';

  @override
  String get geographicInfoCta => 'Открыть путеводитель';

  @override
  String get geographicInfoCountryTitle => 'Путеводитель по стране';

  @override
  String get geographicInfoGuideTitle => 'Путеводитель';

  @override
  String get geographicInfoDestinationTitle => 'Путеводитель';

  @override
  String get geographicInfoCountryLabel => 'Страна';

  @override
  String get geographicInfoDestinationLabel => 'Направление';

  @override
  String geographicInfoNamedGuide(String name) {
    return 'Путеводитель: $name';
  }

  @override
  String get geographicInfoVisitedPlaces => 'Посещённые места';

  @override
  String get geographicInfoVisitedDestinations => 'Посещённые направления';

  @override
  String get geographicInfoExploreMap => 'Открыть на карте';

  @override
  String get atlasCountryLoading => 'Загружаем ваш архив…';

  @override
  String get atlasCountryCopyWithMemories =>
      'Направление, наполненное воспоминаниями.';

  @override
  String get atlasCountryCopyPlanned => 'Новое направление в ваших планах.';

  @override
  String get atlasCountryCopyWishlist =>
      'Одно из мест, где вы хотите однажды побывать.';

  @override
  String get atlasCountryCopyEmpty =>
      'Здесь появятся ваши воспоминания об этой стране.';

  @override
  String get atlasCountryMetricMemories => 'Воспоминания';

  @override
  String get atlasCountryMetricDestinations => 'Направления';

  @override
  String get atlasCountryMetricPlaces => 'Места';

  @override
  String get memoryDeleteWarning =>
      'Воспоминание будет храниться в корзине 30 дней. В течение этого времени его можно восстановить.';

  @override
  String get memoryMoveToTrashTitle =>
      'Переместить это воспоминание в корзину?';

  @override
  String get memoryMovedToTrash => 'Воспоминание перемещено в корзину.';

  @override
  String get memoryRestoreFailed => 'Не удалось восстановить воспоминание.';

  @override
  String get memoryPhotoRemoved => 'Фотография удалена из воспоминания.';

  @override
  String get memoryPhotoRestoreFailed => 'Не удалось восстановить фотографию.';

  @override
  String get memoryDestinationLinkRemoved =>
      'Связь с местом удалена. Направление сохранено.';

  @override
  String get memoryPlaceLinkRestoreFailed =>
      'Не удалось восстановить связь с местом.';

  @override
  String get memoryRemovedFromTrip => 'Воспоминание удалено из поездки.';

  @override
  String get memoryTripLinkRestoreFailed =>
      'Не удалось восстановить связь с поездкой.';

  @override
  String get memoryTripRequired =>
      'Создайте другую поездку, прежде чем перемещать это воспоминание.';

  @override
  String get memoryMoveToTripTitle => 'Переместить воспоминание в поездку';

  @override
  String get memoryMoveToTripSubtitle =>
      'Предыдущую привязку к поездке можно отменить.';

  @override
  String get memoryTripMoved => 'Воспоминание перемещено в поездку.';

  @override
  String get memoryTripAssignmentRestoreFailed =>
      'Не удалось восстановить назначение поездки.';

  @override
  String get memoryDeleteFailed =>
      'Не удалось переместить воспоминание в корзину.';

  @override
  String get memoryPhotoRemoveFailed => 'Не удалось удалить фотографию.';

  @override
  String get memoryPlaceLinkRemoveFailed =>
      'Не удалось удалить связь с местом.';

  @override
  String get memoryTripLinkRemoveFailed =>
      'Не удалось удалить связь с поездкой.';

  @override
  String get memoryMoveToTripFailed => 'Не удалось переместить воспоминание.';

  @override
  String get memoryRemoveFromTrip => 'Удалить из поездки';

  @override
  String get memoryMoveToAnotherTrip => 'Переместить в другую поездку';

  @override
  String get travelBookPageRemoved => 'Страница удалена.';

  @override
  String get travelBookMovedToTrash =>
      'Книга путешествия перемещена в корзину.';

  @override
  String get travelBookRestoreFailed =>
      'Не удалось восстановить книгу путешествий.';

  @override
  String get travelBookPreparingPdf => 'Подготовка PDF…';

  @override
  String exportPdfProgress(Object percent) {
    return 'Экспорт PDF… $percent%';
  }

  @override
  String get travelBookDeleteTitle =>
      'Переместить книгу путешествий в корзину?';

  @override
  String get travelBookDeleteWarning =>
      'Книгу, её страницы и связанные медиа можно восстановить в течение 30 дней. Исходная поездка и воспоминания не изменятся.';

  @override
  String get travelBookDeleteFailed =>
      'Не удалось переместить книгу путешествий в корзину.';

  @override
  String get backupMemories => 'Воспоминания';

  @override
  String backupMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count воспоминания',
      many: '$count воспоминаний',
      few: '$count воспоминания',
      one: '$count воспоминание',
    );
    return '$_temp0';
  }

  @override
  String backupTravelBookCount(int count) {
    return '$count книг путешествий';
  }

  @override
  String get backupInProgress => 'Создаём резервную копию…';

  @override
  String get backupPasswordTitle => 'Зашифрованная копия';

  @override
  String get backupPasswordWarning =>
      'Если забыть пароль от резервной копии, восстановить её будет невозможно.';

  @override
  String get backupPasswordRestoreInstruction =>
      'Введите пароль, чтобы восстановить эту резервную копию.';

  @override
  String get backupErrorPassword =>
      'Этот пароль не подходит к резервной копии.';

  @override
  String get backupErrorUnsupported =>
      'Эта версия резервной копии не поддерживается.';

  @override
  String get backupErrorMissing => 'Выбранный файл резервной копии не найден.';

  @override
  String get backupErrorStorage =>
      'Недостаточно свободного места для выполнения этого действия.';

  @override
  String get backupErrorCorrupted => 'Резервная копия повреждена или неполна.';

  @override
  String get backupErrorGeneric =>
      'Не удалось безопасно открыть эту резервную копию. Попробуйте другую копию.';

  @override
  String get backupErrorCreateGeneric =>
      'Не удалось создать резервную копию. Попробуйте ещё раз.';

  @override
  String get backupErrorBusy =>
      'Сейчас выполняется другая операция с данными. Попробуйте чуть позже.';

  @override
  String get backupErrorFileAccess =>
      'Не удалось прочитать или записать файл резервной копии. Проверьте доступ к файлам и свободное место.';

  @override
  String get backupPasswordLabel => 'Пароль';

  @override
  String get backupConfirmPasswordLabel => 'Повторите пароль';

  @override
  String get backupPasswordMismatch => 'Пароли не совпадают.';

  @override
  String get backupContinue => 'Продолжить';

  @override
  String get a11yRevealEntry => 'Показать пароль';

  @override
  String get a11yConcealEntry => 'Скрыть пароль';

  @override
  String get backupProgressPreparing => 'Подготавливаем резервную копию…';

  @override
  String get backupProgressAddingDatabase => 'Добавляем базу данных…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return 'Добавляем фото: $current из $total…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return 'Добавляем миниатюры: $current из $total…';
  }

  @override
  String get backupProgressAddingMetadata => 'Добавляем метаданные…';

  @override
  String get backupProgressCreatingArchive => 'Создаём архив резервной копии…';

  @override
  String get backupProgressComplete => 'Резервная копия готова.';

  @override
  String get backupProgressDerivingKey => 'Создаём ключ шифрования…';

  @override
  String get backupProgressEncrypting => 'Шифруем резервную копию…';

  @override
  String get backupProgressEncrypted => 'Зашифрованная копия готова.';

  @override
  String get backupProgressReading => 'Читаем резервную копию…';

  @override
  String get backupProgressRestoringDatabase => 'Восстанавливаем базу данных…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return 'Восстанавливаем фото: $current из $total…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return 'Восстанавливаем миниатюры: $current из $total…';
  }

  @override
  String get backupProgressFinalizing => 'Завершаем восстановление…';

  @override
  String get backupProgressRestoreComplete => 'Восстановление завершено.';

  @override
  String get backupProgressDecrypting => 'Расшифровываем резервную копию…';

  @override
  String get backupProgressVerified => 'Зашифрованная копия проверена.';

  @override
  String get travelMapSearchNewPlaces => 'Найти новые места';

  @override
  String get travelMapSwitchTo2d => 'Перейти к виду 2D';

  @override
  String get travelMapSwitchTo3d => 'Перейти к виду 3D';

  @override
  String get travelMapResetNorth => 'Сориентировать на север';

  @override
  String get travelMapFocusMyLocation => 'Перейти к моему местоположению';

  @override
  String get travelMapPlacePinHint =>
      'Перемещайте карту, чтобы установить метку.';

  @override
  String get travelMapChoosePlaceTitle => 'Это нужное место?';

  @override
  String get travelMapChoosePlaceBody =>
      'Выберите одно из мест на карте или добавьте свою метку.';

  @override
  String get commonSaved => 'Сохранено';

  @override
  String get travelMapAtlasDetail => 'Подробнее в Атласе';

  @override
  String get backupCreateEncrypted => 'Создать копию с паролем';

  @override
  String get memoryRemovePhoto => 'Удалить фото из воспоминания';

  @override
  String get tripCoverChanged => 'Обложка поездки изменена.';

  @override
  String get tripCoverChangeFailed => 'Не удалось изменить обложку поездки.';

  @override
  String get tripCoverRemoved => 'Обложка поездки удалена.';

  @override
  String get tripCoverRemoveFailed => 'Не удалось удалить обложку поездки.';

  @override
  String get tripMovedToTrash =>
      'Поездка перемещена в корзину. Воспоминания останутся в архиве.';

  @override
  String get tripRestoreFailed => 'Не удалось восстановить поездку.';

  @override
  String get tripDeleteFailed => 'Не удалось переместить поездку в корзину.';

  @override
  String get tripRemoveCover => 'Удалить обложку поездки';

  @override
  String poiTrashWarning(Object name) {
    return '$name будет храниться в Корзине 30 дней. Воспоминания сохранят связь с направлением, фотографии не будут удалены.';
  }

  @override
  String get poiMovedToTrash => 'Место перемещено в Корзину.';

  @override
  String get poiRestoreFailed => 'Не удалось восстановить место.';

  @override
  String get poiDeleteFailed => 'Не удалось переместить место в корзину.';

  @override
  String get poiVisitsTitle => 'Посещения';

  @override
  String get poiVisitsSubtitle =>
      'Исправьте дату или удалите посещение, добавленное вручную.';

  @override
  String get poiVisitFromMemory => 'Из воспоминания';

  @override
  String get poiVisitManual => 'Добавлено вручную';

  @override
  String get poiEditVisitDate => 'Изменить дату посещения';

  @override
  String get poiRemoveVisit => 'Удалить посещение';

  @override
  String get poiVisitUpdated => 'Посещение обновлено.';

  @override
  String get poiVisitUpdateFailed => 'Не удалось обновить посещение.';

  @override
  String get poiPhotoUnavailable => 'Фото недоступно';

  @override
  String get memoryRemoveSpecificPlace => 'Убрать место';

  @override
  String get restoreRecoveryBlockedMessage =>
      'Восстановление требует внимания. Ваши данные в безопасности. Повторите попытку перед запуском приложения.';

  @override
  String get appearanceTitle => 'Оформление';

  @override
  String get appearanceSubtitle => 'Выберите внешний вид Travel Archive.';

  @override
  String get themeSystemDefault => 'Как в системе';

  @override
  String get themeLight => 'Светлая';

  @override
  String get themeDark => 'Тёмная';

  @override
  String get offlineDestinationDownload => 'Скачать для офлайн-доступа';

  @override
  String get offlineDestinationZoom => 'До масштаба 13';

  @override
  String offlineDestinationTiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фрагмента карты',
      many: '$count фрагментов карты',
      few: '$count фрагмента карты',
      one: '$count фрагмент карты',
    );
    return '$_temp0';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return 'Около $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      'Ранее сохранённые данные карты будут использованы повторно. Фактический расход трафика может быть меньше общего размера карты.';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return 'Загрузка офлайн-карты для $destination';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return 'Скачать карту $destination для офлайн-доступа';
  }

  @override
  String get offlineMapFixedZoom =>
      'Включает подробности направления и окрестностей';

  @override
  String offlineMapTileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фрагмента карты',
      many: '$count фрагментов карты',
      few: '$count фрагмента карты',
      one: '$count фрагмент карты',
    );
    return '$_temp0';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return 'Около $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown =>
      'Не удалось определить свободное место';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return 'Свободно: $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      'Это направление охватывает большую территорию. Подтвердите загрузку.';

  @override
  String get offlineMapCacheReuse =>
      'Ранее сохранённые данные карты будут использованы повторно. Фактический расход трафика может быть меньше общего размера карты.';

  @override
  String offlineMapNetworkState(String network) {
    return 'Сеть: $network';
  }

  @override
  String get offlineMapAllowMobileData =>
      'Разрешить мобильный интернет для этой загрузки';

  @override
  String get offlineMapWifiDefault =>
      'По умолчанию загрузка идёт только по Wi‑Fi.';

  @override
  String get offlineMapNetworkWifi => 'Wi‑Fi';

  @override
  String get offlineMapNetworkMobile => 'Мобильный интернет';

  @override
  String get offlineMapNetworkOffline => 'Нет подключения';

  @override
  String get offlineMapNetworkUnknown => 'Состояние сети недоступно';

  @override
  String offlineMapProgress(int completed, int required) {
    return 'Скачано $completed из $required';
  }

  @override
  String get offlineMapCancel => 'Отменить загрузку';

  @override
  String get offlineMapDownloadAction => 'Скачать для офлайн-доступа';

  @override
  String get offlineMapErrorInvalidBounds =>
      'Это направление недоступно офлайн.';

  @override
  String get offlineMapErrorRegionTooLarge =>
      'Это направление нельзя полностью сохранить для офлайн-доступа.';

  @override
  String get offlineMapErrorTileLimit =>
      'Эта загрузка превышает безопасный лимит фрагментов офлайн-карты.';

  @override
  String get offlineMapErrorStorage =>
      'Недостаточно свободного места для этой загрузки.';

  @override
  String get offlineMapErrorWifi =>
      'Подключитесь к Wi‑Fi или разрешите мобильный интернет, чтобы скачать эту карту.';

  @override
  String get offlineMapErrorNetwork =>
      'Для загрузки карты требуется подключение к сети.';

  @override
  String get offlineMapErrorProviderDisabled =>
      'Скачивание карт временно недоступно. Повторите попытку позже.';

  @override
  String get offlineMapErrorProviderUnavailable =>
      'Сервис скачивания карт недоступен. Повторите попытку позже.';

  @override
  String get offlineMapErrorRepair =>
      'Восстановите эту карту перед использованием.';

  @override
  String get offlineMapErrorPartial =>
      'Готова только одна тема карты. Восстановите загрузку, чтобы получить вторую.';

  @override
  String get offlineMapErrorDelete =>
      'Не удалось удалить скачанную карту. Повторите попытку.';

  @override
  String get offlineMapErrorDownload =>
      'Не удалось скачать карту. Повторите попытку.';

  @override
  String get offlineMapSettingsTitle => 'Офлайн-карты';

  @override
  String get offlineMapSettingsEmpty => 'Загруженных направлений пока нет.';

  @override
  String get offlineMapPause => 'Пауза';

  @override
  String get offlineMapResume => 'Продолжить';

  @override
  String get offlineMapRepair => 'Восстановить';

  @override
  String get offlineMapStateDownloaded => 'Скачано';

  @override
  String get offlineMapStateDownloading => 'Загружается';

  @override
  String get offlineMapStatePaused => 'На паузе';

  @override
  String get offlineMapStateNeedsRepair => 'Нужно восстановить';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return 'Светлая: $light · Тёмная: $dark';
  }

  @override
  String get offlineMapThemeReady => 'готова';

  @override
  String get offlineMapThemeMissing => 'нужно восстановить';

  @override
  String offlineMapLastValidated(String date) {
    return 'Последняя проверка: $date';
  }

  @override
  String get offlineMapOutsideCoverage =>
      'Вы находитесь за пределами скачанной области карты.';

  @override
  String get offlineMapReturnToCoverage => 'Вернуться в скачанную область';

  @override
  String get offlineMapChooseDestinationAction =>
      'Выбрать направление для загрузки';

  @override
  String get offlineMapChooseDestinationTitle => 'Выбрать направление';

  @override
  String get offlineMapChooseDestinationSubtitle =>
      'Выберите страну или найдите направление.';

  @override
  String get offlineMapSearchDestinationHint => 'Поиск направлений или стран';

  @override
  String get offlineMapNoDestinationsFound => 'Направления не найдены.';

  @override
  String get onThisDayRemindersTitle => 'Напоминания «В этот день»';

  @override
  String get onThisDayRemindersOff => 'Напоминания выключены.';

  @override
  String get onThisDayRemindersActive =>
      'Напоминания запланированы на этом устройстве.';

  @override
  String get notificationModeOff => 'Выкл.';

  @override
  String get notificationModeHighlights => 'Главные события';

  @override
  String get notificationModeEveryMatchingDay => 'Каждый подходящий день';

  @override
  String get notificationShowDetails =>
      'Показывать метку «В этот день» в уведомлениях';

  @override
  String get notificationPrivacyDescription =>
      'Данные воспоминаний, мест, заметок, фото и геопозиции никогда не показываются на экране блокировки.';

  @override
  String get notificationReminderTime => 'Время напоминания';

  @override
  String get notificationPermissionDenied =>
      'Включите уведомления в настройках, чтобы использовать напоминания.';

  @override
  String get notificationChannelName => 'Напоминания Travel Archive';

  @override
  String get notificationChannelDescription =>
      'Личные напоминания о воспоминаниях на этом устройстве';

  @override
  String get offlineMapThemeChoiceTitle => 'Тема карты для загрузки';

  @override
  String get offlineMapThemeChoiceLight => 'Светлая';

  @override
  String get offlineMapThemeChoiceDark => 'Тёмная';

  @override
  String get offlineMapThemeChoiceBoth => 'Светлая и тёмная';

  @override
  String get offlineMapThemeNotSelected => 'не выбрано';

  @override
  String get offlineMapDownloadsTitle => 'Скачанные карты';

  @override
  String get offlineMapDownloadsSubtitle =>
      'Карты направлений, сохранённые на устройстве';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Скачано $count направления',
      many: 'Скачано $count направлений',
      few: 'Скачано $count направления',
      one: 'Скачано $count направление',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => 'Корзина';

  @override
  String get trashEmptyBody =>
      'Удалённые материалы хранятся здесь 30 дней, а затем удаляются навсегда.';

  @override
  String get trashRestore => 'Восстановить';

  @override
  String get trashDeletePermanently => 'Удалить навсегда';

  @override
  String get trashEmpty => 'Очистить Корзину';

  @override
  String get trashPermanentDeleteMessage => 'Это действие нельзя отменить.';

  @override
  String get trashRestored => 'Материал восстановлен.';

  @override
  String get trashDeleted => 'Корзина очищена.';

  @override
  String get trashItemDeleted => 'Материал удалён навсегда.';

  @override
  String get trashDeleteBlocked =>
      'Ничего не удалено: безопасно проверить этот материал не удалось.';

  @override
  String get trashDeleteRecovery =>
      'Этот материал пока нельзя удалить навсегда.';

  @override
  String get trashEmptyPartial => 'Часть материалов удалена навсегда.';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Выбрано $count объекта',
      many: 'Выбрано $count объектов',
      few: 'Выбрано $count объекта',
      one: 'Выбран 1 объект',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => 'Снять выделение';

  @override
  String get trashSelectAll => 'Выбрать всё';

  @override
  String get trashSelect => 'Выбрать';

  @override
  String get trashMoreOptions => 'Другие действия';

  @override
  String trashRestorePartial(int restored, int failed) {
    return 'Восстановлено: $restored · Не восстановлено: $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Восстановлено $count объекта',
      many: 'Восстановлено $count объектов',
      few: 'Восстановлено $count объекта',
      one: 'Восстановлен 1 объект',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Удалить $count объекта навсегда?',
      many: 'Удалить $count объектов навсегда?',
      few: 'Удалить $count объекта навсегда?',
      one: 'Удалить 1 объект навсегда?',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage =>
      'Эти элементы будут удалены с устройства без возможности восстановления.';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Удалить $count элемента из корзины без возможности восстановления?',
      many:
          'Удалить $count элементов из корзины без возможности восстановления?',
      few: 'Удалить $count элемента из корзины без возможности восстановления?',
      one: 'Удалить 1 элемент из корзины без возможности восстановления?',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      'Всё в Корзине будет навсегда удалено с этого устройства. Отменить это действие нельзя.';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта удалены навсегда',
      many: '$count объектов удалено навсегда',
      few: '$count объекта удалены навсегда',
      one: '1 объект удалён навсегда',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: 'Удалено $deleted объекта',
      many: 'Удалено $deleted объектов',
      few: 'Удалено $deleted объекта',
      one: 'Удалён 1 объект',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining осталось в корзине',
      many: '$remaining осталось в корзине',
      few: '$remaining осталось в корзине',
      one: '1 остался в корзине',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count объекта в корзине',
      many: '$count объектов в корзине',
      few: '$count объекта в корзине',
      one: '1 объект в корзине',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary =>
      'Через 30 дней элементы удаляются навсегда. До этого их можно восстановить.';

  @override
  String get trashEmptyTitle => 'Корзина пуста';

  @override
  String get trashRecoveryRequired => 'Требуется восстановление';

  @override
  String get trashPendingPermanentDeletion => 'Ожидает окончательного удаления';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Осталось $count дня',
      many: 'Осталось $count дней',
      few: 'Осталось $count дня',
      one: 'Остался 1 день',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => 'Воспоминание';

  @override
  String get trashKindPhoto => 'Фото';

  @override
  String get trashKindTrip => 'Поездка';

  @override
  String get trashKindPlace => 'Место';

  @override
  String get trashKindTravelBook => 'Книга путешествий';

  @override
  String get trashKindTravelBookPage => 'Страница книги путешествий';

  @override
  String get trashKindUnknown => 'Неизвестный элемент';

  @override
  String get trashUntitledMemory => 'Воспоминание без названия';

  @override
  String get trashUntitledPhoto => 'Фото без названия';

  @override
  String get trashUntitledTrip => 'Поездка без названия';

  @override
  String get trashUntitledPlace => 'Место без названия';

  @override
  String get trashUntitledTravelBook => 'Книга путешествий без названия';

  @override
  String get trashUntitledTravelBookPage =>
      'Страница книги путешествий без названия';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return 'Удалить карту $destination?';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      'Текущая загрузка остановится, а её офлайн-данные будут удалены с этого устройства.';

  @override
  String get offlineMapDeleteMessage =>
      'Офлайн-карта этого направления будет удалена с устройства. Позже её можно скачать снова.';

  @override
  String get offlineMapDeleteAction => 'Удалить карту';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get offlineMapStoredOnDevice =>
      'Область выбранного направления сохраняется только на этом устройстве для офлайн-доступа.';

  @override
  String get travelBookFieldStats => 'Факты о путешествии';

  @override
  String get travelBookFieldChapterTitle => 'Название места';

  @override
  String get travelBookFieldChapterDate => 'Дата места';

  @override
  String get travelBookFieldChapterStats => 'Факты о месте';

  @override
  String get travelBookFieldChapterSummary => 'История места';

  @override
  String get travelBookFieldAttribution => 'Источник';

  @override
  String get travelBookFieldBrandName => 'Название приложения';

  @override
  String get travelBookFieldBookType => 'Метка книги';

  @override
  String get travelBookStudioSource => 'История';

  @override
  String get travelBookStudioPage => 'Страница';

  @override
  String get travelBookStudioBook => 'Книга';

  @override
  String get travelBookStudioPreview => 'Предпросмотр';

  @override
  String get travelBookStudioStoryboard => 'Все страницы';

  @override
  String get travelBookStudioDuplicatePage => 'Дублировать страницу';

  @override
  String get travelBookStudioDraftChanged =>
      'Изменения сохранены · предпросмотр нужно обновить';

  @override
  String get travelBookStudioPreviewReady =>
      'Изменения сохранены · предпросмотр актуален';

  @override
  String get travelBookStudioEditPage => 'Изменить страницу';

  @override
  String get travelBookStudioPageActions => 'Действия со страницей';

  @override
  String get travelBookStudioNoMemories => 'Нет исходных воспоминаний.';

  @override
  String get travelBookStudioIncluded => 'Включено';

  @override
  String get travelBookStudioExcluded => 'Исключено';

  @override
  String get travelBookStudioBookStyle => 'Стиль книги';

  @override
  String get travelBookStudioBookStyleDescription =>
      'Меняет типографику, интервалы и оформление фотографий во всей книге.';

  @override
  String get travelBookStudioColorMoodDescription =>
      'Меняет акцентный цвет и палитру обложки, не переставляя страницы.';

  @override
  String get travelBookStudioArrangeMemoryPages =>
      'Выберите фото и расположите страницы';

  @override
  String get travelBookStudioPhotoSelectionHint =>
      'Нажмите на фото, чтобы добавить его в книгу или убрать из неё.';

  @override
  String get travelBookStudioPageDistribution => 'Распределение по страницам';

  @override
  String get travelBookStudioPageDistributionHint =>
      'Выберите схему, затем нажмите на фото, чтобы точно переместить его или изменить порядок.';

  @override
  String get travelBookStudioApplyPagePlan => 'Применить и обновить страницы';

  @override
  String get travelBookStudioMovePhotoHere => 'Переместить сюда';

  @override
  String get travelBookStudioSelectedPhotoActions => 'Выбранное фото';

  @override
  String get travelBookStudioEarlier => 'Раньше';

  @override
  String get travelBookStudioLater => 'Позже';

  @override
  String get travelBookStudioPreviousPage => 'Предыдущая страница';

  @override
  String get travelBookStudioNextPage => 'Следующая страница';

  @override
  String get travelBookStudioMoveToNewPage => 'Переместить на новую страницу';

  @override
  String get travelBookStudioArrangePhotos => 'Расположить фото';

  @override
  String get travelBookStudioBookDetails => 'Параметры книги';

  @override
  String get travelBookStudioBookDetailsDescription =>
      'Автор, цвет обложки, текст истории и финальная страница';

  @override
  String get travelBookStudioPageStructure => 'Структура книги';

  @override
  String get travelBookStudioDuplicateFailed =>
      'Не удалось дублировать страницу.';

  @override
  String get travelBookStudioExportCancelled => 'Экспорт PDF отменён';

  @override
  String get travelBookEditorSaved => 'Сохранено';

  @override
  String get travelBookEditorUpdating => 'Обновляем книгу…';

  @override
  String get travelBookEditorUpdateFailed => 'Не удалось обновить предпросмотр';

  @override
  String get travelBookEditorLayout => 'Макет';

  @override
  String get travelBookEditorContent => 'Содержимое';

  @override
  String get travelBookEditorAppearance => 'Оформление';

  @override
  String get travelBookEditorPages => 'Страницы';

  @override
  String get travelBookEditorExport => 'Экспорт';

  @override
  String get travelBookEditorCompatibleLayouts => 'Макеты для этой страницы';

  @override
  String get travelBookEditorNoAlternateLayouts =>
      'Это лучшая компоновка для этих фото.';

  @override
  String get travelBookEditorRecommended => 'Рекомендуется';

  @override
  String get travelBookEditorApplyLayout => 'Использовать макет';

  @override
  String get travelBookEditorPageStyle => 'Стиль страницы';

  @override
  String get travelBookEditorAccentColor => 'Акцентный цвет';

  @override
  String get travelBookEditorBackground => 'Фон';

  @override
  String get travelBookEditorCoverPhoto => 'Фото обложки';

  @override
  String get travelBookEditorBookOrganizerHint =>
      'Перемещайте главы воспоминаний вместе, а остальные страницы отдельно.';

  @override
  String get travelBookEditorMemoryChapters => 'Главы воспоминаний';

  @override
  String get travelBookEditorManualPages => 'Добавленные страницы';

  @override
  String get travelBookEditorFixedPage => 'Фиксированный раздел';

  @override
  String get travelBookEditorAddedPage => 'Добавленный раздел';

  @override
  String get travelBookEditorSelectPhoto => 'Выбрать фото';

  @override
  String get travelBookEditorEditEnding => 'Изменить финал';

  @override
  String get travelBookEditorRemoveEnding => 'Удалить финальную страницу';

  @override
  String get travelBookEditorAddEnding => 'Добавить финальную страницу';

  @override
  String get travelBookEditorEndingPageDescription =>
      'Заключительная мысль, которую можно изменить в любое время.';

  @override
  String get travelBookEditorMapPagesTitle => 'Карты путешествия';

  @override
  String get travelBookEditorMapPagesSubtitle =>
      'Добавляйте обзорные карты, когда доступны данные о местоположении.';

  @override
  String get travelBookEditorPhotoHero => 'Сделать главным фото';

  @override
  String get travelBookEditorPhotoExclude => 'Убрать из книги';

  @override
  String get travelBookEditorKeepOneMemory =>
      'В книге путешествий должно остаться хотя бы одно воспоминание';

  @override
  String get travelBookEditorMemoryRemoved => 'Воспоминание удалено из книги';

  @override
  String get travelBookEditorRemoveMemoryTitle => 'Убрать это воспоминание?';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      'Страницы исчезнут из книги. Воспоминание и фото останутся в архиве.';

  @override
  String get travelBookEditorPageTools => 'Инструменты страницы';

  @override
  String get travelBookEditTitle => 'Заголовок';

  @override
  String get travelBookEditDate => 'Дата';

  @override
  String get travelBookEditLocation => 'Место';

  @override
  String get travelBookEditStory => 'История';

  @override
  String get travelBookEditCover => 'Изменить обложку';

  @override
  String get travelBookCoverSubtitle => 'Подзаголовок';

  @override
  String get travelBookCoverYear => 'Год';

  @override
  String get travelBookAddTextPageTitle => 'Текстовая страница';

  @override
  String get travelBookAddTextPageSubtitle =>
      'Добавьте свободный текст между главами воспоминаний.';

  @override
  String get travelBookAddTextPageDialogTitle => 'Новая текстовая страница';

  @override
  String get travelBookAddTextPageDialogHint => 'Введите текст';

  @override
  String get travelBookAddCoverPageSubtitle => 'Восстановите обложку книги.';

  @override
  String get travelBookAddSummaryPageSubtitle =>
      'Восстановите страницу со статистикой поездки.';

  @override
  String get travelBookEditorBookUpdated => 'Книга обновлена';

  @override
  String get travelBookPreviewZoomIn => 'Увеличить';

  @override
  String get travelBookPreviewZoomOut => 'Уменьшить';

  @override
  String get travelBookMoveEarlier => 'Переместить влево';

  @override
  String get travelBookMoveLater => 'Переместить вправо';

  @override
  String get travelBookMoveToPreviousPage => 'Предыдущая страница';

  @override
  String get travelBookMoveToNextPage => 'Следующая страница';

  @override
  String get travelBookMoveToNewPage => 'Новая страница';

  @override
  String get travelBookLibraryContinue => 'Продолжить';

  @override
  String get travelBookLibraryDuplicate => 'Дублировать книгу';

  @override
  String get travelBookLibraryLastEdited => 'Последнее изменение';

  @override
  String get travelBookExportPreflightReady => 'Готово к экспорту в PDF';

  @override
  String get travelBookExportPreflightStale =>
      'Перед экспортом предпросмотр будет обновлён';

  @override
  String get travelBookStudioCoverColorSand => 'Песочный';

  @override
  String get travelBookStudioCoverColorWarmWhite => 'Тёплый белый';

  @override
  String get travelBookStudioCoverColorMist => 'Туман';

  @override
  String get travelBookStudioCoverColorSage => 'Шалфей';

  @override
  String get travelBookStudioCoverColorStone => 'Камень';

  @override
  String get travelBookStudioCoverColorMidnight => 'Полночь';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return 'Копия «$title»';
  }

  @override
  String get poiCategoryHistoricSite => 'Историческое место';

  @override
  String get poiCategoryArchaeologicalSite => 'Археологический объект';

  @override
  String get poiCategoryMonument => 'Памятник и мемориал';

  @override
  String get poiCategoryCastle => 'Замок и дворец';

  @override
  String get poiCategoryHeritageSite => 'Объект наследия';

  @override
  String get poiCategoryMuseum => 'Музей';

  @override
  String get poiCategoryArtsCulture => 'Искусство и культура';

  @override
  String get poiCategoryTheatre => 'Театр и сценическое искусство';

  @override
  String get poiCategoryReligious => 'Религиозное место';

  @override
  String get poiCategoryNaturalSite => 'Природа';

  @override
  String get poiCategoryPark => 'Парк и сад';

  @override
  String get poiCategoryViewpoint => 'Смотровая площадка';

  @override
  String get poiCategoryPublicSquare => 'Площадь и общественное пространство';

  @override
  String get poiCategoryLandmark => 'Достопримечательность';

  @override
  String get poiCategoryMarket => 'Рынок';

  @override
  String get poiCategoryFood => 'Еда и напитки';

  @override
  String get poiCategoryActivity => 'Развлечения и активности';

  @override
  String get poiCategoryOther => 'Другое';

  @override
  String get countryDestinationAndPlaceSearchHint =>
      'Поиск направлений или мест';

  @override
  String get poiVisitStatusTitle => 'Статус посещения';

  @override
  String get commonContinue => 'Продолжить';

  @override
  String get commonSearch => 'Поиск';

  @override
  String get commonNoResults => 'Ничего не найдено';

  @override
  String get commonClear => 'Очистить';

  @override
  String get commonSelectAll => 'Выбрать все';

  @override
  String get memoriesFutureNoteBody =>
      'Воспоминания, фотографии, поездки, книги путешествий и статистика хранятся вместе в одном личном архиве.';

  @override
  String get travelBookSourcePickerTitle => 'Создать книгу путешествия';

  @override
  String get travelBookSourcePickerHeadline => 'О чём будет эта книга?';

  @override
  String get travelBookSourcePickerSubtitle =>
      'Выберите воспоминания по поездке, датам, стране, направлению или вручную.';

  @override
  String get travelBookSourceTripTitle => 'Из поездки';

  @override
  String get travelBookSourceTripSubtitle =>
      'Используйте воспоминания, уже собранные в одной поездке.';

  @override
  String get travelBookSourceDateRangeTitle => 'За период';

  @override
  String get travelBookSourceDateRangeSubtitle =>
      'Соберите все воспоминания, сохранённые между двумя датами.';

  @override
  String get travelBookSourceDestinationTitle => 'Из страны или направления';

  @override
  String get travelBookSourceDestinationSubtitle =>
      'Создайте книгу из воспоминаний, связанных с одной страной или направлением.';

  @override
  String get travelBookSourceMemoriesTitle => 'Из выбранных воспоминаний';

  @override
  String get travelBookSourceMemoriesSubtitle =>
      'Выберите воспоминания из разных поездок, дат и мест.';

  @override
  String get travelBookSourceChooseTrip => 'Выбрать поездку';

  @override
  String get travelBookSourceChooseDestination =>
      'Выбрать страну или направление';

  @override
  String get travelBookSourceChooseMemories => 'Выбрать воспоминания';

  @override
  String get travelBookSourceNoTripsTitle => 'Поездок пока нет';

  @override
  String get travelBookSourceNoTripsMessage =>
      'Сначала создайте поездку либо выберите период, место или отдельные воспоминания.';

  @override
  String get travelBookSourceNoMemoriesTitle => 'Нет доступных воспоминаний';

  @override
  String get travelBookSourceNoMemoriesMessage =>
      'Добавьте хотя бы одно воспоминание перед созданием книги путешествий.';

  @override
  String get travelBookSourceNoDestinationsTitle => 'Направлений пока нет';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      'Книги по местам появятся, когда воспоминания будут связаны со страной или направлением.';

  @override
  String get travelBookEditorPrimaryToolsTitle => 'Редактировать книгу';

  @override
  String get travelBookEditorPrimaryToolsSubtitle =>
      'Начните с самых частых действий.';

  @override
  String get travelBookEditorEditContent => 'Редактировать содержимое';

  @override
  String get travelBookEditorThemeTool => 'Выбрать тему';

  @override
  String get shareMapCustomize => 'Настроить';

  @override
  String get shareMapPresetSection => 'Стиль';

  @override
  String get shareMapPresetBalanced => 'Сбалансированный';

  @override
  String get shareMapPresetClean => 'Лаконичный';

  @override
  String get shareMapPresetStory => 'История';

  @override
  String get backupCloudTitle => 'Сохранить в облако или файлы';

  @override
  String get backupCloudBody =>
      'Travel Archive создаёт зашифрованный файл .mmbak. В системном окне можно выбрать Google Drive, iCloud Drive, OneDrive, папку на устройстве или другой сервис.';

  @override
  String get backupCloudCreateEncrypted => 'Создать зашифрованную копию';

  @override
  String get backupCreateNewEncrypted => 'Создать новую зашифрованную копию';

  @override
  String get backupCloudSaveAction => 'Сохранить в облако или файлы';

  @override
  String get backupPlainZipTitle => 'Создать ZIP без шифрования';

  @override
  String get backupPlainZipSubtitle =>
      'Используйте только для совместимости со старым форматом импорта. Любой человек, у которого есть файл, сможет прочитать его содержимое.';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count воспоминания об этом дне',
      many: '$count воспоминаний об этом дне',
      few: '$count воспоминания об этом дне',
      one: '$count воспоминание об этом дне',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceDateRangeName(String end, String start) {
    return '$start – $end';
  }

  @override
  String travelBookSourceSelectedMemoriesName(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count выбранного воспоминения',
      many: '$count выбранных воспоминаний',
      few: '$count выбранных воспоминания',
      one: '$count выбранное воспоминание',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories воспоминания',
      many: '$memories воспоминаний',
      few: '$memories воспоминания',
      one: '1 воспоминание',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos фото',
      many: '$photos фото',
      few: '$photos фото',
      one: '1 фото',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String travelBookSourceMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count воспоминения',
      many: '$count воспоминаний',
      few: '$count воспоминания',
      one: '$count воспоминание',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return 'Выбрано: $count';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '$photoCount фотографии-воспоминания',
      many: '$photoCount фотографий-воспоминаний',
      few: '$photoCount фотографии-воспоминания',
      one: '$photoCount фотография-воспоминание',
    );
    return '$poiName, $_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => 'Открыть воспоминания';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return 'Путеводитель: $entityName';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return 'Направления в $entityName';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return 'Места: $entityName';
  }

  @override
  String get commonMoveToTrash => 'Переместить в корзину';

  @override
  String get countryDestinationsLoadingSubtitle => 'Загружаются направления.';

  @override
  String get drilldownEmptyMemorySubtitle =>
      'Добавьте воспоминание, чтобы увидеть его здесь.';

  @override
  String get drilldownEmptyVisitedSubtitle =>
      'Отметьте направление как посещённое, чтобы увидеть его здесь.';

  @override
  String get drilldownEmptyPlannedSubtitle =>
      'Добавьте направление в планы, чтобы увидеть его здесь.';

  @override
  String get drilldownEmptyWishlistSubtitle =>
      'Сохраните направление в списке желаний, чтобы увидеть его здесь.';

  @override
  String get memoryDetailUnavailableSubtitle =>
      'Возможно, оно удалено или больше недоступно.';

  @override
  String get galleryLoadingSubtitle => 'Подготавливаем ваши фотографии.';

  @override
  String get homeSuggestionImportCta => 'Выбрать фото';

  @override
  String get homeSuggestionDraftCta => 'Продолжить';

  @override
  String get homeSuggestionLastPlaceCta => 'Открыть место';

  @override
  String get homeSuggestionTravelBookCta => 'Открыть книгу';

  @override
  String get searchMemoriesLabel => 'Воспоминания';

  @override
  String poiStatusWishlistAdded(String name) {
    return 'Место «$name» добавлено в список желаний.';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return 'Место «$name» удалено из списка желаний.';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return 'Место «$name» добавлено в планы.';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return 'Место «$name» удалено из планов.';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count воспоминаний',
      many: '$count воспоминаний',
      few: '$count воспоминания',
      one: '$count воспоминание',
    );
    return '$_temp0';
  }

  @override
  String archivePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count фото',
      many: '$count фото',
      few: '$count фото',
      one: '$count фото',
    );
    return '$_temp0';
  }

  @override
  String archiveTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count поездок',
      many: '$count поездок',
      few: '$count поездки',
      one: '$count поездка',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count книг',
      many: '$count книг',
      few: '$count книги',
      one: '$count книга',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => 'Радиус поиска';

  @override
  String get welcomeExplore => 'Пока осмотреться';

  @override
  String get welcomeRestore => 'Восстановить копию';

  @override
  String get firstMemoryTitle => 'Ваше первое воспоминание';

  @override
  String get firstMemorySubtitle => 'Один момент. Место, чтобы его вспомнить.';

  @override
  String get firstMemoryWhere => 'Где это произошло?';

  @override
  String get firstMemorySaved => 'Первое воспоминание сохранено';

  @override
  String get tourDiscover => 'Открывайте';

  @override
  String get tourCollect => 'Сохраняйте';

  @override
  String get tourRelive => 'Вспоминайте';

  @override
  String get tourDiscoverTitle => 'Мир, который\nстоит узнать.';

  @override
  String get tourDiscoverBody =>
      'Исследуйте страны, города и места в Атласе. Находите новые направления рядом или на другом конце света.';

  @override
  String get tourCollectTitle => 'Ваши места.\nВаши истории.';

  @override
  String get tourCollectBody =>
      'Отмечайте, где вы были и куда хотите поехать. Храните фотографии и заметки на личной карте и в архиве.';

  @override
  String get tourReliveTitle => 'Из путешествия —\nв памятную книгу.';

  @override
  String get tourReliveBody =>
      'Соберите воспоминания в книгу путешествий. Оформите страницы и экспортируйте PDF, чтобы сохранить или поделиться.';

  @override
  String get tourNext => 'Продолжить';

  @override
  String get tourStart => 'Начать знакомство';

  @override
  String get tourSample => 'Пример оформления';

  @override
  String get tourSampleTitle => 'Утро в Каппадокии';

  @override
  String get tourSampleNote =>
      'Воздушные шары поднялись на рассвете. Мы просто смотрели.';

  @override
  String get tourBookLabel => 'КНИГА ПУТЕШЕСТВИЙ';

  @override
  String get tourReplay => 'Знакомство с Travel Archive';

  @override
  String get aboutPoweredByFlutter => 'Разработано на Flutter';

  @override
  String get importPhotoAccessSettings => 'Настройки доступа к фото';

  @override
  String get importPhotoAccessDenied =>
      'Доступ к фото отключён. Его можно изменить в настройках или вернуться в приложение и создать воспоминание без фотографий.';

  @override
  String get importPhotoAccessRestricted =>
      'Доступ к фото ограничен на этом устройстве. Можно вернуться в приложение и создать воспоминание без фотографий.';

  @override
  String get importPhotoAccessUnavailable =>
      'Не удалось проверить доступ к фото. Попробуйте ещё раз.';
}

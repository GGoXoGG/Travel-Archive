// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class MemoryMapLocalizationsEs extends MemoryMapLocalizations {
  MemoryMapLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get backupFileNameLabel => 'mi_copia_de_seguridad';

  @override
  String get travelBookPageBackgroundTitle => 'Color de fondo';

  @override
  String get travelBookPageBackgroundHelp =>
      'Define el color de fondo de todas las páginas del libro.';

  @override
  String get travelBookTextColorTitle => 'Color del texto';

  @override
  String get travelBookTextColorHelp =>
      'Las combinaciones de bajo contraste muestran una advertencia antes de guardarse.';

  @override
  String get travelBookCustomColorLabel => 'Color personalizado';

  @override
  String get travelBookTextContrastBlocked =>
      'Esta combinación de texto y fondo no es suficientemente legible. Elige más contraste.';

  @override
  String get travelBookTextContrastUseAnyway => 'Elegir de todos modos';

  @override
  String get travelBookTextContrastWarningTitle => 'Contraste de texto bajo';

  @override
  String get travelBookTextContrastWarningBody =>
      'Este color puede ser difícil de leer en la vista previa, el PDF y la impresión. Si continúas, se usará exactamente el color elegido.';

  @override
  String get travelBookEditorShowStepTextTitle => 'Mostrar solo fotos';

  @override
  String get travelBookEditorShowStepTextSubtitle =>
      'Muestra solo fotos en las páginas de recuerdos.';

  @override
  String get travelBookEditorShowWeatherTitle => 'Mostrar el tiempo';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Países',
      one: 'País',
    );
    return '$_temp0';
  }

  @override
  String atlasCountDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Destinos',
      one: 'Destino',
    );
    return '$_temp0';
  }

  @override
  String atlasCountPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lugares',
      one: 'Lugar',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing =>
      'Permite acceder a la ubicación de las fotos para recibir sugerencias de lugares.';

  @override
  String get aboutTitle => 'Acerca de Travel Archive';

  @override
  String get aboutEyebrow => 'PRIVADO, LOCAL, TUYO';

  @override
  String get aboutHeroTitle => 'Tus lugares, tu historia.';

  @override
  String get aboutHeroBody =>
      'Travel Archive une los lugares que descubres con tus fotos y recuerdos. Crea tu propio mapa, revive tus viajes y convierte tus recuerdos en libros de viaje personales.';

  @override
  String get aboutPromiseBody =>
      'Los mapas nuevos y la información de lugares en línea requieren conexión a internet.';

  @override
  String get aboutTrustSectionTitle => 'Tú controlas tus recuerdos';

  @override
  String get aboutNoAccountTitle => 'Sin necesidad de cuenta';

  @override
  String get aboutNoAccountBody =>
      'Usa Travel Archive sin crear una cuenta ni proporcionar un correo electrónico.';

  @override
  String get aboutNoTrackingTitle => 'Sin anuncios';

  @override
  String get aboutNoTrackingBody =>
      'No mostramos anuncios ni creamos perfiles de comportamiento con fines publicitarios.';

  @override
  String get aboutOfflineFirstTitle => 'Contigo sin conexión';

  @override
  String get aboutOfflineFirstBody =>
      'Accede a tus recuerdos, viajes y libros guardados sin internet. Usa tus mapas descargados sin conexión.';

  @override
  String get aboutDataStorageTitle => 'Recuerdos en tu dispositivo';

  @override
  String get aboutDataStorageBody =>
      'Tus recuerdos y las fotos que añades se guardan en tu dispositivo. No almacenamos tu archivo en nuestros servidores.';

  @override
  String get aboutBackupTitle => 'Tu copia, tu decisión';

  @override
  String get aboutBackupBody =>
      'La copia cifrada se prepara en tu dispositivo. Solo tú decides dónde guardarla.';

  @override
  String get aboutRecoveryNoteTitle => 'Conserva una copia';

  @override
  String get aboutRecoveryNoteBody =>
      'Como no hay cuenta, no podemos recuperar tu archivo desde un servidor. Haz una copia antes de cambiar de dispositivo o eliminar la app.';

  @override
  String get aboutInformationSectionTitle => 'Información y soporte';

  @override
  String get aboutWebsite => 'Sitio web';

  @override
  String get aboutPrivacyRequests => 'Solicitudes de privacidad';

  @override
  String get aboutPrivacyPolicy => 'Política de privacidad';

  @override
  String get aboutTerms => 'Términos de uso';

  @override
  String get aboutOpenSourceLicenses => 'Licencias';

  @override
  String get aboutSupport => 'Soporte de la aplicación';

  @override
  String get aboutLegalNotConfigured =>
      'Estará disponible con el lanzamiento público';

  @override
  String get aboutLegalUnavailableBadge => 'Aún no publicado';

  @override
  String get aboutSupportUnavailableTitle => 'Información de soporte copiada';

  @override
  String get aboutSupportUnavailableMessage =>
      'Pega la versión de la app en tu solicitud de soporte.';

  @override
  String aboutVersionBuild(String version, String build) {
    return 'Versión $version · Compilación $build';
  }

  @override
  String get addMemoryAddTagHint => 'Añade una etiqueta...';

  @override
  String get addMemoryCamera => 'Cámara';

  @override
  String get addMemoryChangeDate => 'Cambiar';

  @override
  String get addMemoryDetailsSection => 'Detalles';

  @override
  String get addMemoryContentRequired =>
      'Añade una nota o una foto para guardar este recuerdo.';

  @override
  String addMemoryError(Object error) {
    return 'Ha ocurrido un problema: $error';
  }

  @override
  String get addMemoryGallery => 'Galería';

  @override
  String get addMemoryNoteHint =>
      'Escribe tu recuerdo, una nota o lo que quieras guardar...';

  @override
  String get addMemoryPhotoHelper =>
      'Añade una o varias fotos para completar este recuerdo.';

  @override
  String get addMemoryPhotoWillBeRemoved =>
      'Esta foto se eliminará cuando guardes.';

  @override
  String get addMemoryPhotos => 'Fotos';

  @override
  String get addMemoryRating => 'Valoración:';

  @override
  String get memoryDetailNotesSection => 'Notas';

  @override
  String get memoryDetailRating => 'Valoración';

  @override
  String get addMemorySave => 'Guardar';

  @override
  String get addMemorySaved => 'Recuerdo guardado';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Se omitieron $count fotos duplicadas.',
      one: 'Se omitió 1 foto duplicada.',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => '¿Conservar este borrador?';

  @override
  String get addMemoryUnsavedBody =>
      'Tienes cambios que aún no se han guardado.';

  @override
  String get addMemoryKeepDraft => 'Conservar borrador';

  @override
  String get addMemoryDiscardChanges => 'Descartar cambios';

  @override
  String get addMemorySelectedLocation => 'Lugar elegido';

  @override
  String get addMemoryStorySection => 'Historia';

  @override
  String get addMemorySubtitle =>
      'Completa los detalles y deja este recuerdo en tu mapa.';

  @override
  String get addMemorySuggestedTags => 'Etiquetas sugeridas';

  @override
  String get addMemoryTagsSection => 'Etiquetas';

  @override
  String get addMemoryTitle => 'Guardar recuerdo';

  @override
  String get addMemoryTitleHint => 'Título';

  @override
  String get addPoiAdded => 'Lugar añadido';

  @override
  String get addPoiCategory => 'Categoría';

  @override
  String get addPoiCategorySelect => 'Elegir categoría';

  @override
  String get addPoiCoordinatesHint =>
      'Introduce una latitud y longitud válidas.';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      'Las coordenadas deben estar dentro del destino seleccionado.';

  @override
  String get addPoiCoordinatesSuggestion =>
      'Sugerencia: puedes copiar las coordenadas desde Google Maps.';

  @override
  String get addPoiCoordinatesTitle => 'Coordenadas';

  @override
  String get addPoiLatitude => 'Latitud';

  @override
  String get addPoiLongitude => 'Longitud';

  @override
  String get addPoiNameHint => 'Ejemplo: Mi cafetería favorita';

  @override
  String get addPoiNameLabel => 'Nombre del lugar *';

  @override
  String get addPoiNameRequired => 'Escribe primero el nombre del lugar.';

  @override
  String get addPoiTitle => 'Añadir lugar nuevo';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => 'Qué incluye';

  @override
  String get backupContentsSummary =>
      'Incluye todos tus recuerdos, fotos, viajes y libros de viaje.';

  @override
  String get backupCreate => 'Crear copia';

  @override
  String get backupCreateNew => 'Crear una copia nueva';

  @override
  String get backupCreated => 'Copia creada';

  @override
  String get backupDatabase => 'Base de datos';

  @override
  String get backupDatabaseValue => 'Todos tus recuerdos y lugares';

  @override
  String get backupEstimatedSize => 'Tamaño estimado';

  @override
  String get backupFailed => 'No se pudo crear la copia';

  @override
  String get backupSave => 'Guardar en Archivos';

  @override
  String get backupSaved => 'Copia guardada';

  @override
  String get backupSaveFailed => 'No se pudo guardar la copia.';

  @override
  String backupFiles(int count) {
    return '$count fotos';
  }

  @override
  String get backupInfo =>
      'Crea una copia local de tus recuerdos y fotos. Guárdala en tu dispositivo o compártela donde te resulte seguro.';

  @override
  String get backupHeroTitle => 'Lleva tus recuerdos contigo';

  @override
  String get backupHeroBody =>
      'La copia se prepara en este dispositivo. No se envía a ningún sitio hasta que decidas compartirla.';

  @override
  String get backupLocalOnly =>
      'Las copias permanecen en este dispositivo hasta que decidas compartirlas.';

  @override
  String get backupSecurityTitle => 'Proteger con contraseña';

  @override
  String get backupSecuritySubtitle =>
      'Cifra esta copia con una contraseña que solo tú conozcas.';

  @override
  String get backupRestoreSectionTitle => 'Traslada tus recuerdos';

  @override
  String get backupRestoreSectionSubtitle =>
      'Elige un archivo .zip o .mmbak protegido con contraseña de otro dispositivo.';

  @override
  String get backupCancelledTitle => 'Copia cancelada';

  @override
  String get backupCancelledBody =>
      'No se creó ninguna copia. Puedes intentarlo de nuevo cuando quieras.';

  @override
  String get backupEstimateUnavailable =>
      'No hemos podido calcular el tamaño de la copia ahora.';

  @override
  String backupInvalid(Object error) {
    return 'Copia no válida: $error';
  }

  @override
  String get backupNotesBody =>
      '• La copia incluye recuerdos, fotos y datos de viaje\n• Guarda el ZIP en la nube si quieres una segunda copia\n• Importar o restaurar sustituye los datos actuales\n• La copia sigue siendo local hasta que decidas compartirla';

  @override
  String get backupNotesTitle => 'Notas';

  @override
  String get backupPhotos => 'Fotos';

  @override
  String get backupRestoreButton => 'Restaurar copia';

  @override
  String get backupEncryptedSummary =>
      'Solo quien tenga la contraseña puede leer esta copia. Si la olvidas, no podrá abrirse.';

  @override
  String get backupRestoreComplete => 'Restauración completada';

  @override
  String get backupRestoreConfirmTitle => '¿Restaurar la copia?';

  @override
  String get backupRestoreDone =>
      'La copia se combinó correctamente. Se conservaron los datos existentes.';

  @override
  String backupRestoreExported(Object date) {
    return 'Exportada: $date';
  }

  @override
  String get backupRestoreFailed => 'No se pudo restaurar la copia';

  @override
  String backupRestorePhotos(int count) {
    return 'Fotos: $count';
  }

  @override
  String backupRestoreSize(Object size) {
    return 'Tamaño: $size';
  }

  @override
  String get backupRestoreStarting => 'Iniciando restauración...';

  @override
  String backupRestoreSummary(int count) {
    return 'Se importaron $count fotos nuevas. Se conservaron los datos existentes y se omitieron los duplicados.';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return 'Se añadieron $memories recuerdos, $places lugares y $photos fotos. Se combinaron de forma segura $duplicates duplicados.';
  }

  @override
  String get backupRestoreWarning =>
      'Los datos actuales se conservarán. Los recuerdos, lugares, visitas y archivos nuevos se combinarán; los duplicados se guardarán una sola vez.';

  @override
  String get backupRestoring => 'Restaurando...';

  @override
  String get backupShare => 'Compartir';

  @override
  String backupShareText(Object size) {
    return 'Copia de Travel Archive - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    return 'Tamaño: $size · $count fotos';
  }

  @override
  String get backupStarting => 'Iniciando copia...';

  @override
  String get backupSubject => 'Copia de Travel Archive';

  @override
  String get backupTitle => 'Copia de seguridad';

  @override
  String get backupUnknown => 'Desconocido';

  @override
  String get createMemoryFromPhotos => 'Crear desde fotos';

  @override
  String get createMemoryFromPhotosSubtitle =>
      'Elige fotos y revisa sus ubicaciones.';

  @override
  String get createMemoryManual => 'Añadir recuerdo';

  @override
  String get createMemoryManualSubtitle =>
      'Elige un lugar y añade los detalles.';

  @override
  String get createMemorySheetSubtitle =>
      'Empieza con fotos o con un recuerdo ligado a un lugar.';

  @override
  String get createMemorySheetTitle => 'Crear recuerdo';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonDelete => 'Eliminar';

  @override
  String get connectivityOfflineBanner =>
      'Sin conexión: se muestran los datos guardados. Para ver lugares nuevos necesitas internet.';

  @override
  String get commonEnable => 'Activar';

  @override
  String get commonError => 'Se produjo un problema';

  @override
  String get commonLoading => 'Cargando...';

  @override
  String get commonOpen => 'Abrir';

  @override
  String get photoAttributionDetails => 'Información de la foto';

  @override
  String get photoAttributionInlineAction => 'Información de la imagen';

  @override
  String get photoAttributionSource => 'Fuente';

  @override
  String get photoAttributionFile => 'Archivo';

  @override
  String get photoAttributionCreator => 'Autor';

  @override
  String get photoAttributionCredit => 'Créditos';

  @override
  String get photoAttributionLicense => 'Licencia';

  @override
  String photoAttributionOpenSource(String source) {
    return 'Ver en $source';
  }

  @override
  String get photoAttributionOpenLicense => 'Ver licencia';

  @override
  String get commonRetry => 'Reintentar';

  @override
  String get commonSettings => 'Ajustes';

  @override
  String get commonSomethingWentWrong => 'Algo salió mal';

  @override
  String get commonTryAgainLater => 'Inténtalo de nuevo en un momento.';

  @override
  String get commonViewAll => 'Ver todo';

  @override
  String get countryLoadingDestinationsSubtitle =>
      'Cargando destinos de este país.';

  @override
  String get countryLoadingPlacesTitle => 'Cargando lugares...';

  @override
  String get countryMapCountryNotFound => 'No encontramos el país';

  @override
  String get countryMapLoadFailedTapRetry =>
      'No se pudieron cargar los lugares. Toca para reintentar.';

  @override
  String get countryMapMarkedVisited => 'Marcado como visitado';

  @override
  String countryMapDestinationsLoaded(int count) {
    return '$count destinos cargados';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return 'Se muestran $visible de $total destinos';
  }

  @override
  String get countryMapUnmarked => 'Marca de visitado eliminada';

  @override
  String get countryNoDestinationsLoadedSubtitle =>
      'Vuelve a intentar cargar los destinos de este país.';

  @override
  String get countryNoDestinationsLoadedTitle =>
      'Aún no hay destinos disponibles';

  @override
  String get countryNotVisitedState => 'Sin visitar';

  @override
  String get countryRefreshingPlaces => 'Actualizando lugares...';

  @override
  String get countryUnknown => 'País no disponible';

  @override
  String get countryVisitedState => 'Visitado';

  @override
  String get drilldownEmptySubtitle =>
      'Cuando sumes más recuerdos, esta vista empezará a llenarse.';

  @override
  String get drilldownEmptyTitle => 'Aún no hay resultados';

  @override
  String get drilldownMemoryDestinationsTitle => 'Destinos con recuerdos';

  @override
  String get drilldownMemoryCountriesTitle => 'Países con recuerdos';

  @override
  String get drilldownMemoryDetailsTitle => 'Recuerdo';

  @override
  String get drilldownPhotosTitle => 'Fotos';

  @override
  String get drilldownPlannedCountriesTitle => 'Países planeados';

  @override
  String get drilldownPlannedPlacesTitle => 'Lugares planeados';

  @override
  String get drilldownStoryFallback =>
      'Todavía no has guardado notas para este recuerdo.';

  @override
  String get drilldownVisitedDestinationsTitle => 'Destinos visitados';

  @override
  String get drilldownVisitedCountriesTitle => 'Países visitados';

  @override
  String get drilldownVisitedPlacesTitle => 'Lugares visitados';

  @override
  String get drilldownWishlistCountriesTitle => 'Países guardados';

  @override
  String get drilldownWishlistPlacesTitle => 'Lugares guardados';

  @override
  String get globe3dOpen => 'Abrir';

  @override
  String get globe3dSelectedCountryHint => 'Abrir para descubrir destinos';

  @override
  String get globeMarkCountryVisited => 'Marcar país como visitado';

  @override
  String get globeMarkVisited => 'Marcar como visitado';

  @override
  String get globeSearchCountryHint => 'Buscar países';

  @override
  String get homeAddMemory => 'Guardar recuerdo';

  @override
  String get homeBackupTooltip => 'Copia';

  @override
  String get homeContinueDiscoverLabel => 'DESCUBRIR';

  @override
  String get homeContinueDiscoverSubtitle =>
      'Mira qué lugares tienes cerca y guarda el siguiente.';

  @override
  String get homeContinueDiscoverTitle => 'Lo que tienes cerca';

  @override
  String get homeContinueDraftLabel => 'BORRADOR';

  @override
  String get homeContinueDraftSubtitle =>
      'Tienes un recuerdo pendiente de terminar.';

  @override
  String get homeContinueDraftTitle => 'Retoma tu borrador';

  @override
  String get homeContinueLastCountryLabel => 'ÚLTIMO PAÍS';

  @override
  String get homeContinueLastCountrySubtitle =>
      'Vuelve al país que estabas explorando.';

  @override
  String get homeContinueLastCountryTitle => 'Seguir explorando';

  @override
  String get homeContinueLastVisitedLabel => 'Último lugar';

  @override
  String get homeContinueLastVisitedSubtitle =>
      'Abre el último lugar que viste.';

  @override
  String get homeContinueLastVisitedTitle => 'Seguir explorando';

  @override
  String get homeEmptySubtitle =>
      'Guarda tu primer recuerdo o explora lo que tienes cerca.';

  @override
  String get homeEmptyTitle => 'Empieza a dibujar tu mapa';

  @override
  String get homeDraftCompactSubtitle =>
      'Sigue editando tu recuerdo sin terminar.';

  @override
  String get homeDraftCompactTitle => 'Continuar borrador';

  @override
  String get homeEditorialGreeting => 'Hola';

  @override
  String get homeEditorialSubtitle =>
      'Recuerdos, lugares y viajes de un vistazo.';

  @override
  String get homeExploreNearby => 'Explorar cerca';

  @override
  String get homeGreetingAfternoon => 'Buenas tardes';

  @override
  String get homeGreetingEvening => 'Buenas noches';

  @override
  String get homeGreetingMorning => 'Buenos días';

  @override
  String get homeImportTooltip => 'Importar';

  @override
  String get homeHeroEmptyCta => 'Crear a partir de fotos';

  @override
  String get homeHeroEmptySubtitle =>
      'Elige fotos o añade un lugar para empezar.';

  @override
  String get homeHeroEmptyTitle => 'Aún no hay recuerdos';

  @override
  String get homeHeroLatestBadge => 'Último recuerdo';

  @override
  String get homeHeroViewMemory => 'Ver recuerdo';

  @override
  String get homeInsightActiveDays30 => 'Días activos\n(30 d)';

  @override
  String get homeInsightDestinationsExplored => 'Destinos\nvisitados';

  @override
  String get homeInsightCountriesVisited => 'Países\nvisitados';

  @override
  String get homeInsightMostActiveMonth => 'Mes más\nactivo';

  @override
  String get homeInsightMostVisited => 'Más\nvisitado';

  @override
  String get homeInsightSectionTitle => 'Tu mapa de viaje';

  @override
  String get homeInsightTopContinent => 'Continente\nprincipal';

  @override
  String get continentEurope => 'Europa';

  @override
  String get continentAsia => 'Asia';

  @override
  String get continentAfrica => 'África';

  @override
  String get continentNorthAmerica => 'Norteamérica';

  @override
  String get continentSouthAmerica => 'Sudamérica';

  @override
  String get continentOceania => 'Oceanía';

  @override
  String get homeInsightTotalMemories => 'Recuerdos\nguardados';

  @override
  String get homeInsightTripsPlanned => 'Planes\npor hacer';

  @override
  String get homeNearbyCardTitle => 'Lugares para descubrir cerca';

  @override
  String homeNearbyCountSubtitle(int count) {
    return '$count lugares cerca';
  }

  @override
  String get homeNearbyCtaEnable => 'Activar';

  @override
  String get homeNearbyCtaExplore => 'Abrir';

  @override
  String get homeNearbyCtaSettings => 'Ajustes';

  @override
  String get homeNearbyDeniedForever =>
      'Permite el acceso a la ubicación en Ajustes para ver lugares cercanos.';

  @override
  String get homeNearbyDiscoverSubtitle =>
      'Descubre lo que tienes a tu alrededor';

  @override
  String get homeNearbyEnableSubtitle =>
      'Activa la ubicación para ver lugares cerca';

  @override
  String get homeQuickActionAddMemory => 'Guardar recuerdo';

  @override
  String get homeQuickActionImport => 'Importar';

  @override
  String get homeQuickActionNearby => 'Cerca';

  @override
  String get homeRecentMemoriesTitle => 'Recuerdos recientes';

  @override
  String get homeRecentEmptySubtitle =>
      'Añade tu primer recuerdo y aparecerá aquí.';

  @override
  String get homeRecentEmptyTitle => 'Aún no hay recuerdos';

  @override
  String get homeSearchTooltip => 'Buscar';

  @override
  String get homeSettingsTooltip => 'Ajustes';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '+$count este mes';
  }

  @override
  String get homeStatMemoriesTitle => 'Recuerdos';

  @override
  String get homeStatMemoriesTotal => 'recuerdos totales';

  @override
  String homeStatDestinationsSubtitle(int count) {
    return '$count destinos';
  }

  @override
  String get homeStatPlacesTitle => 'Lugares visitados';

  @override
  String get homeStatPlacesUnit => 'países';

  @override
  String get homeStatsInsightsAction => 'Perspectivas';

  @override
  String get homeInsightCardThisMonthTitle => 'Este mes';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'recuerdos',
      one: 'recuerdo',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => 'Añadido a tu archivo';

  @override
  String get homeInsightCardNoNewMemories => 'No añadiste recuerdos este mes';

  @override
  String get homeInsightCardTopDestinationTitle => 'Destino con más recuerdos';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recuerdos',
      one: '1 recuerdo',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => 'Mundo explorado';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '$percent % explorado';
  }

  @override
  String get homeSuggestionDraftTitle => 'Borrador de recuerdo';

  @override
  String get homeSuggestionDraftHeadline => 'Termina tu recuerdo';

  @override
  String get homeSuggestionDraftSubtitle => 'Continúa donde lo dejaste.';

  @override
  String get homeSuggestionOnThisDayTitle => 'Un día como hoy';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years hace años';
  }

  @override
  String get homeSuggestionTravelBookTitle => 'Libro de viaje';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    return '$count los recuerdos están listos para un libro';
  }

  @override
  String get homeSuggestionImportTitle => 'Desde tus fotos';

  @override
  String get homeSuggestionImportHeadline => 'Crea otro recuerdo';

  @override
  String get homeSuggestionImportSubtitle =>
      'Elige fotos de tu fototeca y revisa sus ubicaciones.';

  @override
  String get homeSuggestionFirstTitle => 'Primer recuerdo';

  @override
  String get homeSuggestionFirstHeadline => 'Empieza con fotos';

  @override
  String get homeSuggestionFirstSubtitle =>
      'Elige fotos y revisa sus ubicaciones.';

  @override
  String get homeSuggestionCta => 'Abierto';

  @override
  String get homeAtlasTitle => 'Tus huellas alrededor del mundo';

  @override
  String get homeAtlasSubtitle =>
      'Explora los lugares que has visitado y planifica nuevas rutas.';

  @override
  String get homeAtlasCta => 'Ver mapa';

  @override
  String get homeAtlasMetricCountries => 'Países';

  @override
  String get homeAtlasMetricDestinations => 'Destinos';

  @override
  String get homeAtlasMetricPlaces => 'Lugares';

  @override
  String get homeAtlasMetricExplored => 'explorado';

  @override
  String get homeTravelBookCalloutCta => 'viajes abiertos';

  @override
  String get homeTravelBookCalloutSubtitle =>
      'Reúna sus recuerdos en un libro digital personal.';

  @override
  String get homeTravelBookCalloutTitle => 'Libro de viaje';

  @override
  String get homeTravelBooksTitle => 'Libros de viaje';

  @override
  String get homeTravelBookOpen => 'Abrir libro';

  @override
  String get homeTravelBooksAll => 'Todos los libros';

  @override
  String get homeTravelBookEmptyTitle => 'Aún no hay libros de viaje';

  @override
  String get homeTravelBookEmptySubtitle =>
      'Convierte un viaje en un libro al que siempre podrás volver.';

  @override
  String get homeTravelBookCreate => 'Crear libro';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
      zero: 'Sin páginas',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle =>
      'Todos tus viajes, reunidos en un solo lugar.';

  @override
  String get travelBooksLibraryEmptyTitle => 'Aún no tienes libros de viaje';

  @override
  String get travelBooksLibraryEmptySubtitle =>
      'Crea un libro a partir de un viaje para verlo aquí.';

  @override
  String get travelBooksSearchHint => 'Buscar libros de viaje';

  @override
  String get travelBooksSearchEmptyTitle =>
      'No hay libros de viaje coincidentes';

  @override
  String get travelBooksSearchEmptySubtitle =>
      'Prueba otro título o borra la búsqueda.';

  @override
  String get homeTravelProgressDestinations => 'Destinos';

  @override
  String get homeTravelProgressCountriesVisited => 'Países visitados';

  @override
  String get homeTravelProgressMemories => 'Recuerdos';

  @override
  String get homeTravelProgressPlanned => 'Planeados';

  @override
  String get homeTravelProgressTitle => 'Tu camino de viaje';

  @override
  String homeWishlistDestinations(int count) {
    return '$count destinos';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    return '+$count destinos más';
  }

  @override
  String get homeWishlistTitle => 'Lista de deseos';

  @override
  String importAlbumSuffix(Object albumName) {
    return 'de $albumName';
  }

  @override
  String get importRecentAlbum => 'Recientes';

  @override
  String get importChooseLocationFirst =>
      'Elige un lugar antes de crear el recuerdo.';

  @override
  String get importChooseManually => 'Elegir a mano';

  @override
  String get importChoosePhotosSubtitle =>
      'Selecciona las fotos que juntas formarán un recuerdo.';

  @override
  String get importChoosePhotosTitle => 'Elige tus fotos';

  @override
  String get importChoosePlace => 'Confirma el lugar';

  @override
  String get importClear => 'Borrar';

  @override
  String get searchClear => 'Borrar búsqueda';

  @override
  String get importContinueToAddMemory => 'Seguir editando el recuerdo';

  @override
  String get importLocal => 'En este dispositivo';

  @override
  String get importManagePhotoSelection => 'Gestionar selección de fotos';

  @override
  String get importLimitedPhotoAccessHint =>
      'Solo se muestran las fotos a las que diste acceso. Puedes cambiar la selección aquí cuando quieras.';

  @override
  String get importManual => 'A mano';

  @override
  String get importManualPickerCountries => 'Países';

  @override
  String get importManualPickerHint => 'Buscar países, destinos o lugares';

  @override
  String get importManualPickerNoResults => 'No hay ubicaciones coincidentes.';

  @override
  String get importManualPickerOnlinePlaces => 'Lugares online';

  @override
  String get importManualPickerDestinations => 'Destinos';

  @override
  String get importManualPickerPois => 'Lugares';

  @override
  String get importManualPickerSubtitle =>
      'Elige el país, destino o lugar de este recuerdo.';

  @override
  String get importManualPickerTitle => 'Elige un lugar';

  @override
  String get importMatchErrorTitle =>
      'No se pudieron cargar los lugares cercanos';

  @override
  String get importMatched => 'Coincidencia';

  @override
  String get importMatchingPlaces => 'Buscando lugares cercanos…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return 'Estas fotos contienen $count ubicaciones. El lugar que elijas se aplicará a todo el recuerdo.';
  }

  @override
  String get importMetaDefaultDate => 'Fecha sugerida';

  @override
  String get importMetaGpsPhotos => 'Fotos con ubicación';

  @override
  String get importMetaPhotos => 'Fotos';

  @override
  String get importMixedLocationsWarning =>
      'Estas fotos contienen varias ubicaciones. Se sugiere la primera, pero puedes elegir otra.';

  @override
  String get importNoGpsSubtitle =>
      'Estas fotos no incluyen una ubicación. Elige el lugar del recuerdo para continuar.';

  @override
  String get importNoGpsTitle => 'No encontramos la ubicación';

  @override
  String get importNoPhotosInAlbum => 'No hay fotos en este álbum.';

  @override
  String get importNoPlacesInRadius =>
      'No encontramos lugares en ese radio. Prueba con otro o elígelo manualmente.';

  @override
  String get importSomeSuggestionsUnavailable =>
      'No se pudieron cargar algunos lugares cercanos. Puedes elegir un lugar manualmente.';

  @override
  String get importPermissionSubtitle =>
      'Tú eliges qué fotos importar. La ubicación y la fecha solo se leen en tu dispositivo.';

  @override
  String get importPermissionTitle => 'Acceso a fotos';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    return '$count fotos seleccionadas$albumSuffix';
  }

  @override
  String get importPickManually => 'Elegir a mano';

  @override
  String get importPreparing => 'Preparando importación...';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return 'Fotos: $photos · Ubicaciones: $groups';
  }

  @override
  String get importReadError => 'No pudimos leer las fotos seleccionadas.';

  @override
  String get importSelectLocation => 'Elegir ubicación';

  @override
  String get importSelectedPhotos => 'Fotos seleccionadas';

  @override
  String get importTitle => 'Importar recuerdos';

  @override
  String get importPromiseTitle => 'Lleva tus recuerdos contigo';

  @override
  String get importPromiseBody =>
      'Elige las fotos que importan. Travel Archive las revisa, muestra los recuerdos previstos y no añade nada sin tu aprobación.';

  @override
  String get importTrustReview => 'Revisa cada recuerdo antes de añadirlo';

  @override
  String get importTrustDuplicates =>
      'Las fotos que ya están en Travel Archive se omiten';

  @override
  String get importTrustExistingSafe =>
      'Los recuerdos existentes nunca se sustituyen ni editan';

  @override
  String get importChooseSource => 'Elige por dónde empezar';

  @override
  String get importSourceSystemTitle => 'Elegir fotos';

  @override
  String get importSourceSystemSubtitle =>
      'Usa el selector privado de fotos del teléfono';

  @override
  String get importSourceLibraryTitle => 'Explorar álbumes';

  @override
  String get importSourceLibrarySubtitle =>
      'Elige un álbum, un intervalo de fechas o un grupo grande';

  @override
  String get importSourceFilesTitle => 'Elegir imágenes';

  @override
  String get importSourceFilesSubtitle =>
      'Abre imágenes desde Archivos o un proveedor conectado';

  @override
  String get importPrivateProcessingNote =>
      'Las fechas, ubicaciones y copias se revisan en este dispositivo. Los archivos originales no cambian.';

  @override
  String get importHistoryAction => 'Historial';

  @override
  String get importHistoryTitle => 'Historial de importaciones';

  @override
  String get importHistoryEmpty =>
      'Las importaciones terminadas aparecerán aquí con sus resultados y una opción segura para deshacerlas.';

  @override
  String importHistorySummary(int memories, int photos) {
    return '$memories recuerdos · $photos fotos';
  }

  @override
  String get importHistoryUndone => 'Deshecha';

  @override
  String get importLibraryAccessTitle => 'Explorar tu fototeca';

  @override
  String get importLibraryAccessBody =>
      'El acceso solo se usa mientras exploras tus álbumes aquí. Vuelve atrás para elegir unas pocas fotos sin dar acceso a la fototeca.';

  @override
  String get importDateRangeAction => 'Intervalo de fechas';

  @override
  String get importSelectAlbumAction => 'Elegir álbum';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return 'Foto $position, seleccionada: $selected';
  }

  @override
  String get importAnalysisTitle => 'Revisando tus fotos';

  @override
  String get importAnalysisBody =>
      'Leyendo fechas y ubicaciones, comprobando los archivos y buscando fotos que ya están en Travel Archive.';

  @override
  String importAnalysisProgress(int completed, int total) {
    return '$completed de $total revisadas';
  }

  @override
  String get importPreviewTitle => 'Tu importación está lista';

  @override
  String get importPreviewBody =>
      'Ajusta cómo se crean los recuerdos, elige un viaje opcional y excluye lo que no quieras.';

  @override
  String get importSummaryMemories => 'Recuerdos por crear';

  @override
  String get importSummaryNewPhotos => 'Fotos nuevas';

  @override
  String get importSummaryDuplicates => 'Duplicados omitidos';

  @override
  String get importSummaryStorage => 'Espacio estimado';

  @override
  String get importGroupingTitle => 'Convertir las fotos en';

  @override
  String get importGroupingHelp =>
      'Los grupos recomendados usan la hora y la distancia';

  @override
  String get importGroupingEvents => 'Eventos sugeridos';

  @override
  String get importGroupingDays => 'Un recuerdo al día';

  @override
  String get importGroupingIndividual => 'Un recuerdo por foto';

  @override
  String get importDestinationTitle => 'Añadir al viaje';

  @override
  String get importNoTrip => 'Sin viaje — guardar en Recuerdos';

  @override
  String get importNeedsAttention => 'Conviene saberlo';

  @override
  String importLowConfidenceDates(int count) {
    return '$count fotos usan la fecha del archivo porque no se encontró la fecha de captura.';
  }

  @override
  String importMissingLocations(int count) {
    return '$count fotos no tienen ubicación. Aun así, se pueden importar.';
  }

  @override
  String importUnsupportedItems(int count) {
    return '$count archivos no se pueden leer de forma segura y se omitirán.';
  }

  @override
  String get importPlannedMemories => 'Recuerdos previstos';

  @override
  String get importExistingSafeBody =>
      'Solo se añadirán los grupos marcados. Tus recuerdos actuales no cambiarán.';

  @override
  String importGroupPhotoCount(int count) {
    return '$count fotos nuevas';
  }

  @override
  String get importEditMemoryTitle => 'Revisar recuerdo';

  @override
  String get importMemoryTitleLabel => 'Título (opcional)';

  @override
  String get importMemoryDateLabel => 'Fecha del recuerdo';

  @override
  String get importUseSuggestedPlace => 'Usar el lugar sugerido';

  @override
  String importActionCount(int memories, int photos) {
    return 'Importar $memories recuerdos · $photos fotos';
  }

  @override
  String get importProgressTitle => 'Añadiendo tus recuerdos';

  @override
  String importCommitProgress(int completed, int total) {
    return '$completed de $total recuerdos creados';
  }

  @override
  String get importCancelMeaning =>
      'Puedes detenerte después del recuerdo actual. Los ya añadidos seguirán disponibles y podrás deshacerlos desde el resultado.';

  @override
  String get importCompleteTitle => 'Tus recuerdos ya están aquí';

  @override
  String get importPartialTitle => 'Importación detenida de forma segura';

  @override
  String importCompleteSummary(int memories, int photos) {
    return 'Se añadieron $memories recuerdos con $photos fotos.';
  }

  @override
  String importDuplicatesSkipped(int count) {
    return 'Se omitieron $count fotos que ya existían.';
  }

  @override
  String importFailedItems(int count) {
    return 'No se pudieron añadir $count fotos. No se modificó ningún recuerdo existente.';
  }

  @override
  String get importViewMemories => 'Ver recuerdos importados';

  @override
  String get importUndoAction => 'Deshacer esta importación';

  @override
  String get importUndoing => 'Deshaciendo la importación…';

  @override
  String get importUndoComplete =>
      'Los recuerdos importados se movieron a la papelera.';

  @override
  String importUndoProtected(int undone, int protected) {
    return 'Se deshicieron $undone recuerdos. Se conservaron $protected recuerdos modificados o no disponibles.';
  }

  @override
  String get importMoreAction => 'Importar más';

  @override
  String get importErrorTooMany => 'Elige menos de 5.000 fotos cada vez.';

  @override
  String get importErrorTotalTooLarge =>
      'Esta selección es demasiado grande para prepararla de forma segura. Elige un álbum o intervalo de fechas más pequeño.';

  @override
  String get importErrorBusy =>
      'Hay otra operación de datos en curso. Vuelve a intentar la importación cuando termine.';

  @override
  String get importErrorGeneric =>
      'No se pudieron preparar estas fotos de forma segura. No se añadió nada.';

  @override
  String get importErrorStorageUnknown =>
      'No se pudo comprobar el espacio disponible, por lo que la importación no comenzó. Libera espacio e inténtalo de nuevo.';

  @override
  String get importErrorStorageInsufficient =>
      'No hay suficiente espacio libre para esta importación. Elige menos fotos o libera espacio.';

  @override
  String get importToday => 'Hoy';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Continuar con $count fotos',
      one: 'Continuar con 1 foto',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => 'No encontramos este recuerdo.';

  @override
  String get memoryDetailOpenPlace => 'Abrir lugar';

  @override
  String get memoryFeedAll => 'Todos';

  @override
  String get memoryFeedApply => 'Aplicar';

  @override
  String get memoryFeedClearFilter => 'Borrar filtro';

  @override
  String get memoryFeedEmpty => 'Aún no hay recuerdos';

  @override
  String get memoryFeedEmptySubtitle =>
      'Empieza a explorar y guarda tu primer recuerdo.';

  @override
  String get memoryFeedEmptyTagged => 'No hay recuerdos con esta etiqueta';

  @override
  String get memoryFeedFilterByTag => 'Filtrar por etiqueta';

  @override
  String get memoryFeedHighestRated => 'Mejor valorados';

  @override
  String get memoryFeedNewestFirst => 'Más recientes';

  @override
  String get memoryFeedOldestFirst => 'Más antiguos';

  @override
  String get memoryFeedSortBy => 'Ordenar por';

  @override
  String get memoryFeedTitle => 'Tu línea de recuerdos';

  @override
  String get memoriesFeedActionTitle => 'Recuerdos';

  @override
  String get memoriesFeedActionSubtitle =>
      'Consulta todos tus recuerdos guardados.';

  @override
  String get memoriesFutureNoteTitle => 'Tu archivo de recuerdos';

  @override
  String get memoriesFutureNoteSubtitle =>
      'Los recuerdos destacados, álbumes e historias aparecen aquí.';

  @override
  String get memoriesGalleryActionTitle => 'Galería de fotos';

  @override
  String get memoriesGalleryActionSubtitle => 'Consulta tus fotos guardadas.';

  @override
  String get memoriesSearchTooltip => 'Buscar recuerdos';

  @override
  String get memoriesSubtitle =>
      'Recuerdos, fotos, viajes, libros de viaje y estadísticas en un único archivo personal.';

  @override
  String get memoriesTitle => 'Archivo';

  @override
  String get navAtlas => 'Atlas';

  @override
  String get navGlobe => 'Explorar';

  @override
  String get navHome => 'Inicio';

  @override
  String get navMemories => 'Archivo';

  @override
  String get navNearby => 'Cerca';

  @override
  String get navSearch => 'Buscar';

  @override
  String get navStats => 'Resumen';

  @override
  String get nearbyLoadingLocation => 'Obteniendo tu ubicación…';

  @override
  String get nearbyOpenLocationSettings => 'Abrir ajustes de ubicación';

  @override
  String get nearbyRecenterTooltip => 'Centrar y actualizar';

  @override
  String nearbyRefreshFailed(Object error) {
    return 'No se pudo actualizar: $error';
  }

  @override
  String get nearbyPermissionUnavailable =>
      'El acceso a la ubicación está desactivado';

  @override
  String get nearbyGpsTimeout =>
      'Tu ubicación está tardando más de lo esperado. Acércate a una ventana e inténtalo de nuevo.';

  @override
  String get nearbyRefreshLocationFailed =>
      'No se pudo actualizar tu ubicación.';

  @override
  String get nearbySheetAddMemory => 'Guardar recuerdo';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name ya está guardado.';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return 'Ya está en tu lista: $name';
  }

  @override
  String get nearbySheetCollapse => 'Contraer';

  @override
  String get nearbySheetDirections => 'Cómo llegar';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      'Las indicaciones a pie se abrirán en otra app de mapas con tu ubicación actual y las coordenadas del destino.';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return 'No se pudieron abrir las indicaciones: $error';
  }

  @override
  String get nearbySheetEmpty => 'No encontramos lugares cerca';

  @override
  String get nearbySheetExpand => 'Expandir';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lugares encontrados',
      one: '1 lugar encontrado',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => 'Recuerdo';

  @override
  String get nearbySheetNoMapsApp => 'No hay una app de mapas disponible.';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return 'No se pudo abrir el formulario del recuerdo: $error';
  }

  @override
  String get nearbySheetRefreshTooltip => 'Actualizar lugares cercanos';

  @override
  String get nearbySheetRetry => 'Reintentar';

  @override
  String get nearbySheetSave => 'Guardar';

  @override
  String nearbySheetSaveFailed(Object error) {
    return 'No se pudo guardar: $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name guardado.';
  }

  @override
  String get nearbySheetSavedAction => 'Guardado';

  @override
  String get nearbySheetStatusMemory => 'Con recuerdo';

  @override
  String get nearbySheetStatusWishlist => 'En tu lista';

  @override
  String get nearbySheetTitle => 'Lugares cerca';

  @override
  String get nearbySheetWishlist => 'Lista';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return 'No se pudo añadir a tu lista: $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return 'Añadido a tu lista: $name';
  }

  @override
  String get nearbySheetWishlistedAction => 'En tu lista';

  @override
  String get nearbyTitle => 'Cerca';

  @override
  String get nearbyAddPlace => 'Añadir lugar';

  @override
  String get nearbyHeadingMode => 'Modo de orientación';

  @override
  String get nearbySearchThisArea => 'Buscar en esta zona';

  @override
  String get onThisDayEmptySubtitle =>
      'Cuando vayas guardando recuerdos, aparecerán aquí cuando vuelva a llegar este día.';

  @override
  String get onThisDayEmptyTitle => 'No hay recuerdos de este día';

  @override
  String get onThisDayExploreAdd => 'Explora y guarda recuerdos';

  @override
  String get onThisDayTitle => 'Tal día como hoy';

  @override
  String get onboardingGetStarted => 'Empezar';

  @override
  String get onboardingNext => 'Siguiente';

  @override
  String get onboardingPage1Subtitle =>
      'Marca los lugares en los que has estado y guarda los recuerdos unidos a ellos.';

  @override
  String get onboardingPage1Title => 'Tu vida en el mapa';

  @override
  String get onboardingPage2Subtitle =>
      'Encuentra lugares cercanos, guárdalos o conviértelos en un recuerdo en segundos.';

  @override
  String get onboardingPage2Title => 'Descubre lo que tienes cerca';

  @override
  String get onboardingPage3Subtitle =>
      'Todo permanece en este dispositivo salvo que decidas hacer una copia o compartirlo.';

  @override
  String get onboardingPage3Title => 'Tus recuerdos siguen siendo tuyos';

  @override
  String get onboardingSkip => 'Saltar';

  @override
  String get poiAddFirstMemory => 'Añade tu primer recuerdo de este lugar.';

  @override
  String get poiAddMemory => 'Añadir recuerdo';

  @override
  String get poiAddedByYou => 'Añadido por ti';

  @override
  String get poiDeletePlace => '¿Mover el lugar a la papelera?';

  @override
  String poiDeletePlaceMessage(Object name) {
    return '¿Seguro que quieres eliminar \"$name\"? También se perderán sus recuerdos y fotos.';
  }

  @override
  String get poiFromTouristDatabase => 'Desde la base de datos turística';

  @override
  String get poiLoadingOnlineDetails => 'Cargando detalles en línea...';

  @override
  String get poiLoadingDetails => 'Cargando detalles…';

  @override
  String get poiMemories => 'Recuerdos';

  @override
  String get poiNoCachedDescriptionTitle =>
      'Todavía no hay una descripción guardada de este lugar.';

  @override
  String get poiNoCachedDescriptionBody =>
      'Conéctate para cargar más detalles de fuentes en línea.';

  @override
  String get poiNoMemoriesYet => 'Aún no hay recuerdos';

  @override
  String poiPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String get poiPlanned => 'Planeado';

  @override
  String get poiQuickAdd => 'Guardado rápido';

  @override
  String get poiReadMore => 'Leer más';

  @override
  String get poiShowLess => 'Mostrar menos';

  @override
  String get poiVisitPlanTitle => 'Plan de visita';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name → $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return 'No puedes cambiar $currentStatus a $targetStatus.';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeName tiene recuerdos, por lo que no se puede quitar su estado.';
  }

  @override
  String get poiTouristSpot => 'Lugar turístico';

  @override
  String get poiTypeFood => 'Comida';

  @override
  String get poiTypeGeneral => 'Mixto';

  @override
  String get poiTypeLandmark => 'Emblemático';

  @override
  String get poiTypeMarket => 'Mercado';

  @override
  String get poiTypeMonument => 'Monumento';

  @override
  String get poiTypeMuseum => 'Museo';

  @override
  String get poiTypeNature => 'Naturaleza';

  @override
  String get poiTypeOther => 'Otro';

  @override
  String get poiTypePark => 'Parque';

  @override
  String get poiTypePlaceMemoryAnchor => 'Lugar';

  @override
  String get poiTypeReligious => 'Religioso';

  @override
  String get poiVisited => 'Visitado';

  @override
  String get poiWishlist => 'Guardado';

  @override
  String get quickAddAutoTitleHint =>
      'Se crea automáticamente a partir del nombre del lugar.';

  @override
  String get quickAddAddDetails => 'Añadir detalles';

  @override
  String get quickAddAutoTitleLabel => 'Se guardará como';

  @override
  String get quickAddChangePhoto => 'Cambiar';

  @override
  String get quickAddChooseFromGallery => 'Elegir de la galería';

  @override
  String get quickAddChoosePhoto => 'Añadir una foto';

  @override
  String get quickAddDefaultTitle => 'Recuerdo';

  @override
  String get quickAddNoteHelper => 'Basta con una nota breve.';

  @override
  String get quickAddNoteHint => 'Escribe una nota (opcional)';

  @override
  String get quickAddNoteTitle => '¿Qué pasó?';

  @override
  String get quickAddPhotoHint => 'Añadir una foto (opcional)';

  @override
  String get quickAddPhotoTitle => 'Foto';

  @override
  String get quickAddRating => 'Valoración';

  @override
  String get quickAddRatingTitle => 'Valoración rápida';

  @override
  String get quickAddRemovePhoto => 'Quitar foto';

  @override
  String get quickAddSaveMemory => 'Guardar recuerdo';

  @override
  String get quickAddSaved => 'Recuerdo guardado.';

  @override
  String get quickAddSaving => 'Guardando…';

  @override
  String get quickAddSubtitle =>
      'Guarda el momento ahora. Añade los detalles después.';

  @override
  String get quickAddTags => 'Etiquetas rápidas';

  @override
  String get quickAddTakePhoto => 'Hacer foto';

  @override
  String get quickAddTitle => 'Guardado rápido';

  @override
  String get quickMemorySheetNoDestinations => 'No se encontraron destinos';

  @override
  String get quickMemorySheetNoPois => 'No se encontraron lugares';

  @override
  String get quickMemorySheetSearchHint => 'Buscar destinos o lugares';

  @override
  String get quickMemorySheetSelectLocationFirst =>
      'Primero elige un país o destino.';

  @override
  String get quickMemorySheetTitle => 'Guardar recuerdo';

  @override
  String get memoryPlacePickerPlaceTitle => 'Elegir un lugar';

  @override
  String get memoryPlacePickerDestinationTitle => 'Elegir un destino';

  @override
  String get memoryPlacePickerCountryTitle => 'Elegir país';

  @override
  String get memoryPlacePickerWorldSubtitle => 'Todo el mundo';

  @override
  String get quickMemorySheetWithoutPoi => 'Añadir sin lugar';

  @override
  String get quickMemorySheetWithoutPoiHint =>
      'Elige un lugar, añade uno nuevo o continúa sin ninguno.';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return 'No se pudo abrir el lugar: $error';
  }

  @override
  String get searchCountriesLabel => 'Países';

  @override
  String searchCountryNotFound(Object countryId) {
    return 'No encontramos el país $countryId';
  }

  @override
  String get searchDiscoveryTip => 'Buscando en tu archivo y en el mapa.';

  @override
  String get searchHint => 'Buscar recuerdos, viajes, destinos o lugares';

  @override
  String get searchLoad => 'Cargar';

  @override
  String searchNoLocalResultsFor(Object query) {
    return 'No hay resultados guardados para \"$query\"';
  }

  @override
  String searchNoResultsFor(Object query) {
    return 'No encontramos resultados para \"$query\"';
  }

  @override
  String get searchNoVisitedCountries => 'Aún no has marcado ningún país';

  @override
  String get searchOpen => 'Abrir';

  @override
  String searchPlaceAdded(Object name) {
    return '$name añadido.';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    return '$name añadido. $count lugares cargados.';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name ya existe.';
  }

  @override
  String get searchDestinationsLabel => 'Destinos';

  @override
  String get searchPoisLabel => 'Lugares';

  @override
  String searchPopulation(Object population) {
    return 'Pob.: $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => 'Monumento';

  @override
  String get searchQuickChipMuseum => 'Museo';

  @override
  String get searchQuickChipParis => 'Paris';

  @override
  String get searchQuickChipTurkey => 'Turquía';

  @override
  String get searchQuickSearch => 'Búsqueda rápida';

  @override
  String get searchTitle => 'Buscar';

  @override
  String get searchRecentSearches => 'Búsquedas recientes';

  @override
  String get searchRemoveRecent => 'Eliminar búsqueda reciente';

  @override
  String get searchStartExploring => 'Empieza a explorar tu mapa';

  @override
  String get searchVisitedCountries => 'Países visitados';

  @override
  String searchVisitedCountriesCount(int count) {
    return 'Países visitados ($count)';
  }

  @override
  String get settingsBackup => 'Copia de seguridad';

  @override
  String get settingsContentSubtitle =>
      'Las descripciones de lugares priorizan el idioma de la app y luego el inglés.';

  @override
  String get settingsContentTitle => 'Idioma del contenido';

  @override
  String get settingsDebugDatabase => 'Base de datos debug';

  @override
  String get settingsGlobeDay => 'Día';

  @override
  String get settingsGlobeNight => 'Noche';

  @override
  String get settingsGlobeSubtitle =>
      'Elige si el globo 3D se abre de día o de noche.';

  @override
  String get settingsGlobeTitle => 'Aspecto del globo';

  @override
  String get settingsImportMemories => 'Importar recuerdos';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageEnglish => 'Inglés';

  @override
  String get settingsLanguageFrench => 'francés';

  @override
  String get settingsLanguageGerman => 'alemán';

  @override
  String get settingsLanguageJapanese => '日本語';

  @override
  String get settingsLanguageKorean => '한국어';

  @override
  String get settingsLanguagePortuguese => 'portugués';

  @override
  String get settingsLanguageSpanish => 'Español';

  @override
  String get settingsLanguageSubtitle =>
      'Elige Sistema o uno de los idiomas disponibles para la interfaz.';

  @override
  String get settingsLanguageSystem => 'Sistema';

  @override
  String get settingsLanguageTitle => 'Idioma de la app';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsToolsTitle => 'Herramientas';

  @override
  String get statsActivityTitle => 'Actividad';

  @override
  String get statsDestinationsCount => 'Destinos';

  @override
  String statsDestinationCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinos',
      one: '1 destino',
    );
    return '$_temp0';
  }

  @override
  String get statsCountriesCount => 'Países';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '$visited de $total países';
  }

  @override
  String get statsCoverageTitle => 'Cobertura';

  @override
  String get statsCurrentStreak => 'Racha actual';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count días',
      one: '1 día',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => 'Base de datos debug';

  @override
  String get statsLongestStreak => 'Mejor racha';

  @override
  String get statsMemoriesCount => 'Recuerdos';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recuerdos',
      one: '1 recuerdo',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => 'Cronología mensual';

  @override
  String get statsMostActiveMonth => 'Mejor mes';

  @override
  String get statsMostPhotographedTitle => 'Más fotografiados';

  @override
  String get statsNoMemoriesSubtitle =>
      'Añade recuerdos para ver tu actividad y tus patrones de viaje.';

  @override
  String get statsNoMemoriesTitle => 'Tus datos aparecerán aquí';

  @override
  String get statsOverviewTitle => 'Resumen general';

  @override
  String statsPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String get statsPhotosCount => 'Fotos';

  @override
  String statsPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lugares',
      one: '1 lugar',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => 'Lugares';

  @override
  String get statsPlanned => 'Planeado';

  @override
  String get statsRecentlyVisited => 'Visitados hace poco';

  @override
  String get statsSettingsTooltip => 'Abrir ajustes';

  @override
  String get statsStreaksTitle => 'Rachas';

  @override
  String get statsThisMonth => 'Este mes';

  @override
  String get statsThisYear => 'Este año';

  @override
  String get statsTitle => 'Resumen';

  @override
  String get statsTopCategoriesTitle => 'Categorías principales';

  @override
  String get statsTopDestinationsTab => 'Destinos';

  @override
  String get statsTopListEmpty => 'Guarda más recuerdos para ver tus rankings.';

  @override
  String get statsTopPlacesTab => 'Lugares';

  @override
  String get statsTopSpotsTitle => 'Lugares destacados';

  @override
  String get statsVisited => 'Visitado';

  @override
  String get statsWishlist => 'Guardado';

  @override
  String get statsWorldCoverage => 'Cobertura mundial';

  @override
  String get travelMapDetails => 'Detalles';

  @override
  String get travelMapLoadingPois => 'Cargando lugares…';

  @override
  String get travelMapPlaceNotFound => 'Lugar no encontrado';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lugares',
      one: '1 lugar',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    return '$count lugares cargados';
  }

  @override
  String get travelMapSearchHint => 'Buscar lugares';

  @override
  String get travelPlaceFilterAll => 'Todos';

  @override
  String get destinationLoadingPlacesSubtitle =>
      'Cargando lugares de este destino.';

  @override
  String get travelPlaceLoadingPoisTitle => 'Cargando lugares...';

  @override
  String get travelPlaceNoPlacesFoundTitle => 'No encontramos lugares';

  @override
  String get travelPlaceNoPoisSubtitle =>
      'Aún no hay lugares disponibles. Desliza hacia abajo para actualizar.';

  @override
  String get travelPlaceRefreshingPois => 'Actualizando lugares...';

  @override
  String get travelPlaceSearchHint => 'Buscar lugares';

  @override
  String get destinationTitleFallback => 'Destino';

  @override
  String get commonCreate => 'Crear';

  @override
  String get commonEdit => 'Editar';

  @override
  String get commonRemove => 'Quitar';

  @override
  String get commonSave => 'Guardar';

  @override
  String get tripLabel => 'Viaje';

  @override
  String get tripsLabel => 'Viajes';

  @override
  String get tripNewDialogTitle => 'Nuevo viaje';

  @override
  String get tripEditDialogTitle => 'Editar viaje';

  @override
  String get tripTitleHint => 'Título del viaje';

  @override
  String get tripSelectTitle => 'Elegir viaje';

  @override
  String get tripNew => 'Nuevo viaje';

  @override
  String get tripBrowse => 'Explorar viajes';

  @override
  String get tripRecent => 'Viajes recientes';

  @override
  String get tripsSearchHint => 'Buscar viajes';

  @override
  String get tripsEmptyTitle => 'Aún no hay viajes';

  @override
  String get tripsEmptySubtitle =>
      'Crea tu primer viaje para agrupar recuerdos.';

  @override
  String get tripsSearchEmptyTitle => 'No hay viajes coincidentes';

  @override
  String get tripsSearchEmptySubtitle =>
      'Prueba otro título o borra la búsqueda.';

  @override
  String get tripNoMemories => 'Aún no hay recuerdos';

  @override
  String get tripDeleteTitle => '¿Mover el viaje a la papelera?';

  @override
  String get tripDeleteBody =>
      'El viaje permanecerá 30 días en la papelera. Sus recuerdos seguirán en tu biblioteca.';

  @override
  String get tripNotFound => 'Viaje no encontrado';

  @override
  String get tripMemoriesTitle => 'Recuerdos';

  @override
  String get tripChangeCover => 'Cambiar portada';

  @override
  String tripCreatedOn(Object date) {
    return 'Creado el $date';
  }

  @override
  String get tripCreateBook => 'Crear libro de viaje';

  @override
  String get tripSummary => 'Resumen del viaje';

  @override
  String get tripDateRange => 'Rango de fechas';

  @override
  String get tripDateStart => 'Inicio';

  @override
  String get tripDateEnd => 'Fin';

  @override
  String get tripEditMemories => 'Editar recuerdos';

  @override
  String get tripMemoryRemoved => 'Recuerdo eliminado del viaje';

  @override
  String get tripAddExistingMemory => 'Añadir recuerdo';

  @override
  String get tripChooseMemory => 'Elegir un recuerdo';

  @override
  String get tripChooseMemorySubtitle =>
      'Añade un recuerdo existente a este viaje. Si pertenece a otro viaje, se moverá aquí.';

  @override
  String get tripMemoryAdded => 'Recuerdo añadido a este viaje.';

  @override
  String get tripNoAvailableMemories => 'No hay recuerdos para añadir';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      'Todos los recuerdos de tu biblioteca ya forman parte de este viaje.';

  @override
  String get tripNoPhotos => 'Aún no hay fotos';

  @override
  String get tripCoverPickerTitle => 'Elegir portada';

  @override
  String get tripCoverPickerSubtitle => 'Elige una foto de este viaje.';

  @override
  String get tripTravelBookSoon =>
      'libro de viaje estará disponible aquí muy pronto.';

  @override
  String get tripFilterEmpty =>
      'Todavía no hay recuerdos para este filtro de viaje.';

  @override
  String get tripFilterClear => 'Limpiar filtro de viaje';

  @override
  String get tripAllMemories => 'Todos los recuerdos';

  @override
  String get triplessMemories => 'Recuerdos sin viaje';

  @override
  String get statsTopTripsTitle => 'Viajes principales';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recuerdos',
      one: '$count recuerdo',
    );
    return '$_temp0';
  }

  @override
  String tripPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      one: '$count foto',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lugares',
      one: '$count lugar',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => 'Compartir mapa';

  @override
  String get shareMapFormatSection => 'Formato';

  @override
  String get shareMapThemeSection => 'Tema';

  @override
  String get shareMapLayersSection => 'Capas';

  @override
  String get shareMapStatsSection => 'Estadísticas';

  @override
  String get shareMapTitleSection => 'Título';

  @override
  String get shareMapFormatPost => 'Publicación';

  @override
  String get shareMapFormatStory => 'Historia';

  @override
  String get shareMapThemeDark => 'Oscuro';

  @override
  String get shareMapThemeLight => 'Claro';

  @override
  String get shareMapExplored => 'Explorado';

  @override
  String get shareMapDefaultTitle => 'Mi mapa de viajes';

  @override
  String get shareMapSave => 'Guardar';

  @override
  String get shareMapShare => 'Compartir';

  @override
  String get shareMapSavedToGallery => 'Guardado en la galería';

  @override
  String get shareMapExportFailed =>
      'No se pudo exportar el mapa. Inténtalo de nuevo.';

  @override
  String get shareMapCtaTitle => 'Comparte tu mapa de viajes';

  @override
  String get shareMapCtaSubtitle => 'Crea un póster de mapa para compartir';

  @override
  String get galleryTitle => 'Galería de fotos';

  @override
  String get galleryAllPhotos => 'Todas las fotos';

  @override
  String get galleryAll => 'Todo';

  @override
  String get galleryFilterCountry => 'País';

  @override
  String get galleryFilterDestination => 'Destino';

  @override
  String get galleryFilterPlace => 'Lugar';

  @override
  String get galleryFilterTrip => 'Viaje';

  @override
  String get galleryFilterSearchHint => 'Buscar filtros';

  @override
  String get galleryFilterNoResults => 'No hay opciones coincidentes.';

  @override
  String get galleryEmptyTitle => 'Aún no hay fotos';

  @override
  String get galleryEmptySubtitle =>
      'Añade fotos a un recuerdo para verlas aquí.';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return 'No hay fotos de $name';
  }

  @override
  String get galleryFilteredEmptySubtitle => 'Prueba con otro filtro.';

  @override
  String get galleryClearFilter => 'Borrar filtro';

  @override
  String get galleryLoadMoreFailed => 'No se pudieron cargar las fotos.';

  @override
  String get galleryViewerNotFound => 'Esta foto ya no está disponible.';

  @override
  String get galleryViewerInfo => 'Información de la foto';

  @override
  String get galleryViewerMemory => 'Recuerdo';

  @override
  String get galleryViewerExternalMapsMessage =>
      'Esto abrirá las coordenadas guardadas en otra app de mapas fuera de Travel Archive.';

  @override
  String get galleryViewerShowOnMap => 'Mostrar en el mapa';

  @override
  String get galleryViewerMapAction => 'Abrir en Mapas';

  @override
  String get galleryViewerMapFailed => 'No se pudo abrir Mapas.';

  @override
  String get externalMapsDialogTitle => '¿Abrir una app de mapas externa?';

  @override
  String get offlineMapNotice =>
      'Estás viendo un mapa descargado. No se muestran las actualizaciones en línea.';

  @override
  String get travelBookPreviewTitle => 'Libro de viaje';

  @override
  String get travelBookEmptyTitle => 'Aún no hay páginas';

  @override
  String get travelBookEmptySubtitle =>
      'Añade al menos un recuerdo para convertir este viaje en un libro.';

  @override
  String get travelBookSummaryTitle => 'Resumen del viaje';

  @override
  String get travelBookMemories => 'Recuerdos';

  @override
  String get travelBookPhotos => 'Fotos';

  @override
  String get travelBookPlaces => 'Lugares';

  @override
  String get travelBookCountries => 'Países';

  @override
  String get travelBookSavePdf => 'Guardar PDF';

  @override
  String get travelBookSharePdf => 'Compartir PDF';

  @override
  String get travelBookSavingPdf => 'Preparando el PDF…';

  @override
  String get travelBookPdfSaved => 'PDF guardado.';

  @override
  String get travelBookPdfFailed => 'No se pudo exportar el PDF.';

  @override
  String get travelBookLoading => 'Creando tu libro…';

  @override
  String get travelBookBackCover => 'Creado con Travel Archive';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return 'Página $current de $total';
  }

  @override
  String get travelBookCreateTitle => 'Crear libro de viaje';

  @override
  String get travelBookCreateFailed => 'No se pudo crear el libro de viajes.';

  @override
  String get travelBookJourneyMapTitle => 'Mapa de viaje';

  @override
  String get travelBookUnavailableTitle => 'Libro de viaje no disponible';

  @override
  String get travelBookUnavailableSubtitle =>
      'Este viaje no se pudo cargar para la generación de libros.';

  @override
  String get travelBookNoTripMemoriesTitle => 'Aún no hay recuerdos de viaje';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      'Añade al menos un recuerdo a este viaje antes de crear un libro de viajes.';

  @override
  String get travelBookBackToTrip => 'volver al viaje';

  @override
  String get travelBookWizardChooseMemoriesTitle => 'Elegir recuerdos';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      'Usa todos los recuerdos o elige cuáles incluir en el libro.';

  @override
  String get travelBookWizardChooseThemeTitle => 'Elige el tema';

  @override
  String get travelBookWizardChooseThemeSubtitle =>
      'Elija la dirección visual para el libro generado.';

  @override
  String get travelBookWizardPickCoverTitle => 'Elegir portada';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      'Elige una foto de portada o deja que Travel Archive elija una.';

  @override
  String get travelBookWizardAddSubtitleTitle => 'Agregar subtítulo';

  @override
  String get travelBookWizardAddSubtitleSubtitle =>
      'Agregue un subtítulo opcional breve para la portada.';

  @override
  String get travelBookWizardMapPagesTitle => 'Páginas de mapas';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      'Decida si el libro debe insertar páginas de mapas de viaje inteligentes.';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return '$memories recuerdos seleccionados · $photos fotos disponibles';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle =>
      'Utilice todos los recuerdos del viaje';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      'Desactive esta opción para conservar recuerdos específicos del libro.';

  @override
  String get travelBookWizardAllIncludedTitle => 'Se incluye todo el viaje';

  @override
  String get travelBookWizardAllIncludedSubtitle =>
      'Puedes cambiar la selección antes de crear el libro.';

  @override
  String get travelBookWizardNoPhotosTitle => 'No hay fotos en esta selección';

  @override
  String get travelBookWizardNoPhotosSubtitle =>
      'Puedes crear el libro ahora y elegir una portada después.';

  @override
  String get travelBookWizardCoverSubtitleLabel => 'Subtítulo de portada';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      'Opcional. Úselo para una breve línea de estado de ánimo, temporada o contexto.';

  @override
  String get travelBookWizardCoverSubtitleHint =>
      'Ejemplo: una semana tranquila junto al agua';

  @override
  String get travelBookWizardNoSubtitle => 'Sin subtítulos';

  @override
  String get travelBookWizardInsertMapPagesTitle =>
      'Insertar páginas de mapas inteligentes';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      'Añade mapas de ruta cuando el viaje cubra suficiente distancia.';

  @override
  String get travelBookWizardGenerationSummaryTitle => 'Resumen de generación';

  @override
  String get travelBookWizardCoverAutoNoPhoto =>
      'Auto (no hay foto seleccionada)';

  @override
  String get travelBookWizardCoverAuto => 'Automática';

  @override
  String get travelBookWizardCoverCustomPhoto => 'Foto personalizada';

  @override
  String get travelBookWizardMapsEnabled => 'Activado';

  @override
  String get travelBookWizardMapsDisabled => 'Desactivado';

  @override
  String get travelBookDatesUnavailable => 'Fechas no disponibles';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return 'Paso $current de $total';
  }

  @override
  String get travelBookWizardBack => 'Atrás';

  @override
  String get travelBookWizardNext => 'Próximo';

  @override
  String get travelBookWizardCreateBook => 'Crear libro';

  @override
  String get travelBookThemeMinimalName => 'Mínimo';

  @override
  String get travelBookThemeMinimalDescription =>
      'Limpio, moderno y sobrio. Lo mejor para libros con fotografías nítidas.';

  @override
  String get travelBookThemeVintageName => 'Antiguo';

  @override
  String get travelBookThemeVintageDescription =>
      'Más cálido y de archivo, con un encuadre más suave y una sensación de papel.';

  @override
  String get travelBookThemeModernMagazineName => 'Revista Moderna';

  @override
  String get travelBookThemeModernMagazineDescription =>
      'Más nítido, editorial y de mayor contraste para diseños más atrevidos.';

  @override
  String get travelBookAutomaticCoverTitle => 'Cobertura automática';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      'Usa la portada del viaje o deja que Travel Archive elija una foto.';

  @override
  String get travelBookSelectedMemoryPhoto => 'Foto de recuerdo seleccionada';

  @override
  String travelBookPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String travelBookMemoriesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recuerdos seleccionados',
      one: '1 recuerdo seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => 'Editar libro de viaje';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Libro de viajes regenerado con $count advertencias.',
      one: 'Libro de viajes regenerado con 1 advertencia.',
      zero: 'Libro de viajes regenerado.',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed =>
      'No se pudo regenerar el libro de viajes.';

  @override
  String get travelBookReorderFailed => 'No se pudieron reordenar las páginas.';

  @override
  String get travelBookManualMemoryPageAdded => 'Página de recuerdo añadida.';

  @override
  String get travelBookManualMapPageAdded =>
      'Se agregó la página del mapa manual.';

  @override
  String get travelBookManualQuotePageAdded => 'Página de texto añadida.';

  @override
  String get travelBookAddPageFailed => 'No se pudo agregar la página.';

  @override
  String get travelBookAddQuotePageDialogTitle => 'Añadir página de texto';

  @override
  String get travelBookAddQuotePageDialogHint => 'Escribe tu texto';

  @override
  String get travelBookAddQuotePlaceholder => 'Escribe tu texto.';

  @override
  String get travelBookProjectNotFoundTitle => 'Libro de viaje no encontrado';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      'Es posible que este proyecto haya sido eliminado o que nunca haya terminado de generarse.';

  @override
  String get travelBookBackToTrips => 'Volver a viajes';

  @override
  String get travelBookPagesTitle => 'paginas';

  @override
  String get travelBookSavingOrder => 'Guardando el orden…';

  @override
  String get travelBookNoPagesGenerated => 'Aún no hay páginas.';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
      zero: 'No hay páginas',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => 'Mapas en';

  @override
  String get travelBookMapsOff => 'Mapas apagados';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories recuerdos seleccionados',
      one: '1 recuerdo seleccionado',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos fotos listas',
      one: '1 foto lista',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories =>
      'Cargando los recuerdos y las fotos seleccionados…';

  @override
  String get travelBookSourceMemoriesLoadFailed =>
      'No se pudieron cargar los recuerdos seleccionados.';

  @override
  String get travelBookRegenerateAll => 'Volver a generar todo';

  @override
  String get travelBookAddPageTitle => 'Añadir página';

  @override
  String get travelBookAddPageButton => 'Agregar';

  @override
  String get travelBookExportPdf => 'Exportar como PDF';

  @override
  String get travelBookInspect => 'Inspeccionar';

  @override
  String get travelBookManualTag => 'Personalizada';

  @override
  String get travelBookAddMemoryPageTitle => 'Página de recuerdo';

  @override
  String get travelBookAddMemoryPageSubtitle =>
      'Crea una página a partir de uno de los recuerdos seleccionados.';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle =>
      'Los recuerdos seleccionados no tienen fotos para una página de recuerdo.';

  @override
  String get travelBookAddMapPageTitle => 'Página del mapa';

  @override
  String get travelBookAddMapPageSubtitle =>
      'Añade un resumen de la ruta basado en los recuerdos seleccionados.';

  @override
  String get travelBookAddMapPageDisabledSubtitle =>
      'No hay datos de coordenadas disponibles para una página de mapa.';

  @override
  String get travelBookAddQuotePageTitle => 'Página de texto';

  @override
  String get travelBookAddQuotePageSubtitle =>
      'Añade texto libre entre los capítulos de recuerdos.';

  @override
  String get travelBookChooseMemory => 'Elegir recuerdo';

  @override
  String get travelBookChoosePhoto => 'Elegir foto';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return 'Espacio para fotos $slot';
  }

  @override
  String get travelBookTapChoosePhoto => 'Toca para elegir una foto';

  @override
  String get travelBookUserSelectedPhoto => 'Foto seleccionada por el usuario';

  @override
  String get travelBookGeneratedPhoto => 'Foto generada';

  @override
  String get travelBookReset => 'Reiniciar';

  @override
  String get travelBookPageInspectorTitle => 'Detalles de la página';

  @override
  String get travelBookTemplateSectionTitle => 'Plantilla';

  @override
  String get travelBookPhotosSectionTitle => 'Fotos';

  @override
  String get travelBookTextSectionTitle => 'Texto';

  @override
  String get travelBookRemovePage => 'Eliminar página';

  @override
  String get travelBookSaveChangesFailed =>
      'No se pudieron guardar los cambios de página.';

  @override
  String travelBookEditFieldTitle(Object field) {
    return 'Editar $field';
  }

  @override
  String get travelBookRemovePageTitle => '¿Quitar página?';

  @override
  String get travelBookRemovePageSubtitle =>
      'Esta página será eliminada del libro. Puedes agregar uno nuevo más tarde.';

  @override
  String get travelBookTemplateCoverHero => 'Héroe de portada';

  @override
  String get travelBookTemplateSummary => 'Resumen';

  @override
  String get travelBookTemplateFullBleed => 'Sangrado completo';

  @override
  String get travelBookTemplateHeroCaption => 'Leyenda del héroe';

  @override
  String get travelBookTemplateDuo => 'Dúo';

  @override
  String get travelBookTemplateQuad => 'Cuadrícula 4';

  @override
  String get travelBookTemplateMap => 'Mapa';

  @override
  String get travelBookTemplateQuote => 'Texto';

  @override
  String get travelBookTemplateBack => 'Atrás';

  @override
  String get travelBookFieldTitle => 'Título';

  @override
  String get travelBookFieldSubtitle => 'Subtitular';

  @override
  String get travelBookFieldDate => 'Fecha';

  @override
  String get travelBookFieldNote => 'Nota';

  @override
  String get travelBookFieldQuote => 'Texto';

  @override
  String get travelBookFieldLocation => 'Ubicación';

  @override
  String get travelBookFieldBranding => 'Herrada';

  @override
  String get travelBookStatusDraft => 'Borrador';

  @override
  String get travelBookStatusGenerating => 'generando';

  @override
  String get travelBookStatusReady => 'Listo';

  @override
  String get travelBookStatusExporting => 'Exportador';

  @override
  String get travelBookStatusFailed => 'Fallido';

  @override
  String get travelBookPageKindCover => 'Cubrir';

  @override
  String get travelBookPageKindSummary => 'Resumen';

  @override
  String get travelBookPageKindMemory => 'Recuerdo';

  @override
  String get travelBookPageKindMap => 'Mapa';

  @override
  String get travelBookPageKindQuote => 'Texto';

  @override
  String get travelBookPageKindBack => 'Atrás';

  @override
  String get travelBookExportSaveSubtitle =>
      'Guarde el libro generado como un archivo PDF local.';

  @override
  String get travelBookExportShareSubtitle =>
      'Cree un PDF temporal y abra la hoja para compartir del sistema.';

  @override
  String get permissionLocationTitle => 'Acceso a la ubicación';

  @override
  String get permissionLocationWhy => 'Por qué necesitamos tu ubicación:';

  @override
  String get permissionLocationNearby => 'Mostrar lugares cercanos';

  @override
  String get permissionLocationAccurateMemories =>
      'Guardar recuerdos con ubicaciones precisas';

  @override
  String get permissionLocationFasterMemories =>
      'Ayudarte a crear recuerdos más rápido';

  @override
  String get permissionLocationPrivacy =>
      'Tu ubicación se usa en este dispositivo para mostrar lugares cercanos.';

  @override
  String get permissionNotNow => 'Ahora no';

  @override
  String get permissionPhotoTitle => 'Acceso a fotos';

  @override
  String get permissionPhotoWhy => 'Por qué necesitamos acceso a tus fotos:';

  @override
  String get permissionPhotoImportPast =>
      'Importar las fotos de viaje que elijas';

  @override
  String get permissionPhotoAddToMemories => 'Añadir fotos a tus recuerdos';

  @override
  String get permissionPhotoBackupRestore =>
      'Incluir fotos al hacer o restaurar una copia';

  @override
  String get permissionPhotoPrivacy =>
      'Las fotos permanecen en este dispositivo salvo que decidas copiarlas o compartirlas.';

  @override
  String get countrySurfaceRegions => 'Regiones';

  @override
  String get countrySurfaceDestinations => 'Destinos';

  @override
  String get travelMapGettingLocation => 'Obteniendo tu ubicación...';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      'Estás fuera del área de este destino. Mantén pulsado el mapa para añadir una ubicación.';

  @override
  String travelMapNewPlacesFound(int count) {
    return 'Nuevos lugares encontrados: $count';
  }

  @override
  String get travelMapPoiAlreadySaved => 'Ya guardado';

  @override
  String get commonUndo => 'Deshacer';

  @override
  String get commonRedo => 'Rehacer';

  @override
  String get commonClose => 'Cerrar';

  @override
  String get a11yPreviousPhoto => 'Foto anterior';

  @override
  String get a11yNextPhoto => 'Foto siguiente';

  @override
  String get a11yZoomIn => 'Acercar';

  @override
  String get a11yZoomOut => 'Alejar';

  @override
  String get a11yResetZoom => 'Restablecer zoom';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current de $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return 'Zoom del $percent %';
  }

  @override
  String get a11yBrowseCountries => 'Explorar países';

  @override
  String get a11yBrowseList => 'Explorar lista';

  @override
  String get a11yShowOnMap => 'Mostrar en el mapa';

  @override
  String get a11yOpenCountry => 'Abrir país';

  @override
  String get a11yMapView => 'Vista de mapa';

  @override
  String get a11yMapViewHint => 'Explora los lugares como lista.';

  @override
  String get a11yExpandList => 'Expandir lista';

  @override
  String get a11yCollapseList => 'Contraer lista';

  @override
  String get a11yMoveUp => 'Mover arriba';

  @override
  String get a11yMoveDown => 'Mover abajo';

  @override
  String get a11ySelected => 'Seleccionado';

  @override
  String get a11yCountryListTitle => 'Países';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count países',
      one: '1 país',
      zero: 'No hay países',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => 'Explora tu mundo';

  @override
  String get atlasTopSubtitle => 'Tus recuerdos cobran vida en el mapa.';

  @override
  String get atlasSearchTooltip => 'Buscar';

  @override
  String get atlasTuneTooltip => 'Cambiar vista';

  @override
  String get atlasModeDay => 'Modo diurno';

  @override
  String get atlasModeNight => 'Modo nocturno';

  @override
  String get atlasCountryCta => 'Explorar';

  @override
  String get geographicInfoCta => 'Ver guía';

  @override
  String get geographicInfoCountryTitle => 'Guía del país';

  @override
  String get geographicInfoGuideTitle => 'Guía';

  @override
  String get geographicInfoDestinationTitle => 'Guía';

  @override
  String get geographicInfoCountryLabel => 'País';

  @override
  String get geographicInfoDestinationLabel => 'Destino';

  @override
  String geographicInfoNamedGuide(String name) {
    return 'Guía de $name';
  }

  @override
  String get geographicInfoVisitedPlaces => 'Lugares visitados';

  @override
  String get geographicInfoVisitedDestinations => 'Destinos visitados';

  @override
  String get geographicInfoExploreMap => 'Explorar en el mapa';

  @override
  String get atlasCountryLoading => 'Cargando tu archivo...';

  @override
  String get atlasCountryCopyWithMemories => 'Un destino lleno de recuerdos.';

  @override
  String get atlasCountryCopyPlanned => 'Un nuevo destino en tus planes.';

  @override
  String get atlasCountryCopyWishlist =>
      'Uno de los lugares que quieres conocer algún día.';

  @override
  String get atlasCountryCopyEmpty =>
      'Tus recuerdos de este país aparecerán aquí.';

  @override
  String get atlasCountryMetricMemories => 'Recuerdos';

  @override
  String get atlasCountryMetricDestinations => 'Destinos';

  @override
  String get atlasCountryMetricPlaces => 'Lugares';

  @override
  String get memoryDeleteWarning =>
      'Este recuerdo permanecerá 30 días en la papelera. Podrás restaurarlo durante ese tiempo.';

  @override
  String get memoryMoveToTrashTitle => '¿Mover este recuerdo a la papelera?';

  @override
  String get memoryMovedToTrash => 'Recuerdo movido a la papelera.';

  @override
  String get memoryRestoreFailed => 'No se pudo restaurar el recuerdo.';

  @override
  String get memoryPhotoRemoved => 'Foto eliminada de este recuerdo.';

  @override
  String get memoryPhotoRestoreFailed => 'La foto no se pudo restaurar.';

  @override
  String get memoryDestinationLinkRemoved =>
      'Se eliminó el vínculo con el lugar. Se conserva el destino.';

  @override
  String get memoryPlaceLinkRestoreFailed =>
      'No se pudo restaurar el vínculo del lugar.';

  @override
  String get memoryRemovedFromTrip => 'Recuerdo eliminado del viaje.';

  @override
  String get memoryTripLinkRestoreFailed =>
      'No se pudo restaurar el enlace de viaje.';

  @override
  String get memoryTripRequired =>
      'Crea otro viaje antes de mover este recuerdo.';

  @override
  String get memoryMoveToTripTitle => 'Mover recuerdo al viaje';

  @override
  String get memoryMoveToTripSubtitle =>
      'La relación de viaje anterior se puede deshacer.';

  @override
  String get memoryTripMoved => 'El recuerdo se movió al viaje.';

  @override
  String get memoryTripAssignmentRestoreFailed =>
      'No se pudo restaurar la asignación de viaje.';

  @override
  String get memoryDeleteFailed =>
      'No se pudo mover el recuerdo a la papelera.';

  @override
  String get memoryPhotoRemoveFailed => 'La foto no se pudo eliminar.';

  @override
  String get memoryPlaceLinkRemoveFailed =>
      'No se pudo eliminar el enlace del lugar.';

  @override
  String get memoryTripLinkRemoveFailed =>
      'No se pudo eliminar el enlace de viaje.';

  @override
  String get memoryMoveToTripFailed => 'No se pudo mover el recuerdo.';

  @override
  String get memoryRemoveFromTrip => 'Eliminar del viaje';

  @override
  String get memoryMoveToAnotherTrip => 'Mover a otro viaje';

  @override
  String get travelBookPageRemoved => 'Página eliminada.';

  @override
  String get travelBookMovedToTrash => 'Libro de viaje movido a la papelera.';

  @override
  String get travelBookRestoreFailed =>
      'No se pudo restaurar el libro de viajes.';

  @override
  String get travelBookPreparingPdf => 'Preparando PDF…';

  @override
  String exportPdfProgress(Object percent) {
    return 'Exportando PDF… $percent %';
  }

  @override
  String get travelBookDeleteTitle => '¿Mover el libro de viaje a la papelera?';

  @override
  String get travelBookDeleteWarning =>
      'El libro, sus páginas y los archivos vinculados se pueden restaurar durante 30 días. El viaje de origen y los recuerdos no cambian.';

  @override
  String get travelBookDeleteFailed =>
      'No se pudo mover el libro de viaje a la papelera.';

  @override
  String get backupMemories => 'Recuerdos';

  @override
  String backupMemoryCount(int count) {
    return '$count recuerdos';
  }

  @override
  String backupTravelBookCount(int count) {
    return '$count libros de viaje';
  }

  @override
  String get backupInProgress => 'Creando copia…';

  @override
  String get backupPasswordTitle => 'Copia cifrada';

  @override
  String get backupPasswordWarning =>
      'No se puede restaurar una copia cuya contraseña se ha olvidado.';

  @override
  String get backupPasswordRestoreInstruction =>
      'Introduce la contraseña para restaurar esta copia.';

  @override
  String get backupErrorPassword => 'Esta contraseña no coincide con la copia.';

  @override
  String get backupErrorUnsupported =>
      'Esta versión de copia no es compatible.';

  @override
  String get backupErrorMissing =>
      'No se encontró el archivo de copia seleccionado.';

  @override
  String get backupErrorStorage =>
      'No hay suficiente espacio libre para completar esta acción.';

  @override
  String get backupErrorCorrupted => 'Esta copia está dañada o incompleta.';

  @override
  String get backupErrorGeneric =>
      'Esta copia no se pudo abrir de forma segura. Prueba con otra copia.';

  @override
  String get backupErrorCreateGeneric =>
      'No se pudo crear la copia de seguridad. Inténtalo de nuevo.';

  @override
  String get backupErrorBusy =>
      'Hay otra operación de datos en curso. Inténtalo de nuevo en breve.';

  @override
  String get backupErrorFileAccess =>
      'No se pudo leer o escribir el archivo de copia. Comprueba el acceso a los archivos y el espacio disponible.';

  @override
  String get backupPasswordLabel => 'Contraseña';

  @override
  String get backupConfirmPasswordLabel => 'Confirmar Contraseña';

  @override
  String get backupPasswordMismatch => 'Las contraseñas no coinciden.';

  @override
  String get backupContinue => 'Continuar';

  @override
  String get a11yRevealEntry => 'Mostrar contraseña';

  @override
  String get a11yConcealEntry => 'Ocultar contraseña';

  @override
  String get backupProgressPreparing => 'Preparando copia de seguridad…';

  @override
  String get backupProgressAddingDatabase => 'Agregando base de datos…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return 'Agregando fotos $current de $total…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return 'Agregando miniaturas $current de $total…';
  }

  @override
  String get backupProgressAddingMetadata => 'Agregando metadatos…';

  @override
  String get backupProgressCreatingArchive =>
      'Creando archivo de copia de seguridad…';

  @override
  String get backupProgressComplete => 'Copia de seguridad completa.';

  @override
  String get backupProgressDerivingKey => 'Creando clave de cifrado...';

  @override
  String get backupProgressEncrypting => 'Cifrando copia de seguridad…';

  @override
  String get backupProgressEncrypted => 'Copia de seguridad cifrada completa.';

  @override
  String get backupProgressReading => 'Leyendo copia de seguridad…';

  @override
  String get backupProgressRestoringDatabase => 'Restaurando base de datos…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return 'Restaurando fotos $current de $total…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return 'Restaurando miniaturas $current de $total…';
  }

  @override
  String get backupProgressFinalizing => 'Finalizando la restauración…';

  @override
  String get backupProgressRestoreComplete => 'Restauración completa.';

  @override
  String get backupProgressDecrypting => 'Descifrando copia de seguridad…';

  @override
  String get backupProgressVerified => 'Copia de seguridad cifrada verificada.';

  @override
  String get travelMapSearchNewPlaces => 'buscar nuevos lugares';

  @override
  String get travelMapSwitchTo2d => 'Cambiar a vista 2D';

  @override
  String get travelMapSwitchTo3d => 'Cambiar a vista 3D';

  @override
  String get travelMapResetNorth => 'Restablecer al norte';

  @override
  String get travelMapFocusMyLocation => 'Ir a mi ubicación';

  @override
  String get travelMapPlacePinHint => 'Mueve el mapa para colocar el marcador.';

  @override
  String get travelMapChoosePlaceTitle => '¿Es este el lugar?';

  @override
  String get travelMapChoosePlaceBody =>
      'Elija uno de los lugares que se muestran en el mapa o agregue su propio pin.';

  @override
  String get commonSaved => 'Guardado';

  @override
  String get travelMapAtlasDetail => 'Detalles del atlas';

  @override
  String get backupCreateEncrypted =>
      'Crear copia de seguridad protegida con contraseña';

  @override
  String get memoryRemovePhoto => 'Quitar foto del recuerdo';

  @override
  String get tripCoverChanged => 'Se cambió la cobertura del viaje.';

  @override
  String get tripCoverChangeFailed =>
      'No se pudo cambiar la portada del viaje.';

  @override
  String get tripCoverRemoved => 'Se quitó la cubierta de viaje.';

  @override
  String get tripCoverRemoveFailed => 'No se pudo quitar la cubierta de viaje.';

  @override
  String get tripMovedToTrash =>
      'Viaje movido a la papelera. Los recuerdos permanecen en tu archivo.';

  @override
  String get tripRestoreFailed => 'No se pudo restaurar el viaje.';

  @override
  String get tripDeleteFailed => 'No se pudo mover el viaje a la papelera.';

  @override
  String get tripRemoveCover => 'Quitar cobertura de viaje';

  @override
  String poiTrashWarning(Object name) {
    return '$name permanecerá 30 días en la Papelera. Los recuerdos conservan su vínculo con el destino y no se elimina ninguna foto.';
  }

  @override
  String get poiMovedToTrash => 'El lugar se movió a la Papelera.';

  @override
  String get poiRestoreFailed => 'No se pudo restaurar el lugar.';

  @override
  String get poiDeleteFailed => 'No se pudo mover el lugar a la papelera.';

  @override
  String get poiVisitsTitle => 'Visitas';

  @override
  String get poiVisitsSubtitle =>
      'Corregir una fecha o eliminar una visita manual.';

  @override
  String get poiVisitFromMemory => 'Desde un recuerdo';

  @override
  String get poiVisitManual => 'visita manual';

  @override
  String get poiEditVisitDate => 'Editar fecha de visita';

  @override
  String get poiRemoveVisit => 'Quitar visita';

  @override
  String get poiVisitUpdated => 'Visita actualizada.';

  @override
  String get poiVisitUpdateFailed => 'La visita no se pudo actualizar.';

  @override
  String get poiPhotoUnavailable => 'Foto no disponible';

  @override
  String get memoryRemoveSpecificPlace => 'Quitar lugar';

  @override
  String get restoreRecoveryBlockedMessage =>
      'La recuperación requiere atención. Tus datos están seguros. Inténtalo de nuevo antes de abrir la app.';

  @override
  String get appearanceTitle => 'Apariencia';

  @override
  String get appearanceSubtitle => 'Elige el aspecto de Travel Archive.';

  @override
  String get themeSystemDefault => 'Predeterminado del sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get offlineDestinationDownload => 'Descargar para usar sin conexión';

  @override
  String get offlineDestinationZoom => 'Hasta el zoom 13';

  @override
  String offlineDestinationTiles(int count) {
    return '$count teselas de mapa';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return 'Aproximadamente $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      'Se reutilizarán los datos de mapa almacenados previamente. El uso real de red puede ser menor que el tamaño total del mapa.';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return 'Descarga del mapa sin conexión de $destination';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return 'Descargar $destination para usarlo sin conexión';
  }

  @override
  String get offlineMapFixedZoom =>
      'Incluye detalles del destino y sus alrededores';

  @override
  String offlineMapTileCount(int count) {
    return '$count teselas de mapa';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return 'Aproximadamente $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown =>
      'No se pudo leer el almacenamiento disponible';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return 'Almacenamiento disponible: $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      'Este destino cubre un área extensa. Confirma antes de descargar.';

  @override
  String get offlineMapCacheReuse =>
      'Se reutilizarán los datos de mapa ya almacenados en caché. El uso real de red puede ser menor que el tamaño total del mapa.';

  @override
  String offlineMapNetworkState(String network) {
    return 'Red: $network';
  }

  @override
  String get offlineMapAllowMobileData =>
      'Permitir datos móviles para esta descarga';

  @override
  String get offlineMapWifiDefault =>
      'Solo Wi-Fi está activado de forma predeterminada.';

  @override
  String get offlineMapNetworkWifi => 'Wi-Fi';

  @override
  String get offlineMapNetworkMobile => 'Datos móviles';

  @override
  String get offlineMapNetworkOffline => 'Sin conexión';

  @override
  String get offlineMapNetworkUnknown => 'Estado de red no disponible';

  @override
  String offlineMapProgress(int completed, int required) {
    return '$completed de $required descargados';
  }

  @override
  String get offlineMapCancel => 'Cancelar descarga';

  @override
  String get offlineMapDownloadAction => 'Descargar para usar sin conexión';

  @override
  String get offlineMapErrorInvalidBounds =>
      'Este destino no está disponible sin conexión.';

  @override
  String get offlineMapErrorRegionTooLarge =>
      'Este destino no se puede guardar por completo sin conexión.';

  @override
  String get offlineMapErrorTileLimit =>
      'Esta descarga supera el límite de seguridad de teselas sin conexión.';

  @override
  String get offlineMapErrorStorage =>
      'No hay suficiente almacenamiento disponible para esta descarga.';

  @override
  String get offlineMapErrorWifi =>
      'Conéctate a Wi-Fi o permite datos móviles para descargar este mapa.';

  @override
  String get offlineMapErrorNetwork =>
      'Se necesita una conexión de red para descargar este mapa.';

  @override
  String get offlineMapErrorProviderDisabled =>
      'Las descargas de mapas no están disponibles temporalmente. Inténtalo más tarde.';

  @override
  String get offlineMapErrorProviderUnavailable =>
      'El servicio de descarga de mapas no está disponible. Inténtalo más tarde.';

  @override
  String get offlineMapErrorRepair => 'Repara este mapa antes de usarlo.';

  @override
  String get offlineMapErrorPartial =>
      'Solo un tema de mapa está listo. Repara la descarga para completar el otro tema.';

  @override
  String get offlineMapErrorDelete =>
      'No se pudo eliminar el mapa descargado. Inténtalo de nuevo.';

  @override
  String get offlineMapErrorDownload =>
      'No se pudo descargar el mapa. Inténtalo de nuevo.';

  @override
  String get offlineMapSettingsTitle => 'Mapas sin conexión';

  @override
  String get offlineMapSettingsEmpty => 'Aún no hay destinos descargados.';

  @override
  String get offlineMapPause => 'Pausar';

  @override
  String get offlineMapResume => 'Reanudar';

  @override
  String get offlineMapRepair => 'Reparar';

  @override
  String get offlineMapStateDownloaded => 'Descargado';

  @override
  String get offlineMapStateDownloading => 'Descargando';

  @override
  String get offlineMapStatePaused => 'En pausa';

  @override
  String get offlineMapStateNeedsRepair => 'Necesita reparación';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return 'Claro: $light · Oscuro: $dark';
  }

  @override
  String get offlineMapThemeReady => 'listo';

  @override
  String get offlineMapThemeMissing => 'necesita reparación';

  @override
  String offlineMapLastValidated(String date) {
    return 'Última comprobación: $date';
  }

  @override
  String get offlineMapOutsideCoverage =>
      'Estás fuera del área de mapa descargada.';

  @override
  String get offlineMapReturnToCoverage => 'Volver al área descargada';

  @override
  String get offlineMapChooseDestinationAction =>
      'Elegir un destino para descargar';

  @override
  String get offlineMapChooseDestinationTitle => 'Elegir un destino';

  @override
  String get offlineMapChooseDestinationSubtitle =>
      'Elige un país o busca un destino.';

  @override
  String get offlineMapSearchDestinationHint => 'Buscar destinos o países';

  @override
  String get offlineMapNoDestinationsFound => 'No se encontraron destinos.';

  @override
  String get onThisDayRemindersTitle => 'Recordatorios de Este día';

  @override
  String get onThisDayRemindersOff => 'Los recordatorios están desactivados.';

  @override
  String get onThisDayRemindersActive =>
      'Los recordatorios están programados en este dispositivo.';

  @override
  String get notificationModeOff => 'Desactivado';

  @override
  String get notificationModeHighlights => 'Momentos destacados';

  @override
  String get notificationModeEveryMatchingDay => 'Cada día coincidente';

  @override
  String get notificationShowDetails =>
      'Mostrar la etiqueta Este día en notificaciones';

  @override
  String get notificationPrivacyDescription =>
      'Los detalles de recuerdos, lugares, notas, fotos y ubicación nunca se muestran en la pantalla bloqueada.';

  @override
  String get notificationReminderTime => 'Hora del recordatorio';

  @override
  String get notificationPermissionDenied =>
      'Activa las notificaciones en Ajustes para usar los recordatorios.';

  @override
  String get notificationChannelName => 'Recordatorios de Travel Archive';

  @override
  String get notificationChannelDescription =>
      'Recordatorios privados de recuerdos en este dispositivo';

  @override
  String get offlineMapThemeChoiceTitle => 'Tema de mapa para descargar';

  @override
  String get offlineMapThemeChoiceLight => 'Claro';

  @override
  String get offlineMapThemeChoiceDark => 'Oscuro';

  @override
  String get offlineMapThemeChoiceBoth => 'Claro y oscuro';

  @override
  String get offlineMapThemeNotSelected => 'no seleccionado';

  @override
  String get offlineMapDownloadsTitle => 'Mapas descargados';

  @override
  String get offlineMapDownloadsSubtitle =>
      'Mapas de destinos guardados en este dispositivo';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinos descargados',
      one: '1 destino descargado',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => 'Papelera';

  @override
  String get trashEmptyBody =>
      'El contenido eliminado permanece aquí durante 30 días antes de eliminarse definitivamente.';

  @override
  String get trashRestore => 'Restaurar';

  @override
  String get trashDeletePermanently => 'Eliminar permanentemente';

  @override
  String get trashEmpty => 'Vaciar papelera';

  @override
  String get trashPermanentDeleteMessage => 'Esta acción no se puede deshacer.';

  @override
  String get trashRestored => 'Contenido restaurado.';

  @override
  String get trashDeleted => 'Papelera vaciada.';

  @override
  String get trashItemDeleted => 'Contenido eliminado permanentemente.';

  @override
  String get trashDeleteBlocked =>
      'No se eliminó nada porque no se pudo verificar este contenido de forma segura.';

  @override
  String get trashDeleteRecovery =>
      'El contenido todavía no se pudo eliminar permanentemente.';

  @override
  String get trashEmptyPartial =>
      'Algunos contenidos se eliminaron permanentemente.';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count seleccionados',
      one: '1 seleccionado',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => 'Anular selección';

  @override
  String get trashSelectAll => 'Seleccionar todo';

  @override
  String get trashSelect => 'Seleccionar';

  @override
  String get trashMoreOptions => 'Más opciones';

  @override
  String trashRestorePartial(int restored, int failed) {
    return 'Restaurados: $restored · Sin restaurar: $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos restaurados',
      one: '1 elemento restaurado',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar $count elementos definitivamente?',
      one: '¿Eliminar 1 elemento definitivamente?',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage =>
      'Estos elementos se eliminarán del dispositivo y no se podrán recuperar.';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '¿Eliminar definitivamente $count elementos de la papelera?',
      one: '¿Eliminar definitivamente 1 elemento de la papelera?',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      'Todo lo que hay en la papelera se eliminará definitivamente de este dispositivo. Esta acción no se puede deshacer.';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos eliminados definitivamente',
      one: '1 elemento eliminado definitivamente',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '$deleted elementos eliminados',
      one: '1 elemento eliminado',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining siguen en la papelera',
      one: '1 sigue en la papelera',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementos en la papelera',
      one: '1 elemento en la papelera',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary =>
      'Los elementos se eliminan definitivamente después de 30 días. Hasta entonces puedes restaurarlos.';

  @override
  String get trashEmptyTitle => 'La papelera está vacía';

  @override
  String get trashRecoveryRequired => 'Se necesita recuperación';

  @override
  String get trashPendingPermanentDeletion =>
      'Eliminación definitiva pendiente';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Quedan $count días',
      one: 'Queda 1 día',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => 'Recuerdo';

  @override
  String get trashKindPhoto => 'Foto';

  @override
  String get trashKindTrip => 'Viaje';

  @override
  String get trashKindPlace => 'Lugar';

  @override
  String get trashKindTravelBook => 'Libro de viajes';

  @override
  String get trashKindTravelBookPage => 'Página del libro de viajes';

  @override
  String get trashKindUnknown => 'Elemento desconocido';

  @override
  String get trashUntitledMemory => 'Recuerdo sin título';

  @override
  String get trashUntitledPhoto => 'Foto sin título';

  @override
  String get trashUntitledTrip => 'Viaje sin título';

  @override
  String get trashUntitledPlace => 'Lugar sin título';

  @override
  String get trashUntitledTravelBook => 'Libro de viajes sin título';

  @override
  String get trashUntitledTravelBookPage => 'Página sin título';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return '¿Eliminar el mapa de $destination?';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      'La descarga actual se detendrá y los datos del mapa sin conexión se eliminarán de este dispositivo.';

  @override
  String get offlineMapDeleteMessage =>
      'Los datos del mapa sin conexión de este destino se eliminarán del dispositivo. Puedes descargarlos de nuevo más adelante.';

  @override
  String get offlineMapDeleteAction => 'Eliminar mapa';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get offlineMapStoredOnDevice =>
      'El área del destino seleccionado se guarda solo en este dispositivo para usarla sin conexión.';

  @override
  String get travelBookFieldStats => 'Datos del viaje';

  @override
  String get travelBookFieldChapterTitle => 'Título del lugar';

  @override
  String get travelBookFieldChapterDate => 'Fecha del lugar';

  @override
  String get travelBookFieldChapterStats => 'Datos del lugar';

  @override
  String get travelBookFieldChapterSummary => 'Historia del lugar';

  @override
  String get travelBookFieldAttribution => 'Crédito';

  @override
  String get travelBookFieldBrandName => 'Nombre de la aplicación';

  @override
  String get travelBookFieldBookType => 'Etiqueta del libro';

  @override
  String get travelBookStudioSource => 'Historia';

  @override
  String get travelBookStudioPage => 'Página';

  @override
  String get travelBookStudioBook => 'Libro';

  @override
  String get travelBookStudioPreview => 'Vista previa';

  @override
  String get travelBookStudioStoryboard => 'Todas las páginas';

  @override
  String get travelBookStudioDuplicatePage => 'Duplicar página';

  @override
  String get travelBookStudioDraftChanged =>
      'Cambios guardados · la vista previa necesita una actualización';

  @override
  String get travelBookStudioPreviewReady =>
      'Cambios guardados · vista previa lista';

  @override
  String get travelBookStudioEditPage => 'Editar página';

  @override
  String get travelBookStudioPageActions => 'Acciones de página';

  @override
  String get travelBookStudioNoMemories => 'No hay recuerdos disponibles.';

  @override
  String get travelBookStudioIncluded => 'Incluido';

  @override
  String get travelBookStudioExcluded => 'Excluido';

  @override
  String get travelBookStudioBookStyle => 'Estilo de página';

  @override
  String get travelBookStudioBookStyleDescription =>
      'Cambia la tipografía, el espaciado y el tratamiento de las fotografías en todo el libro.';

  @override
  String get travelBookStudioColorMoodDescription =>
      'Cambia la paleta de acento y portada sin reorganizar las páginas.';

  @override
  String get travelBookStudioArrangeMemoryPages =>
      'Elige fotos y organiza sus páginas.';

  @override
  String get travelBookStudioPhotoSelectionHint =>
      'Toque una foto para incluirla o eliminarla del libro.';

  @override
  String get travelBookStudioPageDistribution => 'Distribución de páginas';

  @override
  String get travelBookStudioPageDistributionHint =>
      'Elija una división, luego toque una foto para moverla o reordenarla con precisión.';

  @override
  String get travelBookStudioApplyPagePlan => 'Aplicar y actualizar páginas';

  @override
  String get travelBookStudioMovePhotoHere => 'Mover aquí';

  @override
  String get travelBookStudioSelectedPhotoActions => 'Foto seleccionada';

  @override
  String get travelBookStudioEarlier => 'Antes';

  @override
  String get travelBookStudioLater => 'Más tarde';

  @override
  String get travelBookStudioPreviousPage => 'Página anterior';

  @override
  String get travelBookStudioNextPage => 'Página siguiente';

  @override
  String get travelBookStudioMoveToNewPage => 'Mover a una nueva página';

  @override
  String get travelBookStudioArrangePhotos => 'Organizar fotos';

  @override
  String get travelBookStudioBookDetails => 'Detalles del libro';

  @override
  String get travelBookStudioBookDetailsDescription =>
      'Autor, color de portada, texto de la historia y página final';

  @override
  String get travelBookStudioPageStructure => 'Estructura del libro';

  @override
  String get travelBookStudioDuplicateFailed =>
      'No se pudo duplicar la página.';

  @override
  String get travelBookStudioExportCancelled => 'Exportación de PDF cancelada';

  @override
  String get travelBookEditorSaved => 'Guardado';

  @override
  String get travelBookEditorUpdating => 'Actualizando libro…';

  @override
  String get travelBookEditorUpdateFailed =>
      'No se pudo actualizar la vista previa';

  @override
  String get travelBookEditorLayout => 'Diseño';

  @override
  String get travelBookEditorContent => 'Contenido';

  @override
  String get travelBookEditorAppearance => 'Apariencia';

  @override
  String get travelBookEditorPages => 'Páginas';

  @override
  String get travelBookEditorExport => 'Exportar';

  @override
  String get travelBookEditorCompatibleLayouts => 'Diseños para esta página';

  @override
  String get travelBookEditorNoAlternateLayouts =>
      'Este es el mejor diseño para estas fotos.';

  @override
  String get travelBookEditorRecommended => 'Recomendado';

  @override
  String get travelBookEditorApplyLayout => 'Usar diseño';

  @override
  String get travelBookEditorPageStyle => 'Estilo de página';

  @override
  String get travelBookEditorAccentColor => 'Color de acento';

  @override
  String get travelBookEditorBackground => 'Fondo';

  @override
  String get travelBookEditorCoverPhoto => 'Foto de portada';

  @override
  String get travelBookEditorBookOrganizerHint =>
      'Mueve juntos los capítulos de recuerdos y las demás páginas por separado.';

  @override
  String get travelBookEditorMemoryChapters => 'Capítulos de recuerdos';

  @override
  String get travelBookEditorManualPages => 'Páginas agregadas';

  @override
  String get travelBookEditorFixedPage => 'Sección de libro fija';

  @override
  String get travelBookEditorAddedPage => 'Sección de libros agregada';

  @override
  String get travelBookEditorSelectPhoto => 'Selecciona una foto';

  @override
  String get travelBookEditorEditEnding => 'Editar final';

  @override
  String get travelBookEditorRemoveEnding => 'Eliminar página final';

  @override
  String get travelBookEditorAddEnding => 'Agregar página final';

  @override
  String get travelBookEditorEndingPageDescription =>
      'Una reflexión final que puedes editar cuando quieras.';

  @override
  String get travelBookEditorMapPagesTitle => 'Mapas de viaje';

  @override
  String get travelBookEditorMapPagesSubtitle =>
      'Añade mapas generales cuando haya datos de ubicación.';

  @override
  String get travelBookEditorPhotoHero => 'Usar como foto destacada';

  @override
  String get travelBookEditorPhotoExclude => 'Quitar del libro';

  @override
  String get travelBookEditorKeepOneMemory =>
      'El libro debe conservar al menos un recuerdo.';

  @override
  String get travelBookEditorMemoryRemoved => 'Recuerdo eliminado del libro';

  @override
  String get travelBookEditorRemoveMemoryTitle => '¿Quitar este recuerdo?';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      'Sus páginas salen de este libro. El recuerdo y las fotos permanecen en tu archivo.';

  @override
  String get travelBookEditorPageTools => 'Herramientas de página';

  @override
  String get travelBookEditTitle => 'Título';

  @override
  String get travelBookEditDate => 'Fecha';

  @override
  String get travelBookEditLocation => 'Ubicación';

  @override
  String get travelBookEditStory => 'Historia';

  @override
  String get travelBookEditCover => 'Editar portada';

  @override
  String get travelBookCoverSubtitle => 'Subtítulo';

  @override
  String get travelBookCoverYear => 'Año';

  @override
  String get travelBookAddTextPageTitle => 'Página de texto';

  @override
  String get travelBookAddTextPageSubtitle =>
      'Añade texto libre entre los capítulos de recuerdos.';

  @override
  String get travelBookAddTextPageDialogTitle => 'Nueva página de texto';

  @override
  String get travelBookAddTextPageDialogHint => 'Escribe tu texto';

  @override
  String get travelBookAddCoverPageSubtitle =>
      'Restaurar la portada del libro.';

  @override
  String get travelBookAddSummaryPageSubtitle =>
      'Restaura la página de estadísticas del viaje.';

  @override
  String get travelBookEditorBookUpdated => 'Libro actualizado';

  @override
  String get travelBookPreviewZoomIn => 'Acercar';

  @override
  String get travelBookPreviewZoomOut => 'Alejar';

  @override
  String get travelBookMoveEarlier => 'Mover a la izquierda';

  @override
  String get travelBookMoveLater => 'Mover a la derecha';

  @override
  String get travelBookMoveToPreviousPage => 'Página anterior';

  @override
  String get travelBookMoveToNextPage => 'Página siguiente';

  @override
  String get travelBookMoveToNewPage => 'Nueva página';

  @override
  String get travelBookLibraryContinue => 'Continuar';

  @override
  String get travelBookLibraryDuplicate => 'Duplicar libro';

  @override
  String get travelBookLibraryLastEdited => 'Última edición';

  @override
  String get travelBookExportPreflightReady => 'Listo para exportar como PDF';

  @override
  String get travelBookExportPreflightStale =>
      'La vista previa se actualizará antes de exportar';

  @override
  String get travelBookStudioCoverColorSand => 'Arena';

  @override
  String get travelBookStudioCoverColorWarmWhite => 'Blanco cálido';

  @override
  String get travelBookStudioCoverColorMist => 'Niebla';

  @override
  String get travelBookStudioCoverColorSage => 'Salvia';

  @override
  String get travelBookStudioCoverColorStone => 'Piedra';

  @override
  String get travelBookStudioCoverColorMidnight => 'Medianoche';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return 'Copia de $title';
  }

  @override
  String get poiCategoryHistoricSite => 'Lugar histórico';

  @override
  String get poiCategoryArchaeologicalSite => 'Sitio arqueológico';

  @override
  String get poiCategoryMonument => 'Monumento y memorial';

  @override
  String get poiCategoryCastle => 'Castillo y palacio';

  @override
  String get poiCategoryHeritageSite => 'Sitio patrimonial';

  @override
  String get poiCategoryMuseum => 'Museo';

  @override
  String get poiCategoryArtsCulture => 'Arte y cultura';

  @override
  String get poiCategoryTheatre => 'Teatro y artes escénicas';

  @override
  String get poiCategoryReligious => 'Lugar religioso';

  @override
  String get poiCategoryNaturalSite => 'Naturaleza';

  @override
  String get poiCategoryPark => 'Parque y jardín';

  @override
  String get poiCategoryViewpoint => 'Mirador';

  @override
  String get poiCategoryPublicSquare => 'Plaza y espacio público';

  @override
  String get poiCategoryLandmark => 'Lugar emblemático';

  @override
  String get poiCategoryMarket => 'Mercado';

  @override
  String get poiCategoryFood => 'Comida y bebida';

  @override
  String get poiCategoryActivity => 'Actividades y atracciones';

  @override
  String get poiCategoryOther => 'Otro';

  @override
  String get countryDestinationAndPlaceSearchHint =>
      'Buscar destinos o lugares';

  @override
  String get poiVisitStatusTitle => 'Estado de la visita';

  @override
  String get commonContinue => 'Continuar';

  @override
  String get commonSearch => 'Buscar';

  @override
  String get commonNoResults => 'Sin resultados';

  @override
  String get commonClear => 'Limpiar';

  @override
  String get commonSelectAll => 'Seleccionar todo';

  @override
  String get memoriesFutureNoteBody =>
      'Tus recuerdos, fotos, viajes, libros de viaje y estadísticas permanecen juntos en un archivo privado.';

  @override
  String get travelBookSourcePickerTitle => 'Crear un libro de viaje';

  @override
  String get travelBookSourcePickerHeadline => '¿De qué tratará este libro?';

  @override
  String get travelBookSourcePickerSubtitle =>
      'Elige recuerdos por viaje, fechas, país, destino o selección propia.';

  @override
  String get travelBookSourceTripTitle => 'Desde un viaje';

  @override
  String get travelBookSourceTripSubtitle =>
      'Usa los recuerdos ya agrupados en un viaje.';

  @override
  String get travelBookSourceDateRangeTitle => 'Desde un intervalo de fechas';

  @override
  String get travelBookSourceDateRangeSubtitle =>
      'Reúne todos los recuerdos guardados entre dos fechas.';

  @override
  String get travelBookSourceDestinationTitle => 'Desde un país o destino';

  @override
  String get travelBookSourceDestinationSubtitle =>
      'Crea un libro con recuerdos vinculados a un país o destino.';

  @override
  String get travelBookSourceMemoriesTitle => 'Desde recuerdos seleccionados';

  @override
  String get travelBookSourceMemoriesSubtitle =>
      'Elige recuerdos de distintos viajes, fechas y lugares.';

  @override
  String get travelBookSourceChooseTrip => 'Elige un viaje';

  @override
  String get travelBookSourceChooseDestination => 'Elegir un país o destino';

  @override
  String get travelBookSourceChooseMemories => 'Elige recuerdos';

  @override
  String get travelBookSourceNoTripsTitle => 'Aún no hay viajes';

  @override
  String get travelBookSourceNoTripsMessage =>
      'Crea primero un viaje o usa un intervalo, lugar o recuerdos seleccionados.';

  @override
  String get travelBookSourceNoMemoriesTitle => 'No hay recuerdos disponibles';

  @override
  String get travelBookSourceNoMemoriesMessage =>
      'Añade al menos un recuerdo antes de crear un libro de viaje.';

  @override
  String get travelBookSourceNoDestinationsTitle => 'Aún no hay destinos';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      'Los libros por ubicación aparecen cuando los recuerdos están vinculados a un país o destino.';

  @override
  String get travelBookEditorPrimaryToolsTitle => 'Edita tu libro';

  @override
  String get travelBookEditorPrimaryToolsSubtitle =>
      'Empieza por las acciones que más usas.';

  @override
  String get travelBookEditorEditContent => 'Editar contenido';

  @override
  String get travelBookEditorThemeTool => 'Elegir tema';

  @override
  String get shareMapCustomize => 'Personalizar';

  @override
  String get shareMapPresetSection => 'Preajuste';

  @override
  String get shareMapPresetBalanced => 'Equilibrado';

  @override
  String get shareMapPresetClean => 'Limpio';

  @override
  String get shareMapPresetStory => 'Historia';

  @override
  String get backupCloudTitle => 'Guardar en la nube o archivos';

  @override
  String get backupCloudBody =>
      'Travel Archive crea un archivo .mmbak cifrado. Tú eliges Drive, iCloud, OneDrive, una carpeta u otro proveedor desde el selector del sistema.';

  @override
  String get backupCloudCreateEncrypted => 'Crear copia cifrada';

  @override
  String get backupCreateNewEncrypted => 'Crear otra copia cifrada';

  @override
  String get backupCloudSaveAction => 'Guardar en nube o archivos';

  @override
  String get backupPlainZipTitle => 'Crear ZIP sin cifrar';

  @override
  String get backupPlainZipSubtitle =>
      'Úsalo solo para compatibilidad con el formato anterior. Cualquiera con el archivo puede leer su contenido.';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recuerdos de este día',
      one: '1 recuerdo de este día',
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
      other: '$count recuerdos seleccionados',
      one: '$count recuerdo seleccionado',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories recuerdos',
      one: '1 recuerdo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos fotos',
      one: '1 foto',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String travelBookSourceMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recuerdos',
      one: '$count recuerdo',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '$count seleccionados';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '$photoCount fotos de recuerdo',
      one: '1 foto de recuerdo',
    );
    return '$poiName, $_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => 'Abrir recuerdos';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return 'Guía de $entityName';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return 'Destinos de $entityName';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return 'Lugares de $entityName';
  }

  @override
  String get commonMoveToTrash => 'Mover a la papelera';

  @override
  String get countryDestinationsLoadingSubtitle => 'Cargando destinos.';

  @override
  String get drilldownEmptyMemorySubtitle =>
      'Añade un recuerdo para verlo aquí.';

  @override
  String get drilldownEmptyVisitedSubtitle =>
      'Marca un destino como visitado para verlo aquí.';

  @override
  String get drilldownEmptyPlannedSubtitle =>
      'Añade un destino a tus planes para verlo aquí.';

  @override
  String get drilldownEmptyWishlistSubtitle =>
      'Guarda un destino en tu lista de deseos para verlo aquí.';

  @override
  String get memoryDetailUnavailableSubtitle =>
      'Puede que se haya eliminado o que ya no esté disponible.';

  @override
  String get galleryLoadingSubtitle => 'Preparando tus fotos.';

  @override
  String get homeSuggestionImportCta => 'Elegir fotos';

  @override
  String get homeSuggestionDraftCta => 'Continuar';

  @override
  String get homeSuggestionLastPlaceCta => 'Abrir lugar';

  @override
  String get homeSuggestionTravelBookCta => 'Abrir libro';

  @override
  String get searchMemoriesLabel => 'Recuerdos';

  @override
  String poiStatusWishlistAdded(String name) {
    return 'Se añadió $name a tu lista de deseos.';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return 'Se eliminó $name de tu lista de deseos.';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return 'Se añadió $name a tus planes.';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return 'Se eliminó $name de tus planes.';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count recuerdos',
      one: '$count recuerdo',
    );
    return '$_temp0';
  }

  @override
  String archivePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos',
      one: '$count foto',
    );
    return '$_temp0';
  }

  @override
  String archiveTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count viajes',
      one: '$count viaje',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count libros',
      one: '$count libro',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => 'Radio de búsqueda';

  @override
  String get welcomeExplore => 'Explorar por ahora';

  @override
  String get welcomeRestore => 'Restaurar una copia';

  @override
  String get firstMemoryTitle => 'Tu primer recuerdo';

  @override
  String get firstMemorySubtitle => 'Un momento. Un lugar para recordarlo.';

  @override
  String get firstMemoryWhere => '¿Dónde ocurrió?';

  @override
  String get firstMemorySaved => 'Tu primer recuerdo está guardado';

  @override
  String get tourDiscover => 'Descubre';

  @override
  String get tourCollect => 'Guarda';

  @override
  String get tourRelive => 'Revive';

  @override
  String get tourDiscoverTitle => 'Un mundo\npor descubrir.';

  @override
  String get tourDiscoverBody =>
      'Explora países, ciudades y lugares en el Atlas. Encuentra un nuevo destino, cerca o al otro lado del mundo.';

  @override
  String get tourCollectTitle => 'Tus lugares.\nTus historias.';

  @override
  String get tourCollectBody =>
      'Marca dónde has estado y dónde quieres ir. Reúne fotos y notas en tu mapa personal y en tu archivo.';

  @override
  String get tourReliveTitle => 'De un viaje\na un recuerdo.';

  @override
  String get tourReliveBody =>
      'Reúne tus recuerdos en un libro de viaje. Diseña sus páginas y expórtalo como PDF para guardar o compartir.';

  @override
  String get tourNext => 'Continuar';

  @override
  String get tourStart => 'Empieza a explorar';

  @override
  String get tourSample => 'Vista previa de ejemplo';

  @override
  String get tourSampleTitle => 'Una mañana en Capadocia';

  @override
  String get tourSampleNote =>
      'Los globos se elevaron con el sol. Nos quedamos mirando.';

  @override
  String get tourBookLabel => 'LIBRO DE VIAJE';

  @override
  String get tourReplay => 'Conoce Travel Archive';

  @override
  String get aboutPoweredByFlutter => 'Desarrollado con Flutter';

  @override
  String get importPhotoAccessSettings => 'Ajustes de acceso a fotos';

  @override
  String get importPhotoAccessDenied =>
      'El acceso a las fotos está desactivado. Puedes cambiarlo en Ajustes o volver a la app y crear un recuerdo sin fotos.';

  @override
  String get importPhotoAccessRestricted =>
      'El acceso a las fotos está restringido en este dispositivo. Puedes volver a la app y crear un recuerdo sin fotos.';

  @override
  String get importPhotoAccessUnavailable =>
      'No se pudo comprobar el acceso a las fotos. Inténtalo de nuevo.';
}

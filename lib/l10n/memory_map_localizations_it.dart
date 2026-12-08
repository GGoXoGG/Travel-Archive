// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Italian (`it`).
class MemoryMapLocalizationsIt extends MemoryMapLocalizations {
  MemoryMapLocalizationsIt([String locale = 'it']) : super(locale);

  @override
  String get backupFileNameLabel => 'il_mio_backup';

  @override
  String get travelBookPageBackgroundTitle => 'Colore di sfondo';

  @override
  String get travelBookPageBackgroundHelp =>
      'Imposta il colore di sfondo di tutte le pagine del libro.';

  @override
  String get travelBookTextColorTitle => 'Colore del testo';

  @override
  String get travelBookTextColorHelp =>
      'Le combinazioni a basso contrasto mostrano un avviso prima del salvataggio.';

  @override
  String get travelBookCustomColorLabel => 'Colore personalizzato';

  @override
  String get travelBookTextContrastBlocked =>
      'Questa combinazione di testo e sfondo è poco leggibile. Scegli un contrasto maggiore.';

  @override
  String get travelBookTextContrastUseAnyway => 'Scegli comunque';

  @override
  String get travelBookTextContrastWarningTitle => 'Contrasto del testo basso';

  @override
  String get travelBookTextContrastWarningBody =>
      'Questo colore potrebbe risultare poco leggibile nell’anteprima, nel PDF e in stampa. Se continui, verrà usato esattamente il colore selezionato.';

  @override
  String get travelBookEditorShowStepTextTitle => 'Mostra solo foto';

  @override
  String get travelBookEditorShowStepTextSubtitle =>
      'Mostra solo le foto nelle pagine dei ricordi.';

  @override
  String get travelBookEditorShowWeatherTitle => 'Mostra il meteo';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paesi',
      one: 'Paese',
    );
    return '$_temp0';
  }

  @override
  String atlasCountDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Destinazioni',
      one: 'Destinazione',
    );
    return '$_temp0';
  }

  @override
  String atlasCountPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Luoghi',
      one: 'Luogo',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing =>
      'Consenti l’accesso alla posizione delle foto per ricevere suggerimenti sui luoghi.';

  @override
  String get aboutTitle => 'Informazioni su Travel Archive';

  @override
  String get aboutEyebrow => 'PRIVATO, LOCALE, TUO';

  @override
  String get aboutHeroTitle => 'I tuoi luoghi, la tua storia.';

  @override
  String get aboutHeroBody =>
      'Travel Archive unisce i luoghi che scopri alle tue foto e ai tuoi ricordi. Crea la tua mappa, rivivi i tuoi viaggi e trasforma i ricordi in libri di viaggio personali.';

  @override
  String get aboutPromiseBody =>
      'Le nuove mappe e le informazioni sui luoghi online richiedono una connessione internet.';

  @override
  String get aboutTrustSectionTitle => 'I tuoi ricordi sotto il tuo controllo';

  @override
  String get aboutNoAccountTitle => 'Nessun account necessario';

  @override
  String get aboutNoAccountBody =>
      'Usa Travel Archive senza creare un account né fornire un indirizzo email.';

  @override
  String get aboutNoTrackingTitle => 'Senza pubblicità';

  @override
  String get aboutNoTrackingBody =>
      'Non mostriamo annunci e non creiamo profili comportamentali per scopi pubblicitari.';

  @override
  String get aboutOfflineFirstTitle => 'Con te anche offline';

  @override
  String get aboutOfflineFirstBody =>
      'Accedi a ricordi, viaggi e libri salvati senza internet. Usa le mappe scaricate offline.';

  @override
  String get aboutDataStorageTitle => 'Ricordi sul tuo dispositivo';

  @override
  String get aboutDataStorageBody =>
      'I tuoi ricordi e le foto che aggiungi sono salvati sul tuo dispositivo. Non conserviamo il tuo archivio sui nostri server.';

  @override
  String get aboutBackupTitle => 'Il tuo backup, la tua scelta';

  @override
  String get aboutBackupBody =>
      'Il backup crittografato viene preparato sul dispositivo. Solo tu decidi dove salvarlo.';

  @override
  String get aboutRecoveryNoteTitle => 'Conserva un backup';

  @override
  String get aboutRecoveryNoteBody =>
      'Senza un account non possiamo ripristinare il tuo archivio da un server. Fai un backup prima di cambiare dispositivo o eliminare l’app.';

  @override
  String get aboutInformationSectionTitle => 'Informazioni e assistenza';

  @override
  String get aboutWebsite => 'Sito web';

  @override
  String get aboutPrivacyRequests => 'Richieste sulla privacy';

  @override
  String get aboutPrivacyPolicy => 'Informativa sulla privacy';

  @override
  String get aboutTerms => 'Condizioni d’uso';

  @override
  String get aboutOpenSourceLicenses => 'Licenze';

  @override
  String get aboutSupport => 'Assistenza per l’app';

  @override
  String get aboutLegalNotConfigured =>
      'Sarà disponibile con la versione pubblica';

  @override
  String get aboutLegalUnavailableBadge => 'Non pubblicato';

  @override
  String get aboutSupportUnavailableTitle =>
      'Informazioni di assistenza copiate';

  @override
  String get aboutSupportUnavailableMessage =>
      'Incolla la versione dell’app nella richiesta di assistenza.';

  @override
  String aboutVersionBuild(String version, String build) {
    return 'Versione $version · Build $build';
  }

  @override
  String get addMemoryAddTagHint => 'Aggiungi tag…';

  @override
  String get addMemoryCamera => 'Fotocamera';

  @override
  String get addMemoryChangeDate => 'Cambia';

  @override
  String get addMemoryDetailsSection => 'Dettagli';

  @override
  String get addMemoryContentRequired =>
      'Aggiungi una nota o una foto per salvare questo ricordo.';

  @override
  String addMemoryError(Object error) {
    return 'Errore: $error';
  }

  @override
  String get addMemoryGallery => 'Galleria';

  @override
  String get addMemoryNoteHint => 'Scrivi il tuo ricordo, note, pensieri…';

  @override
  String get addMemoryPhotoHelper =>
      'Aggiungi una o più foto per completare questo ricordo.';

  @override
  String get addMemoryPhotoWillBeRemoved =>
      'Questa foto verrà rimossa al salvataggio.';

  @override
  String get addMemoryPhotos => 'Foto';

  @override
  String get addMemoryRating => 'Valutazione:';

  @override
  String get memoryDetailNotesSection => 'Note';

  @override
  String get memoryDetailRating => 'Valutazione';

  @override
  String get addMemorySave => 'Salva';

  @override
  String get addMemorySaved => 'Ricordo salvato';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto duplicate sono state ignorate.',
      one: '1 foto duplicata è stata ignorata.',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => 'Conservare questa bozza?';

  @override
  String get addMemoryUnsavedBody => 'Hai modifiche non ancora salvate.';

  @override
  String get addMemoryKeepDraft => 'Conserva bozza';

  @override
  String get addMemoryDiscardChanges => 'Scarta modifiche';

  @override
  String get addMemorySelectedLocation => 'Luogo selezionato';

  @override
  String get addMemoryStorySection => 'Storia';

  @override
  String get addMemorySubtitle => 'Aggiungi storia, dettagli e foto.';

  @override
  String get addMemorySuggestedTags => 'Tag suggeriti';

  @override
  String get addMemoryTagsSection => 'Tag';

  @override
  String get addMemoryTitle => 'Aggiungi ricordo';

  @override
  String get addMemoryTitleHint => 'Titolo';

  @override
  String get addPoiAdded => 'Luogo aggiunto';

  @override
  String get addPoiCategory => 'Categoria';

  @override
  String get addPoiCategorySelect => 'Scegli categoria';

  @override
  String get addPoiCoordinatesHint =>
      'Inserisci latitudine e longitudine valide.';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      'Le coordinate devono trovarsi nella destinazione selezionata.';

  @override
  String get addPoiCoordinatesSuggestion =>
      'Suggerimento: puoi copiare le coordinate da Google Maps.';

  @override
  String get addPoiCoordinatesTitle => 'Coordinate';

  @override
  String get addPoiLatitude => 'Latitudine';

  @override
  String get addPoiLongitude => 'Longitudine';

  @override
  String get addPoiNameHint => 'Esempio: Il mio bar preferito';

  @override
  String get addPoiNameLabel => 'Nome del luogo *';

  @override
  String get addPoiNameRequired => 'Inserisci prima il nome del luogo.';

  @override
  String get addPoiTitle => 'Aggiungi nuovo luogo';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => 'Contenuto del backup';

  @override
  String get backupContentsSummary =>
      'Ricordi, foto, viaggi e Libri di viaggio vengono raccolti in un unico backup.';

  @override
  String get backupCreate => 'Crea backup';

  @override
  String get backupCreateNew => 'Crea un nuovo backup';

  @override
  String get backupCreated => 'Backup creato';

  @override
  String get backupDatabase => 'Database';

  @override
  String get backupDatabaseValue => 'Tutti i ricordi e i luoghi';

  @override
  String get backupEstimatedSize => 'Dimensione stimata';

  @override
  String get backupFailed => 'Backup non riuscito';

  @override
  String get backupSave => 'Salva su File';

  @override
  String get backupSaved => 'Backup salvato';

  @override
  String get backupSaveFailed => 'Impossibile salvare il backup.';

  @override
  String backupFiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto',
      one: '$count foto',
    );
    return '$_temp0';
  }

  @override
  String get backupInfo =>
      'Crea un backup locale dei tuoi ricordi e delle tue foto. Salvalo sul dispositivo o condividilo in un luogo sicuro.';

  @override
  String get backupHeroTitle => 'Tieni al sicuro i tuoi ricordi';

  @override
  String get backupHeroBody =>
      'Il backup viene preparato su questo dispositivo. Non viene inviato nulla finché non scegli di condividerlo.';

  @override
  String get backupLocalOnly =>
      'I backup restano su questo dispositivo finché non scegli di condividerli.';

  @override
  String get backupSecurityTitle => 'Proteggi con una password';

  @override
  String get backupSecuritySubtitle =>
      'Cifra questo backup con una password che conosci solo tu.';

  @override
  String get backupRestoreSectionTitle => 'Ripristina da backup';

  @override
  String get backupRestoreSectionSubtitle =>
      'Scegli un backup .zip non cifrato o un backup .mmbak protetto da password.';

  @override
  String get backupCancelledTitle => 'Backup annullato';

  @override
  String get backupCancelledBody =>
      'Non è stato creato alcun backup. Puoi riprovare quando vuoi.';

  @override
  String get backupEstimateUnavailable =>
      'Al momento non è possibile stimare la dimensione del backup.';

  @override
  String backupInvalid(Object error) {
    return 'Backup non valido: $error';
  }

  @override
  String get backupNotesBody =>
      '• Il backup include ricordi, foto e dati di viaggio\n• Salva lo ZIP nel cloud se vuoi una seconda copia\n• Il ripristino conserva i dati esistenti e unisce quelli nuovi; i duplicati vengono mantenuti una sola volta\n• I backup restano locali finché non li condividi';

  @override
  String get backupNotesTitle => 'Note';

  @override
  String get backupPhotos => 'Foto';

  @override
  String get backupRestoreButton => 'Scegli backup';

  @override
  String get backupEncryptedSummary =>
      'Solo chi conosce la password può leggere questo backup. Se la dimentichi, non sarà possibile aprirlo.';

  @override
  String get backupRestoreComplete => 'Ripristino completato';

  @override
  String get backupRestoreConfirmTitle => 'Ripristinare il backup?';

  @override
  String get backupRestoreDone =>
      'Backup unito. I dati esistenti sono stati conservati.';

  @override
  String backupRestoreExported(Object date) {
    return 'Esportato: $date';
  }

  @override
  String get backupRestoreFailed => 'Ripristino non riuscito';

  @override
  String backupRestorePhotos(int count) {
    return 'Foto: $count';
  }

  @override
  String backupRestoreSize(Object size) {
    return 'Dimensione: $size';
  }

  @override
  String get backupRestoreStarting => 'Avvio del ripristino…';

  @override
  String backupRestoreSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Importate $count nuove foto. I dati esistenti sono stati conservati e i duplicati ignorati.',
      one:
          'Importata $count nuova foto. I dati esistenti sono stati conservati e i duplicati ignorati.',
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
    return 'Aggiunti $memories ricordi, $places luoghi e $photos foto. $duplicates duplicati sono stati uniti in sicurezza.';
  }

  @override
  String get backupRestoreWarning =>
      'I dati esistenti verranno conservati. Nuovi ricordi, luoghi, visite e media verranno uniti; i duplicati verranno mantenuti una sola volta.';

  @override
  String get backupRestoring => 'Ripristino…';

  @override
  String get backupShare => 'Condividi backup';

  @override
  String backupShareText(Object size) {
    return 'Il mio backup di Travel Archive - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Dimensione: $size · Foto: $count',
      one: 'Dimensione: $size · Foto: $count',
    );
    return '$_temp0';
  }

  @override
  String get backupStarting => 'Avvio del backup…';

  @override
  String get backupSubject => 'Backup di Travel Archive';

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupUnknown => 'Sconosciuto';

  @override
  String get createMemoryFromPhotos => 'Crea dalle foto';

  @override
  String get createMemoryFromPhotosSubtitle =>
      'Scegli le foto e controlla le loro posizioni.';

  @override
  String get createMemoryManual => 'Aggiungi ricordo';

  @override
  String get createMemoryManualSubtitle =>
      'Scegli un luogo, poi aggiungi i dettagli del ricordo.';

  @override
  String get createMemorySheetSubtitle =>
      'Parti dalle foto oppure aggiungi un ricordo legato a un luogo.';

  @override
  String get createMemorySheetTitle => 'Crea un ricordo';

  @override
  String get commonCancel => 'Annulla';

  @override
  String get commonDelete => 'Elimina';

  @override
  String get connectivityOfflineBanner =>
      'Modalità offline: i dati salvati restano disponibili. Per vedere nuovi luoghi serve Internet.';

  @override
  String get commonEnable => 'Attiva';

  @override
  String get commonError => 'Errore';

  @override
  String get commonLoading => 'Caricamento…';

  @override
  String get commonOpen => 'Apri';

  @override
  String get photoAttributionDetails => 'Informazioni sulla foto';

  @override
  String get photoAttributionInlineAction => 'Dettagli immagine';

  @override
  String get photoAttributionSource => 'Fonte';

  @override
  String get photoAttributionFile => 'File';

  @override
  String get photoAttributionCreator => 'Autore';

  @override
  String get photoAttributionCredit => 'Crediti';

  @override
  String get photoAttributionLicense => 'Licenza';

  @override
  String photoAttributionOpenSource(String source) {
    return 'Vedi su $source';
  }

  @override
  String get photoAttributionOpenLicense => 'Vedi licenza';

  @override
  String get commonRetry => 'Riprova';

  @override
  String get commonSettings => 'Impostazioni';

  @override
  String get commonSomethingWentWrong => 'Qualcosa è andato storto';

  @override
  String get commonTryAgainLater => 'Riprova tra un momento.';

  @override
  String get commonViewAll => 'Vedi tutto';

  @override
  String get countryLoadingDestinationsSubtitle =>
      'Caricamento delle destinazioni di questo Paese.';

  @override
  String get countryLoadingPlacesTitle => 'Caricamento luoghi…';

  @override
  String get countryMapCountryNotFound => 'Paese non trovato';

  @override
  String get countryMapLoadFailedTapRetry =>
      'Impossibile caricare i luoghi. Tocca per riprovare.';

  @override
  String get countryMapMarkedVisited => 'Segnato come visitato';

  @override
  String countryMapDestinationsLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinazioni caricate',
      one: '$count destinazione caricata',
    );
    return '$_temp0';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return 'Visualizzate $visible destinazioni su $total';
  }

  @override
  String get countryMapUnmarked => 'Segno “Visitato” rimosso';

  @override
  String get countryNoDestinationsLoadedSubtitle =>
      'Riprova a caricare le destinazioni di questo Paese.';

  @override
  String get countryNoDestinationsLoadedTitle =>
      'Nessuna destinazione ancora disponibile';

  @override
  String get countryNotVisitedState => 'Non visitato';

  @override
  String get countryRefreshingPlaces => 'Aggiornamento luoghi…';

  @override
  String get countryUnknown => 'Paese non disponibile';

  @override
  String get countryVisitedState => 'Visitato';

  @override
  String get drilldownEmptySubtitle =>
      'Aggiungi qualche ricordo e questa vista inizierà a prendere vita.';

  @override
  String get drilldownEmptyTitle => 'Ancora nessun risultato';

  @override
  String get drilldownMemoryDestinationsTitle => 'Destinazioni con ricordi';

  @override
  String get drilldownMemoryCountriesTitle => 'Paesi con ricordi';

  @override
  String get drilldownMemoryDetailsTitle => 'Ricordo';

  @override
  String get drilldownPhotosTitle => 'Foto';

  @override
  String get drilldownPlannedCountriesTitle => 'Paesi pianificati';

  @override
  String get drilldownPlannedPlacesTitle => 'Luoghi pianificati';

  @override
  String get drilldownStoryFallback =>
      'Non ci sono ancora note salvate per questo ricordo.';

  @override
  String get drilldownVisitedDestinationsTitle => 'Destinazioni visitate';

  @override
  String get drilldownVisitedCountriesTitle => 'Paesi visitati';

  @override
  String get drilldownVisitedPlacesTitle => 'Luoghi visitati';

  @override
  String get drilldownWishlistCountriesTitle => 'Paesi da visitare';

  @override
  String get drilldownWishlistPlacesTitle => 'Luoghi da visitare';

  @override
  String get globe3dOpen => 'Apri';

  @override
  String get globe3dSelectedCountryHint => 'Apri per scoprire le destinazioni';

  @override
  String get globeMarkCountryVisited => 'Segna paese come visitato';

  @override
  String get globeMarkVisited => 'Segna come visitato';

  @override
  String get globeSearchCountryHint => 'Cerca paesi';

  @override
  String get homeAddMemory => 'Aggiungi ricordo';

  @override
  String get homeBackupTooltip => 'Backup';

  @override
  String get homeContinueDiscoverLabel => 'SCOPRI';

  @override
  String get homeContinueDiscoverSubtitle =>
      'Scopri i luoghi vicini e salva il prossimo.';

  @override
  String get homeContinueDiscoverTitle => 'Luoghi intorno a te';

  @override
  String get homeContinueDraftLabel => 'BOZZA';

  @override
  String get homeContinueDraftSubtitle =>
      'Hai un ricordo incompleto che ti aspetta.';

  @override
  String get homeContinueDraftTitle => 'Completa la bozza';

  @override
  String get homeContinueLastCountryLabel => 'ULTIMO PAESE';

  @override
  String get homeContinueLastCountrySubtitle =>
      'Apri il paese che stavi esplorando.';

  @override
  String get homeContinueLastCountryTitle => 'Continua a esplorare';

  @override
  String get homeContinueLastVisitedLabel => 'Ultimo luogo';

  @override
  String get homeContinueLastVisitedSubtitle =>
      'Apri l’ultimo luogo che hai visualizzato.';

  @override
  String get homeContinueLastVisitedTitle => 'Continua a esplorare';

  @override
  String get homeEmptySubtitle =>
      'Aggiungi il primo ricordo o esplora i luoghi vicini.';

  @override
  String get homeEmptyTitle => 'Inizia la tua mappa di viaggio';

  @override
  String get homeDraftCompactSubtitle =>
      'Continua a modificare il ricordo incompleto.';

  @override
  String get homeDraftCompactTitle => 'Continua bozza';

  @override
  String get homeEditorialGreeting => 'Ciao';

  @override
  String get homeEditorialSubtitle =>
      'Ricordi, luoghi e viaggi in un unico sguardo.';

  @override
  String get homeExploreNearby => 'Vedi luoghi vicini';

  @override
  String get homeGreetingAfternoon => 'Buon pomeriggio';

  @override
  String get homeGreetingEvening => 'Buonasera';

  @override
  String get homeGreetingMorning => 'Buongiorno';

  @override
  String get homeImportTooltip => 'Importa';

  @override
  String get homeHeroEmptyCta => 'Crea dalle foto';

  @override
  String get homeHeroEmptySubtitle =>
      'Scegli le foto o aggiungi un luogo per iniziare.';

  @override
  String get homeHeroEmptyTitle => 'Ancora nessun ricordo';

  @override
  String get homeHeroLatestBadge => 'Ultimo ricordo';

  @override
  String get homeHeroViewMemory => 'Vedi ricordo';

  @override
  String get homeInsightActiveDays30 => 'Giorni attivi\n(30 g)';

  @override
  String get homeInsightDestinationsExplored => 'Destinazioni\nvisitate';

  @override
  String get homeInsightCountriesVisited => 'Paesi\nvisitati';

  @override
  String get homeInsightMostActiveMonth => 'Mese più\nattivo';

  @override
  String get homeInsightMostVisited => 'Più\nvisitato';

  @override
  String get homeInsightSectionTitle => 'Il tuo viaggio in breve';

  @override
  String get homeInsightTopContinent => 'Continente\nprincipale';

  @override
  String get continentEurope => 'Europa';

  @override
  String get continentAsia => 'Asia';

  @override
  String get continentAfrica => 'Africa';

  @override
  String get continentNorthAmerica => 'Nord America';

  @override
  String get continentSouthAmerica => 'Sud America';

  @override
  String get continentOceania => 'Oceania';

  @override
  String get homeInsightTotalMemories => 'Ricordi\ntotali';

  @override
  String get homeInsightTripsPlanned => 'Viaggi\npianificati';

  @override
  String get homeNearbyCardTitle => 'Luoghi vicini da scoprire';

  @override
  String homeNearbyCountSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count luoghi nelle vicinanze',
      one: '$count luogo nelle vicinanze',
    );
    return '$_temp0';
  }

  @override
  String get homeNearbyCtaEnable => 'Attiva';

  @override
  String get homeNearbyCtaExplore => 'Apri';

  @override
  String get homeNearbyCtaSettings => 'Impostazioni';

  @override
  String get homeNearbyDeniedForever =>
      'Consenti l’accesso alla posizione nelle Impostazioni per vedere i luoghi vicini.';

  @override
  String get homeNearbyDiscoverSubtitle => 'Scopri cosa c’è intorno a te';

  @override
  String get homeNearbyEnableSubtitle =>
      'Attiva la posizione per vedere i luoghi vicini';

  @override
  String get homeQuickActionAddMemory => 'Aggiungi ricordo';

  @override
  String get homeQuickActionImport => 'Importa';

  @override
  String get homeQuickActionNearby => 'Vicino a te';

  @override
  String get homeRecentMemoriesTitle => 'Ricordi recenti';

  @override
  String get homeRecentEmptySubtitle =>
      'Aggiungi il tuo primo ricordo: apparirà qui.';

  @override
  String get homeRecentEmptyTitle => 'Ancora nessun ricordo';

  @override
  String get homeSearchTooltip => 'Cerca';

  @override
  String get homeSettingsTooltip => 'Impostazioni';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '+$count questo mese';
  }

  @override
  String get homeStatMemoriesTitle => 'Ricordi';

  @override
  String get homeStatMemoriesTotal => 'Ricordi totali';

  @override
  String homeStatDestinationsSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinazioni',
      one: '$count destinazione',
    );
    return '$_temp0';
  }

  @override
  String get homeStatPlacesTitle => 'Luoghi visitati';

  @override
  String get homeStatPlacesUnit => 'paesi';

  @override
  String get homeStatsInsightsAction => 'Statistiche';

  @override
  String get homeInsightCardThisMonthTitle => 'Questo mese';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ricordi',
      one: 'ricordo',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => 'Aggiunti al tuo archivio';

  @override
  String get homeInsightCardNoNewMemories =>
      'Nessun ricordo aggiunto questo mese';

  @override
  String get homeInsightCardTopDestinationTitle =>
      'Destinazione con più ricordi';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricordi',
      one: '1 ricordo',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => 'Mondo esplorato';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '$percent% esplorato';
  }

  @override
  String get homeSuggestionDraftTitle => 'Bozza del ricordo';

  @override
  String get homeSuggestionDraftHeadline => 'Completa il ricordo';

  @override
  String get homeSuggestionDraftSubtitle =>
      'Continua da dove avevi interrotto.';

  @override
  String get homeSuggestionOnThisDayTitle => 'In questo giorno';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years anni fa';
  }

  @override
  String get homeSuggestionTravelBookTitle => 'Libro di viaggio';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricordi pronti per un libro',
      one: '$count ricordo pronto per un libro',
    );
    return '$_temp0';
  }

  @override
  String get homeSuggestionImportTitle => 'Dalle tue foto';

  @override
  String get homeSuggestionImportHeadline => 'Crea un altro ricordo';

  @override
  String get homeSuggestionImportSubtitle =>
      'Scegli le foto dalla libreria e controlla le loro posizioni.';

  @override
  String get homeSuggestionFirstTitle => 'Primo ricordo';

  @override
  String get homeSuggestionFirstHeadline => 'Inizia dalle foto';

  @override
  String get homeSuggestionFirstSubtitle =>
      'Scegli le foto e controlla le loro posizioni.';

  @override
  String get homeSuggestionCta => 'Apri';

  @override
  String get homeAtlasTitle => 'Le tue tracce nel mondo';

  @override
  String get homeAtlasSubtitle =>
      'Esplora i luoghi che hai visitato e pianifica nuovi percorsi.';

  @override
  String get homeAtlasCta => 'Apri la mappa';

  @override
  String get homeAtlasMetricCountries => 'Paesi';

  @override
  String get homeAtlasMetricDestinations => 'Destinazioni';

  @override
  String get homeAtlasMetricPlaces => 'Luoghi';

  @override
  String get homeAtlasMetricExplored => 'Esplorato';

  @override
  String get homeTravelBookCalloutCta => 'Apri i viaggi';

  @override
  String get homeTravelBookCalloutSubtitle =>
      'Raccogli i tuoi ricordi in un libro di viaggio personale.';

  @override
  String get homeTravelBookCalloutTitle => 'Libro di viaggio';

  @override
  String get homeTravelBooksTitle => 'Libri di viaggio';

  @override
  String get homeTravelBookOpen => 'Apri il libro';

  @override
  String get homeTravelBooksAll => 'Tutti i libri';

  @override
  String get homeTravelBookEmptyTitle => 'Ancora nessun libro di viaggio';

  @override
  String get homeTravelBookEmptySubtitle =>
      'Trasforma un viaggio in un libro da sfogliare quando vuoi.';

  @override
  String get homeTravelBookCreate => 'Crea un libro';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine',
      one: '1 pagina',
      zero: 'Nessuna pagina',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle =>
      'Tutti i tuoi viaggi, in un unico posto.';

  @override
  String get travelBooksLibraryEmptyTitle => 'Nessun libro di viaggio';

  @override
  String get travelBooksLibraryEmptySubtitle =>
      'Crea un libro da un viaggio e lo troverai qui.';

  @override
  String get travelBooksSearchHint => 'Cerca libri di viaggio';

  @override
  String get travelBooksSearchEmptyTitle =>
      'Nessun libro di viaggio corrispondente';

  @override
  String get travelBooksSearchEmptySubtitle =>
      'Prova un altro titolo o cancella la ricerca.';

  @override
  String get homeTravelProgressDestinations => 'Destinazioni';

  @override
  String get homeTravelProgressCountriesVisited => 'Paesi visitati';

  @override
  String get homeTravelProgressMemories => 'Ricordi';

  @override
  String get homeTravelProgressPlanned => 'In programma';

  @override
  String get homeTravelProgressTitle => 'Il tuo viaggio';

  @override
  String homeWishlistDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinazioni',
      one: '$count destinazione',
    );
    return '$_temp0';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '+$count altre destinazioni',
      one: '+$count altra destinazione',
    );
    return '$_temp0';
  }

  @override
  String get homeWishlistTitle => 'Da visitare';

  @override
  String importAlbumSuffix(Object albumName) {
    return 'da $albumName';
  }

  @override
  String get importRecentAlbum => 'Recenti';

  @override
  String get importChooseLocationFirst =>
      'Scegli un luogo prima di creare il ricordo.';

  @override
  String get importChooseManually => 'Scegli manualmente';

  @override
  String get importChoosePhotosSubtitle =>
      'Seleziona le foto che insieme formeranno un ricordo.';

  @override
  String get importChoosePhotosTitle => 'Scegli foto';

  @override
  String get importChoosePlace => 'Conferma il luogo';

  @override
  String get importClear => 'Cancella';

  @override
  String get searchClear => 'Cancella ricerca';

  @override
  String get importContinueToAddMemory => 'Continua a modificare il ricordo';

  @override
  String get importLocal => 'Locale';

  @override
  String get importManagePhotoSelection => 'Gestisci le foto selezionate';

  @override
  String get importLimitedPhotoAccessHint =>
      'Sono visibili solo le foto che hai autorizzato. Puoi modificare la selezione qui in qualsiasi momento.';

  @override
  String get importManual => 'Manuale';

  @override
  String get importManualPickerCountries => 'Paesi';

  @override
  String get importManualPickerHint => 'Cerca Paesi, destinazioni o luoghi';

  @override
  String get importManualPickerNoResults => 'Nessun luogo corrispondente.';

  @override
  String get importManualPickerOnlinePlaces => 'Luoghi online';

  @override
  String get importManualPickerDestinations => 'Destinazioni';

  @override
  String get importManualPickerPois => 'Luoghi';

  @override
  String get importManualPickerSubtitle =>
      'Scegli il Paese, la destinazione o il luogo di questo ricordo.';

  @override
  String get importManualPickerTitle => 'Scegli un luogo';

  @override
  String get importMatchErrorTitle => 'Impossibile caricare i luoghi vicini';

  @override
  String get importMatched => 'Associato';

  @override
  String get importMatchingPlaces => 'Ricerca dei luoghi vicini…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return 'Queste foto contengono $count luoghi. Il luogo scelto verrà applicato all’intero ricordo.';
  }

  @override
  String get importMetaDefaultDate => 'Data predefinita';

  @override
  String get importMetaGpsPhotos => 'Foto con posizione';

  @override
  String get importMetaPhotos => 'Foto';

  @override
  String get importMixedLocationsWarning =>
      'Queste foto contengono più posizioni. Viene proposta la prima, ma puoi sceglierne un’altra.';

  @override
  String get importNoGpsSubtitle =>
      'Queste foto non contengono una posizione. Scegli il luogo del ricordo per continuare.';

  @override
  String get importNoGpsTitle => 'Posizione non trovata';

  @override
  String get importNoPhotosInAlbum => 'Nessuna foto in questo album.';

  @override
  String get importNoPlacesInRadius =>
      'Nessun luogo nel raggio selezionato. Prova un altro raggio o scegli il luogo manualmente.';

  @override
  String get importSomeSuggestionsUnavailable =>
      'Impossibile caricare alcuni luoghi vicini. Puoi scegliere un luogo manualmente.';

  @override
  String get importPermissionSubtitle =>
      'Scegli a quali foto Travel Archive può accedere. I dettagli delle foto vengono elaborati su questo dispositivo.';

  @override
  String get importPermissionTitle => 'Accesso alle foto';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto selezionate$albumSuffix',
      one: '$count foto selezionata$albumSuffix',
    );
    return '$_temp0';
  }

  @override
  String get importPickManually => 'Scegli manualmente';

  @override
  String get importPreparing => 'Preparazione dell’importazione…';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return 'Foto: $photos · Luoghi: $groups';
  }

  @override
  String get importReadError => 'Impossibile leggere le foto selezionate.';

  @override
  String get importSelectLocation => 'Scegli posizione';

  @override
  String get importSelectedPhotos => 'Foto selezionate';

  @override
  String get importTitle => 'Importa ricordi';

  @override
  String get importPromiseTitle => 'Porta con te la tua storia';

  @override
  String get importPromiseBody =>
      'Scegli le foto che contano. Travel Archive le controlla, ti mostra i ricordi che verranno creati e non aggiunge nulla senza la tua conferma.';

  @override
  String get importTrustReview =>
      'Controlla ogni ricordo prima che venga aggiunto';

  @override
  String get importTrustDuplicates =>
      'Le foto già presenti in Travel Archive vengono ignorate';

  @override
  String get importTrustExistingSafe =>
      'I ricordi esistenti non vengono mai sostituiti o modificati';

  @override
  String get importChooseSource => 'Da dove vuoi iniziare?';

  @override
  String get importSourceSystemTitle => 'Scegli foto';

  @override
  String get importSourceSystemSubtitle =>
      'Usa il selettore foto privato del telefono';

  @override
  String get importSourceLibraryTitle => 'Sfoglia album';

  @override
  String get importSourceLibrarySubtitle =>
      'Scegli un album, un intervallo di date o un gruppo numeroso';

  @override
  String get importSourceFilesTitle => 'Scegli file immagine';

  @override
  String get importSourceFilesSubtitle =>
      'Apri immagini da File o da un servizio collegato';

  @override
  String get importPrivateProcessingNote =>
      'Date, posizioni e duplicati vengono controllati su questo dispositivo. I file originali non vengono mai modificati.';

  @override
  String get importHistoryAction => 'Cronologia importazioni';

  @override
  String get importHistoryTitle => 'Cronologia importazioni';

  @override
  String get importHistoryEmpty =>
      'Le importazioni completate compariranno qui con il risultato e le opzioni sicure per annullarle.';

  @override
  String importHistorySummary(int memories, int photos) {
    return 'Ricordi: $memories · Foto: $photos';
  }

  @override
  String get importHistoryUndone => 'Annullata';

  @override
  String get importLibraryAccessTitle => 'Sfoglia la libreria foto';

  @override
  String get importLibraryAccessBody =>
      'L’accesso viene usato solo mentre sfogli gli album qui. Tornando indietro puoi scegliere alcune foto senza concedere l’accesso alla libreria.';

  @override
  String get importDateRangeAction => 'Intervallo di date';

  @override
  String get importSelectAlbumAction => 'Scegli album';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return 'Foto $position, selezionata: $selected';
  }

  @override
  String get importAnalysisTitle => 'Controllo delle foto';

  @override
  String get importAnalysisBody =>
      'Lettura di date e posizioni, controllo dei file e ricerca delle foto già presenti in Travel Archive.';

  @override
  String importAnalysisProgress(int completed, int total) {
    return 'Controllate $completed di $total';
  }

  @override
  String get importPreviewTitle => 'L’importazione è pronta da controllare';

  @override
  String get importPreviewBody =>
      'Scegli come trasformare le foto in ricordi, aggiungi facoltativamente un viaggio ed escludi ciò che non vuoi importare.';

  @override
  String get importSummaryMemories => 'Ricordi da creare';

  @override
  String get importSummaryNewPhotos => 'Nuove foto';

  @override
  String get importSummaryDuplicates => 'Duplicati ignorati';

  @override
  String get importSummaryStorage => 'Spazio stimato';

  @override
  String get importGroupingTitle => 'Trasforma le foto in';

  @override
  String get importGroupingHelp =>
      'I gruppi consigliati si basano su tempo e distanza';

  @override
  String get importGroupingEvents => 'Eventi suggeriti';

  @override
  String get importGroupingDays => 'Un ricordo al giorno';

  @override
  String get importGroupingIndividual => 'Un ricordo per foto';

  @override
  String get importDestinationTitle => 'Aggiungi al viaggio';

  @override
  String get importNoTrip => 'Nessun viaggio — conserva in Ricordi';

  @override
  String get importNeedsAttention => 'Alcuni dettagli da controllare';

  @override
  String importLowConfidenceDates(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Per $count foto viene usata la data del file perché manca la data di scatto.',
      one:
          'Per $count foto viene usata la data del file perché manca la data di scatto.',
    );
    return '$_temp0';
  }

  @override
  String importMissingLocations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto non hanno una posizione. Puoi importarle comunque.',
      one: '$count foto non ha una posizione. Puoi importarla comunque.',
    );
    return '$_temp0';
  }

  @override
  String importUnsupportedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count file non possono essere letti in sicurezza e verranno esclusi.',
      one: '$count file non può essere letto in sicurezza e verrà escluso.',
    );
    return '$_temp0';
  }

  @override
  String get importPlannedMemories => 'Ricordi pianificati';

  @override
  String get importExistingSafeBody =>
      'Verranno aggiunti solo i gruppi selezionati qui sotto. I ricordi esistenti resteranno invariati.';

  @override
  String importGroupPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nuove foto',
      one: '$count nuova foto',
    );
    return '$_temp0';
  }

  @override
  String get importEditMemoryTitle => 'Controlla il ricordo';

  @override
  String get importMemoryTitleLabel => 'Titolo (facoltativo)';

  @override
  String get importMemoryDateLabel => 'Data del ricordo';

  @override
  String get importUseSuggestedPlace => 'Usa luogo suggerito';

  @override
  String importActionCount(int memories, int photos) {
    return 'Importa $memories ricordi · $photos foto';
  }

  @override
  String get importProgressTitle => 'Aggiunta dei ricordi';

  @override
  String importCommitProgress(int completed, int total) {
    return 'Creati $completed di $total ricordi';
  }

  @override
  String get importCancelMeaning =>
      'Puoi interrompere dopo il ricordo corrente. Quelli già aggiunti resteranno disponibili e potrai annullarli dal risultato.';

  @override
  String get importCompleteTitle => 'I tuoi ricordi sono pronti';

  @override
  String get importPartialTitle => 'Importazione interrotta in sicurezza';

  @override
  String importCompleteSummary(int memories, int photos) {
    return 'Aggiunti $memories ricordi con $photos foto.';
  }

  @override
  String importDuplicatesSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto erano già presenti e sono state ignorate.',
      one: '$count foto era già presente ed è stata ignorata.',
    );
    return '$_temp0';
  }

  @override
  String importFailedItems(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Impossibile aggiungere $count foto. Nessun ricordo esistente è stato modificato.',
      one:
          'Impossibile aggiungere $count foto. Nessun ricordo esistente è stato modificato.',
    );
    return '$_temp0';
  }

  @override
  String get importViewMemories => 'Vedi ricordi importati';

  @override
  String get importUndoAction => 'Annulla questa importazione';

  @override
  String get importUndoing => 'Annullamento importazione…';

  @override
  String get importUndoComplete =>
      'I ricordi importati sono stati spostati nel Cestino.';

  @override
  String importUndoProtected(int undone, int protected) {
    return 'Annullati $undone ricordi. $protected ricordi modificati o non disponibili sono stati conservati.';
  }

  @override
  String get importMoreAction => 'Importa altro';

  @override
  String get importErrorTooMany => 'Scegli meno di 5.000 foto alla volta.';

  @override
  String get importErrorTotalTooLarge =>
      'La selezione è troppo grande per essere preparata in sicurezza. Scegli un album o un intervallo di date più piccolo.';

  @override
  String get importErrorBusy =>
      'È in corso un’altra operazione sui dati. Riprova quando sarà terminata.';

  @override
  String get importErrorGeneric =>
      'Impossibile preparare queste foto in sicurezza. Non è stato aggiunto nulla.';

  @override
  String get importErrorStorageUnknown =>
      'Non è stato possibile verificare lo spazio disponibile, quindi l’importazione non è iniziata. Libera spazio e riprova.';

  @override
  String get importErrorStorageInsufficient =>
      'Spazio libero insufficiente per questa importazione. Scegli meno foto o libera spazio.';

  @override
  String get importToday => 'Oggi';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Continua con $count foto',
      one: 'Continua con 1 foto',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => 'Impossibile trovare il ricordo.';

  @override
  String get memoryDetailOpenPlace => 'Apri luogo';

  @override
  String get memoryFeedAll => 'Tutti';

  @override
  String get memoryFeedApply => 'Applica';

  @override
  String get memoryFeedClearFilter => 'Rimuovi filtro';

  @override
  String get memoryFeedEmpty => 'Ancora nessun ricordo';

  @override
  String get memoryFeedEmptySubtitle =>
      'Inizia a esplorare e aggiungi il tuo primo ricordo.';

  @override
  String get memoryFeedEmptyTagged => 'Nessun ricordo corrisponde a questo tag';

  @override
  String get memoryFeedFilterByTag => 'Filtra per tag';

  @override
  String get memoryFeedHighestRated => 'Valutazione più alta';

  @override
  String get memoryFeedNewestFirst => 'Più recenti';

  @override
  String get memoryFeedOldestFirst => 'Più vecchi';

  @override
  String get memoryFeedSortBy => 'Ordina per';

  @override
  String get memoryFeedTitle => 'Cronologia dei ricordi';

  @override
  String get memoriesFeedActionTitle => 'Ricordi';

  @override
  String get memoriesFeedActionSubtitle => 'Sfoglia tutti i ricordi salvati.';

  @override
  String get memoriesFutureNoteTitle => 'Il tuo archivio dei ricordi';

  @override
  String get memoriesFutureNoteSubtitle =>
      'Ricordi in evidenza, album e storie appaiono qui.';

  @override
  String get memoriesGalleryActionTitle => 'Galleria foto';

  @override
  String get memoriesGalleryActionSubtitle => 'Sfoglia le foto salvate.';

  @override
  String get memoriesSearchTooltip => 'Cerca nei ricordi';

  @override
  String get memoriesSubtitle =>
      'Ricordi, foto, viaggi, diari di viaggio e statistiche, insieme in un archivio personale.';

  @override
  String get memoriesTitle => 'Archivio';

  @override
  String get navAtlas => 'Atlante';

  @override
  String get navGlobe => 'Esplora';

  @override
  String get navHome => 'Home';

  @override
  String get navMemories => 'Archivio';

  @override
  String get navNearby => 'Vicino a te';

  @override
  String get navSearch => 'Cerca';

  @override
  String get navStats => 'Statistiche';

  @override
  String get nearbyLoadingLocation => 'Rilevamento della posizione…';

  @override
  String get nearbyOpenLocationSettings => 'Apri impostazioni posizione';

  @override
  String get nearbyRecenterTooltip => 'Ricentra e aggiorna';

  @override
  String nearbyRefreshFailed(Object error) {
    return 'Aggiornamento non riuscito: $error';
  }

  @override
  String get nearbyPermissionUnavailable =>
      'L’accesso alla posizione è disattivato';

  @override
  String get nearbyGpsTimeout =>
      'La posizione sta impiegando più tempo del previsto. Avvicinati a una finestra e riprova.';

  @override
  String get nearbyRefreshLocationFailed =>
      'Impossibile aggiornare la posizione.';

  @override
  String get nearbySheetAddMemory => 'Aggiungi ricordo';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name è già salvato.';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return 'Già tra i luoghi da visitare: $name';
  }

  @override
  String get nearbySheetCollapse => 'Riduci';

  @override
  String get nearbySheetDirections => 'Indicazioni';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      'Le indicazioni a piedi si apriranno in un’altra app di mappe usando la tua posizione attuale e la destinazione.';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return 'Indicazioni non disponibili: $error';
  }

  @override
  String get nearbySheetEmpty => 'Nessun luogo nelle vicinanze';

  @override
  String get nearbySheetExpand => 'Espandi';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count luoghi trovati',
      one: '1 luogo trovato',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => 'Ricordo';

  @override
  String get nearbySheetNoMapsApp =>
      'Nessuna app di mappe disponibile per le indicazioni.';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return 'Impossibile aprire il modulo del ricordo: $error';
  }

  @override
  String get nearbySheetRefreshTooltip => 'Aggiorna luoghi vicini';

  @override
  String get nearbySheetRetry => 'Riprova';

  @override
  String get nearbySheetSave => 'Salva';

  @override
  String nearbySheetSaveFailed(Object error) {
    return 'Salvataggio non riuscito: $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name salvato.';
  }

  @override
  String get nearbySheetSavedAction => 'Salvato';

  @override
  String get nearbySheetStatusMemory => 'Ricordo';

  @override
  String get nearbySheetStatusWishlist => 'Da visitare';

  @override
  String get nearbySheetTitle => 'Luoghi vicini';

  @override
  String get nearbySheetWishlist => 'Da visitare';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return 'Impossibile aggiungere ai luoghi da visitare: $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return 'Aggiunto ai luoghi da visitare: $name';
  }

  @override
  String get nearbySheetWishlistedAction => 'Da visitare';

  @override
  String get nearbyTitle => 'Nelle vicinanze';

  @override
  String get nearbyAddPlace => 'Aggiungi luogo';

  @override
  String get nearbyHeadingMode => 'Modalità direzione';

  @override
  String get nearbySearchThisArea => 'Cerca in quest’area';

  @override
  String get onThisDayEmptySubtitle =>
      'Quando aggiungerai dei ricordi, li ritroverai qui nei prossimi anniversari.';

  @override
  String get onThisDayEmptyTitle => 'Nessun ricordo di questo giorno';

  @override
  String get onThisDayExploreAdd => 'Esplora e aggiungi ricordi';

  @override
  String get onThisDayTitle => 'In questo giorno';

  @override
  String get onboardingGetStarted => 'Inizia';

  @override
  String get onboardingNext => 'Avanti';

  @override
  String get onboardingPage1Subtitle =>
      'Segna i luoghi in cui sei stato e conserva i ricordi legati a quei posti.';

  @override
  String get onboardingPage1Title => 'La tua vita sulla mappa';

  @override
  String get onboardingPage2Subtitle =>
      'Scopri i luoghi vicini, salvali o trasforma il momento in un ricordo in pochi secondi.';

  @override
  String get onboardingPage2Title => 'Scopri cosa c’è intorno a te';

  @override
  String get onboardingPage3Subtitle =>
      'Tutto resta su questo dispositivo, a meno che tu non scelga di eseguire un backup o condividerlo.';

  @override
  String get onboardingPage3Title => 'I tuoi ricordi restano privati';

  @override
  String get onboardingSkip => 'Salta';

  @override
  String get poiAddFirstMemory => 'Aggiungi il primo ricordo per questo luogo.';

  @override
  String get poiAddMemory => 'Aggiungi ricordo';

  @override
  String get poiAddedByYou => 'Aggiunto da te';

  @override
  String get poiDeletePlace => 'Spostare il luogo nel Cestino?';

  @override
  String poiDeletePlaceMessage(Object name) {
    return 'Vuoi eliminare “$name”? Tutti i ricordi e le foto andranno persi.';
  }

  @override
  String get poiFromTouristDatabase => 'Dal database turistico';

  @override
  String get poiLoadingOnlineDetails => 'Caricamento dettagli online…';

  @override
  String get poiLoadingDetails => 'Caricamento dettagli…';

  @override
  String get poiMemories => 'Ricordi';

  @override
  String get poiNoCachedDescriptionTitle =>
      'Nessuna descrizione salvata per questo luogo.';

  @override
  String get poiNoCachedDescriptionBody =>
      'Connettiti per caricare altri dettagli da fonti online.';

  @override
  String get poiNoMemoriesYet => 'Nessun ricordo';

  @override
  String poiPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String get poiPlanned => 'Pianificato';

  @override
  String get poiQuickAdd => 'Salva rapidamente';

  @override
  String get poiReadMore => 'Leggi altro';

  @override
  String get poiShowLess => 'Mostra meno';

  @override
  String get poiVisitPlanTitle => 'Visite e programmi';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name: $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return 'Non puoi passare da $currentStatus a $targetStatus.';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeName contiene ricordi, quindi non puoi rimuoverne lo stato.';
  }

  @override
  String get poiTouristSpot => 'Attrazione turistica';

  @override
  String get poiTypeFood => 'Cibo';

  @override
  String get poiTypeGeneral => 'Generico';

  @override
  String get poiTypeLandmark => 'Punto d’interesse';

  @override
  String get poiTypeMarket => 'Mercato';

  @override
  String get poiTypeMonument => 'Monumento';

  @override
  String get poiTypeMuseum => 'Museo';

  @override
  String get poiTypeNature => 'Natura';

  @override
  String get poiTypeOther => 'Altro';

  @override
  String get poiTypePark => 'Parco';

  @override
  String get poiTypePlaceMemoryAnchor => 'Luogo';

  @override
  String get poiTypeReligious => 'Luogo religioso';

  @override
  String get poiVisited => 'Visitato';

  @override
  String get poiWishlist => 'Da visitare';

  @override
  String get quickAddAutoTitleHint =>
      'Creato automaticamente dal nome del luogo.';

  @override
  String get quickAddAddDetails => 'Aggiungi dettagli';

  @override
  String get quickAddAutoTitleLabel => 'Salvato come';

  @override
  String get quickAddChangePhoto => 'Cambia';

  @override
  String get quickAddChooseFromGallery => 'Scegli dalla galleria';

  @override
  String get quickAddChoosePhoto => 'Aggiungi una foto';

  @override
  String get quickAddDefaultTitle => 'Ricordo';

  @override
  String get quickAddNoteHelper => 'Basta una breve nota.';

  @override
  String get quickAddNoteHint => 'Scrivi una nota (facoltativo)';

  @override
  String get quickAddNoteTitle => 'Cos’è successo?';

  @override
  String get quickAddPhotoHint => 'Aggiungi una foto (facoltativo)';

  @override
  String get quickAddPhotoTitle => 'Foto';

  @override
  String get quickAddRating => 'Valutazione';

  @override
  String get quickAddRatingTitle => 'Valutazione rapida';

  @override
  String get quickAddRemovePhoto => 'Rimuovi foto';

  @override
  String get quickAddSaveMemory => 'Salva ricordo';

  @override
  String get quickAddSaved => 'Ricordo salvato.';

  @override
  String get quickAddSaving => 'Salvataggio…';

  @override
  String get quickAddSubtitle =>
      'Salva subito il momento. Aggiungi i dettagli più tardi.';

  @override
  String get quickAddTags => 'Tag rapidi';

  @override
  String get quickAddTakePhoto => 'Scatta foto';

  @override
  String get quickAddTitle => 'Salvataggio rapido';

  @override
  String get quickMemorySheetNoDestinations => 'Nessuna destinazione trovata';

  @override
  String get quickMemorySheetNoPois => 'Nessun luogo trovato';

  @override
  String get quickMemorySheetSearchHint => 'Cerca destinazioni o luoghi';

  @override
  String get quickMemorySheetSelectLocationFirst =>
      'Scegli prima un Paese o una destinazione.';

  @override
  String get quickMemorySheetTitle => 'Aggiungi ricordo';

  @override
  String get memoryPlacePickerPlaceTitle => 'Scegli un luogo';

  @override
  String get memoryPlacePickerDestinationTitle => 'Scegli una destinazione';

  @override
  String get memoryPlacePickerCountryTitle => 'Scegli un paese';

  @override
  String get memoryPlacePickerWorldSubtitle => 'Tutto il mondo';

  @override
  String get quickMemorySheetWithoutPoi => 'Aggiungi senza luogo';

  @override
  String get quickMemorySheetWithoutPoiHint =>
      'Scegli un luogo, aggiungine uno nuovo o continua senza.';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return 'Impossibile aprire il luogo: $error';
  }

  @override
  String get searchCountriesLabel => 'Paesi';

  @override
  String searchCountryNotFound(Object countryId) {
    return 'Paese $countryId non trovato';
  }

  @override
  String get searchDiscoveryTip => 'Ricerca nell’archivio e sulla mappa.';

  @override
  String get searchHint => 'Cerca ricordi, viaggi, destinazioni o luoghi';

  @override
  String get searchLoad => 'Carica';

  @override
  String searchNoLocalResultsFor(Object query) {
    return 'Nessun risultato locale per “$query”';
  }

  @override
  String searchNoResultsFor(Object query) {
    return 'Nessun risultato per “$query”';
  }

  @override
  String get searchNoVisitedCountries => 'Nessun paese visitato';

  @override
  String get searchOpen => 'Apri';

  @override
  String searchPlaceAdded(Object name) {
    return '$name aggiunto.';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count luoghi caricati.',
      one: '$count luogo caricato.',
    );
    return '$name aggiunto. $_temp0';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name esiste già.';
  }

  @override
  String get searchDestinationsLabel => 'Destinazioni';

  @override
  String get searchPoisLabel => 'Luoghi';

  @override
  String searchPopulation(Object population) {
    return 'Abitanti: $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => 'Monumento';

  @override
  String get searchQuickChipMuseum => 'Museo';

  @override
  String get searchQuickChipParis => 'Parigi';

  @override
  String get searchQuickChipTurkey => 'Turchia';

  @override
  String get searchQuickSearch => 'Ricerca rapida';

  @override
  String get searchTitle => 'Cerca';

  @override
  String get searchRecentSearches => 'Ricerche recenti';

  @override
  String get searchRemoveRecent => 'Rimuovi ricerca recente';

  @override
  String get searchStartExploring => 'Inizia a esplorare la tua mappa.';

  @override
  String get searchVisitedCountries => 'Paesi visitati';

  @override
  String searchVisitedCountriesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Paesi visitati ($count)',
      one: 'Paese visitato ($count)',
    );
    return '$_temp0';
  }

  @override
  String get settingsBackup => 'Backup';

  @override
  String get settingsContentSubtitle =>
      'Le descrizioni dei luoghi usano prima la lingua scelta per l’app e, se non disponibile, l’inglese.';

  @override
  String get settingsContentTitle => 'Lingua dei contenuti';

  @override
  String get settingsDebugDatabase => 'Database di debug';

  @override
  String get settingsGlobeDay => 'Giorno';

  @override
  String get settingsGlobeNight => 'Notte';

  @override
  String get settingsGlobeSubtitle =>
      'Scegli se il globo 3D si apre in modalità giorno o notte.';

  @override
  String get settingsGlobeTitle => 'Aspetto del globo';

  @override
  String get settingsImportMemories => 'Importa ricordi';

  @override
  String get settingsLanguageChinese => 'Cinese semplificato';

  @override
  String get settingsLanguageEnglish => 'Inglese';

  @override
  String get settingsLanguageFrench => 'Francese';

  @override
  String get settingsLanguageGerman => 'Tedesco';

  @override
  String get settingsLanguageJapanese => 'Giapponese';

  @override
  String get settingsLanguageKorean => 'Coreano';

  @override
  String get settingsLanguagePortuguese => 'Portoghese';

  @override
  String get settingsLanguageSpanish => 'Spagnolo';

  @override
  String get settingsLanguageSubtitle =>
      'Scegli Sistema o una delle lingue supportate per l’interfaccia.';

  @override
  String get settingsLanguageSystem => 'Sistema';

  @override
  String get settingsLanguageTitle => 'Lingua dell’app';

  @override
  String get settingsLanguageTurkish => 'Turco';

  @override
  String get settingsTitle => 'Impostazioni';

  @override
  String get settingsToolsTitle => 'Strumenti';

  @override
  String get statsActivityTitle => 'Attività';

  @override
  String get statsDestinationsCount => 'Destinazioni';

  @override
  String statsDestinationCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinazioni',
      one: '1 destinazione',
    );
    return '$_temp0';
  }

  @override
  String get statsCountriesCount => 'Paesi';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '$visited di $total paesi';
  }

  @override
  String get statsCoverageTitle => 'Copertura';

  @override
  String get statsCurrentStreak => 'Serie attuale';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni',
      one: '1 giorno',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => 'Debug del database';

  @override
  String get statsLongestStreak => 'Serie più lunga';

  @override
  String get statsMemoriesCount => 'Ricordi';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricordi',
      one: '1 ricordo',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => 'Cronologia mensile';

  @override
  String get statsMostActiveMonth => 'Mese migliore';

  @override
  String get statsMostPhotographedTitle => 'Più fotografati';

  @override
  String get statsNoMemoriesSubtitle =>
      'Aggiungi ricordi per vedere attività e abitudini di viaggio.';

  @override
  String get statsNoMemoriesTitle => 'Qui compariranno le tue statistiche';

  @override
  String get statsOverviewTitle => 'Panoramica';

  @override
  String statsPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String get statsPhotosCount => 'Foto';

  @override
  String statsPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count luoghi',
      one: '1 luogo',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => 'Luoghi';

  @override
  String get statsPlanned => 'Pianificati';

  @override
  String get statsRecentlyVisited => 'Visitati di recente';

  @override
  String get statsSettingsTooltip => 'Apri impostazioni';

  @override
  String get statsStreaksTitle => 'Serie';

  @override
  String get statsThisMonth => 'Questo mese';

  @override
  String get statsThisYear => 'Quest’anno';

  @override
  String get statsTitle => 'Statistiche';

  @override
  String get statsTopCategoriesTitle => 'Categorie principali';

  @override
  String get statsTopDestinationsTab => 'Destinazioni';

  @override
  String get statsTopListEmpty =>
      'Aggiungi altri ricordi per sbloccare le classifiche.';

  @override
  String get statsTopPlacesTab => 'Luoghi';

  @override
  String get statsTopSpotsTitle => 'Luoghi principali';

  @override
  String get statsVisited => 'Visitati';

  @override
  String get statsWishlist => 'Da visitare';

  @override
  String get statsWorldCoverage => 'Copertura mondiale';

  @override
  String get travelMapDetails => 'Dettagli';

  @override
  String get travelMapLoadingPois => 'Caricamento luoghi…';

  @override
  String get travelMapPlaceNotFound => 'Luogo non trovato';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count luoghi',
      one: '1 luogo',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count attrazioni caricate',
      one: '$count attrazione caricata',
    );
    return '$_temp0';
  }

  @override
  String get travelMapSearchHint => 'Cerca luoghi';

  @override
  String get travelPlaceFilterAll => 'Tutti';

  @override
  String get destinationLoadingPlacesSubtitle =>
      'Caricamento dei luoghi in questa destinazione.';

  @override
  String get travelPlaceLoadingPoisTitle => 'Caricamento luoghi…';

  @override
  String get travelPlaceNoPlacesFoundTitle => 'Nessun luogo trovato';

  @override
  String get travelPlaceNoPoisSubtitle =>
      'Ancora nessun luogo disponibile. Trascina verso il basso per aggiornare.';

  @override
  String get travelPlaceRefreshingPois => 'Aggiornamento dei luoghi…';

  @override
  String get travelPlaceSearchHint => 'Cerca luoghi';

  @override
  String get destinationTitleFallback => 'Destinazione';

  @override
  String get commonCreate => 'Crea';

  @override
  String get commonEdit => 'Modifica';

  @override
  String get commonRemove => 'Rimuovi';

  @override
  String get commonSave => 'Salva';

  @override
  String get tripLabel => 'Viaggio';

  @override
  String get tripsLabel => 'Viaggi';

  @override
  String get tripNewDialogTitle => 'Nuovo viaggio';

  @override
  String get tripEditDialogTitle => 'Modifica viaggio';

  @override
  String get tripTitleHint => 'Titolo del viaggio';

  @override
  String get tripSelectTitle => 'Scegli viaggio';

  @override
  String get tripNew => 'Nuovo viaggio';

  @override
  String get tripBrowse => 'Sfoglia viaggi';

  @override
  String get tripRecent => 'Viaggi recenti';

  @override
  String get tripsSearchHint => 'Cerca viaggi';

  @override
  String get tripsEmptyTitle => 'Ancora nessun viaggio';

  @override
  String get tripsEmptySubtitle =>
      'Crea il tuo primo viaggio per raggruppare i ricordi.';

  @override
  String get tripsSearchEmptyTitle => 'Nessun viaggio corrispondente';

  @override
  String get tripsSearchEmptySubtitle =>
      'Prova un altro titolo o cancella la ricerca.';

  @override
  String get tripNoMemories => 'Ancora nessun ricordo';

  @override
  String get tripDeleteTitle => 'Spostare il viaggio nel Cestino?';

  @override
  String get tripDeleteBody =>
      'Il viaggio resterà nel Cestino per 30 giorni. I suoi ricordi resteranno nella raccolta.';

  @override
  String get tripNotFound => 'Viaggio non trovato';

  @override
  String get tripMemoriesTitle => 'Ricordi';

  @override
  String get tripChangeCover => 'Cambia copertina';

  @override
  String tripCreatedOn(Object date) {
    return 'Creato il $date';
  }

  @override
  String get tripCreateBook => 'Crea libro di viaggio';

  @override
  String get tripSummary => 'Riepilogo del viaggio';

  @override
  String get tripDateRange => 'Date del viaggio';

  @override
  String get tripDateStart => 'Inizio';

  @override
  String get tripDateEnd => 'Fine';

  @override
  String get tripEditMemories => 'Modifica ricordi';

  @override
  String get tripMemoryRemoved => 'Ricordo rimosso da questo viaggio.';

  @override
  String get tripAddExistingMemory => 'Aggiungi ricordo';

  @override
  String get tripChooseMemory => 'Scegli un ricordo';

  @override
  String get tripChooseMemorySubtitle =>
      'Aggiungi un ricordo esistente a questo viaggio. Se appartiene a un altro viaggio, verrà spostato qui.';

  @override
  String get tripMemoryAdded => 'Ricordo aggiunto a questo viaggio.';

  @override
  String get tripNoAvailableMemories => 'Nessun ricordo da aggiungere';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      'Tutti i ricordi della tua raccolta fanno già parte di questo viaggio.';

  @override
  String get tripNoPhotos => 'Ancora nessuna foto del viaggio';

  @override
  String get tripCoverPickerTitle => 'Scegli copertina del viaggio';

  @override
  String get tripCoverPickerSubtitle =>
      'Scegli tra le foto già usate in questo viaggio.';

  @override
  String get tripTravelBookSoon =>
      'Il libro di viaggio sarà presto disponibile qui.';

  @override
  String get tripFilterEmpty => 'Nessun ricordo per questo filtro del viaggio.';

  @override
  String get tripFilterClear => 'Rimuovi filtro del viaggio';

  @override
  String get tripAllMemories => 'Tutti i ricordi';

  @override
  String get triplessMemories => 'Ricordi senza viaggio';

  @override
  String get statsTopTripsTitle => 'Viaggi principali';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricordi',
      one: '$count ricordo',
    );
    return '$_temp0';
  }

  @override
  String tripPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto',
      one: '$count foto',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count luoghi',
      one: '$count luogo',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => 'Condividi mappa';

  @override
  String get shareMapFormatSection => 'Formato';

  @override
  String get shareMapThemeSection => 'Tema';

  @override
  String get shareMapLayersSection => 'Livelli';

  @override
  String get shareMapStatsSection => 'Statistiche';

  @override
  String get shareMapTitleSection => 'Titolo';

  @override
  String get shareMapFormatPost => 'Post';

  @override
  String get shareMapFormatStory => 'Storia';

  @override
  String get shareMapThemeDark => 'Scuro';

  @override
  String get shareMapThemeLight => 'Chiaro';

  @override
  String get shareMapExplored => 'Esplorato';

  @override
  String get shareMapDefaultTitle => 'La mia mappa di viaggio';

  @override
  String get shareMapSave => 'Salva';

  @override
  String get shareMapShare => 'Condividi';

  @override
  String get shareMapSavedToGallery => 'Salvato nella galleria';

  @override
  String get shareMapExportFailed => 'Impossibile esportare la mappa. Riprova.';

  @override
  String get shareMapCtaTitle => 'Condividi la tua mappa di viaggio';

  @override
  String get shareMapCtaSubtitle => 'Crea un poster della mappa da condividere';

  @override
  String get galleryTitle => 'Galleria foto';

  @override
  String get galleryAllPhotos => 'Tutte le foto';

  @override
  String get galleryAll => 'Tutti';

  @override
  String get galleryFilterCountry => 'Paese';

  @override
  String get galleryFilterDestination => 'Destinazione';

  @override
  String get galleryFilterPlace => 'Luogo';

  @override
  String get galleryFilterTrip => 'Viaggio';

  @override
  String get galleryFilterSearchHint => 'Cerca filtri';

  @override
  String get galleryFilterNoResults => 'Nessuna opzione corrispondente.';

  @override
  String get galleryEmptyTitle => 'Ancora nessuna foto';

  @override
  String get galleryEmptySubtitle =>
      'Aggiungi foto a un ricordo per vederle qui.';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return 'Nessuna foto per $name';
  }

  @override
  String get galleryFilteredEmptySubtitle => 'Prova un altro filtro.';

  @override
  String get galleryClearFilter => 'Rimuovi filtro';

  @override
  String get galleryLoadMoreFailed => 'Impossibile caricare le foto.';

  @override
  String get galleryViewerNotFound => 'Questa foto non è più disponibile.';

  @override
  String get galleryViewerInfo => 'Informazioni foto';

  @override
  String get galleryViewerMemory => 'Ricordo';

  @override
  String get galleryViewerExternalMapsMessage =>
      'Apre le coordinate salvate in un’altra app di mappe, fuori da Travel Archive.';

  @override
  String get galleryViewerShowOnMap => 'Mostra sulla mappa';

  @override
  String get galleryViewerMapAction => 'Apri nelle mappe';

  @override
  String get galleryViewerMapFailed => 'Impossibile aprire le mappe.';

  @override
  String get externalMapsDialogTitle => 'Aprire un’app di mappe esterna?';

  @override
  String get offlineMapNotice =>
      'Stai visualizzando una mappa scaricata. Gli aggiornamenti online non vengono mostrati.';

  @override
  String get travelBookPreviewTitle => 'Libro di viaggio';

  @override
  String get travelBookEmptyTitle => 'Nessuna pagina nel libro';

  @override
  String get travelBookEmptySubtitle =>
      'Aggiungi almeno un ricordo per trasformare questo viaggio in un libro.';

  @override
  String get travelBookSummaryTitle => 'Riepilogo viaggio';

  @override
  String get travelBookMemories => 'Ricordi';

  @override
  String get travelBookPhotos => 'Foto';

  @override
  String get travelBookPlaces => 'Luoghi';

  @override
  String get travelBookCountries => 'Paesi';

  @override
  String get travelBookSavePdf => 'Salva PDF';

  @override
  String get travelBookSharePdf => 'Condividi PDF';

  @override
  String get travelBookSavingPdf => 'Preparazione del PDF…';

  @override
  String get travelBookPdfSaved => 'PDF salvato.';

  @override
  String get travelBookPdfFailed => 'Impossibile esportare il PDF.';

  @override
  String get travelBookLoading => 'Creazione del libro…';

  @override
  String get travelBookBackCover => 'Creato con Travel Archive';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return 'Pagina $current di $total';
  }

  @override
  String get travelBookCreateTitle => 'Crea libro di viaggio';

  @override
  String get travelBookCreateFailed =>
      'Impossibile creare il libro di viaggio.';

  @override
  String get travelBookJourneyMapTitle => 'Mappa del viaggio';

  @override
  String get travelBookUnavailableTitle => 'Libro di viaggio non disponibile';

  @override
  String get travelBookUnavailableSubtitle =>
      'Impossibile caricare questo viaggio per creare il libro.';

  @override
  String get travelBookNoTripMemoriesTitle => 'Nessun ricordo nel viaggio';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      'Aggiungi almeno un ricordo a questo viaggio prima di creare un libro.';

  @override
  String get travelBookBackToTrip => 'Torna al viaggio';

  @override
  String get travelBookWizardChooseMemoriesTitle => 'Scegli i ricordi';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      'Usa tutti i ricordi o scegli quali includere nel libro.';

  @override
  String get travelBookWizardChooseThemeTitle => 'Scegli tema';

  @override
  String get travelBookWizardChooseThemeSubtitle =>
      'Scegli lo stile visivo del libro.';

  @override
  String get travelBookWizardPickCoverTitle => 'Scegli copertina';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      'Scegli una foto di copertina o lascia che Travel Archive ne scelga una.';

  @override
  String get travelBookWizardAddSubtitleTitle => 'Aggiungi sottotitolo';

  @override
  String get travelBookWizardAddSubtitleSubtitle =>
      'Aggiungi un breve sottotitolo facoltativo alla copertina.';

  @override
  String get travelBookWizardMapPagesTitle => 'Pagine mappa';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      'Decidi se inserire automaticamente mappe dell’itinerario.';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return '$memories ricordi selezionati · $photos foto disponibili';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle =>
      'Usa tutti i ricordi del viaggio';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      'Disattiva questa opzione per scegliere singoli ricordi.';

  @override
  String get travelBookWizardAllIncludedTitle => 'È incluso tutto il viaggio';

  @override
  String get travelBookWizardAllIncludedSubtitle =>
      'Puoi modificare la selezione prima di creare il libro.';

  @override
  String get travelBookWizardNoPhotosTitle =>
      'Nessuna foto in questa selezione';

  @override
  String get travelBookWizardNoPhotosSubtitle =>
      'Puoi creare il libro ora e scegliere una copertina più tardi.';

  @override
  String get travelBookWizardCoverSubtitleLabel => 'Sottotitolo copertina';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      'Facoltativo. Aggiungi una breve frase sul tono, la stagione o il contesto.';

  @override
  String get travelBookWizardCoverSubtitleHint =>
      'Esempio: Una settimana tranquilla sul mare';

  @override
  String get travelBookWizardNoSubtitle => 'Nessun sottotitolo';

  @override
  String get travelBookWizardInsertMapPagesTitle =>
      'Inserisci mappe intelligenti';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      'Aggiungi mappe del percorso quando il viaggio copre una distanza sufficiente.';

  @override
  String get travelBookWizardGenerationSummaryTitle => 'Riepilogo creazione';

  @override
  String get travelBookWizardCoverAutoNoPhoto =>
      'Automatica (nessuna foto selezionata)';

  @override
  String get travelBookWizardCoverAuto => 'Automatica';

  @override
  String get travelBookWizardCoverCustomPhoto => 'Foto personalizzata';

  @override
  String get travelBookWizardMapsEnabled => 'Attive';

  @override
  String get travelBookWizardMapsDisabled => 'Disattivate';

  @override
  String get travelBookDatesUnavailable => 'Date non disponibili';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return 'Passaggio $current di $total';
  }

  @override
  String get travelBookWizardBack => 'Indietro';

  @override
  String get travelBookWizardNext => 'Avanti';

  @override
  String get travelBookWizardCreateBook => 'Crea libro';

  @override
  String get travelBookThemeMinimalName => 'Minimalista';

  @override
  String get travelBookThemeMinimalDescription =>
      'Pulito, moderno ed essenziale. Ideale per libri incentrati sulle foto.';

  @override
  String get travelBookThemeVintageName => 'Vintage';

  @override
  String get travelBookThemeVintageDescription =>
      'Più caldo e d’archivio, con cornici morbide e un effetto carta.';

  @override
  String get travelBookThemeModernMagazineName => 'Rivista moderna';

  @override
  String get travelBookThemeModernMagazineDescription =>
      'Più netto, editoriale e contrastato, per impaginazioni decise.';

  @override
  String get travelBookAutomaticCoverTitle => 'Copertina automatica';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      'Usa la copertina del viaggio o lascia che Travel Archive scelga una foto.';

  @override
  String get travelBookSelectedMemoryPhoto => 'Foto del ricordo selezionata';

  @override
  String travelBookPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto',
      one: '1 foto',
    );
    return '$_temp0';
  }

  @override
  String travelBookMemoriesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricordi selezionati',
      one: '1 ricordo selezionato',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => 'Modifica libro di viaggio';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Libro di viaggio rigenerato con $count avvisi.',
      one: 'Libro di viaggio rigenerato con 1 avviso.',
      zero: 'Libro di viaggio rigenerato.',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed =>
      'Impossibile rigenerare il libro di viaggio.';

  @override
  String get travelBookReorderFailed => 'Impossibile riordinare le pagine.';

  @override
  String get travelBookManualMemoryPageAdded => 'Pagina ricordo aggiunta.';

  @override
  String get travelBookManualMapPageAdded => 'Pagina mappa aggiunta.';

  @override
  String get travelBookManualQuotePageAdded => 'Pagina di testo aggiunta.';

  @override
  String get travelBookAddPageFailed => 'Impossibile aggiungere la pagina.';

  @override
  String get travelBookAddQuotePageDialogTitle => 'Aggiungi pagina di testo';

  @override
  String get travelBookAddQuotePageDialogHint => 'Scrivi il tuo testo';

  @override
  String get travelBookAddQuotePlaceholder => 'Scrivi il tuo testo.';

  @override
  String get travelBookProjectNotFoundTitle => 'Libro di viaggio non trovato';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      'Questo progetto potrebbe essere stato rimosso o non aver completato la creazione.';

  @override
  String get travelBookBackToTrips => 'Torna ai viaggi';

  @override
  String get travelBookPagesTitle => 'Pagine';

  @override
  String get travelBookSavingOrder => 'Salvataggio dell’ordine…';

  @override
  String get travelBookNoPagesGenerated => 'Ancora nessuna pagina.';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pagine',
      one: '1 pagina',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => 'Mappe attive';

  @override
  String get travelBookMapsOff => 'Mappe disattivate';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories ricordi selezionati',
      one: '1 ricordo selezionato',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos foto pronte',
      one: '1 foto pronta',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories =>
      'Caricamento dei ricordi e delle foto selezionati…';

  @override
  String get travelBookSourceMemoriesLoadFailed =>
      'Impossibile caricare i ricordi selezionati.';

  @override
  String get travelBookRegenerateAll => 'Rigenera tutto';

  @override
  String get travelBookAddPageTitle => 'Aggiungi pagina';

  @override
  String get travelBookAddPageButton => 'Aggiungi';

  @override
  String get travelBookExportPdf => 'Esporta in PDF';

  @override
  String get travelBookInspect => 'Ispeziona';

  @override
  String get travelBookManualTag => 'Personalizzata';

  @override
  String get travelBookAddMemoryPageTitle => 'Pagina ricordo';

  @override
  String get travelBookAddMemoryPageSubtitle =>
      'Crea una pagina da uno dei ricordi selezionati.';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle =>
      'I ricordi selezionati non hanno foto per una pagina ricordo.';

  @override
  String get travelBookAddMapPageTitle => 'Pagina mappa';

  @override
  String get travelBookAddMapPageSubtitle =>
      'Aggiungi una panoramica del percorso basata sui ricordi selezionati.';

  @override
  String get travelBookAddMapPageDisabledSubtitle =>
      'Non sono disponibili coordinate per creare una pagina mappa.';

  @override
  String get travelBookAddQuotePageTitle => 'Pagina di testo';

  @override
  String get travelBookAddQuotePageSubtitle =>
      'Aggiungi testo libero tra i capitoli dei ricordi.';

  @override
  String get travelBookChooseMemory => 'Scegli ricordo';

  @override
  String get travelBookChoosePhoto => 'Scegli foto';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return 'Spazio foto $slot';
  }

  @override
  String get travelBookTapChoosePhoto => 'Tocca per scegliere una foto';

  @override
  String get travelBookUserSelectedPhoto => 'Foto scelta da te';

  @override
  String get travelBookGeneratedPhoto => 'Foto scelta automaticamente';

  @override
  String get travelBookReset => 'Reimposta';

  @override
  String get travelBookPageInspectorTitle => 'Dettagli pagina';

  @override
  String get travelBookTemplateSectionTitle => 'Modello';

  @override
  String get travelBookPhotosSectionTitle => 'Foto';

  @override
  String get travelBookTextSectionTitle => 'Testo';

  @override
  String get travelBookRemovePage => 'Rimuovi pagina';

  @override
  String get travelBookSaveChangesFailed =>
      'Impossibile salvare le modifiche alla pagina.';

  @override
  String travelBookEditFieldTitle(Object field) {
    return 'Modifica $field';
  }

  @override
  String get travelBookRemovePageTitle => 'Rimuovere la pagina?';

  @override
  String get travelBookRemovePageSubtitle =>
      'Questa pagina verrà rimossa dal libro. Potrai aggiungerne un’altra in seguito.';

  @override
  String get travelBookTemplateCoverHero => 'Copertina con foto grande';

  @override
  String get travelBookTemplateSummary => 'Riepilogo';

  @override
  String get travelBookTemplateFullBleed => 'A piena pagina';

  @override
  String get travelBookTemplateHeroCaption => 'Foto grande con didascalia';

  @override
  String get travelBookTemplateDuo => 'Doppia';

  @override
  String get travelBookTemplateQuad => 'Griglia 4';

  @override
  String get travelBookTemplateMap => 'Mappa';

  @override
  String get travelBookTemplateQuote => 'Testo';

  @override
  String get travelBookTemplateBack => 'Retro';

  @override
  String get travelBookFieldTitle => 'Titolo';

  @override
  String get travelBookFieldSubtitle => 'Sottotitolo';

  @override
  String get travelBookFieldDate => 'Data';

  @override
  String get travelBookFieldNote => 'Nota';

  @override
  String get travelBookFieldQuote => 'Testo';

  @override
  String get travelBookFieldLocation => 'Luogo';

  @override
  String get travelBookFieldBranding => 'Marchio';

  @override
  String get travelBookStatusDraft => 'Bozza';

  @override
  String get travelBookStatusGenerating => 'Generazione in corso';

  @override
  String get travelBookStatusReady => 'Pronto';

  @override
  String get travelBookStatusExporting => 'Esportazione in corso';

  @override
  String get travelBookStatusFailed => 'Non riuscito';

  @override
  String get travelBookPageKindCover => 'Copertina';

  @override
  String get travelBookPageKindSummary => 'Riepilogo';

  @override
  String get travelBookPageKindMemory => 'Ricordo';

  @override
  String get travelBookPageKindMap => 'Mappa';

  @override
  String get travelBookPageKindQuote => 'Testo';

  @override
  String get travelBookPageKindBack => 'Retro';

  @override
  String get travelBookExportSaveSubtitle => 'Salva una copia sul dispositivo.';

  @override
  String get travelBookExportShareSubtitle =>
      'Invia il libro di viaggio finito con un’altra app.';

  @override
  String get permissionLocationTitle => 'Accesso alla posizione';

  @override
  String get permissionLocationWhy => 'Perché serve la tua posizione:';

  @override
  String get permissionLocationNearby => 'Mostra i luoghi nelle vicinanze';

  @override
  String get permissionLocationAccurateMemories =>
      'Salvare i ricordi con una posizione precisa';

  @override
  String get permissionLocationFasterMemories =>
      'Aiutarti a creare ricordi più velocemente';

  @override
  String get permissionLocationPrivacy =>
      'La posizione viene usata su questo dispositivo per mostrare i luoghi nelle vicinanze.';

  @override
  String get permissionNotNow => 'Non ora';

  @override
  String get permissionPhotoTitle => 'Accesso alle foto';

  @override
  String get permissionPhotoWhy => 'Perché serve l’accesso alle foto:';

  @override
  String get permissionPhotoImportPast =>
      'Importare le foto di viaggio che scegli';

  @override
  String get permissionPhotoAddToMemories => 'Aggiungere foto ai tuoi ricordi';

  @override
  String get permissionPhotoBackupRestore =>
      'Includi le foto nel backup e nel ripristino';

  @override
  String get permissionPhotoPrivacy =>
      'Le foto restano su questo dispositivo, a meno che tu non scelga di salvarle o condividerle.';

  @override
  String get countrySurfaceRegions => 'Regioni';

  @override
  String get countrySurfaceDestinations => 'Destinazioni';

  @override
  String get travelMapGettingLocation => 'Recupero della posizione…';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      'Sei fuori dall’area di questa destinazione. Tocca e tieni premuta la mappa per aggiungere un luogo.';

  @override
  String travelMapNewPlacesFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Nuovi luoghi trovati: $count',
      one: 'Nuovo luogo trovato: $count',
    );
    return '$_temp0';
  }

  @override
  String get travelMapPoiAlreadySaved => 'Già salvato';

  @override
  String get commonUndo => 'Annulla';

  @override
  String get commonRedo => 'Ripeti';

  @override
  String get commonClose => 'Chiudi';

  @override
  String get a11yPreviousPhoto => 'Foto precedente';

  @override
  String get a11yNextPhoto => 'Foto successiva';

  @override
  String get a11yZoomIn => 'Aumenta zoom';

  @override
  String get a11yZoomOut => 'Riduci zoom';

  @override
  String get a11yResetZoom => 'Reimposta zoom';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current di $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return 'Zoom $percent%';
  }

  @override
  String get a11yBrowseCountries => 'Sfoglia paesi';

  @override
  String get a11yBrowseList => 'Sfoglia elenco';

  @override
  String get a11yShowOnMap => 'Mostra sulla mappa';

  @override
  String get a11yOpenCountry => 'Apri paese';

  @override
  String get a11yMapView => 'Vista mappa';

  @override
  String get a11yMapViewHint => 'Sfoglia i luoghi in un elenco.';

  @override
  String get a11yExpandList => 'Espandi elenco';

  @override
  String get a11yCollapseList => 'Riduci elenco';

  @override
  String get a11yMoveUp => 'Sposta su';

  @override
  String get a11yMoveDown => 'Sposta giù';

  @override
  String get a11ySelected => 'Selezionato';

  @override
  String get a11yCountryListTitle => 'Paesi';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count paesi',
      one: '1 paese',
      zero: 'Nessun paese',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => 'Esplora il tuo mondo';

  @override
  String get atlasTopSubtitle => 'I tuoi ricordi prendono vita sulla mappa.';

  @override
  String get atlasSearchTooltip => 'Cerca';

  @override
  String get atlasTuneTooltip => 'Cambia vista';

  @override
  String get atlasModeDay => 'Modalità giorno';

  @override
  String get atlasModeNight => 'Modalità notte';

  @override
  String get atlasCountryCta => 'Esplora';

  @override
  String get geographicInfoCta => 'Vedi guida';

  @override
  String get geographicInfoCountryTitle => 'Guida del paese';

  @override
  String get geographicInfoGuideTitle => 'Guida';

  @override
  String get geographicInfoDestinationTitle => 'Guida';

  @override
  String get geographicInfoCountryLabel => 'Paese';

  @override
  String get geographicInfoDestinationLabel => 'Destinazione';

  @override
  String geographicInfoNamedGuide(String name) {
    return 'Guida di $name';
  }

  @override
  String get geographicInfoVisitedPlaces => 'Luoghi visitati';

  @override
  String get geographicInfoVisitedDestinations => 'Destinazioni visitate';

  @override
  String get geographicInfoExploreMap => 'Esplora sulla mappa';

  @override
  String get atlasCountryLoading => 'Caricamento del tuo archivio…';

  @override
  String get atlasCountryCopyWithMemories =>
      'Una destinazione piena di ricordi.';

  @override
  String get atlasCountryCopyPlanned =>
      'Una nuova destinazione nei tuoi programmi.';

  @override
  String get atlasCountryCopyWishlist =>
      'Uno dei luoghi che vuoi vedere un giorno.';

  @override
  String get atlasCountryCopyEmpty =>
      'I ricordi di questo paese compariranno qui.';

  @override
  String get atlasCountryMetricMemories => 'Ricordi';

  @override
  String get atlasCountryMetricDestinations => 'Destinazioni';

  @override
  String get atlasCountryMetricPlaces => 'Luoghi';

  @override
  String get memoryDeleteWarning =>
      'Questo ricordo resterà nel Cestino per 30 giorni. Potrai ripristinarlo durante questo periodo.';

  @override
  String get memoryMoveToTrashTitle => 'Spostare questo ricordo nel Cestino?';

  @override
  String get memoryMovedToTrash => 'Ricordo spostato nel Cestino.';

  @override
  String get memoryRestoreFailed => 'Impossibile ripristinare il ricordo.';

  @override
  String get memoryPhotoRemoved => 'Foto rimossa dal ricordo.';

  @override
  String get memoryPhotoRestoreFailed => 'Impossibile ripristinare la foto.';

  @override
  String get memoryDestinationLinkRemoved =>
      'Il collegamento al luogo è stato rimosso. La destinazione viene mantenuta.';

  @override
  String get memoryPlaceLinkRestoreFailed =>
      'Impossibile ripristinare il collegamento al luogo.';

  @override
  String get memoryRemovedFromTrip => 'Ricordo rimosso dal viaggio.';

  @override
  String get memoryTripLinkRestoreFailed =>
      'Impossibile ripristinare il collegamento al viaggio.';

  @override
  String get memoryTripRequired =>
      'Crea un altro viaggio prima di spostare questo ricordo.';

  @override
  String get memoryMoveToTripTitle => 'Sposta ricordo nel viaggio';

  @override
  String get memoryMoveToTripSubtitle =>
      'Il precedente collegamento al viaggio può essere annullato.';

  @override
  String get memoryTripMoved => 'Ricordo spostato nel viaggio.';

  @override
  String get memoryTripAssignmentRestoreFailed =>
      'Impossibile ripristinare l’assegnazione al viaggio.';

  @override
  String get memoryDeleteFailed =>
      'Impossibile spostare il ricordo nel Cestino.';

  @override
  String get memoryPhotoRemoveFailed => 'Impossibile rimuovere la foto.';

  @override
  String get memoryPlaceLinkRemoveFailed =>
      'Impossibile rimuovere il collegamento al luogo.';

  @override
  String get memoryTripLinkRemoveFailed =>
      'Impossibile rimuovere il collegamento al viaggio.';

  @override
  String get memoryMoveToTripFailed => 'Impossibile spostare il ricordo.';

  @override
  String get memoryRemoveFromTrip => 'Rimuovi dal viaggio';

  @override
  String get memoryMoveToAnotherTrip => 'Sposta in un altro viaggio';

  @override
  String get travelBookPageRemoved => 'Pagina rimossa.';

  @override
  String get travelBookMovedToTrash => 'Libro di viaggio spostato nel Cestino.';

  @override
  String get travelBookRestoreFailed =>
      'Impossibile ripristinare il libro di viaggio.';

  @override
  String get travelBookPreparingPdf => 'Preparazione del PDF…';

  @override
  String exportPdfProgress(Object percent) {
    return 'Esportazione PDF… $percent%';
  }

  @override
  String get travelBookDeleteTitle =>
      'Spostare il libro di viaggio nel Cestino?';

  @override
  String get travelBookDeleteWarning =>
      'Il libro, le pagine e i contenuti collegati possono essere ripristinati per 30 giorni. Il viaggio di origine e i ricordi non cambiano.';

  @override
  String get travelBookDeleteFailed =>
      'Impossibile spostare il libro di viaggio nel Cestino.';

  @override
  String get backupMemories => 'Ricordi';

  @override
  String backupMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricordi',
      one: '$count ricordo',
    );
    return '$_temp0';
  }

  @override
  String backupTravelBookCount(int count) {
    return '$count libri di viaggio';
  }

  @override
  String get backupInProgress => 'Backup in corso…';

  @override
  String get backupPasswordTitle => 'Backup cifrato';

  @override
  String get backupPasswordWarning =>
      'Un backup di cui si dimentica la password non può essere ripristinato.';

  @override
  String get backupPasswordRestoreInstruction =>
      'Inserisci la password per ripristinare questo backup.';

  @override
  String get backupErrorPassword => 'La password non corrisponde al backup.';

  @override
  String get backupErrorUnsupported =>
      'Questa versione del backup non è supportata.';

  @override
  String get backupErrorMissing =>
      'Impossibile trovare il file di backup selezionato.';

  @override
  String get backupErrorStorage =>
      'Spazio libero insufficiente per completare questa operazione.';

  @override
  String get backupErrorCorrupted =>
      'Questo backup è danneggiato o incompleto.';

  @override
  String get backupErrorGeneric =>
      'Impossibile aprire questo backup in sicurezza. Prova un’altra copia.';

  @override
  String get backupErrorCreateGeneric =>
      'Impossibile creare il backup. Riprova.';

  @override
  String get backupErrorBusy =>
      'È in corso un’altra operazione sui dati. Riprova tra poco.';

  @override
  String get backupErrorFileAccess =>
      'Impossibile leggere o scrivere il file di backup. Controlla l’accesso ai file e lo spazio disponibile.';

  @override
  String get backupPasswordLabel => 'Password';

  @override
  String get backupConfirmPasswordLabel => 'Conferma password';

  @override
  String get backupPasswordMismatch => 'Le password non corrispondono.';

  @override
  String get backupContinue => 'Continua';

  @override
  String get a11yRevealEntry => 'Mostra password';

  @override
  String get a11yConcealEntry => 'Nascondi password';

  @override
  String get backupProgressPreparing => 'Preparazione del backup…';

  @override
  String get backupProgressAddingDatabase => 'Aggiunta del database…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return 'Aggiunta foto $current di $total…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return 'Aggiunta miniature $current di $total…';
  }

  @override
  String get backupProgressAddingMetadata => 'Aggiunta metadati…';

  @override
  String get backupProgressCreatingArchive =>
      'Creazione dell’archivio di backup…';

  @override
  String get backupProgressComplete => 'Backup completato.';

  @override
  String get backupProgressDerivingKey =>
      'Creazione della chiave di cifratura…';

  @override
  String get backupProgressEncrypting => 'Cifratura del backup…';

  @override
  String get backupProgressEncrypted => 'Backup cifrato completato.';

  @override
  String get backupProgressReading => 'Lettura del backup…';

  @override
  String get backupProgressRestoringDatabase => 'Ripristino del database…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return 'Ripristino foto $current di $total…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return 'Ripristino miniature $current di $total…';
  }

  @override
  String get backupProgressFinalizing => 'Finalizzazione del ripristino…';

  @override
  String get backupProgressRestoreComplete => 'Ripristino completato.';

  @override
  String get backupProgressDecrypting => 'Decifratura del backup…';

  @override
  String get backupProgressVerified => 'Backup cifrato verificato.';

  @override
  String get travelMapSearchNewPlaces => 'Cerca nuovi luoghi';

  @override
  String get travelMapSwitchTo2d => 'Passa alla vista 2D';

  @override
  String get travelMapSwitchTo3d => 'Passa alla vista 3D';

  @override
  String get travelMapResetNorth => 'Riorienta a nord';

  @override
  String get travelMapFocusMyLocation => 'Vai alla mia posizione';

  @override
  String get travelMapPlacePinHint =>
      'Sposta la mappa per posizionare il segnaposto.';

  @override
  String get travelMapChoosePlaceTitle => 'È questo il luogo?';

  @override
  String get travelMapChoosePlaceBody =>
      'Scegli uno dei luoghi mostrati sulla mappa oppure aggiungi un segnaposto.';

  @override
  String get commonSaved => 'Salvato';

  @override
  String get travelMapAtlasDetail => 'Dettagli Atlante';

  @override
  String get backupCreateEncrypted => 'Crea backup protetto da password';

  @override
  String get memoryRemovePhoto => 'Rimuovi foto dal ricordo';

  @override
  String get tripCoverChanged => 'Copertina del viaggio cambiata.';

  @override
  String get tripCoverChangeFailed =>
      'Impossibile cambiare la copertina del viaggio.';

  @override
  String get tripCoverRemoved => 'Copertina del viaggio rimossa.';

  @override
  String get tripCoverRemoveFailed =>
      'Impossibile rimuovere la copertina del viaggio.';

  @override
  String get tripMovedToTrash =>
      'Viaggio spostato nel Cestino. I ricordi restano nell’archivio.';

  @override
  String get tripRestoreFailed => 'Impossibile ripristinare il viaggio.';

  @override
  String get tripDeleteFailed => 'Impossibile spostare il viaggio nel Cestino.';

  @override
  String get tripRemoveCover => 'Rimuovi copertina del viaggio';

  @override
  String poiTrashWarning(Object name) {
    return '$name rimarrà nel Cestino per 30 giorni. I ricordi mantengono il collegamento alla destinazione e nessuna foto viene eliminata.';
  }

  @override
  String get poiMovedToTrash => 'Luogo spostato nel Cestino.';

  @override
  String get poiRestoreFailed => 'Impossibile ripristinare il luogo.';

  @override
  String get poiDeleteFailed => 'Impossibile spostare il luogo nel Cestino.';

  @override
  String get poiVisitsTitle => 'Visite';

  @override
  String get poiVisitsSubtitle =>
      'Correggi una data o rimuovi una visita manuale.';

  @override
  String get poiVisitFromMemory => 'Da un ricordo';

  @override
  String get poiVisitManual => 'Visita manuale';

  @override
  String get poiEditVisitDate => 'Modifica data visita';

  @override
  String get poiRemoveVisit => 'Rimuovi visita';

  @override
  String get poiVisitUpdated => 'Visita aggiornata.';

  @override
  String get poiVisitUpdateFailed => 'Impossibile aggiornare la visita.';

  @override
  String get poiPhotoUnavailable => 'Foto non disponibile';

  @override
  String get memoryRemoveSpecificPlace => 'Rimuovi luogo';

  @override
  String get restoreRecoveryBlockedMessage =>
      'Il ripristino richiede attenzione. I tuoi dati sono al sicuro. Riprova prima di aprire l’app.';

  @override
  String get appearanceTitle => 'Aspetto';

  @override
  String get appearanceSubtitle => 'Scegli l’aspetto di Travel Archive.';

  @override
  String get themeSystemDefault => 'Predefinito di sistema';

  @override
  String get themeLight => 'Chiaro';

  @override
  String get themeDark => 'Scuro';

  @override
  String get offlineDestinationDownload => 'Scarica per l’uso offline';

  @override
  String get offlineDestinationZoom => 'Fino allo zoom 13';

  @override
  String offlineDestinationTiles(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count riquadri mappa',
      one: '$count riquadro mappa',
    );
    return '$_temp0';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return 'Circa $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      'I dati della mappa già in cache verranno riutilizzati. Il consumo effettivo di rete può essere inferiore alla dimensione totale della mappa.';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return 'Download della mappa offline di $destination';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return 'Scarica $destination per l’uso offline';
  }

  @override
  String get offlineMapFixedZoom =>
      'Include i dettagli della destinazione e dei dintorni';

  @override
  String offlineMapTileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count riquadri mappa',
      one: '$count riquadro mappa',
    );
    return '$_temp0';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return 'Circa $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown =>
      'Impossibile leggere lo spazio disponibile';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return 'Spazio disponibile: $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      'Questa destinazione copre un’area estesa. Conferma prima del download.';

  @override
  String get offlineMapCacheReuse =>
      'I dati della mappa già in cache verranno riutilizzati. Il consumo effettivo di rete può essere inferiore alla dimensione totale della mappa.';

  @override
  String offlineMapNetworkState(String network) {
    return 'Rete: $network';
  }

  @override
  String get offlineMapAllowMobileData =>
      'Consenti dati mobili per questo download';

  @override
  String get offlineMapWifiDefault =>
      'Per impostazione predefinita si usa solo il Wi‑Fi.';

  @override
  String get offlineMapNetworkWifi => 'Wi‑Fi';

  @override
  String get offlineMapNetworkMobile => 'Dati mobili';

  @override
  String get offlineMapNetworkOffline => 'Nessuna connessione';

  @override
  String get offlineMapNetworkUnknown => 'Stato della rete non disponibile';

  @override
  String offlineMapProgress(int completed, int required) {
    return 'Scaricati $completed di $required';
  }

  @override
  String get offlineMapCancel => 'Annulla download';

  @override
  String get offlineMapDownloadAction => 'Scarica per l’uso offline';

  @override
  String get offlineMapErrorInvalidBounds =>
      'Questa destinazione non è disponibile offline.';

  @override
  String get offlineMapErrorRegionTooLarge =>
      'Questa destinazione non può essere salvata interamente offline.';

  @override
  String get offlineMapErrorTileLimit =>
      'Questo download supera il limite di sicurezza per le mappe offline.';

  @override
  String get offlineMapErrorStorage =>
      'Spazio disponibile insufficiente per questo download.';

  @override
  String get offlineMapErrorWifi =>
      'Connettiti al Wi‑Fi oppure consenti i dati mobili per scaricare questa mappa.';

  @override
  String get offlineMapErrorNetwork =>
      'Serve una connessione di rete per scaricare questa mappa.';

  @override
  String get offlineMapErrorProviderDisabled =>
      'I download delle mappe sono temporaneamente non disponibili. Riprova più tardi.';

  @override
  String get offlineMapErrorProviderUnavailable =>
      'Il servizio di download delle mappe non è disponibile. Riprova più tardi.';

  @override
  String get offlineMapErrorRepair => 'Ripara questa mappa prima di usarla.';

  @override
  String get offlineMapErrorPartial =>
      'È pronto un solo tema della mappa. Ripara il download per completare l’altro.';

  @override
  String get offlineMapErrorDelete =>
      'Impossibile eliminare la mappa scaricata. Riprova.';

  @override
  String get offlineMapErrorDownload =>
      'Impossibile scaricare la mappa. Riprova.';

  @override
  String get offlineMapSettingsTitle => 'Mappe offline';

  @override
  String get offlineMapSettingsEmpty =>
      'Nessuna destinazione ancora scaricata.';

  @override
  String get offlineMapPause => 'Pausa';

  @override
  String get offlineMapResume => 'Riprendi';

  @override
  String get offlineMapRepair => 'Ripara';

  @override
  String get offlineMapStateDownloaded => 'Scaricata';

  @override
  String get offlineMapStateDownloading => 'Download in corso';

  @override
  String get offlineMapStatePaused => 'In pausa';

  @override
  String get offlineMapStateNeedsRepair => 'Da riparare';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return 'Chiaro: $light · Scuro: $dark';
  }

  @override
  String get offlineMapThemeReady => 'pronto';

  @override
  String get offlineMapThemeMissing => 'da riparare';

  @override
  String offlineMapLastValidated(String date) {
    return 'Ultimo controllo: $date';
  }

  @override
  String get offlineMapOutsideCoverage =>
      'Sei fuori dall’area della mappa scaricata.';

  @override
  String get offlineMapReturnToCoverage => 'Torna all’area scaricata';

  @override
  String get offlineMapChooseDestinationAction =>
      'Scegli una destinazione da scaricare';

  @override
  String get offlineMapChooseDestinationTitle => 'Scegli una destinazione';

  @override
  String get offlineMapChooseDestinationSubtitle =>
      'Scegli un Paese o cerca una destinazione.';

  @override
  String get offlineMapSearchDestinationHint => 'Cerca destinazioni o Paesi';

  @override
  String get offlineMapNoDestinationsFound => 'Nessuna destinazione trovata.';

  @override
  String get onThisDayRemindersTitle => 'Promemoria “In questo giorno”';

  @override
  String get onThisDayRemindersOff => 'I promemoria sono disattivati.';

  @override
  String get onThisDayRemindersActive =>
      'I promemoria sono programmati su questo dispositivo.';

  @override
  String get notificationModeOff => 'Disattivate';

  @override
  String get notificationModeHighlights => 'In evidenza';

  @override
  String get notificationModeEveryMatchingDay => 'Ogni giorno corrispondente';

  @override
  String get notificationShowDetails =>
      'Mostra l’etichetta “In questo giorno” nelle notifiche';

  @override
  String get notificationPrivacyDescription =>
      'Ricordi, luoghi, note, foto e dettagli sulla posizione non vengono mai mostrati nella schermata di blocco.';

  @override
  String get notificationReminderTime => 'Ora del promemoria';

  @override
  String get notificationPermissionDenied =>
      'Attiva le notifiche nelle Impostazioni per usare i promemoria.';

  @override
  String get notificationChannelName => 'Promemoria Travel Archive';

  @override
  String get notificationChannelDescription =>
      'Promemoria privati dei ricordi su questo dispositivo';

  @override
  String get offlineMapThemeChoiceTitle => 'Tema della mappa da scaricare';

  @override
  String get offlineMapThemeChoiceLight => 'Chiaro';

  @override
  String get offlineMapThemeChoiceDark => 'Scuro';

  @override
  String get offlineMapThemeChoiceBoth => 'Chiaro e scuro';

  @override
  String get offlineMapThemeNotSelected => 'non selezionato';

  @override
  String get offlineMapDownloadsTitle => 'Mappe scaricate';

  @override
  String get offlineMapDownloadsSubtitle =>
      'Mappe delle destinazioni salvate su questo dispositivo';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinazioni scaricate',
      one: '1 destinazione scaricata',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => 'Cestino';

  @override
  String get trashEmptyBody =>
      'I contenuti eliminati restano qui per 30 giorni prima di essere rimossi definitivamente.';

  @override
  String get trashRestore => 'Ripristina';

  @override
  String get trashDeletePermanently => 'Elimina definitivamente';

  @override
  String get trashEmpty => 'Svuota Cestino';

  @override
  String get trashPermanentDeleteMessage =>
      'Questa azione non può essere annullata.';

  @override
  String get trashRestored => 'Contenuto ripristinato.';

  @override
  String get trashDeleted => 'Cestino svuotato.';

  @override
  String get trashItemDeleted => 'Contenuto eliminato definitivamente.';

  @override
  String get trashDeleteBlocked =>
      'Non è stato eliminato nulla perché non è stato possibile verificare il contenuto in sicurezza.';

  @override
  String get trashDeleteRecovery =>
      'Il contenuto non può ancora essere eliminato definitivamente.';

  @override
  String get trashEmptyPartial =>
      'Alcuni contenuti sono stati eliminati definitivamente.';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selezionati',
      one: '1 selezionato',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => 'Deseleziona tutto';

  @override
  String get trashSelectAll => 'Seleziona tutto';

  @override
  String get trashSelect => 'Seleziona';

  @override
  String get trashMoreOptions => 'Altre opzioni';

  @override
  String trashRestorePartial(int restored, int failed) {
    return 'Ripristinati: $restored · Non ripristinati: $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi ripristinati',
      one: '1 elemento ripristinato',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminare definitivamente $count elementi?',
      one: 'Eliminare definitivamente 1 elemento?',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage =>
      'Questi elementi verranno rimossi dal dispositivo e non potranno essere recuperati.';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminare definitivamente $count elementi dal Cestino?',
      one: 'Eliminare definitivamente 1 elemento dal Cestino?',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      'Tutto ciò che è nel Cestino verrà rimosso definitivamente dal dispositivo. Non potrai annullare l’operazione.';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi eliminati definitivamente',
      one: '1 elemento eliminato definitivamente',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '$deleted elementi eliminati',
      one: '1 elemento eliminato',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining ancora nel Cestino',
      one: '1 ancora nel Cestino',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count elementi nel Cestino',
      one: '1 elemento nel Cestino',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary =>
      'Gli elementi vengono eliminati definitivamente dopo 30 giorni. Fino ad allora puoi ripristinarli.';

  @override
  String get trashEmptyTitle => 'Il Cestino è vuoto';

  @override
  String get trashRecoveryRequired => 'Ripristino necessario';

  @override
  String get trashPendingPermanentDeletion =>
      'In attesa di eliminazione definitiva';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count giorni rimasti',
      one: '1 giorno rimasto',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => 'Ricordo';

  @override
  String get trashKindPhoto => 'Foto';

  @override
  String get trashKindTrip => 'Viaggio';

  @override
  String get trashKindPlace => 'Luogo';

  @override
  String get trashKindTravelBook => 'Libro di viaggio';

  @override
  String get trashKindTravelBookPage => 'Pagina del libro di viaggio';

  @override
  String get trashKindUnknown => 'Elemento sconosciuto';

  @override
  String get trashUntitledMemory => 'Ricordo senza titolo';

  @override
  String get trashUntitledPhoto => 'Foto senza titolo';

  @override
  String get trashUntitledTrip => 'Viaggio senza titolo';

  @override
  String get trashUntitledPlace => 'Luogo senza titolo';

  @override
  String get trashUntitledTravelBook => 'Libro di viaggio senza titolo';

  @override
  String get trashUntitledTravelBookPage =>
      'Pagina senza titolo del libro di viaggio';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return 'Eliminare la mappa di $destination?';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      'Il download in corso verrà interrotto e i relativi dati offline saranno rimossi dal dispositivo.';

  @override
  String get offlineMapDeleteMessage =>
      'I dati della mappa offline di questa destinazione verranno rimossi dal dispositivo. Potrai scaricarli di nuovo in seguito.';

  @override
  String get offlineMapDeleteAction => 'Elimina mappa';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get offlineMapStoredOnDevice =>
      'L’area della destinazione selezionata viene salvata solo su questo dispositivo per l’uso offline.';

  @override
  String get travelBookFieldStats => 'Dati del viaggio';

  @override
  String get travelBookFieldChapterTitle => 'Titolo del luogo';

  @override
  String get travelBookFieldChapterDate => 'Data del luogo';

  @override
  String get travelBookFieldChapterStats => 'Dati del luogo';

  @override
  String get travelBookFieldChapterSummary => 'Storia del luogo';

  @override
  String get travelBookFieldAttribution => 'Crediti';

  @override
  String get travelBookFieldBrandName => 'Nome app';

  @override
  String get travelBookFieldBookType => 'Etichetta del libro';

  @override
  String get travelBookStudioSource => 'Racconto';

  @override
  String get travelBookStudioPage => 'Pagina';

  @override
  String get travelBookStudioBook => 'Libro';

  @override
  String get travelBookStudioPreview => 'Anteprima';

  @override
  String get travelBookStudioStoryboard => 'Tutte le pagine';

  @override
  String get travelBookStudioDuplicatePage => 'Duplica pagina';

  @override
  String get travelBookStudioDraftChanged =>
      'Modifiche salvate · aggiorna l’anteprima';

  @override
  String get travelBookStudioPreviewReady =>
      'Modifiche salvate · anteprima aggiornata';

  @override
  String get travelBookStudioEditPage => 'Modifica pagina';

  @override
  String get travelBookStudioPageActions => 'Azioni pagina';

  @override
  String get travelBookStudioNoMemories =>
      'Non sono disponibili ricordi di origine.';

  @override
  String get travelBookStudioIncluded => 'Inclusa';

  @override
  String get travelBookStudioExcluded => 'Esclusa';

  @override
  String get travelBookStudioBookStyle => 'Stile del libro';

  @override
  String get travelBookStudioBookStyleDescription =>
      'Modifica tipografia, spaziatura e trattamento delle foto in tutto il libro.';

  @override
  String get travelBookStudioColorMoodDescription =>
      'Modifica il colore di accento e la palette della copertina senza riordinare le pagine.';

  @override
  String get travelBookStudioArrangeMemoryPages =>
      'Scegli le foto e organizza le pagine';

  @override
  String get travelBookStudioPhotoSelectionHint =>
      'Tocca una foto per includerla nel libro o rimuoverla.';

  @override
  String get travelBookStudioPageDistribution => 'Distribuzione delle pagine';

  @override
  String get travelBookStudioPageDistributionHint =>
      'Scegli una suddivisione, poi tocca una foto per spostarla o riordinarla con precisione.';

  @override
  String get travelBookStudioApplyPagePlan => 'Applica e aggiorna le pagine';

  @override
  String get travelBookStudioMovePhotoHere => 'Sposta qui';

  @override
  String get travelBookStudioSelectedPhotoActions => 'Foto selezionata';

  @override
  String get travelBookStudioEarlier => 'Prima';

  @override
  String get travelBookStudioLater => 'Dopo';

  @override
  String get travelBookStudioPreviousPage => 'Pagina precedente';

  @override
  String get travelBookStudioNextPage => 'Pagina successiva';

  @override
  String get travelBookStudioMoveToNewPage => 'Sposta in una nuova pagina';

  @override
  String get travelBookStudioArrangePhotos => 'Disponi le foto';

  @override
  String get travelBookStudioBookDetails => 'Dettagli del libro';

  @override
  String get travelBookStudioBookDetailsDescription =>
      'Autore, colore della copertina, testo della storia e pagina finale';

  @override
  String get travelBookStudioPageStructure => 'Struttura del libro';

  @override
  String get travelBookStudioDuplicateFailed =>
      'Impossibile duplicare la pagina.';

  @override
  String get travelBookStudioExportCancelled => 'Esportazione PDF annullata';

  @override
  String get travelBookEditorSaved => 'Salvato';

  @override
  String get travelBookEditorUpdating => 'Aggiornamento del libro…';

  @override
  String get travelBookEditorUpdateFailed =>
      'Impossibile aggiornare l’anteprima';

  @override
  String get travelBookEditorLayout => 'Impaginazione';

  @override
  String get travelBookEditorContent => 'Contenuto';

  @override
  String get travelBookEditorAppearance => 'Aspetto';

  @override
  String get travelBookEditorPages => 'Pagine';

  @override
  String get travelBookEditorExport => 'Esporta';

  @override
  String get travelBookEditorCompatibleLayouts =>
      'Impaginazioni per questa pagina';

  @override
  String get travelBookEditorNoAlternateLayouts =>
      'Questa è la disposizione migliore per queste foto.';

  @override
  String get travelBookEditorRecommended => 'Consigliato';

  @override
  String get travelBookEditorApplyLayout => 'Usa impaginazione';

  @override
  String get travelBookEditorPageStyle => 'Stile pagina';

  @override
  String get travelBookEditorAccentColor => 'Colore di accento';

  @override
  String get travelBookEditorBackground => 'Sfondo';

  @override
  String get travelBookEditorCoverPhoto => 'Foto di copertina';

  @override
  String get travelBookEditorBookOrganizerHint =>
      'Sposta insieme i capitoli dei ricordi e singolarmente le altre pagine.';

  @override
  String get travelBookEditorMemoryChapters => 'Capitoli dei ricordi';

  @override
  String get travelBookEditorManualPages => 'Pagine aggiunte';

  @override
  String get travelBookEditorFixedPage => 'Sezione fissa del libro';

  @override
  String get travelBookEditorAddedPage => 'Sezione aggiunta';

  @override
  String get travelBookEditorSelectPhoto => 'Seleziona una foto';

  @override
  String get travelBookEditorEditEnding => 'Modifica finale';

  @override
  String get travelBookEditorRemoveEnding => 'Rimuovi pagina finale';

  @override
  String get travelBookEditorAddEnding => 'Aggiungi pagina finale';

  @override
  String get travelBookEditorEndingPageDescription =>
      'Una riflessione finale che puoi modificare in qualsiasi momento.';

  @override
  String get travelBookEditorMapPagesTitle => 'Mappe del viaggio';

  @override
  String get travelBookEditorMapPagesSubtitle =>
      'Aggiungi mappe panoramiche quando sono disponibili dati sulla posizione.';

  @override
  String get travelBookEditorPhotoHero => 'Usa come foto principale';

  @override
  String get travelBookEditorPhotoExclude => 'Rimuovi dal libro';

  @override
  String get travelBookEditorKeepOneMemory =>
      'Un libro di viaggio deve contenere almeno un ricordo';

  @override
  String get travelBookEditorMemoryRemoved => 'Ricordo rimosso dal libro';

  @override
  String get travelBookEditorRemoveMemoryTitle => 'Rimuovere questo ricordo?';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      'Le sue pagine escono dal libro. Il ricordo e le foto restano nell’archivio.';

  @override
  String get travelBookEditorPageTools => 'Strumenti pagina';

  @override
  String get travelBookEditTitle => 'Titolo';

  @override
  String get travelBookEditDate => 'Data';

  @override
  String get travelBookEditLocation => 'Luogo';

  @override
  String get travelBookEditStory => 'Racconto';

  @override
  String get travelBookEditCover => 'Modifica copertina';

  @override
  String get travelBookCoverSubtitle => 'Sottotitolo';

  @override
  String get travelBookCoverYear => 'Anno';

  @override
  String get travelBookAddTextPageTitle => 'Pagina di testo';

  @override
  String get travelBookAddTextPageSubtitle =>
      'Aggiungi testo libero tra i capitoli dei ricordi.';

  @override
  String get travelBookAddTextPageDialogTitle => 'Nuova pagina di testo';

  @override
  String get travelBookAddTextPageDialogHint => 'Scrivi il testo';

  @override
  String get travelBookAddCoverPageSubtitle =>
      'Ripristina la copertina del libro.';

  @override
  String get travelBookAddSummaryPageSubtitle =>
      'Ripristina la pagina delle statistiche del viaggio.';

  @override
  String get travelBookEditorBookUpdated => 'Libro aggiornato';

  @override
  String get travelBookPreviewZoomIn => 'Ingrandisci';

  @override
  String get travelBookPreviewZoomOut => 'Riduci';

  @override
  String get travelBookMoveEarlier => 'Sposta a sinistra';

  @override
  String get travelBookMoveLater => 'Sposta a destra';

  @override
  String get travelBookMoveToPreviousPage => 'Pagina precedente';

  @override
  String get travelBookMoveToNextPage => 'Pagina successiva';

  @override
  String get travelBookMoveToNewPage => 'Nuova pagina';

  @override
  String get travelBookLibraryContinue => 'Continua';

  @override
  String get travelBookLibraryDuplicate => 'Duplica libro';

  @override
  String get travelBookLibraryLastEdited => 'Ultima modifica';

  @override
  String get travelBookExportPreflightReady =>
      'Pronto per l’esportazione in PDF';

  @override
  String get travelBookExportPreflightStale =>
      'L’anteprima verrà aggiornata prima dell’esportazione';

  @override
  String get travelBookStudioCoverColorSand => 'Sabbia';

  @override
  String get travelBookStudioCoverColorWarmWhite => 'Bianco caldo';

  @override
  String get travelBookStudioCoverColorMist => 'Nebbia';

  @override
  String get travelBookStudioCoverColorSage => 'Salvia';

  @override
  String get travelBookStudioCoverColorStone => 'Pietra';

  @override
  String get travelBookStudioCoverColorMidnight => 'Mezzanotte';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return 'Copia di $title';
  }

  @override
  String get poiCategoryHistoricSite => 'Sito storico';

  @override
  String get poiCategoryArchaeologicalSite => 'Sito archeologico';

  @override
  String get poiCategoryMonument => 'Monumento e memoriale';

  @override
  String get poiCategoryCastle => 'Castello e palazzo';

  @override
  String get poiCategoryHeritageSite => 'Sito del patrimonio';

  @override
  String get poiCategoryMuseum => 'Museo';

  @override
  String get poiCategoryArtsCulture => 'Arte e cultura';

  @override
  String get poiCategoryTheatre => 'Teatro e arti performative';

  @override
  String get poiCategoryReligious => 'Luogo religioso';

  @override
  String get poiCategoryNaturalSite => 'Natura';

  @override
  String get poiCategoryPark => 'Parco e giardino';

  @override
  String get poiCategoryViewpoint => 'Punto panoramico';

  @override
  String get poiCategoryPublicSquare => 'Piazza e spazio pubblico';

  @override
  String get poiCategoryLandmark => 'Luogo simbolo';

  @override
  String get poiCategoryMarket => 'Mercato';

  @override
  String get poiCategoryFood => 'Cibo e bevande';

  @override
  String get poiCategoryActivity => 'Attività e attrazioni';

  @override
  String get poiCategoryOther => 'Altro';

  @override
  String get countryDestinationAndPlaceSearchHint =>
      'Cerca destinazioni o luoghi';

  @override
  String get poiVisitStatusTitle => 'Stato della visita';

  @override
  String get commonContinue => 'Continua';

  @override
  String get commonSearch => 'Cerca';

  @override
  String get commonNoResults => 'Nessun risultato';

  @override
  String get commonClear => 'Cancella';

  @override
  String get commonSelectAll => 'Seleziona tutto';

  @override
  String get memoriesFutureNoteBody =>
      'Ricordi, foto, viaggi, libri di viaggio e statistiche restano insieme in un unico archivio privato.';

  @override
  String get travelBookSourcePickerTitle => 'Crea un libro di viaggio';

  @override
  String get travelBookSourcePickerHeadline => 'Che cosa vuoi raccontare?';

  @override
  String get travelBookSourcePickerSubtitle =>
      'Scegli i ricordi per viaggio, periodo, Paese, destinazione o selezione personale.';

  @override
  String get travelBookSourceTripTitle => 'Da un viaggio';

  @override
  String get travelBookSourceTripSubtitle =>
      'Usa i ricordi già raccolti in un viaggio.';

  @override
  String get travelBookSourceDateRangeTitle => 'Da un intervallo di date';

  @override
  String get travelBookSourceDateRangeSubtitle =>
      'Raccogli tutti i ricordi registrati tra due date.';

  @override
  String get travelBookSourceDestinationTitle =>
      'Da un Paese o una destinazione';

  @override
  String get travelBookSourceDestinationSubtitle =>
      'Crea un libro con i ricordi collegati a un Paese o una destinazione.';

  @override
  String get travelBookSourceMemoriesTitle => 'Dai ricordi selezionati';

  @override
  String get travelBookSourceMemoriesSubtitle =>
      'Scegli ricordi di viaggi, date e luoghi diversi.';

  @override
  String get travelBookSourceChooseTrip => 'Scegli un viaggio';

  @override
  String get travelBookSourceChooseDestination =>
      'Scegli un Paese o una destinazione';

  @override
  String get travelBookSourceChooseMemories => 'Scegli i ricordi';

  @override
  String get travelBookSourceNoTripsTitle => 'Ancora nessun viaggio';

  @override
  String get travelBookSourceNoTripsMessage =>
      'Crea prima un viaggio oppure usa un intervallo di date, un luogo o i ricordi selezionati.';

  @override
  String get travelBookSourceNoMemoriesTitle => 'Nessun ricordo disponibile';

  @override
  String get travelBookSourceNoMemoriesMessage =>
      'Aggiungi almeno un ricordo prima di creare un libro di viaggio.';

  @override
  String get travelBookSourceNoDestinationsTitle =>
      'Nessuna destinazione per ora';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      'I libri basati sui luoghi vengono mostrati quando i ricordi sono collegati a un Paese o una destinazione.';

  @override
  String get travelBookEditorPrimaryToolsTitle => 'Modifica il libro';

  @override
  String get travelBookEditorPrimaryToolsSubtitle =>
      'Inizia dalle azioni che usi più spesso.';

  @override
  String get travelBookEditorEditContent => 'Modifica contenuto';

  @override
  String get travelBookEditorThemeTool => 'Scegli tema';

  @override
  String get shareMapCustomize => 'Personalizza';

  @override
  String get shareMapPresetSection => 'Stile';

  @override
  String get shareMapPresetBalanced => 'Bilanciato';

  @override
  String get shareMapPresetClean => 'Essenziale';

  @override
  String get shareMapPresetStory => 'Racconto';

  @override
  String get backupCloudTitle => 'Salva nel cloud o nei file';

  @override
  String get backupCloudBody =>
      'Travel Archive crea un file .mmbak crittografato. Dal selettore di sistema puoi scegliere Google Drive, iCloud Drive, OneDrive, una cartella del dispositivo o un altro servizio.';

  @override
  String get backupCloudCreateEncrypted => 'Crea backup crittografato';

  @override
  String get backupCreateNewEncrypted => 'Crea un nuovo backup crittografato';

  @override
  String get backupCloudSaveAction => 'Salva nel cloud o nei file';

  @override
  String get backupPlainZipTitle => 'Crea ZIP non crittografato';

  @override
  String get backupPlainZipSubtitle =>
      'Usalo solo per la compatibilità con il vecchio formato di importazione. Chiunque abbia il file può leggerne il contenuto.';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricordi di questo giorno',
      one: '1 ricordo di questo giorno',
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
      other: '$count ricordi selezionati',
      one: '$count ricordo selezionato',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories ricordi',
      one: '1 ricordo',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos foto',
      one: '1 foto',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String travelBookSourceMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricordi',
      one: '$count ricordo',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '$count selezionati';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '$photoCount foto ricordo',
      one: '1 foto ricordo',
    );
    return '$poiName, $_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => 'Apri i ricordi';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return 'Guida di $entityName';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return 'Destinazioni in $entityName';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return 'Luoghi a $entityName';
  }

  @override
  String get commonMoveToTrash => 'Sposta nel Cestino';

  @override
  String get countryDestinationsLoadingSubtitle =>
      'Caricamento delle destinazioni.';

  @override
  String get drilldownEmptyMemorySubtitle =>
      'Aggiungi un ricordo per vederlo qui.';

  @override
  String get drilldownEmptyVisitedSubtitle =>
      'Segna una destinazione come visitata per vederla qui.';

  @override
  String get drilldownEmptyPlannedSubtitle =>
      'Aggiungi una destinazione ai tuoi programmi per vederla qui.';

  @override
  String get drilldownEmptyWishlistSubtitle =>
      'Salva una destinazione nella lista dei desideri per vederla qui.';

  @override
  String get memoryDetailUnavailableSubtitle =>
      'Potrebbe essere stato rimosso o non essere più disponibile.';

  @override
  String get galleryLoadingSubtitle => 'Preparazione delle foto.';

  @override
  String get homeSuggestionImportCta => 'Scegli foto';

  @override
  String get homeSuggestionDraftCta => 'Continua';

  @override
  String get homeSuggestionLastPlaceCta => 'Apri luogo';

  @override
  String get homeSuggestionTravelBookCta => 'Apri libro';

  @override
  String get searchMemoriesLabel => 'Ricordi';

  @override
  String poiStatusWishlistAdded(String name) {
    return '$name è stato aggiunto alla tua lista dei desideri.';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return '$name è stato rimosso dalla tua lista dei desideri.';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return '$name è stato aggiunto ai tuoi piani.';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return '$name è stato rimosso dai tuoi piani.';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ricordi',
      one: '$count ricordo',
    );
    return '$_temp0';
  }

  @override
  String archivePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count foto',
      one: '$count foto',
    );
    return '$_temp0';
  }

  @override
  String archiveTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count viaggi',
      one: '$count viaggio',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count libri',
      one: '$count libro',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => 'Raggio di ricerca';

  @override
  String get welcomeExplore => 'Esplora per ora';

  @override
  String get welcomeRestore => 'Ripristina un backup';

  @override
  String get firstMemoryTitle => 'Il tuo primo ricordo';

  @override
  String get firstMemorySubtitle => 'Un momento. Un luogo per ricordarlo.';

  @override
  String get firstMemoryWhere => 'Dove è successo?';

  @override
  String get firstMemorySaved => 'Il tuo primo ricordo è salvato';

  @override
  String get tourDiscover => 'Esplora';

  @override
  String get tourCollect => 'Raccogli';

  @override
  String get tourRelive => 'Rivivi';

  @override
  String get tourDiscoverTitle => 'Un mondo\nda conoscere.';

  @override
  String get tourDiscoverBody =>
      'Esplora paesi, città e luoghi nell’Atlante. Trova una nuova meta, vicina o dall’altra parte del mondo.';

  @override
  String get tourCollectTitle => 'I tuoi luoghi.\nLe tue storie.';

  @override
  String get tourCollectBody =>
      'Segna dove sei stato e dove vuoi andare. Conserva foto e appunti nella tua mappa personale e nel tuo archivio.';

  @override
  String get tourReliveTitle => 'Da un viaggio\na un ricordo.';

  @override
  String get tourReliveBody =>
      'Riunisci i ricordi in un libro di viaggio. Crea le sue pagine ed esportalo in PDF da conservare o condividere.';

  @override
  String get tourNext => 'Continua';

  @override
  String get tourStart => 'Inizia a esplorare';

  @override
  String get tourSample => 'Anteprima di esempio';

  @override
  String get tourSampleTitle => 'Una mattina in Cappadocia';

  @override
  String get tourSampleNote =>
      'Le mongolfiere si alzarono con il sole. Restammo a guardare.';

  @override
  String get tourBookLabel => 'LIBRO DI VIAGGIO';

  @override
  String get tourReplay => 'Scopri Travel Archive';

  @override
  String get aboutPoweredByFlutter => 'Sviluppato con Flutter';

  @override
  String get importPhotoAccessSettings => 'Impostazioni di accesso alle foto';

  @override
  String get importPhotoAccessDenied =>
      'L’accesso alle foto è disattivato. Puoi modificarlo in Impostazioni oppure tornare all’app e creare un ricordo senza foto.';

  @override
  String get importPhotoAccessRestricted =>
      'L’accesso alle foto è limitato da restrizioni su questo dispositivo. Puoi tornare all’app e creare un ricordo senza foto.';

  @override
  String get importPhotoAccessUnavailable =>
      'Impossibile verificare l’accesso alle foto. Riprova.';
}

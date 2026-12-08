// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class MemoryMapLocalizationsDe extends MemoryMapLocalizations {
  MemoryMapLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get backupFileNameLabel => 'meine_Sicherung';

  @override
  String get travelBookPageBackgroundTitle => 'Hintergrundfarbe';

  @override
  String get travelBookPageBackgroundHelp =>
      'Legt die Hintergrundfarbe aller Buchseiten fest.';

  @override
  String get travelBookTextColorTitle => 'Textfarbe';

  @override
  String get travelBookTextColorHelp =>
      'Kombinationen mit geringem Kontrast zeigen vor dem Speichern eine Warnung.';

  @override
  String get travelBookCustomColorLabel => 'Eigene Farbe';

  @override
  String get travelBookTextContrastBlocked =>
      'Diese Kombination aus Text und Hintergrund ist nicht gut lesbar. Wähle einen stärkeren Kontrast.';

  @override
  String get travelBookTextContrastUseAnyway => 'Trotzdem auswählen';

  @override
  String get travelBookTextContrastWarningTitle => 'Niedriger Textkontrast';

  @override
  String get travelBookTextContrastWarningBody =>
      'Diese Farbe kann in Vorschau, PDF und Druck schwer lesbar sein. Wenn du fortfährst, wird genau die gewählte Farbe verwendet.';

  @override
  String get travelBookEditorShowStepTextTitle => 'Nur Fotos anzeigen';

  @override
  String get travelBookEditorShowStepTextSubtitle =>
      'Zeigt auf Erinnerungsseiten nur Fotos.';

  @override
  String get travelBookEditorShowWeatherTitle => 'Wetter anzeigen';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Länder',
      one: 'Land',
    );
    return '$_temp0';
  }

  @override
  String atlasCountDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reiseziele',
      one: 'Reiseziel',
    );
    return '$_temp0';
  }

  @override
  String atlasCountPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Orte',
      one: 'Ort',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing =>
      'Für automatische Ortsvorschläge ist der Zugriff auf Fotostandorte erforderlich.';

  @override
  String get aboutTitle => 'Über Travel Archive';

  @override
  String get aboutEyebrow => 'PRIVAT, LOKAL, GANZ DEINS';

  @override
  String get aboutHeroTitle => 'Ihre Orte, Ihre Geschichte.';

  @override
  String get aboutHeroBody =>
      'Travel Archive verbindet die Orte, die Sie entdecken, mit Ihren Fotos und Erinnerungen. Erstellen Sie Ihre eigene Karte, erleben Sie Ihre Reisen erneut und gestalten Sie persönliche Reisebücher aus Ihren Erinnerungen.';

  @override
  String get aboutPromiseBody =>
      'Neue Karten und Online-Ortsinformationen benötigen eine Internetverbindung.';

  @override
  String get aboutTrustSectionTitle =>
      'Ihre Erinnerungen unter Ihrer Kontrolle';

  @override
  String get aboutNoAccountTitle => 'Kein Konto nötig';

  @override
  String get aboutNoAccountBody =>
      'Nutzen Sie Travel Archive ohne Konto und ohne Angabe einer E-Mail-Adresse.';

  @override
  String get aboutNoTrackingTitle => 'Werbefrei';

  @override
  String get aboutNoTrackingBody =>
      'Wir zeigen keine Werbung und erstellen keine Verhaltensprofile für Werbezwecke.';

  @override
  String get aboutOfflineFirstTitle => 'Auch offline dabei';

  @override
  String get aboutOfflineFirstBody =>
      'Greifen Sie ohne Internet auf gespeicherte Erinnerungen, Reisen und Bücher zu. Heruntergeladene Karten sind offline verfügbar.';

  @override
  String get aboutDataStorageTitle => 'Erinnerungen auf Ihrem Gerät';

  @override
  String get aboutDataStorageBody =>
      'Ihre Erinnerungen und hinzugefügten Fotos werden auf Ihrem Gerät gespeichert. Wir bewahren Ihr Archiv nicht auf unseren Servern auf.';

  @override
  String get aboutBackupTitle => 'Dein Backup, deine Entscheidung';

  @override
  String get aboutBackupBody =>
      'Das verschlüsselte Backup wird auf deinem Gerät erstellt. Nur du bestimmst, wo es gespeichert wird.';

  @override
  String get aboutRecoveryNoteTitle => 'Bewahre ein Backup auf';

  @override
  String get aboutRecoveryNoteBody =>
      'Ohne Konto können wir dein Archiv nicht von einem Server wiederherstellen. Erstelle ein Backup, bevor du das Gerät wechselst oder die App löschst.';

  @override
  String get aboutInformationSectionTitle => 'Informationen und Support';

  @override
  String get aboutWebsite => 'Website';

  @override
  String get aboutPrivacyRequests => 'Datenschutzanfragen';

  @override
  String get aboutPrivacyPolicy => 'Datenschutzrichtlinie';

  @override
  String get aboutTerms => 'Nutzungsbedingungen';

  @override
  String get aboutOpenSourceLicenses => 'Lizenzen';

  @override
  String get aboutSupport => 'App-Support';

  @override
  String get aboutLegalNotConfigured =>
      'Wird mit der öffentlichen Version verfügbar';

  @override
  String get aboutLegalUnavailableBadge => 'Noch nicht veröffentlicht';

  @override
  String get aboutSupportUnavailableTitle => 'Supportinformationen kopiert';

  @override
  String get aboutSupportUnavailableMessage =>
      'Füge die App-Version in deine Supportanfrage ein.';

  @override
  String aboutVersionBuild(String version, String build) {
    return 'Version $version · Build $build';
  }

  @override
  String get addMemoryAddTagHint => 'Tag hinzufügen...';

  @override
  String get addMemoryCamera => 'Kamera';

  @override
  String get addMemoryChangeDate => 'Ändern';

  @override
  String get addMemoryDetailsSection => 'Einzelheiten';

  @override
  String get addMemoryContentRequired =>
      'Füge eine Notiz oder ein Foto hinzu, um diese Erinnerung zu speichern.';

  @override
  String addMemoryError(Object error) {
    return 'Fehler: $error';
  }

  @override
  String get addMemoryGallery => 'Galerie';

  @override
  String get addMemoryNoteHint =>
      'Schreibe deine Erinnerung, Gedanken oder Notizen auf...';

  @override
  String get addMemoryPhotoHelper =>
      'Füge ein oder mehrere Fotos hinzu, um daraus einen vollständigen Eintrag zu machen.';

  @override
  String get addMemoryPhotoWillBeRemoved =>
      'Dieses Foto wird beim Speichern entfernt.';

  @override
  String get addMemoryPhotos => 'Fotos';

  @override
  String get addMemoryRating => 'Bewertung';

  @override
  String get memoryDetailNotesSection => 'Notizen';

  @override
  String get memoryDetailRating => 'Bewertung';

  @override
  String get addMemorySave => 'Speichern';

  @override
  String get addMemorySaved => 'Erinnerung gespeichert';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count doppelte Fotos wurden übersprungen.',
      one: '1 doppeltes Foto wurde übersprungen.',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => 'Diesen Erinnerungsentwurf behalten?';

  @override
  String get addMemoryUnsavedBody =>
      'Du hast Änderungen, die noch nicht gespeichert wurden.';

  @override
  String get addMemoryKeepDraft => 'Entwurf behalten';

  @override
  String get addMemoryDiscardChanges => 'Änderungen verwerfen';

  @override
  String get addMemorySelectedLocation => 'Gewählter Ort';

  @override
  String get addMemoryStorySection => 'Geschichte';

  @override
  String get addMemorySubtitle =>
      'Füge die Details hinzu und verankere diese Erinnerung auf deiner Karte.';

  @override
  String get addMemorySuggestedTags => 'Vorgeschlagene Tags';

  @override
  String get addMemoryTagsSection => 'Schlagwörter';

  @override
  String get addMemoryTitle => 'Erinnerung speichern';

  @override
  String get addMemoryTitleHint => 'Titel';

  @override
  String get addPoiAdded => 'Ort hinzugefügt';

  @override
  String get addPoiCategory => 'Kategorie';

  @override
  String get addPoiCategorySelect => 'Kategorie auswählen';

  @override
  String get addPoiCoordinatesHint =>
      'Gib einen gültigen Breiten- und Längengrad ein.';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      'Die Koordinaten müssen innerhalb des ausgewählten Reiseziels liegen.';

  @override
  String get addPoiCoordinatesSuggestion =>
      'Empfehlung: Du kannst Koordinaten direkt aus Google Maps kopieren.';

  @override
  String get addPoiCoordinatesTitle => 'Koordinaten';

  @override
  String get addPoiLatitude => 'Breitengrad';

  @override
  String get addPoiLongitude => 'Längengrad';

  @override
  String get addPoiNameHint => 'Beispiel: mein Lieblingscafé';

  @override
  String get addPoiNameLabel => 'Ortsname *';

  @override
  String get addPoiNameRequired => 'Gib zuerst einen Ortsnamen ein.';

  @override
  String get addPoiTitle => 'Neuen Ort hinzufügen';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => 'Inhalt der Sicherung';

  @override
  String get backupContentsSummary =>
      'Alle Erinnerungen, Fotos, Reisen und Reisebücher sind enthalten.';

  @override
  String get backupCreate => 'Backup erstellen';

  @override
  String get backupCreateNew => 'Neue Sicherung erstellen';

  @override
  String get backupCreated => 'Sicherung erstellt';

  @override
  String get backupDatabase => 'Datenbank';

  @override
  String get backupDatabaseValue => 'Alle Erinnerungen und Orte';

  @override
  String get backupEstimatedSize => 'Geschätzte Größe';

  @override
  String get backupFailed => 'Sicherung fehlgeschlagen';

  @override
  String get backupSave => 'In Dateien speichern';

  @override
  String get backupSaved => 'Sicherung gespeichert';

  @override
  String get backupSaveFailed =>
      'Die Sicherung konnte nicht gespeichert werden.';

  @override
  String backupFiles(int count) {
    return '$count Fotos';
  }

  @override
  String get backupInfo =>
      'Erstelle eine lokale Sicherung deiner Erinnerungen und Fotos. Behalte sie auf deinem Gerät oder teile sie an einen sicheren Ort.';

  @override
  String get backupHeroTitle => 'Deine Erinnerungen immer bei dir';

  @override
  String get backupHeroBody =>
      'Das Backup wird auf diesem Gerät vorbereitet. Erst wenn du es teilst, wird etwas übertragen.';

  @override
  String get backupLocalOnly =>
      'Backups bleiben auf diesem Gerät, bis du sie teilst.';

  @override
  String get backupSecurityTitle => 'Mit Passwort schützen';

  @override
  String get backupSecuritySubtitle =>
      'Verschlüssele dieses Backup mit einem Passwort, das nur du kennst.';

  @override
  String get backupRestoreSectionTitle => 'Erinnerungen übertragen';

  @override
  String get backupRestoreSectionSubtitle =>
      'Wähle eine .zip- oder passwortgeschützte .mmbak-Datei von einem anderen Gerät.';

  @override
  String get backupCancelledTitle => 'Sicherung abgebrochen';

  @override
  String get backupCancelledBody =>
      'Es wurde kein Backup erstellt. Du kannst es jederzeit erneut versuchen.';

  @override
  String get backupEstimateUnavailable =>
      'Die Größe des Backups kann gerade nicht geschätzt werden.';

  @override
  String backupInvalid(Object error) {
    return 'Ungültige Sicherung: $error';
  }

  @override
  String get backupNotesBody =>
      '• Die Sicherung enthält Erinnerungen, Fotos und Reisedaten\n• Speichere die ZIP in der Cloud, wenn du eine zweite Kopie behalten willst\n• Import oder Wiederherstellung ersetzt die aktuellen Daten\n• Sicherungen bleiben lokal, bis du sie bewusst teilst';

  @override
  String get backupNotesTitle => 'Hinweise';

  @override
  String get backupPhotos => 'Fotos';

  @override
  String get backupRestoreButton => 'Backup wiederherstellen';

  @override
  String get backupEncryptedSummary =>
      'Die Sicherung ist nur mit dem Passwort lesbar. Ohne Passwort kann sie nicht geöffnet werden.';

  @override
  String get backupRestoreComplete => 'Wiederherstellung abgeschlossen';

  @override
  String get backupRestoreConfirmTitle => 'Sicherung wiederherstellen?';

  @override
  String get backupRestoreDone =>
      'Die Sicherung wurde erfolgreich zusammengeführt. Vorhandene Daten wurden beibehalten.';

  @override
  String backupRestoreExported(Object date) {
    return 'Exportiert: $date';
  }

  @override
  String get backupRestoreFailed => 'Wiederherstellung fehlgeschlagen';

  @override
  String backupRestorePhotos(int count) {
    return 'Fotos: $count';
  }

  @override
  String backupRestoreSize(Object size) {
    return 'Größe: $size';
  }

  @override
  String get backupRestoreStarting => 'Wiederherstellung wird gestartet...';

  @override
  String backupRestoreSummary(int count) {
    return '$count neue Fotos importiert. Vorhandene Daten wurden beibehalten und Duplikate übersprungen.';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return '$memories Erinnerungen, $places Orte und $photos Fotos hinzugefügt. $duplicates Duplikate wurden sicher zusammengeführt.';
  }

  @override
  String get backupRestoreWarning =>
      'Vorhandene Daten bleiben erhalten. Neue Erinnerungen, Orte, Besuche und Medien werden zusammengeführt; Duplikate werden nur einmal behalten.';

  @override
  String get backupRestoring => 'Wiederherstellung läuft...';

  @override
  String get backupShare => 'Teilen';

  @override
  String backupShareText(Object size) {
    return 'Mein Travel-Archive-Backup - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    return 'Größe: $size - $count Fotos';
  }

  @override
  String get backupStarting => 'Sicherung wird gestartet...';

  @override
  String get backupSubject => 'Travel-Archive-Backup';

  @override
  String get backupTitle => 'Sicherung';

  @override
  String get backupUnknown => 'Unbekannt';

  @override
  String get createMemoryFromPhotos => 'Aus Fotos erstellen';

  @override
  String get createMemoryFromPhotosSubtitle =>
      'Wähle Fotos aus und prüfe ihre Standorte.';

  @override
  String get createMemoryManual => 'Erinnerung hinzufügen';

  @override
  String get createMemoryManualSubtitle =>
      'Wähle einen Ort und füge die Details hinzu.';

  @override
  String get createMemorySheetSubtitle =>
      'Starte mit Fotos oder einer ortsbasierten Erinnerung.';

  @override
  String get createMemorySheetTitle => 'Erinnerung erstellen';

  @override
  String get commonCancel => 'Abbrechen';

  @override
  String get commonDelete => 'Löschen';

  @override
  String get connectivityOfflineBanner =>
      'Offline – gespeicherte Daten werden angezeigt. Für neue Orte ist eine Internetverbindung erforderlich.';

  @override
  String get commonEnable => 'Aktivieren';

  @override
  String get commonError => 'Fehler';

  @override
  String get commonLoading => 'Wird geladen...';

  @override
  String get commonOpen => 'Öffnen';

  @override
  String get photoAttributionDetails => 'Fotoinformationen';

  @override
  String get photoAttributionInlineAction => 'Bildinformationen';

  @override
  String get photoAttributionSource => 'Quelle';

  @override
  String get photoAttributionFile => 'Datei';

  @override
  String get photoAttributionCreator => 'Urheber';

  @override
  String get photoAttributionCredit => 'Bildnachweis';

  @override
  String get photoAttributionLicense => 'Lizenz';

  @override
  String photoAttributionOpenSource(String source) {
    return 'Auf $source ansehen';
  }

  @override
  String get photoAttributionOpenLicense => 'Lizenz anzeigen';

  @override
  String get commonRetry => 'Erneut versuchen';

  @override
  String get commonSettings => 'Einstellungen';

  @override
  String get commonSomethingWentWrong => 'Etwas ist schiefgelaufen';

  @override
  String get commonTryAgainLater => 'Bitte versuche es gleich noch einmal.';

  @override
  String get commonViewAll => 'Alle ansehen';

  @override
  String get countryLoadingDestinationsSubtitle =>
      'Reiseziele in diesem Land werden geladen.';

  @override
  String get countryLoadingPlacesTitle => 'Orte werden geladen...';

  @override
  String get countryMapCountryNotFound => 'Land nicht gefunden';

  @override
  String get countryMapLoadFailedTapRetry =>
      'Orte konnten nicht geladen werden. Tippe zum Wiederholen.';

  @override
  String get countryMapMarkedVisited => 'Als besucht markiert';

  @override
  String countryMapDestinationsLoaded(int count) {
    return '$count Reiseziele geladen';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return '$visible von $total Reisezielen werden angezeigt';
  }

  @override
  String get countryMapUnmarked => 'Besucht-Markierung entfernt';

  @override
  String get countryNoDestinationsLoadedSubtitle =>
      'Versuche erneut, die Reiseziele dieses Landes zu laden.';

  @override
  String get countryNoDestinationsLoadedTitle =>
      'Noch keine Reiseziele verfügbar';

  @override
  String get countryNotVisitedState => 'Nicht besucht';

  @override
  String get countryRefreshingPlaces => 'Orte werden aktualisiert...';

  @override
  String get countryUnknown => 'Land nicht verfügbar';

  @override
  String get countryVisitedState => 'Besucht';

  @override
  String get drilldownEmptySubtitle =>
      'Mit ein paar weiteren Erinnerungen füllt sich dieser Bereich ganz von selbst.';

  @override
  String get drilldownEmptyTitle => 'Noch keine Ergebnisse';

  @override
  String get drilldownMemoryDestinationsTitle => 'Reiseziele mit Erinnerungen';

  @override
  String get drilldownMemoryCountriesTitle => 'Länder mit Erinnerungen';

  @override
  String get drilldownMemoryDetailsTitle => 'Erinnerung';

  @override
  String get drilldownPhotosTitle => 'Fotos';

  @override
  String get drilldownPlannedCountriesTitle => 'Geplante Länder';

  @override
  String get drilldownPlannedPlacesTitle => 'Geplante Orte';

  @override
  String get drilldownStoryFallback =>
      'Für diese Erinnerung wurden noch keine Notizen gespeichert.';

  @override
  String get drilldownVisitedDestinationsTitle => 'Besuchte Reiseziele';

  @override
  String get drilldownVisitedCountriesTitle => 'Besuchte Länder';

  @override
  String get drilldownVisitedPlacesTitle => 'Besuchte Orte';

  @override
  String get drilldownWishlistCountriesTitle => 'Gemerkte Länder';

  @override
  String get drilldownWishlistPlacesTitle => 'Gemerkte Orte';

  @override
  String get globe3dOpen => 'Öffnen';

  @override
  String get globe3dSelectedCountryHint => 'Öffnen, um Reiseziele zu entdecken';

  @override
  String get globeMarkCountryVisited => 'Land als besucht markieren';

  @override
  String get globeMarkVisited => 'Als besucht markieren';

  @override
  String get globeSearchCountryHint => 'Länder suchen';

  @override
  String get homeAddMemory => 'Erinnerung speichern';

  @override
  String get homeBackupTooltip => 'Sicherung';

  @override
  String get homeContinueDiscoverLabel => 'ENTDECKEN';

  @override
  String get homeContinueDiscoverSubtitle =>
      'Schau, was in deiner Nähe liegt, und halte den nächsten Ort fest.';

  @override
  String get homeContinueDiscoverTitle => 'Rund um dich';

  @override
  String get homeContinueDraftLabel => 'ENTWURF';

  @override
  String get homeContinueDraftSubtitle =>
      'Eine angefangene Erinnerung wartet noch auf dich.';

  @override
  String get homeContinueDraftTitle => 'Entwurf beenden';

  @override
  String get homeContinueLastCountryLabel => 'LETZTES LAND';

  @override
  String get homeContinueLastCountrySubtitle =>
      'Öffne das Land, das du zuletzt erkundet hast.';

  @override
  String get homeContinueLastCountryTitle => 'Weiter entdecken';

  @override
  String get homeContinueLastVisitedLabel => 'Letzter Ort';

  @override
  String get homeContinueLastVisitedSubtitle =>
      'Öffne den zuletzt angesehenen Ort.';

  @override
  String get homeContinueLastVisitedTitle => 'Weiter entdecken';

  @override
  String get homeEmptySubtitle =>
      'Füge deine erste Erinnerung hinzu oder entdecke Orte in deiner Nähe.';

  @override
  String get homeEmptyTitle => 'Starte deine Reisekarte';

  @override
  String get homeDraftCompactSubtitle =>
      'Bearbeite deine unvollständige Erinnerung weiter.';

  @override
  String get homeDraftCompactTitle => 'Entwurf fortsetzen';

  @override
  String get homeEditorialGreeting => 'Hallo';

  @override
  String get homeEditorialSubtitle =>
      'Erinnerungen, Orte und Reisen auf einen Blick.';

  @override
  String get homeExploreNearby => 'Umgebung entdecken';

  @override
  String get homeGreetingAfternoon => 'Guten Tag';

  @override
  String get homeGreetingEvening => 'Guten Abend';

  @override
  String get homeGreetingMorning => 'Guten Morgen';

  @override
  String get homeImportTooltip => 'Importieren';

  @override
  String get homeHeroEmptyCta => 'Aus Fotos erstellen';

  @override
  String get homeHeroEmptySubtitle =>
      'Wähle Fotos aus oder füge einen Ort hinzu.';

  @override
  String get homeHeroEmptyTitle => 'Noch keine Erinnerungen';

  @override
  String get homeHeroLatestBadge => 'Neueste Erinnerung';

  @override
  String get homeHeroViewMemory => 'Erinnerung ansehen';

  @override
  String get homeInsightActiveDays30 => 'Aktive Tage\n(30 T)';

  @override
  String get homeInsightDestinationsExplored => 'Besuchte\nReiseziele';

  @override
  String get homeInsightCountriesVisited => 'Besuchte\nLänder';

  @override
  String get homeInsightMostActiveMonth => 'Aktivster\nMonat';

  @override
  String get homeInsightMostVisited => 'Am meisten\nbesucht';

  @override
  String get homeInsightSectionTitle => 'Deine Reisekarte';

  @override
  String get homeInsightTopContinent => 'Stärkster\nKontinent';

  @override
  String get continentEurope => 'Europa';

  @override
  String get continentAsia => 'Asien';

  @override
  String get continentAfrica => 'Afrika';

  @override
  String get continentNorthAmerica => 'Nordamerika';

  @override
  String get continentSouthAmerica => 'Südamerika';

  @override
  String get continentOceania => 'Ozeanien';

  @override
  String get homeInsightTotalMemories => 'Gespeicherte\nErinnerungen';

  @override
  String get homeInsightTripsPlanned => 'Geplante\nReisen';

  @override
  String get homeNearbyCardTitle => 'Orte zum Entdecken in deiner Nähe';

  @override
  String homeNearbyCountSubtitle(int count) {
    return '$count Orte in der Nähe';
  }

  @override
  String get homeNearbyCtaEnable => 'Aktivieren';

  @override
  String get homeNearbyCtaExplore => 'Öffnen';

  @override
  String get homeNearbyCtaSettings => 'Einstellungen';

  @override
  String get homeNearbyDeniedForever =>
      'Erlaube den Standortzugriff in den Einstellungen, um Orte in deiner Nähe zu sehen.';

  @override
  String get homeNearbyDiscoverSubtitle => 'Sieh, was dich gerade umgibt';

  @override
  String get homeNearbyEnableSubtitle =>
      'Aktiviere den Standort, um Orte in deiner Nähe zu sehen';

  @override
  String get homeQuickActionAddMemory => 'Erinnerung hinzufügen';

  @override
  String get homeQuickActionImport => 'Importieren';

  @override
  String get homeQuickActionNearby => 'In der Nähe';

  @override
  String get homeRecentMemoriesTitle => 'Letzte Erinnerungen';

  @override
  String get homeRecentEmptySubtitle =>
      'Füge deine erste Erinnerung hinzu. Sie erscheint dann hier.';

  @override
  String get homeRecentEmptyTitle => 'Noch keine Erinnerungen';

  @override
  String get homeSearchTooltip => 'Suchen';

  @override
  String get homeSettingsTooltip => 'Einstellungen';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '+$count diesen Monat';
  }

  @override
  String get homeStatMemoriesTitle => 'Erinnerungen';

  @override
  String get homeStatMemoriesTotal => 'Totale Erinnerungen';

  @override
  String homeStatDestinationsSubtitle(int count) {
    return '$count Reiseziele';
  }

  @override
  String get homeStatPlacesTitle => 'Besuchte Orte';

  @override
  String get homeStatPlacesUnit => 'Länder';

  @override
  String get homeStatsInsightsAction => 'Einblicke';

  @override
  String get homeInsightCardThisMonthTitle => 'Diesen Monat';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Erinnerungen',
      one: 'Erinnerung',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => 'Zu Ihrem Archiv hinzugefügt';

  @override
  String get homeInsightCardNoNewMemories =>
      'Diesen Monat keine Erinnerungen hinzugefügt';

  @override
  String get homeInsightCardTopDestinationTitle =>
      'Reiseziel mit den meisten Erinnerungen';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen',
      one: '1 Erinnerung',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => 'Erkundete Welt';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '$percent % erkundet';
  }

  @override
  String get homeSuggestionDraftTitle => 'Erinnerungsentwurf';

  @override
  String get homeSuggestionDraftHeadline => 'Erinnerung fertigstellen';

  @override
  String get homeSuggestionDraftSubtitle =>
      'Mach dort weiter, wo du aufgehört hast.';

  @override
  String get homeSuggestionOnThisDayTitle => 'An diesem Tag';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years vor Jahren';
  }

  @override
  String get homeSuggestionTravelBookTitle => 'Reisebuch';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    return '$count Erinnerungen sind bereit für ein Buch';
  }

  @override
  String get homeSuggestionImportTitle => 'Aus deinen Fotos';

  @override
  String get homeSuggestionImportHeadline => 'Neue Erinnerung erstellen';

  @override
  String get homeSuggestionImportSubtitle =>
      'Wähle Fotos aus deiner Mediathek aus und prüfe ihre Standorte.';

  @override
  String get homeSuggestionFirstTitle => 'Erste Erinnerung';

  @override
  String get homeSuggestionFirstHeadline => 'Mit Fotos beginnen';

  @override
  String get homeSuggestionFirstSubtitle =>
      'Wähle Fotos aus und prüfe ihre Standorte.';

  @override
  String get homeSuggestionCta => 'Offen';

  @override
  String get homeAtlasTitle => 'Ihre Spuren auf der ganzen Welt';

  @override
  String get homeAtlasSubtitle =>
      'Erkunden Sie die Orte, die Sie besucht haben, und planen Sie neue Routen.';

  @override
  String get homeAtlasCta => 'Karte anzeigen';

  @override
  String get homeAtlasMetricCountries => 'Länder';

  @override
  String get homeAtlasMetricDestinations => 'Reiseziele';

  @override
  String get homeAtlasMetricPlaces => 'Orte';

  @override
  String get homeAtlasMetricExplored => 'Erkundet';

  @override
  String get homeTravelBookCalloutCta => 'Offene Fahrten';

  @override
  String get homeTravelBookCalloutSubtitle =>
      'Sammeln Sie Ihre Erinnerungen in einem persönlichen digitalen Buch.';

  @override
  String get homeTravelBookCalloutTitle => 'Reisebuch';

  @override
  String get homeTravelBooksTitle => 'Reisebücher';

  @override
  String get homeTravelBookOpen => 'Buch öffnen';

  @override
  String get homeTravelBooksAll => 'Alle Bücher';

  @override
  String get homeTravelBookEmptyTitle => 'Noch keine Reisebücher';

  @override
  String get homeTravelBookEmptySubtitle =>
      'Mach aus einer Reise ein Buch, zu dem du immer zurückkehren kannst.';

  @override
  String get homeTravelBookCreate => 'Buch erstellen';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten',
      one: '1 Seite',
      zero: 'Keine Seiten',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle => 'Jede Reise an einem Ort gesammelt.';

  @override
  String get travelBooksLibraryEmptyTitle => 'Noch keine Reisebücher';

  @override
  String get travelBooksLibraryEmptySubtitle =>
      'Erstelle ein Buch aus einer Reise, damit es hier erscheint.';

  @override
  String get travelBooksSearchHint => 'Reisebücher durchsuchen';

  @override
  String get travelBooksSearchEmptyTitle => 'Keine passenden Reisebücher';

  @override
  String get travelBooksSearchEmptySubtitle =>
      'Versuche einen anderen Titel oder lösche die Suche.';

  @override
  String get homeTravelProgressDestinations => 'Reiseziele';

  @override
  String get homeTravelProgressCountriesVisited => 'Besuchte Länder';

  @override
  String get homeTravelProgressMemories => 'Erinnerungen';

  @override
  String get homeTravelProgressPlanned => 'Geplant';

  @override
  String get homeTravelProgressTitle => 'Dein Reiseweg';

  @override
  String homeWishlistDestinations(int count) {
    return '$count Reiseziele';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    return '+$count weitere Reiseziele';
  }

  @override
  String get homeWishlistTitle => 'Merkliste';

  @override
  String importAlbumSuffix(Object albumName) {
    return 'aus $albumName';
  }

  @override
  String get importRecentAlbum => 'Neueste';

  @override
  String get importChooseLocationFirst =>
      'Wähle zuerst einen Ort, bevor du die Erinnerung anlegst.';

  @override
  String get importChooseManually => 'Manuell wählen';

  @override
  String get importChoosePhotosSubtitle =>
      'Wähle Fotos aus, die zusammen eine Erinnerung bilden.';

  @override
  String get importChoosePhotosTitle => 'Wähle deine Fotos';

  @override
  String get importChoosePlace => 'Ort bestätigen';

  @override
  String get importClear => 'Leeren';

  @override
  String get searchClear => 'Suche löschen';

  @override
  String get importContinueToAddMemory => 'Erinnerung weiter bearbeiten';

  @override
  String get importLocal => 'Auf diesem Gerät';

  @override
  String get importManagePhotoSelection => 'Fotoauswahl verwalten';

  @override
  String get importLimitedPhotoAccessHint =>
      'Nur die von dir erlaubten Fotos werden angezeigt. Du kannst die Auswahl jederzeit hier ändern.';

  @override
  String get importManual => 'Manuell';

  @override
  String get importManualPickerCountries => 'Länder';

  @override
  String get importManualPickerHint =>
      'Länder, Reiseziele oder Orte durchsuchen';

  @override
  String get importManualPickerNoResults => 'Keine passenden Standorte.';

  @override
  String get importManualPickerOnlinePlaces => 'Online-Orte';

  @override
  String get importManualPickerDestinations => 'Reiseziele';

  @override
  String get importManualPickerPois => 'Orte';

  @override
  String get importManualPickerSubtitle =>
      'Wähle das Land, Reiseziel oder den Ort dieser Erinnerung.';

  @override
  String get importManualPickerTitle => 'Ort auswählen';

  @override
  String get importMatchErrorTitle =>
      'Orte in der Nähe konnten nicht geladen werden';

  @override
  String get importMatched => 'Zuordnung';

  @override
  String get importMatchingPlaces => 'Orte in der Nähe werden gesucht…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return 'Diese Fotos enthalten $count Standorte. Der gewählte Ort gilt für die gesamte Erinnerung.';
  }

  @override
  String get importMetaDefaultDate => 'Vorgeschlagenes Datum';

  @override
  String get importMetaGpsPhotos => 'Fotos mit Ortsangabe';

  @override
  String get importMetaPhotos => 'Fotos';

  @override
  String get importMixedLocationsWarning =>
      'Diese Fotos enthalten mehrere Standorte. Der erste wird vorgeschlagen, du kannst einen anderen wählen.';

  @override
  String get importNoGpsSubtitle =>
      'Diese Fotos enthalten keinen Ort. Wähle den Ort der Erinnerung, um fortzufahren.';

  @override
  String get importNoGpsTitle => 'Kein Ort gefunden';

  @override
  String get importNoPhotosInAlbum =>
      'In diesem Album wurden keine Fotos gefunden.';

  @override
  String get importNoPlacesInRadius =>
      'Innerhalb des gewählten Radius wurden keine Orte gefunden. Versuch einen anderen Radius oder wähle den Ort manuell.';

  @override
  String get importSomeSuggestionsUnavailable =>
      'Einige Orte in der Nähe konnten nicht geladen werden. Du kannst einen Ort manuell wählen.';

  @override
  String get importPermissionSubtitle =>
      'Du bestimmst, welche Fotos importiert werden. Ort und Datum werden nur auf deinem Gerät gelesen.';

  @override
  String get importPermissionTitle => 'Fotozugriff erforderlich';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    return '$count Fotos ausgewählt$albumSuffix';
  }

  @override
  String get importPickManually => 'Manuell wählen';

  @override
  String get importPreparing => 'Import wird vorbereitet...';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return 'Fotos: $photos · Standorte: $groups';
  }

  @override
  String get importReadError =>
      'Die ausgewählten Fotos konnten nicht gelesen werden.';

  @override
  String get importSelectLocation => 'Ort wählen';

  @override
  String get importSelectedPhotos => 'Ausgewählte Fotos';

  @override
  String get importTitle => 'Erinnerungen importieren';

  @override
  String get importPromiseTitle => 'Nimm dein Leben mit';

  @override
  String get importPromiseBody =>
      'Wähle die Fotos aus, die dir wichtig sind. Travel Archive prüft sie, zeigt dir den geplanten Import und fügt erst nach deiner Bestätigung etwas hinzu.';

  @override
  String get importTrustReview =>
      'Prüfe jede geplante Erinnerung vor dem Import';

  @override
  String get importTrustDuplicates =>
      'Fotos, die bereits in Travel Archive sind, werden übersprungen';

  @override
  String get importTrustExistingSafe =>
      'Vorhandene Erinnerungen werden nie ersetzt oder bearbeitet';

  @override
  String get importChooseSource => 'Wähle einen Ausgangspunkt';

  @override
  String get importSourceSystemTitle => 'Fotos auswählen';

  @override
  String get importSourceSystemSubtitle =>
      'Nutze die private Fotoauswahl deines Smartphones';

  @override
  String get importSourceLibraryTitle => 'Alben durchsuchen';

  @override
  String get importSourceLibrarySubtitle =>
      'Wähle ein Album, einen Zeitraum oder eine große Gruppe';

  @override
  String get importSourceFilesTitle => 'Bilddateien auswählen';

  @override
  String get importSourceFilesSubtitle =>
      'Öffne Bilder aus Dateien oder einem verbundenen Dienst';

  @override
  String get importPrivateProcessingNote =>
      'Datum, Ort und Duplikate werden auf diesem Gerät geprüft. Die Originaldateien bleiben unverändert.';

  @override
  String get importHistoryAction => 'Importverlauf';

  @override
  String get importHistoryTitle => 'Importverlauf';

  @override
  String get importHistoryEmpty =>
      'Abgeschlossene Importe erscheinen hier mit Ergebnis und sicherer Rückgängig-Option.';

  @override
  String importHistorySummary(int memories, int photos) {
    return '$memories Erinnerungen · $photos Fotos';
  }

  @override
  String get importHistoryUndone => 'Rückgängig gemacht';

  @override
  String get importLibraryAccessTitle => 'Fotomediathek durchsuchen';

  @override
  String get importLibraryAccessBody =>
      'Der Zugriff wird nur beim Durchsuchen deiner Alben verwendet. Für wenige Fotos kannst du zurückgehen und die private Fotoauswahl nutzen.';

  @override
  String get importDateRangeAction => 'Zeitraum';

  @override
  String get importSelectAlbumAction => 'Album auswählen';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return 'Foto $position, ausgewählt: $selected';
  }

  @override
  String get importAnalysisTitle => 'Fotos werden geprüft';

  @override
  String get importAnalysisBody =>
      'Datum und Ort werden gelesen, Dateien geprüft und vorhandene Fotos erkannt.';

  @override
  String importAnalysisProgress(int completed, int total) {
    return '$completed von $total geprüft';
  }

  @override
  String get importPreviewTitle => 'Dein Import ist bereit';

  @override
  String get importPreviewBody =>
      'Lege fest, wie Fotos zu Erinnerungen werden, wähle optional eine Reise und entferne Unerwünschtes.';

  @override
  String get importSummaryMemories => 'Neue Erinnerungen';

  @override
  String get importSummaryNewPhotos => 'Neue Fotos';

  @override
  String get importSummaryDuplicates => 'Übersprungene Duplikate';

  @override
  String get importSummaryStorage => 'Geschätzter Speicherbedarf';

  @override
  String get importGroupingTitle => 'Fotos gruppieren als';

  @override
  String get importGroupingHelp =>
      'Empfohlene Gruppen basieren auf Zeit und Entfernung';

  @override
  String get importGroupingEvents => 'Vorgeschlagene Ereignisse';

  @override
  String get importGroupingDays => 'Eine Erinnerung pro Tag';

  @override
  String get importGroupingIndividual => 'Eine Erinnerung pro Foto';

  @override
  String get importDestinationTitle => 'Zu Reise hinzufügen';

  @override
  String get importNoTrip => 'Keine Reise – unter Erinnerungen speichern';

  @override
  String get importNeedsAttention => 'Gut zu wissen';

  @override
  String importLowConfidenceDates(int count) {
    return 'Bei $count Fotos wird das Dateidatum verwendet, da kein Aufnahmedatum gefunden wurde.';
  }

  @override
  String importMissingLocations(int count) {
    return '$count Fotos haben keine Standortdaten. Sie können trotzdem importiert werden.';
  }

  @override
  String importUnsupportedItems(int count) {
    return '$count Dateien können nicht sicher gelesen werden und werden ausgelassen.';
  }

  @override
  String get importPlannedMemories => 'Geplante Erinnerungen';

  @override
  String get importExistingSafeBody =>
      'Nur die markierten Gruppen werden hinzugefügt. Deine vorhandenen Erinnerungen bleiben unverändert.';

  @override
  String importGroupPhotoCount(int count) {
    return '$count neue Fotos';
  }

  @override
  String get importEditMemoryTitle => 'Erinnerung prüfen';

  @override
  String get importMemoryTitleLabel => 'Titel (optional)';

  @override
  String get importMemoryDateLabel => 'Datum der Erinnerung';

  @override
  String get importUseSuggestedPlace => 'Vorgeschlagenen Ort verwenden';

  @override
  String importActionCount(int memories, int photos) {
    return '$memories Erinnerungen · $photos Fotos importieren';
  }

  @override
  String get importProgressTitle => 'Erinnerungen werden hinzugefügt';

  @override
  String importCommitProgress(int completed, int total) {
    return '$completed von $total Erinnerungen erstellt';
  }

  @override
  String get importCancelMeaning =>
      'Du kannst nach der aktuellen Erinnerung stoppen. Bereits hinzugefügte Erinnerungen bleiben erhalten und lassen sich im Ergebnis rückgängig machen.';

  @override
  String get importCompleteTitle => 'Deine Erinnerungen sind da';

  @override
  String get importPartialTitle => 'Import sicher beendet';

  @override
  String importCompleteSummary(int memories, int photos) {
    return '$memories Erinnerungen mit $photos Fotos wurden hinzugefügt.';
  }

  @override
  String importDuplicatesSkipped(int count) {
    return '$count bereits vorhandene Fotos wurden übersprungen.';
  }

  @override
  String importFailedItems(int count) {
    return '$count Fotos konnten nicht hinzugefügt werden. Vorhandene Erinnerungen wurden nicht geändert.';
  }

  @override
  String get importViewMemories => 'Importierte Erinnerungen ansehen';

  @override
  String get importUndoAction => 'Import rückgängig machen';

  @override
  String get importUndoing => 'Import wird rückgängig gemacht…';

  @override
  String get importUndoComplete =>
      'Die importierten Erinnerungen wurden in den Papierkorb verschoben.';

  @override
  String importUndoProtected(int undone, int protected) {
    return '$undone Erinnerungen wurden rückgängig gemacht. $protected geänderte oder nicht verfügbare Erinnerungen blieben erhalten.';
  }

  @override
  String get importMoreAction => 'Weitere importieren';

  @override
  String get importErrorTooMany =>
      'Wählen Sie jeweils weniger als 5.000 Fotos aus.';

  @override
  String get importErrorTotalTooLarge =>
      'Diese Auswahl ist zu groß, um sie sicher vorzubereiten. Wählen Sie ein kleineres Album oder einen kürzeren Zeitraum.';

  @override
  String get importErrorBusy =>
      'Ein anderer Datenvorgang läuft. Versuchen Sie den Import nach dessen Abschluss erneut.';

  @override
  String get importErrorGeneric =>
      'Diese Fotos konnten nicht sicher vorbereitet werden. Es wurde nichts hinzugefügt.';

  @override
  String get importErrorStorageUnknown =>
      'Der verfügbare Speicherplatz konnte nicht geprüft werden, daher wurde der Import nicht gestartet. Geben Sie Speicherplatz frei und versuchen Sie es erneut.';

  @override
  String get importErrorStorageInsufficient =>
      'Für diesen Import ist nicht genügend Speicherplatz frei. Wählen Sie weniger Fotos aus oder geben Sie Speicherplatz frei.';

  @override
  String get importToday => 'Heute';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mit $count Fotos fortfahren',
      one: 'Mit 1 Foto fortfahren',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => 'Diese Erinnerung wurde nicht gefunden.';

  @override
  String get memoryDetailOpenPlace => 'Ort öffnen';

  @override
  String get memoryFeedAll => 'Alle';

  @override
  String get memoryFeedApply => 'Anwenden';

  @override
  String get memoryFeedClearFilter => 'Filter löschen';

  @override
  String get memoryFeedEmpty => 'Noch keine Erinnerungen';

  @override
  String get memoryFeedEmptySubtitle =>
      'Entdecke Orte und speichere deine erste Erinnerung.';

  @override
  String get memoryFeedEmptyTagged => 'Keine Erinnerung passt zu diesem Tag';

  @override
  String get memoryFeedFilterByTag => 'Nach Tag filtern';

  @override
  String get memoryFeedHighestRated => 'Am besten bewertet';

  @override
  String get memoryFeedNewestFirst => 'Neueste zuerst';

  @override
  String get memoryFeedOldestFirst => 'Älteste zuerst';

  @override
  String get memoryFeedSortBy => 'Sortieren nach';

  @override
  String get memoryFeedTitle => 'Deine Erinnerungen';

  @override
  String get memoriesFeedActionTitle => 'Erinnerungen';

  @override
  String get memoriesFeedActionSubtitle =>
      'Alle gespeicherten Erinnerungen ansehen.';

  @override
  String get memoriesFutureNoteTitle => 'Dein Erinnerungsarchiv';

  @override
  String get memoriesFutureNoteSubtitle =>
      'Ausgewählte Erinnerungen, Alben und Geschichten erscheinen hier.';

  @override
  String get memoriesGalleryActionTitle => 'Fotogalerie';

  @override
  String get memoriesGalleryActionSubtitle => 'Gespeicherte Fotos ansehen.';

  @override
  String get memoriesSearchTooltip => 'Erinnerungen suchen';

  @override
  String get memoriesSubtitle =>
      'Erinnerungen, Fotos, Reisen, Reisebücher und Einblicke in deinem persönlichen Archiv.';

  @override
  String get memoriesTitle => 'Archiv';

  @override
  String get navAtlas => 'Atlas';

  @override
  String get navGlobe => 'Entdecken';

  @override
  String get navHome => 'Start';

  @override
  String get navMemories => 'Archiv';

  @override
  String get navNearby => 'In der Nähe';

  @override
  String get navSearch => 'Suche';

  @override
  String get navStats => 'Einblicke';

  @override
  String get nearbyLoadingLocation => 'Standort wird ermittelt…';

  @override
  String get nearbyOpenLocationSettings => 'Standorteinstellungen öffnen';

  @override
  String get nearbyRecenterTooltip => 'Zentrieren und aktualisieren';

  @override
  String nearbyRefreshFailed(Object error) {
    return 'Aktualisierung fehlgeschlagen: $error';
  }

  @override
  String get nearbyPermissionUnavailable => 'Standortzugriff ist deaktiviert';

  @override
  String get nearbyGpsTimeout =>
      'Die Standortbestimmung dauert länger als erwartet. Geh ans Fenster und versuche es erneut.';

  @override
  String get nearbyRefreshLocationFailed =>
      'Dein Standort konnte nicht aktualisiert werden.';

  @override
  String get nearbySheetAddMemory => 'Erinnerung hinzufügen';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name ist bereits gespeichert.';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return 'Bereits auf deiner Merkliste: $name';
  }

  @override
  String get nearbySheetCollapse => 'Einklappen';

  @override
  String get nearbySheetDirections => 'Route';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      'Die Fußweg-Navigation wird in einer anderen Karten-App mit Ihrem aktuellen Standort und den Zielkoordinaten geöffnet.';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return 'Route konnte nicht geöffnet werden: $error';
  }

  @override
  String get nearbySheetEmpty => 'Keine Orte in der Nähe gefunden';

  @override
  String get nearbySheetExpand => 'Ausklappen';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Orte gefunden',
      one: '1 Ort gefunden',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => 'Erinnerung';

  @override
  String get nearbySheetNoMapsApp =>
      'Keine Karten-App für die Route verfügbar.';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return 'Erinnerungsformular konnte nicht geöffnet werden: $error';
  }

  @override
  String get nearbySheetRefreshTooltip => 'Orte in der Nähe aktualisieren';

  @override
  String get nearbySheetRetry => 'Erneut versuchen';

  @override
  String get nearbySheetSave => 'Speichern';

  @override
  String nearbySheetSaveFailed(Object error) {
    return 'Speichern fehlgeschlagen: $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name gespeichert.';
  }

  @override
  String get nearbySheetSavedAction => 'Gespeichert';

  @override
  String get nearbySheetStatusMemory => 'Mit Erinnerung';

  @override
  String get nearbySheetStatusWishlist => 'Auf Merkliste';

  @override
  String get nearbySheetTitle => 'Orte in deiner Nähe';

  @override
  String get nearbySheetWishlist => 'Merken';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return 'Merkliste fehlgeschlagen: $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return 'Zur Merkliste hinzugefügt: $name';
  }

  @override
  String get nearbySheetWishlistedAction => 'Gemerkt';

  @override
  String get nearbyTitle => 'In der Nähe';

  @override
  String get nearbyAddPlace => 'Ort hinzufügen';

  @override
  String get nearbyHeadingMode => 'Richtungsmodus';

  @override
  String get nearbySearchThisArea => 'In diesem Bereich suchen';

  @override
  String get onThisDayEmptySubtitle =>
      'Sobald du Erinnerungen hinzufügst, tauchen sie an ihrem Jahrestag hier auf.';

  @override
  String get onThisDayEmptyTitle => 'Keine Erinnerungen von diesem Tag';

  @override
  String get onThisDayExploreAdd => 'Entdecken und Erinnerungen hinzufügen';

  @override
  String get onThisDayTitle => 'An diesem Tag';

  @override
  String get onboardingGetStarted => 'Loslegen';

  @override
  String get onboardingNext => 'Weiter';

  @override
  String get onboardingPage1Subtitle =>
      'Markiere die Orte, an denen du warst, und halte die Erinnerungen daran fest.';

  @override
  String get onboardingPage1Title => 'Dein Leben auf der Karte';

  @override
  String get onboardingPage2Subtitle =>
      'Finde Orte in deiner Nähe, speichere sie oder mach in wenigen Sekunden eine Erinnerung daraus.';

  @override
  String get onboardingPage2Title => 'Sieh, was um dich herum liegt';

  @override
  String get onboardingPage3Subtitle =>
      'Alles bleibt auf diesem Gerät, sofern du es nicht sicherst oder teilst.';

  @override
  String get onboardingPage3Title => 'Deine Erinnerungen bleiben privat';

  @override
  String get onboardingSkip => 'Überspringen';

  @override
  String get poiAddFirstMemory =>
      'Füge deine erste Erinnerung für diesen Ort hinzu.';

  @override
  String get poiAddMemory => 'Erinnerung hinzufügen';

  @override
  String get poiAddedByYou => 'Von dir hinzugefügt';

  @override
  String get poiDeletePlace => 'Ort in den Papierkorb verschieben?';

  @override
  String poiDeletePlaceMessage(Object name) {
    return 'Möchtest du „$name“ wirklich löschen? Alle Erinnerungen und Fotos gehen dabei verloren.';
  }

  @override
  String get poiFromTouristDatabase => 'Aus der touristischen Datenbank';

  @override
  String get poiLoadingOnlineDetails => 'Online-Details werden geladen...';

  @override
  String get poiLoadingDetails => 'Details werden geladen…';

  @override
  String get poiMemories => 'Erinnerungen';

  @override
  String get poiNoCachedDescriptionTitle =>
      'Noch keine zwischengespeicherte Ortsbeschreibung.';

  @override
  String get poiNoCachedDescriptionBody =>
      'Stelle eine Verbindung her, um weitere Details aus Onlinequellen zu laden.';

  @override
  String get poiNoMemoriesYet => 'Noch keine Erinnerungen';

  @override
  String poiPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '1 Foto',
    );
    return '$_temp0';
  }

  @override
  String get poiPlanned => 'Geplant';

  @override
  String get poiQuickAdd => 'Schnell speichern';

  @override
  String get poiReadMore => 'Mehr lesen';

  @override
  String get poiShowLess => 'Weniger anzeigen';

  @override
  String get poiVisitPlanTitle => 'Besuchsplan';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name → $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return '$currentStatus kann nicht in $targetStatus geändert werden.';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeName enthält Erinnerungen. Der Status kann daher nicht entfernt werden.';
  }

  @override
  String get poiTouristSpot => 'Sehenswürdigkeit';

  @override
  String get poiTypeFood => 'Essen';

  @override
  String get poiTypeGeneral => 'Gemischt';

  @override
  String get poiTypeLandmark => 'Wahrzeichen';

  @override
  String get poiTypeMarket => 'Markt';

  @override
  String get poiTypeMonument => 'Denkmal';

  @override
  String get poiTypeMuseum => 'Museum';

  @override
  String get poiTypeNature => 'Natur';

  @override
  String get poiTypeOther => 'Sonstiges';

  @override
  String get poiTypePark => 'Park';

  @override
  String get poiTypePlaceMemoryAnchor => 'Ort';

  @override
  String get poiTypeReligious => 'Religiös';

  @override
  String get poiVisited => 'Besucht';

  @override
  String get poiWishlist => 'Merkliste';

  @override
  String get quickAddAutoTitleHint =>
      'Wird automatisch aus dem Ortsnamen erstellt.';

  @override
  String get quickAddAddDetails => 'Details hinzufügen';

  @override
  String get quickAddAutoTitleLabel => 'Wird gespeichert als';

  @override
  String get quickAddChangePhoto => 'Ändern';

  @override
  String get quickAddChooseFromGallery => 'Aus Galerie wählen';

  @override
  String get quickAddChoosePhoto => 'Foto hinzufügen';

  @override
  String get quickAddDefaultTitle => 'Erinnerung';

  @override
  String get quickAddNoteHelper => 'Eine kurze Notiz genügt.';

  @override
  String get quickAddNoteHint => 'Notiz schreiben (optional)';

  @override
  String get quickAddNoteTitle => 'Was ist passiert?';

  @override
  String get quickAddPhotoHint => 'Foto hinzufügen (optional)';

  @override
  String get quickAddPhotoTitle => 'Foto';

  @override
  String get quickAddRating => 'Bewertung';

  @override
  String get quickAddRatingTitle => 'Schnelle Bewertung';

  @override
  String get quickAddRemovePhoto => 'Foto entfernen';

  @override
  String get quickAddSaveMemory => 'Erinnerung sichern';

  @override
  String get quickAddSaved => 'Erinnerung gesichert.';

  @override
  String get quickAddSaving => 'Wird gesichert…';

  @override
  String get quickAddSubtitle =>
      'Halte den Moment jetzt fest. Details kannst du später ergänzen.';

  @override
  String get quickAddTags => 'Schnelle Tags';

  @override
  String get quickAddTakePhoto => 'Foto aufnehmen';

  @override
  String get quickAddTitle => 'Schnellspeichern';

  @override
  String get quickMemorySheetNoDestinations => 'Keine Reiseziele gefunden';

  @override
  String get quickMemorySheetNoPois => 'Keine Orte gefunden';

  @override
  String get quickMemorySheetSearchHint => 'Reiseziele oder Orte durchsuchen';

  @override
  String get quickMemorySheetSelectLocationFirst =>
      'Wähle zuerst ein Land oder Reiseziel.';

  @override
  String get quickMemorySheetTitle => 'Erinnerung hinzufügen';

  @override
  String get memoryPlacePickerPlaceTitle => 'Ort auswählen';

  @override
  String get memoryPlacePickerDestinationTitle => 'Reiseziel auswählen';

  @override
  String get memoryPlacePickerCountryTitle => 'Land auswählen';

  @override
  String get memoryPlacePickerWorldSubtitle => 'Weltweit';

  @override
  String get quickMemorySheetWithoutPoi => 'Ohne Ort hinzufügen';

  @override
  String get quickMemorySheetWithoutPoiHint =>
      'Wähle einen Ort, füge einen neuen hinzu oder fahre ohne Ort fort.';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return 'Ort konnte nicht geöffnet werden: $error';
  }

  @override
  String get searchCountriesLabel => 'Länder';

  @override
  String searchCountryNotFound(Object countryId) {
    return 'Land $countryId nicht gefunden';
  }

  @override
  String get searchDiscoveryTip => 'Archiv und Karte werden durchsucht.';

  @override
  String get searchHint =>
      'Erinnerungen, Reisen, Reiseziele oder Orte durchsuchen';

  @override
  String get searchLoad => 'Laden';

  @override
  String searchNoLocalResultsFor(Object query) {
    return 'Keine lokalen Ergebnisse für „$query“';
  }

  @override
  String searchNoResultsFor(Object query) {
    return 'Keine Ergebnisse für „$query“';
  }

  @override
  String get searchNoVisitedCountries => 'Noch keine besuchten Länder';

  @override
  String get searchOpen => 'Öffnen';

  @override
  String searchPlaceAdded(Object name) {
    return '$name hinzugefügt.';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    return '$name hinzugefügt. $count Orte geladen.';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name existiert bereits.';
  }

  @override
  String get searchDestinationsLabel => 'Reiseziele';

  @override
  String get searchPoisLabel => 'Orte';

  @override
  String searchPopulation(Object population) {
    return 'Einw.: $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => 'Denkmal';

  @override
  String get searchQuickChipMuseum => 'Museum';

  @override
  String get searchQuickChipParis => 'Paris';

  @override
  String get searchQuickChipTurkey => 'Türkei';

  @override
  String get searchQuickSearch => 'Schnellsuche';

  @override
  String get searchTitle => 'Suche';

  @override
  String get searchRecentSearches => 'Letzte Suchanfragen';

  @override
  String get searchRemoveRecent => 'Letzte Suche entfernen';

  @override
  String get searchStartExploring => 'Beginne, deine Karte zu erkunden';

  @override
  String get searchVisitedCountries => 'Besuchte Länder';

  @override
  String searchVisitedCountriesCount(int count) {
    return 'Besuchte Länder ($count)';
  }

  @override
  String get settingsBackup => 'Sicherung';

  @override
  String get settingsContentSubtitle =>
      'Ortsbeschreibungen bevorzugen die App-Sprache und fallen dann auf Englisch zurück.';

  @override
  String get settingsContentTitle => 'Inhaltssprache';

  @override
  String get settingsDebugDatabase => 'Debug-Datenbank';

  @override
  String get settingsGlobeDay => 'Tag';

  @override
  String get settingsGlobeNight => 'Nacht';

  @override
  String get settingsGlobeSubtitle =>
      'Lege fest, ob der 3D-Globus im Tag- oder Nachtmodus startet.';

  @override
  String get settingsGlobeTitle => 'Globus-Ansicht';

  @override
  String get settingsImportMemories => 'Erinnerungen importieren';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageEnglish => 'Englisch';

  @override
  String get settingsLanguageFrench => 'Französisch';

  @override
  String get settingsLanguageGerman => 'Deutsch';

  @override
  String get settingsLanguageJapanese => '日本語';

  @override
  String get settingsLanguageKorean => '한국어';

  @override
  String get settingsLanguagePortuguese => 'Portugiesisch';

  @override
  String get settingsLanguageSpanish => 'Spanisch';

  @override
  String get settingsLanguageSubtitle =>
      'Wähle System oder eine unterstützte Sprache für die Oberfläche.';

  @override
  String get settingsLanguageSystem => 'Gerätesprache';

  @override
  String get settingsLanguageTitle => 'App-Sprache';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsTitle => 'Einstellungen';

  @override
  String get settingsToolsTitle => 'Werkzeuge';

  @override
  String get statsActivityTitle => 'Aktivität';

  @override
  String get statsDestinationsCount => 'Reiseziele';

  @override
  String statsDestinationCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Reiseziele',
      one: '1 Reiseziel',
    );
    return '$_temp0';
  }

  @override
  String get statsCountriesCount => 'Länder';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '$visited von $total Ländern';
  }

  @override
  String get statsCoverageTitle => 'Abdeckung';

  @override
  String get statsCurrentStreak => 'Aktuelle Serie';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Tage',
      one: '1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => 'Debug-Datenbank';

  @override
  String get statsLongestStreak => 'Längste Serie';

  @override
  String get statsMemoriesCount => 'Erinnerungen';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen',
      one: '1 Erinnerung',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => 'Monatlicher Verlauf';

  @override
  String get statsMostActiveMonth => 'Aktivster Monat';

  @override
  String get statsMostPhotographedTitle => 'Am häufigsten fotografiert';

  @override
  String get statsNoMemoriesSubtitle =>
      'Füge Erinnerungen hinzu, um Aktivitäten und Reisemuster zu sehen.';

  @override
  String get statsNoMemoriesTitle => 'Deine Einblicke erscheinen hier';

  @override
  String get statsOverviewTitle => 'Überblick';

  @override
  String statsPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '1 Foto',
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
      other: '$count Orte',
      one: '1 Ort',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => 'Orte';

  @override
  String get statsPlanned => 'Geplant';

  @override
  String get statsRecentlyVisited => 'Zuletzt besucht';

  @override
  String get statsSettingsTooltip => 'Einstellungen öffnen';

  @override
  String get statsStreaksTitle => 'Serien';

  @override
  String get statsThisMonth => 'Diesen Monat';

  @override
  String get statsThisYear => 'Dieses Jahr';

  @override
  String get statsTitle => 'Einblicke';

  @override
  String get statsTopCategoriesTitle => 'Top-Kategorien';

  @override
  String get statsTopDestinationsTab => 'Reiseziele';

  @override
  String get statsTopListEmpty =>
      'Füge mehr Erinnerungen hinzu, um deine Rangliste zu sehen.';

  @override
  String get statsTopPlacesTab => 'Orte';

  @override
  String get statsTopSpotsTitle => 'Top-Orte';

  @override
  String get statsVisited => 'Besucht';

  @override
  String get statsWishlist => 'Merkliste';

  @override
  String get statsWorldCoverage => 'Weltweite Abdeckung';

  @override
  String get travelMapDetails => 'Mehr dazu';

  @override
  String get travelMapLoadingPois => 'Orte werden geladen…';

  @override
  String get travelMapPlaceNotFound => 'Ort nicht gefunden';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Orte',
      one: '1 Ort',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    return '$count Orte geladen';
  }

  @override
  String get travelMapSearchHint => 'Orte suchen';

  @override
  String get travelPlaceFilterAll => 'Alle';

  @override
  String get destinationLoadingPlacesSubtitle =>
      'Orte an diesem Reiseziel werden geladen.';

  @override
  String get travelPlaceLoadingPoisTitle => 'Orte werden geladen...';

  @override
  String get travelPlaceNoPlacesFoundTitle => 'Keine Orte gefunden';

  @override
  String get travelPlaceNoPoisSubtitle =>
      'Noch keine Orte verfügbar. Zum Aktualisieren nach unten ziehen.';

  @override
  String get travelPlaceRefreshingPois => 'POIs werden aktualisiert...';

  @override
  String get travelPlaceSearchHint => 'Orte suchen';

  @override
  String get destinationTitleFallback => 'Reiseziel';

  @override
  String get commonCreate => 'Erstellen';

  @override
  String get commonEdit => 'Bearbeiten';

  @override
  String get commonRemove => 'Entfernen';

  @override
  String get commonSave => 'Speichern';

  @override
  String get tripLabel => 'Reise';

  @override
  String get tripsLabel => 'Reisen';

  @override
  String get tripNewDialogTitle => 'Neue Reise';

  @override
  String get tripEditDialogTitle => 'Reise bearbeiten';

  @override
  String get tripTitleHint => 'Reisetitel';

  @override
  String get tripSelectTitle => 'Reise auswählen';

  @override
  String get tripNew => 'Neue Reise';

  @override
  String get tripBrowse => 'Reisen durchsuchen';

  @override
  String get tripRecent => 'Letzte Reisen';

  @override
  String get tripsSearchHint => 'Reisen suchen';

  @override
  String get tripsEmptyTitle => 'Noch keine Reisen';

  @override
  String get tripsEmptySubtitle =>
      'Erstelle deine erste Reise, um Erinnerungen zu gruppieren.';

  @override
  String get tripsSearchEmptyTitle => 'Keine passenden Reisen';

  @override
  String get tripsSearchEmptySubtitle =>
      'Versuche einen anderen Titel oder lösche die Suche.';

  @override
  String get tripNoMemories => 'Noch keine Erinnerungen';

  @override
  String get tripDeleteTitle => 'Reise in den Papierkorb verschieben?';

  @override
  String get tripDeleteBody =>
      'Die Reise bleibt 30 Tage im Papierkorb. Ihre Erinnerungen bleiben in deiner Sammlung.';

  @override
  String get tripNotFound => 'Reise nicht gefunden';

  @override
  String get tripMemoriesTitle => 'Erinnerungen';

  @override
  String get tripChangeCover => 'Cover ändern';

  @override
  String tripCreatedOn(Object date) {
    return 'Erstellt am $date';
  }

  @override
  String get tripCreateBook => 'Reisebuch erstellen';

  @override
  String get tripSummary => 'Reiseübersicht';

  @override
  String get tripDateRange => 'Zeitraum';

  @override
  String get tripDateStart => 'Beginn';

  @override
  String get tripDateEnd => 'Ende';

  @override
  String get tripEditMemories => 'Erinnerungen bearbeiten';

  @override
  String get tripMemoryRemoved => 'Erinnerung aus der Reise entfernt';

  @override
  String get tripAddExistingMemory => 'Erinnerung hinzufügen';

  @override
  String get tripChooseMemory => 'Erinnerung auswählen';

  @override
  String get tripChooseMemorySubtitle =>
      'Füge eine vorhandene Erinnerung zu dieser Reise hinzu. Erinnerungen aus einer anderen Reise werden hierher verschoben.';

  @override
  String get tripMemoryAdded => 'Erinnerung zur Reise hinzugefügt.';

  @override
  String get tripNoAvailableMemories => 'Keine Erinnerung verfügbar';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      'Alle Erinnerungen in deiner Sammlung gehören bereits zu dieser Reise.';

  @override
  String get tripNoPhotos => 'Noch keine Fotos';

  @override
  String get tripCoverPickerTitle => 'Titelbild auswählen';

  @override
  String get tripCoverPickerSubtitle => 'Wähle ein Foto aus dieser Reise.';

  @override
  String get tripTravelBookSoon => 'Reisebuch ist hier bald verfügbar.';

  @override
  String get tripFilterEmpty =>
      'Noch keine Erinnerungen für diesen Reisefilter.';

  @override
  String get tripFilterClear => 'Reisefilter zurücksetzen';

  @override
  String get tripAllMemories => 'Alle Erinnerungen';

  @override
  String get triplessMemories => 'Erinnerungen ohne Reise';

  @override
  String get statsTopTripsTitle => 'Top-Reisen';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen',
      one: '$count Erinnerung',
    );
    return '$_temp0';
  }

  @override
  String tripPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '$count Foto',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Orte',
      one: '$count Ort',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => 'Karte teilen';

  @override
  String get shareMapFormatSection => 'Format';

  @override
  String get shareMapThemeSection => 'Erscheinungsbild';

  @override
  String get shareMapLayersSection => 'Ebenen';

  @override
  String get shareMapStatsSection => 'Statistiken';

  @override
  String get shareMapTitleSection => 'Titel';

  @override
  String get shareMapFormatPost => 'Beitrag';

  @override
  String get shareMapFormatStory => 'Geschichte';

  @override
  String get shareMapThemeDark => 'Dunkel';

  @override
  String get shareMapThemeLight => 'Hell';

  @override
  String get shareMapExplored => 'Erkundet';

  @override
  String get shareMapDefaultTitle => 'Meine Reisekarte';

  @override
  String get shareMapSave => 'Speichern';

  @override
  String get shareMapShare => 'Teilen';

  @override
  String get shareMapSavedToGallery => 'In der Galerie gespeichert';

  @override
  String get shareMapExportFailed =>
      'Die Karte konnte nicht exportiert werden. Versuche es erneut.';

  @override
  String get shareMapCtaTitle => 'Teile deine Reisekarte';

  @override
  String get shareMapCtaSubtitle => 'Erstelle ein Kartenposter zum Teilen';

  @override
  String get galleryTitle => 'Fotogalerie';

  @override
  String get galleryAllPhotos => 'Alle Fotos';

  @override
  String get galleryAll => 'Alle';

  @override
  String get galleryFilterCountry => 'Land';

  @override
  String get galleryFilterDestination => 'Reiseziel';

  @override
  String get galleryFilterPlace => 'Ort';

  @override
  String get galleryFilterTrip => 'Reise';

  @override
  String get galleryFilterSearchHint => 'Filter suchen';

  @override
  String get galleryFilterNoResults => 'Keine passenden Optionen.';

  @override
  String get galleryEmptyTitle => 'Noch keine Fotos';

  @override
  String get galleryEmptySubtitle =>
      'Füge einer Erinnerung Fotos hinzu, damit sie hier erscheinen.';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return 'Keine Fotos für $name';
  }

  @override
  String get galleryFilteredEmptySubtitle => 'Versuche einen anderen Filter.';

  @override
  String get galleryClearFilter => 'Filter löschen';

  @override
  String get galleryLoadMoreFailed => 'Fotos konnten nicht geladen werden.';

  @override
  String get galleryViewerNotFound => 'Dieses Foto ist nicht mehr verfügbar.';

  @override
  String get galleryViewerInfo => 'Fotoinfo';

  @override
  String get galleryViewerMemory => 'Erinnerung';

  @override
  String get galleryViewerExternalMapsMessage =>
      'Dadurch werden die gespeicherten Koordinaten in einer anderen Karten-App außerhalb von Travel Archive geöffnet.';

  @override
  String get galleryViewerShowOnMap => 'Auf Karte anzeigen';

  @override
  String get galleryViewerMapAction => 'In Karten öffnen';

  @override
  String get galleryViewerMapFailed => 'Karten konnten nicht geöffnet werden.';

  @override
  String get externalMapsDialogTitle => 'Externe Karten-App öffnen?';

  @override
  String get offlineMapNotice =>
      'Du verwendest eine heruntergeladene Karte. Online-Aktualisierungen werden nicht angezeigt.';

  @override
  String get travelBookPreviewTitle => 'Reisebuch';

  @override
  String get travelBookEmptyTitle => 'Noch keine Buchseiten';

  @override
  String get travelBookEmptySubtitle =>
      'Füge mindestens eine Erinnerung hinzu, um aus dieser Reise ein Buch zu machen.';

  @override
  String get travelBookSummaryTitle => 'Reiseübersicht';

  @override
  String get travelBookMemories => 'Erinnerungen';

  @override
  String get travelBookPhotos => 'Fotos';

  @override
  String get travelBookPlaces => 'Orte';

  @override
  String get travelBookCountries => 'Länder';

  @override
  String get travelBookSavePdf => 'PDF speichern';

  @override
  String get travelBookSharePdf => 'PDF teilen';

  @override
  String get travelBookSavingPdf => 'PDF wird vorbereitet…';

  @override
  String get travelBookPdfSaved => 'PDF gespeichert.';

  @override
  String get travelBookPdfFailed => 'PDF konnte nicht exportiert werden.';

  @override
  String get travelBookLoading => 'Dein Buch wird erstellt…';

  @override
  String get travelBookBackCover => 'Erstellt mit Travel Archive';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return 'Seite $current von $total';
  }

  @override
  String get travelBookCreateTitle => 'Reisebuch erstellen';

  @override
  String get travelBookCreateFailed =>
      'Das Reisebuch konnte nicht erstellt werden.';

  @override
  String get travelBookJourneyMapTitle => 'Reisekarte';

  @override
  String get travelBookUnavailableTitle => 'Reisebuch nicht verfügbar';

  @override
  String get travelBookUnavailableSubtitle =>
      'Diese Reise konnte nicht zur Buchgenerierung geladen werden.';

  @override
  String get travelBookNoTripMemoriesTitle => 'Noch keine Reiseerinnerungen';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      'Fügen Sie dieser Reise mindestens eine Erinnerung hinzu, bevor Sie ein Reisebuch erstellen.';

  @override
  String get travelBookBackToTrip => 'Zurück zur Reise';

  @override
  String get travelBookWizardChooseMemoriesTitle => 'Erinnerungen auswählen';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      'Verwende alle Erinnerungen oder wähle aus, welche ins Buch gehören.';

  @override
  String get travelBookWizardChooseThemeTitle => 'Wählen Sie Thema';

  @override
  String get travelBookWizardChooseThemeSubtitle =>
      'Wählen Sie die visuelle Richtung für das generierte Buch.';

  @override
  String get travelBookWizardPickCoverTitle => 'Cover auswählen';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      'Wähle ein Coverfoto oder lass Travel Archive eines auswählen.';

  @override
  String get travelBookWizardAddSubtitleTitle => 'Untertitel hinzufügen';

  @override
  String get travelBookWizardAddSubtitleSubtitle =>
      'Fügen Sie optional einen kurzen Untertitel für das Deckblatt hinzu.';

  @override
  String get travelBookWizardMapPagesTitle => 'Kartenseiten';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      'Entscheiden Sie, ob in das Buch intelligente Reisekartenseiten eingefügt werden sollen.';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return '$memories Erinnerungen ausgewählt · $photos Fotos verfügbar';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle =>
      'Nutzen Sie alle Reiseerinnerungen';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      'Deaktivieren Sie diese Option, um bestimmte Erinnerungen für das Buch zu kuratieren.';

  @override
  String get travelBookWizardAllIncludedTitle =>
      'Alles aus der Reise ist enthalten';

  @override
  String get travelBookWizardAllIncludedSubtitle =>
      'Du kannst die Auswahl ändern, bevor du das Buch erstellst.';

  @override
  String get travelBookWizardNoPhotosTitle => 'Keine Fotos in dieser Auswahl';

  @override
  String get travelBookWizardNoPhotosSubtitle =>
      'Du kannst das Buch jetzt erstellen und später ein Cover wählen.';

  @override
  String get travelBookWizardCoverSubtitleLabel => 'Cover-Untertitel';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      'Optional. Verwenden Sie dies für eine kurze Stimmung, Jahreszeit oder Kontextzeile.';

  @override
  String get travelBookWizardCoverSubtitleHint =>
      'Beispiel: Eine ruhige Woche am Wasser';

  @override
  String get travelBookWizardNoSubtitle => 'Kein Untertitel';

  @override
  String get travelBookWizardInsertMapPagesTitle =>
      'Fügen Sie intelligente Kartenseiten ein';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      'Füge Routenkarten hinzu, wenn die Reise genügend Strecke umfasst.';

  @override
  String get travelBookWizardGenerationSummaryTitle =>
      'Zusammenfassung der Generation';

  @override
  String get travelBookWizardCoverAutoNoPhoto =>
      'Automatisch (kein Foto ausgewählt)';

  @override
  String get travelBookWizardCoverAuto => 'Automatisch';

  @override
  String get travelBookWizardCoverCustomPhoto => 'Benutzerdefiniertes Foto';

  @override
  String get travelBookWizardMapsEnabled => 'Ermöglicht';

  @override
  String get travelBookWizardMapsDisabled => 'Deaktiviert';

  @override
  String get travelBookDatesUnavailable => 'Termine nicht verfügbar';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return 'Schritt $current von $total';
  }

  @override
  String get travelBookWizardBack => 'Zurück';

  @override
  String get travelBookWizardNext => 'Nächste';

  @override
  String get travelBookWizardCreateBook => 'Buch erstellen';

  @override
  String get travelBookThemeMinimalName => 'Minimalistisch';

  @override
  String get travelBookThemeMinimalDescription =>
      'Sauber, modern und zurückhaltend. Ideal für gestochen scharfe Bücher mit Fotobeleuchtung.';

  @override
  String get travelBookThemeVintageName => 'Jahrgang';

  @override
  String get travelBookThemeVintageDescription =>
      'Wärmer und archivarischer, mit weicherem Rahmen und Papiergefühl.';

  @override
  String get travelBookThemeModernMagazineName => 'Modernes Magazin';

  @override
  String get travelBookThemeModernMagazineDescription =>
      'Schärferer, redaktioneller und höherer Kontrast für kräftigere Layouts.';

  @override
  String get travelBookAutomaticCoverTitle => 'Automatische Abdeckung';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      'Verwende das Reisecover oder lass Travel Archive ein Foto auswählen.';

  @override
  String get travelBookSelectedMemoryPhoto => 'Ausgewähltes Erinnerungsfoto';

  @override
  String travelBookPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '1 Foto',
    );
    return '$_temp0';
  }

  @override
  String travelBookMemoriesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen ausgewählt',
      one: '1 Erinnerung ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => 'Reisebuch bearbeiten';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Reisebuch mit $count Warnungen neu erstellt.',
      one: 'Reisebuch mit 1 Warnung neu erstellt.',
      zero: 'Reisebuch neu erstellt.',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed =>
      'Das Reisebuch konnte nicht neu generiert werden.';

  @override
  String get travelBookReorderFailed =>
      'Die Seiten konnten nicht neu angeordnet werden.';

  @override
  String get travelBookManualMemoryPageAdded =>
      'Manuelle Erinnerungsseite hinzugefügt.';

  @override
  String get travelBookManualMapPageAdded =>
      'Manuelle Kartenseite hinzugefügt.';

  @override
  String get travelBookManualQuotePageAdded => 'Textseite hinzugefügt.';

  @override
  String get travelBookAddPageFailed =>
      'Die Seite konnte nicht hinzugefügt werden.';

  @override
  String get travelBookAddQuotePageDialogTitle => 'Textseite hinzufügen';

  @override
  String get travelBookAddQuotePageDialogHint => 'Schreibe deinen Text';

  @override
  String get travelBookAddQuotePlaceholder => 'Schreibe deinen Text.';

  @override
  String get travelBookProjectNotFoundTitle => 'Reisebuch nicht gefunden';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      'Möglicherweise wurde dieses Projekt entfernt oder die Generierung wurde nie abgeschlossen.';

  @override
  String get travelBookBackToTrips => 'Zurück zu Reisen';

  @override
  String get travelBookPagesTitle => 'Seiten';

  @override
  String get travelBookSavingOrder => 'Reihenfolge wird gesichert…';

  @override
  String get travelBookNoPagesGenerated => 'Noch keine Seiten.';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Seiten',
      one: '1 Seite',
      zero: 'Keine Seiten',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => 'Karten an';

  @override
  String get travelBookMapsOff => 'Karten aus';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories Erinnerungen ausgewählt',
      one: '1 Erinnerung ausgewählt',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos Fotos bereit',
      one: '1 Foto bereit',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories =>
      'Ausgewählte Erinnerungen und Fotos werden geladen…';

  @override
  String get travelBookSourceMemoriesLoadFailed =>
      'Die ausgewählten Erinnerungen konnten nicht geladen werden.';

  @override
  String get travelBookRegenerateAll => 'Alle neu erstellen';

  @override
  String get travelBookAddPageTitle => 'Seite hinzufügen';

  @override
  String get travelBookAddPageButton => 'Hinzufügen';

  @override
  String get travelBookExportPdf => 'Als PDF exportieren';

  @override
  String get travelBookInspect => 'Überprüfen';

  @override
  String get travelBookManualTag => 'Eigene Seite';

  @override
  String get travelBookAddMemoryPageTitle => 'Erinnerungsseite';

  @override
  String get travelBookAddMemoryPageSubtitle =>
      'Erstelle eine Seite aus einer der ausgewählten Erinnerungen.';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle =>
      'Die ausgewählten Erinnerungen enthalten keine Fotos für eine Erinnerungsseite.';

  @override
  String get travelBookAddMapPageTitle => 'Kartenseite';

  @override
  String get travelBookAddMapPageSubtitle =>
      'Füge eine Routenübersicht aus den ausgewählten Erinnerungen hinzu.';

  @override
  String get travelBookAddMapPageDisabledSubtitle =>
      'Für eine Kartenseite sind keine Koordinatendaten verfügbar.';

  @override
  String get travelBookAddQuotePageTitle => 'Textseite';

  @override
  String get travelBookAddQuotePageSubtitle =>
      'Füge freien Text zwischen Erinnerungskapiteln ein.';

  @override
  String get travelBookChooseMemory => 'Erinnerung auswählen';

  @override
  String get travelBookChoosePhoto => 'Foto auswählen';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return 'Foto-Slot $slot';
  }

  @override
  String get travelBookTapChoosePhoto => 'Tippen Sie, um ein Foto auszuwählen';

  @override
  String get travelBookUserSelectedPhoto => 'Vom Benutzer ausgewähltes Foto';

  @override
  String get travelBookGeneratedPhoto => 'Erstelltes Foto';

  @override
  String get travelBookReset => 'Zurücksetzen';

  @override
  String get travelBookPageInspectorTitle => 'Seitendetails';

  @override
  String get travelBookTemplateSectionTitle => 'Vorlage';

  @override
  String get travelBookPhotosSectionTitle => 'Fotos';

  @override
  String get travelBookTextSectionTitle => 'Text';

  @override
  String get travelBookRemovePage => 'Seite entfernen';

  @override
  String get travelBookSaveChangesFailed =>
      'Seitenänderungen konnten nicht gespeichert werden.';

  @override
  String travelBookEditFieldTitle(Object field) {
    return 'Bearbeiten Sie $field';
  }

  @override
  String get travelBookRemovePageTitle => 'Seite entfernen?';

  @override
  String get travelBookRemovePageSubtitle =>
      'Diese Seite wird aus dem Buch entfernt. Sie können später eine neue hinzufügen.';

  @override
  String get travelBookTemplateCoverHero => 'Coverheld';

  @override
  String get travelBookTemplateSummary => 'Zusammenfassung';

  @override
  String get travelBookTemplateFullBleed => 'Vollblut';

  @override
  String get travelBookTemplateHeroCaption =>
      'Großes Foto mit Bildunterschrift';

  @override
  String get travelBookTemplateDuo => 'Zweierlayout';

  @override
  String get travelBookTemplateQuad => 'Viererraster';

  @override
  String get travelBookTemplateMap => 'Karte';

  @override
  String get travelBookTemplateQuote => 'Text';

  @override
  String get travelBookTemplateBack => 'Zurück';

  @override
  String get travelBookFieldTitle => 'Titel';

  @override
  String get travelBookFieldSubtitle => 'Untertitel';

  @override
  String get travelBookFieldDate => 'Datum';

  @override
  String get travelBookFieldNote => 'Notiz';

  @override
  String get travelBookFieldQuote => 'Text';

  @override
  String get travelBookFieldLocation => 'Standort';

  @override
  String get travelBookFieldBranding => 'Markenzeichen';

  @override
  String get travelBookStatusDraft => 'Entwurf';

  @override
  String get travelBookStatusGenerating => 'Generieren';

  @override
  String get travelBookStatusReady => 'Bereit';

  @override
  String get travelBookStatusExporting => 'Exportieren';

  @override
  String get travelBookStatusFailed => 'Fehlgeschlagen';

  @override
  String get travelBookPageKindCover => 'Abdeckung';

  @override
  String get travelBookPageKindSummary => 'Zusammenfassung';

  @override
  String get travelBookPageKindMemory => 'Erinnerung';

  @override
  String get travelBookPageKindMap => 'Karte';

  @override
  String get travelBookPageKindQuote => 'Text';

  @override
  String get travelBookPageKindBack => 'Zurück';

  @override
  String get travelBookExportSaveSubtitle =>
      'Speichere das fertige Buch als PDF auf diesem Gerät.';

  @override
  String get travelBookExportShareSubtitle =>
      'Erstellen Sie eine temporäre PDF-Datei und öffnen Sie das Systemfreigabeblatt.';

  @override
  String get permissionLocationTitle => 'Standortzugriff';

  @override
  String get permissionLocationWhy => 'Warum wir deinen Standort brauchen:';

  @override
  String get permissionLocationNearby => 'Orte in deiner Nähe anzeigen';

  @override
  String get permissionLocationAccurateMemories =>
      'Erinnerungen mit genauen Standorten speichern';

  @override
  String get permissionLocationFasterMemories =>
      'Dir helfen, Erinnerungen schneller zu erstellen';

  @override
  String get permissionLocationPrivacy =>
      'Dein Standort wird auf diesem Gerät verwendet, um Orte in der Nähe anzuzeigen.';

  @override
  String get permissionNotNow => 'Nicht jetzt';

  @override
  String get permissionPhotoTitle => 'Fotozugriff';

  @override
  String get permissionPhotoWhy => 'Warum wir Fotozugriff brauchen:';

  @override
  String get permissionPhotoImportPast => 'Ausgewählte Reisefotos importieren';

  @override
  String get permissionPhotoAddToMemories =>
      'Fotos zu deinen Erinnerungen hinzufügen';

  @override
  String get permissionPhotoBackupRestore =>
      'Fotos beim Sichern und Wiederherstellen einschließen';

  @override
  String get permissionPhotoPrivacy =>
      'Fotos bleiben auf diesem Gerät, sofern du sie nicht sicherst oder teilst.';

  @override
  String get countrySurfaceRegions => 'Regionen';

  @override
  String get countrySurfaceDestinations => 'Reiseziele';

  @override
  String get travelMapGettingLocation => 'Standort wird abgerufen...';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      'Du befindest dich außerhalb dieses Reiseziels. Berühre und halte die Karte, um einen Ort hinzuzufügen.';

  @override
  String travelMapNewPlacesFound(int count) {
    return 'Neue Orte gefunden: $count';
  }

  @override
  String get travelMapPoiAlreadySaved => 'Bereits gespeichert';

  @override
  String get commonUndo => 'Rückgängig';

  @override
  String get commonRedo => 'Wiederholen';

  @override
  String get commonClose => 'Schließen';

  @override
  String get a11yPreviousPhoto => 'Vorheriges Foto';

  @override
  String get a11yNextPhoto => 'Nächstes Foto';

  @override
  String get a11yZoomIn => 'Vergrößern';

  @override
  String get a11yZoomOut => 'Verkleinern';

  @override
  String get a11yResetZoom => 'Zoom zurücksetzen';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current von $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return '$percent % Zoom';
  }

  @override
  String get a11yBrowseCountries => 'Länder durchsuchen';

  @override
  String get a11yBrowseList => 'Liste durchsuchen';

  @override
  String get a11yShowOnMap => 'Auf Karte anzeigen';

  @override
  String get a11yOpenCountry => 'Land öffnen';

  @override
  String get a11yMapView => 'Kartenansicht';

  @override
  String get a11yMapViewHint => 'Orte als Liste durchsuchen.';

  @override
  String get a11yExpandList => 'Liste erweitern';

  @override
  String get a11yCollapseList => 'Liste einklappen';

  @override
  String get a11yMoveUp => 'Nach oben verschieben';

  @override
  String get a11yMoveDown => 'Nach unten verschieben';

  @override
  String get a11ySelected => 'Ausgewählt';

  @override
  String get a11yCountryListTitle => 'Länder';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Länder',
      one: '1 Land',
      zero: 'Keine Länder',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => 'Entdecke deine Welt';

  @override
  String get atlasTopSubtitle =>
      'Deine Erinnerungen werden auf der Karte lebendig.';

  @override
  String get atlasSearchTooltip => 'Suchen';

  @override
  String get atlasTuneTooltip => 'Ansicht wechseln';

  @override
  String get atlasModeDay => 'Tagesmodus';

  @override
  String get atlasModeNight => 'Nachtmodus';

  @override
  String get atlasCountryCta => 'Entdecken';

  @override
  String get geographicInfoCta => 'Reiseführer ansehen';

  @override
  String get geographicInfoCountryTitle => 'Länderführer';

  @override
  String get geographicInfoGuideTitle => 'Reiseführer';

  @override
  String get geographicInfoDestinationTitle => 'Reiseführer';

  @override
  String get geographicInfoCountryLabel => 'Land';

  @override
  String get geographicInfoDestinationLabel => 'Reiseziel';

  @override
  String geographicInfoNamedGuide(String name) {
    return 'Reiseführer für $name';
  }

  @override
  String get geographicInfoVisitedPlaces => 'Besuchte Orte';

  @override
  String get geographicInfoVisitedDestinations => 'Besuchte Reiseziele';

  @override
  String get geographicInfoExploreMap => 'Auf der Karte entdecken';

  @override
  String get atlasCountryLoading => 'Dein Archiv wird geladen...';

  @override
  String get atlasCountryCopyWithMemories =>
      'Ein Reiseziel voller Erinnerungen.';

  @override
  String get atlasCountryCopyPlanned => 'Ein neues Reiseziel in deinen Plänen.';

  @override
  String get atlasCountryCopyWishlist =>
      'Einer der Orte, die du eines Tages sehen möchtest.';

  @override
  String get atlasCountryCopyEmpty =>
      'Deine Erinnerungen aus diesem Land werden hier erscheinen.';

  @override
  String get atlasCountryMetricMemories => 'Erinnerungen';

  @override
  String get atlasCountryMetricDestinations => 'Reiseziele';

  @override
  String get atlasCountryMetricPlaces => 'Orte';

  @override
  String get memoryDeleteWarning =>
      'Diese Erinnerung bleibt 30 Tage im Papierkorb. In dieser Zeit kannst du sie wiederherstellen.';

  @override
  String get memoryMoveToTrashTitle =>
      'Diese Erinnerung in den Papierkorb verschieben?';

  @override
  String get memoryMovedToTrash => 'Erinnerung in den Papierkorb verschoben.';

  @override
  String get memoryRestoreFailed =>
      'Die Erinnerung konnte nicht wiederhergestellt werden.';

  @override
  String get memoryPhotoRemoved => 'Foto aus dieser Erinnerung entfernt.';

  @override
  String get memoryPhotoRestoreFailed =>
      'Das Foto konnte nicht wiederhergestellt werden.';

  @override
  String get memoryDestinationLinkRemoved =>
      'Die Ortsverknüpfung wurde entfernt. Das Reiseziel bleibt erhalten.';

  @override
  String get memoryPlaceLinkRestoreFailed =>
      'Der Ortslink konnte nicht wiederhergestellt werden.';

  @override
  String get memoryRemovedFromTrip => 'Erinnerung aus der Reise entfernt.';

  @override
  String get memoryTripLinkRestoreFailed =>
      'Die Verknüpfung mit der Reise konnte nicht wiederhergestellt werden.';

  @override
  String get memoryTripRequired =>
      'Erstellen Sie eine weitere Reise, bevor Sie diese Erinnerung verschieben.';

  @override
  String get memoryMoveToTripTitle => 'Erinnerung in eine Reise verschieben';

  @override
  String get memoryMoveToTripSubtitle =>
      'Die bisherige Zuordnung zur Reise lässt sich wiederherstellen.';

  @override
  String get memoryTripMoved => 'Die Erinnerung wurde in die Reise verschoben.';

  @override
  String get memoryTripAssignmentRestoreFailed =>
      'Die Reisezuordnung konnte nicht wiederhergestellt werden.';

  @override
  String get memoryDeleteFailed =>
      'Die Erinnerung konnte nicht in den Papierkorb verschoben werden.';

  @override
  String get memoryPhotoRemoveFailed =>
      'Das Foto konnte nicht entfernt werden.';

  @override
  String get memoryPlaceLinkRemoveFailed =>
      'Der Ortslink konnte nicht entfernt werden.';

  @override
  String get memoryTripLinkRemoveFailed =>
      'Die Verknüpfung mit der Reise konnte nicht entfernt werden.';

  @override
  String get memoryMoveToTripFailed =>
      'Die Erinnerung konnte nicht verschoben werden.';

  @override
  String get memoryRemoveFromTrip => 'Aus Reise entfernen';

  @override
  String get memoryMoveToAnotherTrip => 'Wechseln Sie zu einer anderen Reise';

  @override
  String get travelBookPageRemoved => 'Seite entfernt.';

  @override
  String get travelBookMovedToTrash =>
      'Reisebuch in den Papierkorb verschoben.';

  @override
  String get travelBookRestoreFailed =>
      'Das Reisebuch konnte nicht wiederhergestellt werden.';

  @override
  String get travelBookPreparingPdf => 'PDF wird vorbereitet…';

  @override
  String exportPdfProgress(Object percent) {
    return 'PDF wird exportiert… $percent %';
  }

  @override
  String get travelBookDeleteTitle =>
      'Reisebuch in den Papierkorb verschieben?';

  @override
  String get travelBookDeleteWarning =>
      'Das Reisebuch, seine Seiten und verknüpften Medien können 30 Tage lang wiederhergestellt werden. Quellreise und Erinnerungen bleiben unverändert.';

  @override
  String get travelBookDeleteFailed =>
      'Das Reisebuch konnte nicht in den Papierkorb verschoben werden.';

  @override
  String get backupMemories => 'Erinnerungen';

  @override
  String backupMemoryCount(int count) {
    return '$count Erinnerungen';
  }

  @override
  String backupTravelBookCount(int count) {
    return '$count Reisebücher';
  }

  @override
  String get backupInProgress => 'Backup wird erstellt…';

  @override
  String get backupPasswordTitle => 'Verschlüsseltes Backup';

  @override
  String get backupPasswordWarning =>
      'Ein Backup mit vergessenem Passwort kann nicht wiederhergestellt werden.';

  @override
  String get backupPasswordRestoreInstruction =>
      'Geben Sie das Passwort ein, um dieses Backup wiederherzustellen.';

  @override
  String get backupErrorPassword => 'Dieses Passwort passt nicht zum Backup.';

  @override
  String get backupErrorUnsupported =>
      'Diese Backup-Version wird nicht unterstützt.';

  @override
  String get backupErrorMissing =>
      'Die ausgewählte Backup-Datei wurde nicht gefunden.';

  @override
  String get backupErrorStorage =>
      'Für diese Aktion ist nicht genügend Speicherplatz frei.';

  @override
  String get backupErrorCorrupted =>
      'Dieses Backup ist beschädigt oder unvollständig.';

  @override
  String get backupErrorGeneric =>
      'Dieses Backup konnte nicht sicher geöffnet werden. Versuchen Sie eine andere Kopie.';

  @override
  String get backupErrorCreateGeneric =>
      'Das Backup konnte nicht erstellt werden. Versuchen Sie es erneut.';

  @override
  String get backupErrorBusy =>
      'Ein anderer Datenvorgang läuft. Versuchen Sie es in Kürze erneut.';

  @override
  String get backupErrorFileAccess =>
      'Die Backup-Datei konnte nicht gelesen oder geschrieben werden. Prüfen Sie den Dateizugriff und den verfügbaren Speicherplatz.';

  @override
  String get backupPasswordLabel => 'Passwort';

  @override
  String get backupConfirmPasswordLabel => 'Passwort bestätigen';

  @override
  String get backupPasswordMismatch => 'Passwörter stimmen nicht überein.';

  @override
  String get backupContinue => 'Weitermachen';

  @override
  String get a11yRevealEntry => 'Passwort anzeigen';

  @override
  String get a11yConcealEntry => 'Passwort verbergen';

  @override
  String get backupProgressPreparing => 'Sicherung wird vorbereitet…';

  @override
  String get backupProgressAddingDatabase => 'Datenbank wird hinzugefügt…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return 'Fotos werden hinzugefügt $current von $total…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return 'Miniaturansichten $current von $total werden hinzugefügt…';
  }

  @override
  String get backupProgressAddingMetadata => 'Metadaten hinzufügen…';

  @override
  String get backupProgressCreatingArchive => 'Backup-Archiv erstellen…';

  @override
  String get backupProgressComplete => 'Sicherung abgeschlossen.';

  @override
  String get backupProgressDerivingKey =>
      'Verschlüsselungsschlüssel erstellen…';

  @override
  String get backupProgressEncrypting => 'Backup verschlüsseln…';

  @override
  String get backupProgressEncrypted => 'Verschlüsseltes Backup abgeschlossen.';

  @override
  String get backupProgressReading => 'Sicherung wird gelesen…';

  @override
  String get backupProgressRestoringDatabase =>
      'Datenbank wird wiederhergestellt…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return 'Fotos $current von $total werden wiederhergestellt…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return 'Miniaturansichten $current von $total werden wiederhergestellt…';
  }

  @override
  String get backupProgressFinalizing =>
      'Wiederherstellung wird abgeschlossen…';

  @override
  String get backupProgressRestoreComplete =>
      'Wiederherstellung abgeschlossen.';

  @override
  String get backupProgressDecrypting => 'Backup wird entschlüsselt…';

  @override
  String get backupProgressVerified => 'Verschlüsseltes Backup verifiziert.';

  @override
  String get travelMapSearchNewPlaces => 'Suchen Sie nach neuen Orten';

  @override
  String get travelMapSwitchTo2d => 'Wechseln Sie zur 2D-Ansicht';

  @override
  String get travelMapSwitchTo3d => 'Wechseln Sie zur 3D-Ansicht';

  @override
  String get travelMapResetNorth => 'Auf Norden zurücksetzen';

  @override
  String get travelMapFocusMyLocation => 'Gehen Sie zu meinem Standort';

  @override
  String get travelMapPlacePinHint =>
      'Bewegen Sie die Karte, um die Stecknadel zu platzieren.';

  @override
  String get travelMapChoosePlaceTitle => 'Ist das der richtige Ort?';

  @override
  String get travelMapChoosePlaceBody =>
      'Wählen Sie einen der auf der Karte angezeigten Orte oder fügen Sie Ihren eigenen Pin hinzu.';

  @override
  String get commonSaved => 'Gespeichert';

  @override
  String get travelMapAtlasDetail => 'Atlas-Details';

  @override
  String get backupCreateEncrypted =>
      'Erstellen Sie ein passwortgeschütztes Backup';

  @override
  String get memoryRemovePhoto => 'Foto aus der Erinnerung entfernen';

  @override
  String get tripCoverChanged => 'Reiseschutz geändert.';

  @override
  String get tripCoverChangeFailed =>
      'Das Reisecover konnte nicht geändert werden.';

  @override
  String get tripCoverRemoved => 'Reiseabdeckung entfernt.';

  @override
  String get tripCoverRemoveFailed =>
      'Das Titelbild der Reise konnte nicht entfernt werden.';

  @override
  String get tripMovedToTrash =>
      'Reise in den Papierkorb verschoben. Erinnerungen bleiben im Archiv.';

  @override
  String get tripRestoreFailed =>
      'Die Reise konnte nicht wiederhergestellt werden.';

  @override
  String get tripDeleteFailed =>
      'Die Reise konnte nicht in den Papierkorb verschoben werden.';

  @override
  String get tripRemoveCover => 'Titelbild der Reise entfernen';

  @override
  String poiTrashWarning(Object name) {
    return '$name bleibt 30 Tage im Papierkorb. Erinnerungen behalten ihre Verbindung zum Reiseziel und es werden keine Fotos gelöscht.';
  }

  @override
  String get poiMovedToTrash => 'Der Ort wurde in den Papierkorb verschoben.';

  @override
  String get poiRestoreFailed =>
      'Der Ort konnte nicht wiederhergestellt werden.';

  @override
  String get poiDeleteFailed =>
      'Der Ort konnte nicht in den Papierkorb verschoben werden.';

  @override
  String get poiVisitsTitle => 'Besuche';

  @override
  String get poiVisitsSubtitle =>
      'Korrigieren Sie ein Datum oder entfernen Sie einen manuellen Besuch.';

  @override
  String get poiVisitFromMemory => 'Aus der Erinnerung';

  @override
  String get poiVisitManual => 'Manueller Besuch';

  @override
  String get poiEditVisitDate => 'Besuchsdatum bearbeiten';

  @override
  String get poiRemoveVisit => 'Besuch entfernen';

  @override
  String get poiVisitUpdated => 'Besuch aktualisiert.';

  @override
  String get poiVisitUpdateFailed =>
      'Der Besuch konnte nicht aktualisiert werden.';

  @override
  String get poiPhotoUnavailable => 'Foto nicht verfügbar';

  @override
  String get memoryRemoveSpecificPlace => 'Ort entfernen';

  @override
  String get restoreRecoveryBlockedMessage =>
      'Die Wiederherstellung benötigt Aufmerksamkeit. Deine Daten sind sicher. Versuche es vor dem Öffnen der App erneut.';

  @override
  String get appearanceTitle => 'Erscheinungsbild';

  @override
  String get appearanceSubtitle =>
      'Wählen Sie das Erscheinungsbild von Travel Archive.';

  @override
  String get themeSystemDefault => 'Systemstandard';

  @override
  String get themeLight => 'Hell';

  @override
  String get themeDark => 'Dunkel';

  @override
  String get offlineDestinationDownload =>
      'Für die Offline-Nutzung herunterladen';

  @override
  String get offlineDestinationZoom => 'Bis Zoom 13';

  @override
  String offlineDestinationTiles(int count) {
    return '$count Kartenkacheln';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return 'Etwa $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      'Bereits zwischengespeicherte Kartendaten werden wiederverwendet. Der tatsächliche Netzwerkverbrauch kann geringer sein als die gesamte Kartengröße.';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return 'Offline-Karte für $destination herunterladen';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return '$destination zur Offline-Nutzung herunterladen';
  }

  @override
  String get offlineMapFixedZoom =>
      'Enthält Details zum Reiseziel und zur Umgebung';

  @override
  String offlineMapTileCount(int count) {
    return '$count Kartenkacheln';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return 'Etwa $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown =>
      'Verfügbarer Speicher konnte nicht gelesen werden';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return 'Verfügbarer Speicher: $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      'Dieses Reiseziel umfasst ein großes Gebiet. Bestätige den Download.';

  @override
  String get offlineMapCacheReuse =>
      'Bereits zwischengespeicherte Kartendaten werden wiederverwendet. Der tatsächliche Netzwerkverbrauch kann geringer sein als die gesamte Kartengröße.';

  @override
  String offlineMapNetworkState(String network) {
    return 'Netzwerk: $network';
  }

  @override
  String get offlineMapAllowMobileData =>
      'Mobile Daten für diesen Download erlauben';

  @override
  String get offlineMapWifiDefault => 'Nur WLAN ist standardmäßig aktiviert.';

  @override
  String get offlineMapNetworkWifi => 'WLAN';

  @override
  String get offlineMapNetworkMobile => 'Mobile Daten';

  @override
  String get offlineMapNetworkOffline => 'Keine Verbindung';

  @override
  String get offlineMapNetworkUnknown => 'Netzwerkstatus nicht verfügbar';

  @override
  String offlineMapProgress(int completed, int required) {
    return '$completed von $required heruntergeladen';
  }

  @override
  String get offlineMapCancel => 'Download abbrechen';

  @override
  String get offlineMapDownloadAction =>
      'Für die Offline-Nutzung herunterladen';

  @override
  String get offlineMapErrorInvalidBounds =>
      'Dieses Reiseziel ist nicht offline verfügbar.';

  @override
  String get offlineMapErrorRegionTooLarge =>
      'Dieses Reiseziel kann nicht vollständig offline gespeichert werden.';

  @override
  String get offlineMapErrorTileLimit =>
      'Dieser Download überschreitet das Sicherheitslimit für Kartenkacheln.';

  @override
  String get offlineMapErrorStorage =>
      'Für diesen Download ist nicht genügend Speicher verfügbar.';

  @override
  String get offlineMapErrorWifi =>
      'Verbinden Sie sich mit WLAN oder erlauben Sie mobile Daten.';

  @override
  String get offlineMapErrorNetwork =>
      'Zum Herunterladen dieser Karte wird eine Netzwerkverbindung benötigt.';

  @override
  String get offlineMapErrorProviderDisabled =>
      'Kartendownloads sind vorübergehend nicht verfügbar. Versuche es später erneut.';

  @override
  String get offlineMapErrorProviderUnavailable =>
      'Der Kartendownloaddienst ist nicht verfügbar. Versuche es später erneut.';

  @override
  String get offlineMapErrorRepair =>
      'Repariere diese Karte, bevor du sie verwendest.';

  @override
  String get offlineMapErrorPartial =>
      'Nur ein Kartendesign ist bereit. Reparieren Sie den Download, um das andere abzuschließen.';

  @override
  String get offlineMapErrorDelete =>
      'Die heruntergeladene Karte konnte nicht gelöscht werden. Versuche es erneut.';

  @override
  String get offlineMapErrorDownload =>
      'Die Karte konnte nicht heruntergeladen werden. Versuche es erneut.';

  @override
  String get offlineMapSettingsTitle => 'Offline-Karten';

  @override
  String get offlineMapSettingsEmpty =>
      'Noch keine Reiseziele heruntergeladen.';

  @override
  String get offlineMapPause => 'Pausieren';

  @override
  String get offlineMapResume => 'Fortsetzen';

  @override
  String get offlineMapRepair => 'Reparieren';

  @override
  String get offlineMapStateDownloaded => 'Heruntergeladen';

  @override
  String get offlineMapStateDownloading => 'Wird heruntergeladen';

  @override
  String get offlineMapStatePaused => 'Pausiert';

  @override
  String get offlineMapStateNeedsRepair => 'Reparatur nötig';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return 'Hell: $light · Dunkel: $dark';
  }

  @override
  String get offlineMapThemeReady => 'bereit';

  @override
  String get offlineMapThemeMissing => 'Reparatur nötig';

  @override
  String offlineMapLastValidated(String date) {
    return 'Zuletzt geprüft: $date';
  }

  @override
  String get offlineMapOutsideCoverage =>
      'Sie befinden sich außerhalb des heruntergeladenen Kartenbereichs.';

  @override
  String get offlineMapReturnToCoverage =>
      'Zum heruntergeladenen Bereich zurückkehren';

  @override
  String get offlineMapChooseDestinationAction =>
      'Reiseziel zum Herunterladen auswählen';

  @override
  String get offlineMapChooseDestinationTitle => 'Reiseziel auswählen';

  @override
  String get offlineMapChooseDestinationSubtitle =>
      'Wähle ein Land oder suche nach einem Reiseziel.';

  @override
  String get offlineMapSearchDestinationHint =>
      'Reiseziele oder Länder durchsuchen';

  @override
  String get offlineMapNoDestinationsFound => 'Keine Reiseziele gefunden.';

  @override
  String get onThisDayRemindersTitle => 'Erinnerungen an diesem Tag';

  @override
  String get onThisDayRemindersOff => 'Erinnerungen sind deaktiviert.';

  @override
  String get onThisDayRemindersActive =>
      'Erinnerungen sind auf diesem Gerät geplant.';

  @override
  String get notificationModeOff => 'Aus';

  @override
  String get notificationModeHighlights => 'Höhepunkte';

  @override
  String get notificationModeEveryMatchingDay => 'Jeder passende Tag';

  @override
  String get notificationShowDetails =>
      'Hinweis „An diesem Tag“ in Benachrichtigungen zeigen';

  @override
  String get notificationPrivacyDescription =>
      'Erinnerungen, Orte, Notizen, Fotos und Standortdetails erscheinen nie auf dem Sperrbildschirm.';

  @override
  String get notificationReminderTime => 'Erinnerungszeit';

  @override
  String get notificationPermissionDenied =>
      'Aktiviere Mitteilungen in den Einstellungen, um Erinnerungen zu verwenden.';

  @override
  String get notificationChannelName => 'Travel Archive-Erinnerungen';

  @override
  String get notificationChannelDescription =>
      'Private Erinnerungshinweise auf diesem Gerät';

  @override
  String get offlineMapThemeChoiceTitle => 'Herunterzuladendes Kartendesign';

  @override
  String get offlineMapThemeChoiceLight => 'Hell';

  @override
  String get offlineMapThemeChoiceDark => 'Dunkel';

  @override
  String get offlineMapThemeChoiceBoth => 'Hell und dunkel';

  @override
  String get offlineMapThemeNotSelected => 'nicht ausgewählt';

  @override
  String get offlineMapDownloadsTitle => 'Heruntergeladene Karten';

  @override
  String get offlineMapDownloadsSubtitle =>
      'Auf diesem Gerät gespeicherte Reisezielkarten';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Reiseziele heruntergeladen',
      one: '1 Reiseziel heruntergeladen',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => 'Papierkorb';

  @override
  String get trashEmptyBody =>
      'Gelöschte Inhalte bleiben 30 Tage hier, bevor sie endgültig gelöscht werden.';

  @override
  String get trashRestore => 'Wiederherstellen';

  @override
  String get trashDeletePermanently => 'Endgültig löschen';

  @override
  String get trashEmpty => 'Papierkorb leeren';

  @override
  String get trashPermanentDeleteMessage =>
      'Diese Aktion kann nicht rückgängig gemacht werden.';

  @override
  String get trashRestored => 'Inhalt wiederhergestellt.';

  @override
  String get trashDeleted => 'Papierkorb geleert.';

  @override
  String get trashItemDeleted => 'Inhalt endgültig gelöscht.';

  @override
  String get trashDeleteBlocked =>
      'Nichts wurde gelöscht, weil dieser Inhalt nicht sicher überprüft werden konnte.';

  @override
  String get trashDeleteRecovery =>
      'Der Inhalt konnte noch nicht endgültig gelöscht werden.';

  @override
  String get trashEmptyPartial => 'Einige Inhalte wurden endgültig gelöscht.';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ausgewählt',
      one: '1 ausgewählt',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => 'Auswahl aufheben';

  @override
  String get trashSelectAll => 'Alle auswählen';

  @override
  String get trashSelect => 'Auswählen';

  @override
  String get trashMoreOptions => 'Weitere Optionen';

  @override
  String trashRestorePartial(int restored, int failed) {
    return 'Wiederhergestellt: $restored · Nicht wiederhergestellt: $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Objekte wiederhergestellt',
      one: '1 Objekt wiederhergestellt',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Objekte endgültig löschen?',
      one: '1 Objekt endgültig löschen?',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage =>
      'Diese Elemente werden vom Gerät entfernt und können nicht wiederhergestellt werden.';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Elemente endgültig aus dem Papierkorb löschen?',
      one: '1 Element endgültig aus dem Papierkorb löschen?',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      'Alles im Papierkorb wird dauerhaft von diesem Gerät entfernt. Dies kann nicht rückgängig gemacht werden.';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Objekte endgültig gelöscht',
      one: '1 Objekt endgültig gelöscht',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '$deleted Objekte gelöscht',
      one: '1 Objekt gelöscht',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining noch im Papierkorb',
      one: '1 noch im Papierkorb',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Objekte im Papierkorb',
      one: '1 Objekt im Papierkorb',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary =>
      'Elemente werden nach 30 Tagen endgültig gelöscht. Bis dahin können sie wiederhergestellt werden.';

  @override
  String get trashEmptyTitle => 'Papierkorb ist leer';

  @override
  String get trashRecoveryRequired => 'Wiederherstellung erforderlich';

  @override
  String get trashPendingPermanentDeletion => 'Endgültige Löschung ausstehend';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Noch $count Tage',
      one: 'Noch 1 Tag',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => 'Erinnerung';

  @override
  String get trashKindPhoto => 'Foto';

  @override
  String get trashKindTrip => 'Reise';

  @override
  String get trashKindPlace => 'Ort';

  @override
  String get trashKindTravelBook => 'Reisebuch';

  @override
  String get trashKindTravelBookPage => 'Reisebuchseite';

  @override
  String get trashKindUnknown => 'Unbekanntes Element';

  @override
  String get trashUntitledMemory => 'Erinnerung ohne Titel';

  @override
  String get trashUntitledPhoto => 'Foto ohne Titel';

  @override
  String get trashUntitledTrip => 'Reise ohne Titel';

  @override
  String get trashUntitledPlace => 'Ort ohne Titel';

  @override
  String get trashUntitledTravelBook => 'Reisebuch ohne Titel';

  @override
  String get trashUntitledTravelBookPage => 'Reisebuchseite ohne Titel';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return 'Karte von $destination löschen?';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      'Der aktuelle Download wird beendet und die Offline-Kartendaten werden von diesem Gerät entfernt.';

  @override
  String get offlineMapDeleteMessage =>
      'Die Offline-Kartendaten dieses Reiseziels werden vom Gerät entfernt. Du kannst sie später erneut herunterladen.';

  @override
  String get offlineMapDeleteAction => 'Karte löschen';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get offlineMapStoredOnDevice =>
      'Das ausgewählte Reisezielgebiet wird zur Offline-Nutzung nur auf diesem Gerät gespeichert.';

  @override
  String get travelBookFieldStats => 'Fakten zur Reise';

  @override
  String get travelBookFieldChapterTitle => 'Ortstitel';

  @override
  String get travelBookFieldChapterDate => 'Ortsdatum';

  @override
  String get travelBookFieldChapterStats => 'Informationen zum Ort';

  @override
  String get travelBookFieldChapterSummary => 'Ortsgeschichte';

  @override
  String get travelBookFieldAttribution => 'Quellenangabe';

  @override
  String get travelBookFieldBrandName => 'App-Name';

  @override
  String get travelBookFieldBookType => 'Buchetikett';

  @override
  String get travelBookStudioSource => 'Geschichte';

  @override
  String get travelBookStudioPage => 'Seite';

  @override
  String get travelBookStudioBook => 'Buch';

  @override
  String get travelBookStudioPreview => 'Vorschau';

  @override
  String get travelBookStudioStoryboard => 'Alle Seiten';

  @override
  String get travelBookStudioDuplicatePage => 'Seite duplizieren';

  @override
  String get travelBookStudioDraftChanged =>
      'Änderungen gespeichert · Vorschau muss aktualisiert werden';

  @override
  String get travelBookStudioPreviewReady =>
      'Änderungen gespeichert · Vorschau ist bereit';

  @override
  String get travelBookStudioEditPage => 'Seite bearbeiten';

  @override
  String get travelBookStudioPageActions => 'Seitenaktionen';

  @override
  String get travelBookStudioNoMemories =>
      'Es sind keine Quellerinnerungen verfügbar.';

  @override
  String get travelBookStudioIncluded => 'Im Lieferumfang enthalten';

  @override
  String get travelBookStudioExcluded => 'Ausgeschlossen';

  @override
  String get travelBookStudioBookStyle => 'Seitenstil';

  @override
  String get travelBookStudioBookStyleDescription =>
      'Ändert Typografie, Abstände und Fotobehandlung im gesamten Buch.';

  @override
  String get travelBookStudioColorMoodDescription =>
      'Ändert die Akzent- und Deckblattpalette, ohne Ihre Seiten neu anzuordnen.';

  @override
  String get travelBookStudioArrangeMemoryPages =>
      'Wählen Sie Fotos aus und ordnen Sie ihre Seiten an';

  @override
  String get travelBookStudioPhotoSelectionHint =>
      'Tippen Sie auf ein Foto, um es in das Buch aufzunehmen oder daraus zu entfernen.';

  @override
  String get travelBookStudioPageDistribution => 'Seitenverteilung';

  @override
  String get travelBookStudioPageDistributionHint =>
      'Wählen Sie eine Aufteilung aus und tippen Sie dann auf ein Foto, um es zu verschieben oder präzise neu anzuordnen.';

  @override
  String get travelBookStudioApplyPagePlan =>
      'Seiten anwenden und aktualisieren';

  @override
  String get travelBookStudioMovePhotoHere => 'Hierher verschieben';

  @override
  String get travelBookStudioSelectedPhotoActions => 'Ausgewähltes Foto';

  @override
  String get travelBookStudioEarlier => 'Früher';

  @override
  String get travelBookStudioLater => 'Später';

  @override
  String get travelBookStudioPreviousPage => 'Vorherige Seite';

  @override
  String get travelBookStudioNextPage => 'Nächste Seite';

  @override
  String get travelBookStudioMoveToNewPage => 'Auf eine neue Seite wechseln';

  @override
  String get travelBookStudioArrangePhotos => 'Fotos anordnen';

  @override
  String get travelBookStudioBookDetails => 'Buchdetails';

  @override
  String get travelBookStudioBookDetailsDescription =>
      'Autor, Coverfarbe, Storytext und Schlussseite';

  @override
  String get travelBookStudioPageStructure => 'Buchstruktur';

  @override
  String get travelBookStudioDuplicateFailed =>
      'Die Seite konnte nicht dupliziert werden.';

  @override
  String get travelBookStudioExportCancelled => 'PDF-Export abgebrochen';

  @override
  String get travelBookEditorSaved => 'Gespeichert';

  @override
  String get travelBookEditorUpdating => 'Buch wird aktualisiert…';

  @override
  String get travelBookEditorUpdateFailed =>
      'Die Vorschau konnte nicht aktualisiert werden';

  @override
  String get travelBookEditorLayout => 'Layout';

  @override
  String get travelBookEditorContent => 'Inhalt';

  @override
  String get travelBookEditorAppearance => 'Aussehen';

  @override
  String get travelBookEditorPages => 'Seiten';

  @override
  String get travelBookEditorExport => 'Exportieren';

  @override
  String get travelBookEditorCompatibleLayouts => 'Layouts für diese Seite';

  @override
  String get travelBookEditorNoAlternateLayouts =>
      'Dies ist das beste Layout für diese Fotos.';

  @override
  String get travelBookEditorRecommended => 'Empfohlen';

  @override
  String get travelBookEditorApplyLayout => 'Layout verwenden';

  @override
  String get travelBookEditorPageStyle => 'Seitenstil';

  @override
  String get travelBookEditorAccentColor => 'Akzentfarbe';

  @override
  String get travelBookEditorBackground => 'Hintergrund';

  @override
  String get travelBookEditorCoverPhoto => 'Titelbild';

  @override
  String get travelBookEditorBookOrganizerHint =>
      'Verschiebe Erinnerungskapitel zusammen und andere Seiten einzeln.';

  @override
  String get travelBookEditorMemoryChapters => 'Erinnerungskapitel';

  @override
  String get travelBookEditorManualPages => 'Seiten hinzugefügt';

  @override
  String get travelBookEditorFixedPage => 'Buchbereich korrigiert';

  @override
  String get travelBookEditorAddedPage => 'Buchabschnitt hinzugefügt';

  @override
  String get travelBookEditorSelectPhoto => 'Wählen Sie ein Foto aus';

  @override
  String get travelBookEditorEditEnding => 'Ende bearbeiten';

  @override
  String get travelBookEditorRemoveEnding => 'Endseite entfernen';

  @override
  String get travelBookEditorAddEnding => 'Endseite hinzufügen';

  @override
  String get travelBookEditorEndingPageDescription =>
      'Ein Schlussgedanke, den du jederzeit bearbeiten kannst.';

  @override
  String get travelBookEditorMapPagesTitle => 'Reisekarten';

  @override
  String get travelBookEditorMapPagesSubtitle =>
      'Füge Übersichtskarten hinzu, wenn Standortdaten verfügbar sind.';

  @override
  String get travelBookEditorPhotoHero => 'Als Hauptfoto verwenden';

  @override
  String get travelBookEditorPhotoExclude => 'Aus Buch entfernen';

  @override
  String get travelBookEditorKeepOneMemory =>
      'Ein Reisebuch muss mindestens eine Erinnerung enthalten';

  @override
  String get travelBookEditorMemoryRemoved =>
      'Erinnerung aus dem Buch entfernt';

  @override
  String get travelBookEditorRemoveMemoryTitle => 'Diese Erinnerung entfernen?';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      'Die Seiten verlassen dieses Buch. Erinnerung und Fotos bleiben im Archiv.';

  @override
  String get travelBookEditorPageTools => 'Seitentools';

  @override
  String get travelBookEditTitle => 'Titel';

  @override
  String get travelBookEditDate => 'Datum';

  @override
  String get travelBookEditLocation => 'Standort';

  @override
  String get travelBookEditStory => 'Geschichte';

  @override
  String get travelBookEditCover => 'Cover bearbeiten';

  @override
  String get travelBookCoverSubtitle => 'Untertitel';

  @override
  String get travelBookCoverYear => 'Jahr';

  @override
  String get travelBookAddTextPageTitle => 'Textseite';

  @override
  String get travelBookAddTextPageSubtitle =>
      'Füge freien Text zwischen Erinnerungskapiteln ein.';

  @override
  String get travelBookAddTextPageDialogTitle => 'Neue Textseite';

  @override
  String get travelBookAddTextPageDialogHint => 'Schreiben Sie Ihren Text';

  @override
  String get travelBookAddCoverPageSubtitle =>
      'Stellen Sie den Buchumschlag wieder her.';

  @override
  String get travelBookAddSummaryPageSubtitle =>
      'Stelle die Reisestatistik-Seite wieder her.';

  @override
  String get travelBookEditorBookUpdated => 'Buch aktualisiert';

  @override
  String get travelBookPreviewZoomIn => 'Vergrößern';

  @override
  String get travelBookPreviewZoomOut => 'Verkleinern';

  @override
  String get travelBookMoveEarlier => 'Nach links bewegen';

  @override
  String get travelBookMoveLater => 'Nach rechts bewegen';

  @override
  String get travelBookMoveToPreviousPage => 'Vorherige Seite';

  @override
  String get travelBookMoveToNextPage => 'Nächste Seite';

  @override
  String get travelBookMoveToNewPage => 'Neue Seite';

  @override
  String get travelBookLibraryContinue => 'Weiter';

  @override
  String get travelBookLibraryDuplicate => 'Buch duplizieren';

  @override
  String get travelBookLibraryLastEdited => 'Zuletzt bearbeitet';

  @override
  String get travelBookExportPreflightReady => 'Bereit zum Export als PDF';

  @override
  String get travelBookExportPreflightStale =>
      'Die Vorschau wird vor dem Export aktualisiert';

  @override
  String get travelBookStudioCoverColorSand => 'Sand';

  @override
  String get travelBookStudioCoverColorWarmWhite => 'Warmweiß';

  @override
  String get travelBookStudioCoverColorMist => 'Nebel';

  @override
  String get travelBookStudioCoverColorSage => 'Salbei';

  @override
  String get travelBookStudioCoverColorStone => 'Stein';

  @override
  String get travelBookStudioCoverColorMidnight => 'Mitternacht';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return '$title – Kopie';
  }

  @override
  String get poiCategoryHistoricSite => 'Historischer Ort';

  @override
  String get poiCategoryArchaeologicalSite => 'Archäologische Stätte';

  @override
  String get poiCategoryMonument => 'Denkmal und Gedenkstätte';

  @override
  String get poiCategoryCastle => 'Burg und Palast';

  @override
  String get poiCategoryHeritageSite => 'Kulturerbestätte';

  @override
  String get poiCategoryMuseum => 'Museum';

  @override
  String get poiCategoryArtsCulture => 'Kunst und Kultur';

  @override
  String get poiCategoryTheatre => 'Theater und darstellende Kunst';

  @override
  String get poiCategoryReligious => 'Religiöse Stätte';

  @override
  String get poiCategoryNaturalSite => 'Natur';

  @override
  String get poiCategoryPark => 'Park und Garten';

  @override
  String get poiCategoryViewpoint => 'Aussichtspunkt';

  @override
  String get poiCategoryPublicSquare => 'Platz und öffentlicher Raum';

  @override
  String get poiCategoryLandmark => 'Wahrzeichen';

  @override
  String get poiCategoryMarket => 'Markt';

  @override
  String get poiCategoryFood => 'Essen und Trinken';

  @override
  String get poiCategoryActivity => 'Aktivitäten und Attraktionen';

  @override
  String get poiCategoryOther => 'Sonstiges';

  @override
  String get countryDestinationAndPlaceSearchHint =>
      'Reiseziele oder Orte durchsuchen';

  @override
  String get poiVisitStatusTitle => 'Besuchsstatus';

  @override
  String get commonContinue => 'Weiter';

  @override
  String get commonSearch => 'Suchen';

  @override
  String get commonNoResults => 'Keine Ergebnisse';

  @override
  String get commonClear => 'Leeren';

  @override
  String get commonSelectAll => 'Alle auswählen';

  @override
  String get memoriesFutureNoteBody =>
      'Erinnerungen, Fotos, Reisen, Reisebücher und Einblicke bleiben in einem privaten Archiv zusammen.';

  @override
  String get travelBookSourcePickerTitle => 'Reisebuch erstellen';

  @override
  String get travelBookSourcePickerHeadline =>
      'Wovon soll dieses Buch erzählen?';

  @override
  String get travelBookSourcePickerSubtitle =>
      'Wähle Erinnerungen nach Reise, Zeitraum, Land, Reiseziel oder eigener Auswahl.';

  @override
  String get travelBookSourceTripTitle => 'Aus einer Reise';

  @override
  String get travelBookSourceTripSubtitle =>
      'Nutze Erinnerungen, die bereits in einer Reise gruppiert sind.';

  @override
  String get travelBookSourceDateRangeTitle => 'Aus einem Zeitraum';

  @override
  String get travelBookSourceDateRangeSubtitle =>
      'Sammle alle Erinnerungen zwischen zwei Daten.';

  @override
  String get travelBookSourceDestinationTitle =>
      'Aus einem Land oder Reiseziel';

  @override
  String get travelBookSourceDestinationSubtitle =>
      'Erstelle ein Buch aus Erinnerungen, die mit einem Land oder Reiseziel verbunden sind.';

  @override
  String get travelBookSourceMemoriesTitle => 'Aus ausgewählten Erinnerungen';

  @override
  String get travelBookSourceMemoriesSubtitle =>
      'Wähle Erinnerungen aus verschiedenen Reisen, Zeiten und Orten.';

  @override
  String get travelBookSourceChooseTrip => 'Reise auswählen';

  @override
  String get travelBookSourceChooseDestination =>
      'Land oder Reiseziel auswählen';

  @override
  String get travelBookSourceChooseMemories => 'Erinnerungen auswählen';

  @override
  String get travelBookSourceNoTripsTitle => 'Noch keine Reisen';

  @override
  String get travelBookSourceNoTripsMessage =>
      'Erstelle zuerst eine Reise oder nutze Zeitraum, Ort oder ausgewählte Erinnerungen.';

  @override
  String get travelBookSourceNoMemoriesTitle => 'Keine Erinnerungen verfügbar';

  @override
  String get travelBookSourceNoMemoriesMessage =>
      'Füge mindestens eine Erinnerung hinzu, bevor du ein Reisebuch erstellst.';

  @override
  String get travelBookSourceNoDestinationsTitle => 'Noch keine Reiseziele';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      'Ortsbasierte Bücher sind verfügbar, sobald Erinnerungen mit einem Land oder Reiseziel verbunden sind.';

  @override
  String get travelBookEditorPrimaryToolsTitle => 'Buch bearbeiten';

  @override
  String get travelBookEditorPrimaryToolsSubtitle =>
      'Beginne mit den meistgenutzten Aktionen.';

  @override
  String get travelBookEditorEditContent => 'Inhalt bearbeiten';

  @override
  String get travelBookEditorThemeTool => 'Design wählen';

  @override
  String get shareMapCustomize => 'Anpassen';

  @override
  String get shareMapPresetSection => 'Vorlage';

  @override
  String get shareMapPresetBalanced => 'Ausgewogen';

  @override
  String get shareMapPresetClean => 'Klar';

  @override
  String get shareMapPresetStory => 'Erzählung';

  @override
  String get backupCloudTitle => 'In Cloud oder Dateien speichern';

  @override
  String get backupCloudBody =>
      'Travel Archive erstellt eine verschlüsselte .mmbak-Datei. Im Systemdialog wählst du Drive, iCloud, OneDrive, einen Geräteordner oder einen anderen Anbieter.';

  @override
  String get backupCloudCreateEncrypted => 'Verschlüsseltes Backup erstellen';

  @override
  String get backupCreateNewEncrypted =>
      'Neues verschlüsseltes Backup erstellen';

  @override
  String get backupCloudSaveAction => 'In Cloud oder Dateien speichern';

  @override
  String get backupPlainZipTitle => 'Unverschlüsselte ZIP erstellen';

  @override
  String get backupPlainZipSubtitle =>
      'Nur für Kompatibilität mit dem alten Importformat. Jeder mit Zugriff auf die Datei kann den Inhalt lesen.';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen von diesem Tag',
      one: '1 Erinnerung von diesem Tag',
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
      other: '$count ausgewählte Erinnerungen',
      one: '$count ausgewählte Erinnerung',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories Erinnerungen',
      one: '1 Erinnerung',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos Fotos',
      one: '1 Foto',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String travelBookSourceMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen',
      one: '$count Erinnerung',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '$count ausgewählt';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '$photoCount Erinnerungsfotos',
      one: '1 Erinnerungsfoto',
    );
    return '$poiName, $_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => 'Erinnerungen öffnen';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return 'Reiseführer für $entityName';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return 'Reiseziele in $entityName';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return 'Orte in $entityName';
  }

  @override
  String get commonMoveToTrash => 'In Papierkorb verschieben';

  @override
  String get countryDestinationsLoadingSubtitle => 'Reiseziele werden geladen.';

  @override
  String get drilldownEmptyMemorySubtitle =>
      'Füge eine Erinnerung hinzu, damit sie hier erscheint.';

  @override
  String get drilldownEmptyVisitedSubtitle =>
      'Markiere ein Reiseziel als besucht, damit es hier erscheint.';

  @override
  String get drilldownEmptyPlannedSubtitle =>
      'Füge ein Reiseziel deinen Plänen hinzu, damit es hier erscheint.';

  @override
  String get drilldownEmptyWishlistSubtitle =>
      'Speichere ein Reiseziel auf deiner Wunschliste, damit es hier erscheint.';

  @override
  String get memoryDetailUnavailableSubtitle =>
      'Sie wurde möglicherweise entfernt oder ist nicht mehr verfügbar.';

  @override
  String get galleryLoadingSubtitle => 'Deine Fotos werden vorbereitet.';

  @override
  String get homeSuggestionImportCta => 'Fotos auswählen';

  @override
  String get homeSuggestionDraftCta => 'Fortsetzen';

  @override
  String get homeSuggestionLastPlaceCta => 'Ort öffnen';

  @override
  String get homeSuggestionTravelBookCta => 'Buch öffnen';

  @override
  String get searchMemoriesLabel => 'Erinnerungen';

  @override
  String poiStatusWishlistAdded(String name) {
    return '$name wurde zu deiner Wunschliste hinzugefügt.';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return '$name wurde von deiner Wunschliste entfernt.';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return '$name wurde zu deinen Plänen hinzugefügt.';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return '$name wurde aus deinen Plänen entfernt.';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Erinnerungen',
      one: '$count Erinnerung',
    );
    return '$_temp0';
  }

  @override
  String archivePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Fotos',
      one: '$count Foto',
    );
    return '$_temp0';
  }

  @override
  String archiveTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Reisen',
      one: '$count Reise',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Bücher',
      one: '$count Buch',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => 'Suchradius';

  @override
  String get welcomeExplore => 'Erst einmal entdecken';

  @override
  String get welcomeRestore => 'Sicherung wiederherstellen';

  @override
  String get firstMemoryTitle => 'Deine erste Erinnerung';

  @override
  String get firstMemorySubtitle => 'Ein Moment. Ein Ort, um ihn zu bewahren.';

  @override
  String get firstMemoryWhere => 'Wo war das?';

  @override
  String get firstMemorySaved => 'Deine erste Erinnerung ist gespeichert';

  @override
  String get tourDiscover => 'Entdecken';

  @override
  String get tourCollect => 'Sammeln';

  @override
  String get tourRelive => 'Wiedererleben';

  @override
  String get tourDiscoverTitle => 'Eine Welt voller\nEntdeckungen.';

  @override
  String get tourDiscoverBody =>
      'Entdecke Länder, Städte und Orte im Atlas. Finde neue Ziele, ganz nah oder weit weg.';

  @override
  String get tourCollectTitle => 'Deine Orte.\nDeine Geschichten.';

  @override
  String get tourCollectBody =>
      'Markiere besuchte Orte und Wunschziele. Bewahre Fotos und Notizen auf deiner persönlichen Karte und in deinem Archiv auf.';

  @override
  String get tourReliveTitle => 'Aus einer Reise\nwird ein Andenken.';

  @override
  String get tourReliveBody =>
      'Vereine deine Erinnerungen in einem Reisebuch. Gestalte die Seiten und exportiere sie als PDF zum Aufbewahren oder Teilen.';

  @override
  String get tourNext => 'Weiter';

  @override
  String get tourStart => 'Jetzt entdecken';

  @override
  String get tourSample => 'Beispielvorschau';

  @override
  String get tourSampleTitle => 'Ein Morgen in Kappadokien';

  @override
  String get tourSampleNote =>
      'Mit der Sonne stiegen die Ballons auf. Wir schauten einfach zu.';

  @override
  String get tourBookLabel => 'REISEBUCH';

  @override
  String get tourReplay => 'Travel Archive kennenlernen';

  @override
  String get aboutPoweredByFlutter => 'Mit Flutter entwickelt';

  @override
  String get importPhotoAccessSettings => 'Einstellungen für den Fotozugriff';

  @override
  String get importPhotoAccessDenied =>
      'Der Fotozugriff ist deaktiviert. Du kannst ihn in den Einstellungen ändern oder zur App zurückkehren und eine Erinnerung ohne Fotos erstellen.';

  @override
  String get importPhotoAccessRestricted =>
      'Der Fotozugriff ist auf diesem Gerät eingeschränkt. Du kannst zur App zurückkehren und eine Erinnerung ohne Fotos erstellen.';

  @override
  String get importPhotoAccessUnavailable =>
      'Der Fotozugriff konnte nicht geprüft werden. Versuche es erneut.';
}

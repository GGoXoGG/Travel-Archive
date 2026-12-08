// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class MemoryMapLocalizationsFr extends MemoryMapLocalizations {
  MemoryMapLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get backupFileNameLabel => 'ma_sauvegarde';

  @override
  String get travelBookPageBackgroundTitle => 'Couleur d’arrière-plan';

  @override
  String get travelBookPageBackgroundHelp =>
      'Définit la couleur de fond de toutes les pages du livre.';

  @override
  String get travelBookTextColorTitle => 'Couleur du texte';

  @override
  String get travelBookTextColorHelp =>
      'Les combinaisons à faible contraste affichent un avertissement avant l’enregistrement.';

  @override
  String get travelBookCustomColorLabel => 'Couleur personnalisée';

  @override
  String get travelBookTextContrastBlocked =>
      'Cette combinaison texte-fond est trop difficile à lire. Choisissez un contraste plus fort.';

  @override
  String get travelBookTextContrastUseAnyway => 'Choisir quand même';

  @override
  String get travelBookTextContrastWarningTitle => 'Faible contraste du texte';

  @override
  String get travelBookTextContrastWarningBody =>
      'Cette couleur peut être difficile à lire dans l’aperçu, le PDF et à l’impression. Si vous continuez, la couleur choisie sera utilisée telle quelle.';

  @override
  String get travelBookEditorShowStepTextTitle =>
      'Afficher uniquement les photos';

  @override
  String get travelBookEditorShowStepTextSubtitle =>
      'Affiche uniquement les photos sur les pages de souvenirs.';

  @override
  String get travelBookEditorShowWeatherTitle => 'Afficher la météo';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Pays',
      one: 'Pays',
    );
    return '$_temp0';
  }

  @override
  String atlasCountDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Destinations',
      one: 'Destination',
    );
    return '$_temp0';
  }

  @override
  String atlasCountPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Lieux',
      one: 'Lieu',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing =>
      'Autorisez l’accès à la localisation des photos pour obtenir des suggestions de lieux.';

  @override
  String get aboutTitle => 'À propos de Travel Archive';

  @override
  String get aboutEyebrow => 'PRIVÉ, LOCAL, À VOUS';

  @override
  String get aboutHeroTitle => 'Vos lieux, votre histoire.';

  @override
  String get aboutHeroBody =>
      'Travel Archive réunit les lieux que vous découvrez, vos photos et vos souvenirs. Créez votre propre carte, revivez vos voyages et transformez vos souvenirs en livres de voyage personnels.';

  @override
  String get aboutPromiseBody =>
      'Les nouvelles cartes et les informations sur les lieux en ligne nécessitent une connexion internet.';

  @override
  String get aboutTrustSectionTitle =>
      'Vous gardez le contrôle de vos souvenirs';

  @override
  String get aboutNoAccountTitle => 'Aucun compte nécessaire';

  @override
  String get aboutNoAccountBody =>
      'Utilisez Travel Archive sans créer de compte ni fournir votre adresse e-mail.';

  @override
  String get aboutNoTrackingTitle => 'Sans publicité';

  @override
  String get aboutNoTrackingBody =>
      'Nous ne diffusons aucune publicité et ne créons pas de profils comportementaux à des fins publicitaires.';

  @override
  String get aboutOfflineFirstTitle => 'Même sans connexion';

  @override
  String get aboutOfflineFirstBody =>
      'Consultez vos souvenirs, voyages et livres enregistrés sans internet. Utilisez vos cartes téléchargées hors ligne.';

  @override
  String get aboutDataStorageTitle => 'Vos souvenirs sur votre appareil';

  @override
  String get aboutDataStorageBody =>
      'Vos souvenirs et les photos ajoutées sont conservés sur votre appareil. Nous ne stockons pas vos archives sur nos serveurs.';

  @override
  String get aboutBackupTitle => 'Votre sauvegarde, votre choix';

  @override
  String get aboutBackupBody =>
      'La sauvegarde chiffrée est préparée sur votre appareil. Vous seul choisissez où l’enregistrer.';

  @override
  String get aboutRecoveryNoteTitle => 'Conservez une sauvegarde';

  @override
  String get aboutRecoveryNoteBody =>
      'Sans compte, nous ne pouvons pas restaurer vos archives depuis un serveur. Sauvegardez-les avant de changer d’appareil ou de supprimer l’app.';

  @override
  String get aboutInformationSectionTitle => 'Informations et assistance';

  @override
  String get aboutWebsite => 'Site web';

  @override
  String get aboutPrivacyRequests => 'Demandes de confidentialité';

  @override
  String get aboutPrivacyPolicy => 'Politique de confidentialité';

  @override
  String get aboutTerms => 'Conditions d’utilisation';

  @override
  String get aboutOpenSourceLicenses => 'Licences';

  @override
  String get aboutSupport => 'Assistance pour l’application';

  @override
  String get aboutLegalNotConfigured => 'Disponible avec la version publique';

  @override
  String get aboutLegalUnavailableBadge => 'Pas encore publié';

  @override
  String get aboutSupportUnavailableTitle =>
      'Informations d’assistance copiées';

  @override
  String get aboutSupportUnavailableMessage =>
      'Collez la version de l’app dans votre demande d’assistance.';

  @override
  String aboutVersionBuild(String version, String build) {
    return 'Version $version · Build $build';
  }

  @override
  String get addMemoryAddTagHint => 'Ajouter un tag...';

  @override
  String get addMemoryCamera => 'Appareil photo';

  @override
  String get addMemoryChangeDate => 'Modifier';

  @override
  String get addMemoryDetailsSection => 'Détails';

  @override
  String get addMemoryContentRequired =>
      'Ajoutez une note ou une photo pour enregistrer ce souvenir.';

  @override
  String addMemoryError(Object error) {
    return 'Erreur : $error';
  }

  @override
  String get addMemoryGallery => 'Galerie';

  @override
  String get addMemoryNoteHint =>
      'Écrivez votre souvenir, vos notes, vos impressions...';

  @override
  String get addMemoryPhotoHelper =>
      'Ajoutez une ou plusieurs photos pour en faire un souvenir complet.';

  @override
  String get addMemoryPhotoWillBeRemoved =>
      'Cette photo sera supprimée lors de l’enregistrement.';

  @override
  String get addMemoryPhotos => 'Photos';

  @override
  String get addMemoryRating => 'Note';

  @override
  String get memoryDetailNotesSection => 'Notes';

  @override
  String get memoryDetailRating => 'Note';

  @override
  String get addMemorySave => 'Enregistrer';

  @override
  String get addMemorySaved => 'Souvenir enregistré';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos en double ont été ignorées.',
      one: '1 photo en double a été ignorée.',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => 'Conserver ce brouillon ?';

  @override
  String get addMemoryUnsavedBody =>
      'Certaines modifications ne sont pas encore enregistrées.';

  @override
  String get addMemoryKeepDraft => 'Conserver le brouillon';

  @override
  String get addMemoryDiscardChanges => 'Ignorer les modifications';

  @override
  String get addMemorySelectedLocation => 'Lieu choisi';

  @override
  String get addMemoryStorySection => 'Récit';

  @override
  String get addMemorySubtitle =>
      'Ajoutez les détails et placez ce souvenir sur votre carte.';

  @override
  String get addMemorySuggestedTags => 'Tags suggérés';

  @override
  String get addMemoryTagsSection => 'Étiquettes';

  @override
  String get addMemoryTitle => 'Enregistrer un souvenir';

  @override
  String get addMemoryTitleHint => 'Titre';

  @override
  String get addPoiAdded => 'Lieu ajouté';

  @override
  String get addPoiCategory => 'Catégorie';

  @override
  String get addPoiCategorySelect => 'Choisir une catégorie';

  @override
  String get addPoiCoordinatesHint =>
      'Saisissez une latitude et une longitude valides.';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      'Les coordonnées doivent se trouver dans la destination sélectionnée.';

  @override
  String get addPoiCoordinatesSuggestion =>
      'Suggestion : vous pouvez copier les coordonnées depuis Google Maps.';

  @override
  String get addPoiCoordinatesTitle => 'Coordonnées';

  @override
  String get addPoiLatitude => 'Latitude';

  @override
  String get addPoiLongitude => 'Longitude';

  @override
  String get addPoiNameHint => 'Exemple : mon café préféré';

  @override
  String get addPoiNameLabel => 'Nom du lieu *';

  @override
  String get addPoiNameRequired => 'Saisissez d\'abord un nom de lieu.';

  @override
  String get addPoiTitle => 'Ajouter un lieu';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => 'Contenu de la sauvegarde';

  @override
  String get backupContentsSummary =>
      'Tous vos souvenirs, photos, voyages et carnets sont inclus.';

  @override
  String get backupCreate => 'Créer une sauvegarde';

  @override
  String get backupCreateNew => 'Créer une nouvelle sauvegarde';

  @override
  String get backupCreated => 'Sauvegarde créée';

  @override
  String get backupDatabase => 'Base de données';

  @override
  String get backupDatabaseValue => 'Tous les souvenirs et tous les lieux';

  @override
  String get backupEstimatedSize => 'Taille estimée';

  @override
  String get backupFailed => 'Échec de la sauvegarde';

  @override
  String get backupSave => 'Enregistrer dans Fichiers';

  @override
  String get backupSaved => 'Sauvegarde enregistrée';

  @override
  String get backupSaveFailed => 'Impossible d’enregistrer la sauvegarde.';

  @override
  String backupFiles(int count) {
    return '$count fichiers';
  }

  @override
  String get backupInfo =>
      'Créez une sauvegarde locale de vos souvenirs et de vos photos. Gardez-la sur votre appareil ou partagez-la à l\'endroit qui vous rassure.';

  @override
  String get backupHeroTitle => 'Gardez vos souvenirs près de vous';

  @override
  String get backupHeroBody =>
      'La sauvegarde est préparée sur cet appareil. Rien n\'est envoyé tant que vous ne choisissez pas de la partager.';

  @override
  String get backupLocalOnly =>
      'Les sauvegardes restent sur cet appareil jusqu\'à ce que vous choisissiez de les partager.';

  @override
  String get backupSecurityTitle => 'Protéger par mot de passe';

  @override
  String get backupSecuritySubtitle =>
      'Chiffrez cette sauvegarde avec un mot de passe que vous seul connaissez.';

  @override
  String get backupRestoreSectionTitle => 'Transférez vos souvenirs';

  @override
  String get backupRestoreSectionSubtitle =>
      'Choisissez un fichier .zip ou .mmbak protégé par mot de passe depuis un autre appareil.';

  @override
  String get backupCancelledTitle => 'Sauvegarde annulée';

  @override
  String get backupCancelledBody =>
      'Aucune sauvegarde n\'a été créée. Vous pourrez réessayer quand vous le souhaiterez.';

  @override
  String get backupEstimateUnavailable =>
      'Impossible d\'estimer la taille de la sauvegarde pour le moment.';

  @override
  String backupInvalid(Object error) {
    return 'Sauvegarde invalide : $error';
  }

  @override
  String get backupNotesBody =>
      '• La sauvegarde inclut souvenirs, photos et données de voyage\n• Gardez le ZIP dans le cloud si vous voulez une copie supplémentaire\n• L\'import ou la restauration remplace les données actuelles\n• Les sauvegardes restent locales tant que vous ne les partagez pas';

  @override
  String get backupNotesTitle => 'À savoir';

  @override
  String get backupPhotos => 'Photos';

  @override
  String get backupRestoreButton => 'Restaurer la sauvegarde';

  @override
  String get backupEncryptedSummary =>
      'Seul le mot de passe permet de lire cette sauvegarde. Sans lui, elle ne peut pas être ouverte.';

  @override
  String get backupRestoreComplete => 'Restauration terminée';

  @override
  String get backupRestoreConfirmTitle => 'Restaurer cette sauvegarde ?';

  @override
  String get backupRestoreDone =>
      'La sauvegarde a été fusionnée avec succès. Les données existantes ont été conservées.';

  @override
  String backupRestoreExported(Object date) {
    return 'Exportée : $date';
  }

  @override
  String get backupRestoreFailed => 'Échec de la restauration';

  @override
  String backupRestorePhotos(int count) {
    return 'Photos : $count';
  }

  @override
  String backupRestoreSize(Object size) {
    return 'Taille : $size';
  }

  @override
  String get backupRestoreStarting => 'Restauration en cours...';

  @override
  String backupRestoreSummary(int count) {
    return '$count nouvelles photos importées. Les données existantes ont été conservées et les doublons ignorés.';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return '$memories souvenirs, $places lieux et $photos photos ajoutés. $duplicates doublons ont été fusionnés en toute sécurité.';
  }

  @override
  String get backupRestoreWarning =>
      'Les données existantes seront conservées. Les nouveaux souvenirs, lieux, visites et médias seront fusionnés ; les doublons ne seront conservés qu’une seule fois.';

  @override
  String get backupRestoring => 'Restauration...';

  @override
  String get backupShare => 'Partager';

  @override
  String backupShareText(Object size) {
    return 'Ma sauvegarde Travel Archive - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    return 'Taille : $size - $count photos';
  }

  @override
  String get backupStarting => 'Démarrage de la sauvegarde...';

  @override
  String get backupSubject => 'Sauvegarde Travel Archive';

  @override
  String get backupTitle => 'Sauvegarde';

  @override
  String get backupUnknown => 'Inconnue';

  @override
  String get createMemoryFromPhotos => 'Créer depuis des photos';

  @override
  String get createMemoryFromPhotosSubtitle =>
      'Choisissez des photos et vérifiez leurs lieux.';

  @override
  String get createMemoryManual => 'Ajouter un souvenir';

  @override
  String get createMemoryManualSubtitle =>
      'Choisissez un lieu, puis ajoutez les détails.';

  @override
  String get createMemorySheetSubtitle =>
      'Commencez avec des photos ou un souvenir lié à un lieu.';

  @override
  String get createMemorySheetTitle => 'Créer un souvenir';

  @override
  String get commonCancel => 'Annuler';

  @override
  String get commonDelete => 'Supprimer';

  @override
  String get connectivityOfflineBanner =>
      'Hors ligne : les données enregistrées restent disponibles. Une connexion est nécessaire pour afficher de nouveaux lieux.';

  @override
  String get commonEnable => 'Activer';

  @override
  String get commonError => 'Erreur';

  @override
  String get commonLoading => 'Chargement...';

  @override
  String get commonOpen => 'Ouvrir';

  @override
  String get photoAttributionDetails => 'Informations sur la photo';

  @override
  String get photoAttributionInlineAction => 'Informations sur l’image';

  @override
  String get photoAttributionSource => 'Source';

  @override
  String get photoAttributionFile => 'Fichier';

  @override
  String get photoAttributionCreator => 'Auteur';

  @override
  String get photoAttributionCredit => 'Crédits';

  @override
  String get photoAttributionLicense => 'Licence';

  @override
  String photoAttributionOpenSource(String source) {
    return 'Voir sur $source';
  }

  @override
  String get photoAttributionOpenLicense => 'Voir la licence';

  @override
  String get commonRetry => 'Réessayer';

  @override
  String get commonSettings => 'Réglages';

  @override
  String get commonSomethingWentWrong => 'Un problème est survenu';

  @override
  String get commonTryAgainLater => 'Réessaie dans un instant.';

  @override
  String get commonViewAll => 'Voir tout';

  @override
  String get countryLoadingDestinationsSubtitle =>
      'Chargement des destinations de ce pays.';

  @override
  String get countryLoadingPlacesTitle => 'Chargement des lieux...';

  @override
  String get countryMapCountryNotFound => 'Pays introuvable';

  @override
  String get countryMapLoadFailedTapRetry =>
      'Impossible de charger les lieux. Touchez pour réessayer.';

  @override
  String get countryMapMarkedVisited => 'Marqué comme visité';

  @override
  String countryMapDestinationsLoaded(int count) {
    return '$count destinations chargées';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return '$visible destinations affichées sur $total';
  }

  @override
  String get countryMapUnmarked => 'Marquage visité retiré';

  @override
  String get countryNoDestinationsLoadedSubtitle =>
      'Réessayez de charger les destinations de ce pays.';

  @override
  String get countryNoDestinationsLoadedTitle =>
      'Aucune destination disponible pour le moment';

  @override
  String get countryNotVisitedState => 'Non visité';

  @override
  String get countryRefreshingPlaces => 'Actualisation des lieux...';

  @override
  String get countryUnknown => 'Pays indisponible';

  @override
  String get countryVisitedState => 'Visité';

  @override
  String get drilldownEmptySubtitle =>
      'Ajoute quelques souvenirs de plus et cette vue prendra vie.';

  @override
  String get drilldownEmptyTitle => 'Aucun résultat pour le moment';

  @override
  String get drilldownMemoryDestinationsTitle =>
      'Destinations avec des souvenirs';

  @override
  String get drilldownMemoryCountriesTitle => 'Pays avec souvenirs';

  @override
  String get drilldownMemoryDetailsTitle => 'Souvenir';

  @override
  String get drilldownPhotosTitle => 'Photos';

  @override
  String get drilldownPlannedCountriesTitle => 'Pays prévus';

  @override
  String get drilldownPlannedPlacesTitle => 'Lieux prévus';

  @override
  String get drilldownStoryFallback =>
      'Aucune note n\'a encore été enregistrée pour ce souvenir.';

  @override
  String get drilldownVisitedDestinationsTitle => 'Destinations visitées';

  @override
  String get drilldownVisitedCountriesTitle => 'Pays visités';

  @override
  String get drilldownVisitedPlacesTitle => 'Lieux visités';

  @override
  String get drilldownWishlistCountriesTitle => 'Pays dans vos envies';

  @override
  String get drilldownWishlistPlacesTitle => 'Lieux dans vos envies';

  @override
  String get globe3dOpen => 'Ouvrir';

  @override
  String get globe3dSelectedCountryHint =>
      'Ouvrir pour découvrir les destinations';

  @override
  String get globeMarkCountryVisited => 'Marquer le pays comme visité';

  @override
  String get globeMarkVisited => 'Marquer comme visité';

  @override
  String get globeSearchCountryHint => 'Rechercher des pays';

  @override
  String get homeAddMemory => 'Enregistrer un souvenir';

  @override
  String get homeBackupTooltip => 'Sauvegarde';

  @override
  String get homeContinueDiscoverLabel => 'AUTOUR DE VOUS';

  @override
  String get homeContinueDiscoverSubtitle =>
      'Regardez ce qu’il y a autour de vous et gardez le prochain lieu en mémoire.';

  @override
  String get homeContinueDiscoverTitle => 'À découvrir près de vous';

  @override
  String get homeContinueDraftLabel => 'BROUILLON';

  @override
  String get homeContinueDraftSubtitle =>
      'Un souvenir en attente n’attend plus que vous.';

  @override
  String get homeContinueDraftTitle => 'Terminer votre brouillon';

  @override
  String get homeContinueLastCountryLabel => 'DERNIER PAYS';

  @override
  String get homeContinueLastCountrySubtitle =>
      'Retournez au pays que vous étiez en train d’explorer.';

  @override
  String get homeContinueLastCountryTitle => 'Continuer à explorer';

  @override
  String get homeContinueLastVisitedLabel => 'Dernier lieu';

  @override
  String get homeContinueLastVisitedSubtitle =>
      'Ouvrez le dernier lieu consulté.';

  @override
  String get homeContinueLastVisitedTitle => 'Continuer l’exploration';

  @override
  String get homeEmptySubtitle =>
      'Ajoutez votre premier souvenir ou explorez ce qu’il y a autour de vous.';

  @override
  String get homeEmptyTitle => 'Commencez votre carte de voyage';

  @override
  String get homeDraftCompactSubtitle =>
      'Reprenez la modification de votre souvenir.';

  @override
  String get homeDraftCompactTitle => 'Continuer le brouillon';

  @override
  String get homeEditorialGreeting => 'Bonjour';

  @override
  String get homeEditorialSubtitle =>
      'Souvenirs, lieux et voyages en un coup d’œil.';

  @override
  String get homeExploreNearby => 'Explorer autour';

  @override
  String get homeGreetingAfternoon => 'Bon après-midi';

  @override
  String get homeGreetingEvening => 'Bonsoir';

  @override
  String get homeGreetingMorning => 'Bonjour';

  @override
  String get homeImportTooltip => 'Importer';

  @override
  String get homeHeroEmptyCta => 'Créer à partir de photos';

  @override
  String get homeHeroEmptySubtitle =>
      'Choisissez des photos ou ajoutez un lieu pour commencer.';

  @override
  String get homeHeroEmptyTitle => 'Pas encore de souvenirs';

  @override
  String get homeHeroLatestBadge => 'Dernier souvenir';

  @override
  String get homeHeroViewMemory => 'Voir le souvenir';

  @override
  String get homeInsightActiveDays30 => 'Jours actifs\n(30 j)';

  @override
  String get homeInsightDestinationsExplored => 'Destinations\nvisitées';

  @override
  String get homeInsightCountriesVisited => 'Pays\nvisités';

  @override
  String get homeInsightMostActiveMonth => 'Mois le plus\nactif';

  @override
  String get homeInsightMostVisited => 'Le plus\nvisité';

  @override
  String get homeInsightSectionTitle => 'Votre carte de voyage';

  @override
  String get homeInsightTopContinent => 'Continent\nprincipal';

  @override
  String get continentEurope => 'Europe';

  @override
  String get continentAsia => 'Asie';

  @override
  String get continentAfrica => 'Afrique';

  @override
  String get continentNorthAmerica => 'Amérique du Nord';

  @override
  String get continentSouthAmerica => 'Amérique du Sud';

  @override
  String get continentOceania => 'Océanie';

  @override
  String get homeInsightTotalMemories => 'Souvenirs\nenregistrés';

  @override
  String get homeInsightTripsPlanned => 'Voyages\nprévus';

  @override
  String get homeNearbyCardTitle => 'Lieux à découvrir autour de vous';

  @override
  String homeNearbyCountSubtitle(int count) {
    return '$count lieux à proximité';
  }

  @override
  String get homeNearbyCtaEnable => 'Activer';

  @override
  String get homeNearbyCtaExplore => 'Ouvrir';

  @override
  String get homeNearbyCtaSettings => 'Réglages';

  @override
  String get homeNearbyDeniedForever =>
      'Autorisez l’accès à la localisation dans les réglages pour voir les lieux à proximité.';

  @override
  String get homeNearbyDiscoverSubtitle =>
      'Regardez ce qu’il y a autour de vous';

  @override
  String get homeNearbyEnableSubtitle =>
      'Activez la localisation pour voir les lieux à proximité';

  @override
  String get homeQuickActionAddMemory => 'Ajouter un souvenir';

  @override
  String get homeQuickActionImport => 'Importer';

  @override
  String get homeQuickActionNearby => 'Autour';

  @override
  String get homeRecentMemoriesTitle => 'Souvenirs récents';

  @override
  String get homeRecentEmptySubtitle =>
      'Ajoutez votre premier souvenir pour le retrouver ici.';

  @override
  String get homeRecentEmptyTitle => 'Pas encore de souvenirs';

  @override
  String get homeSearchTooltip => 'Recherche';

  @override
  String get homeSettingsTooltip => 'Réglages';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '+$count ce mois-ci';
  }

  @override
  String get homeStatMemoriesTitle => 'Souvenirs';

  @override
  String get homeStatMemoriesTotal => 'Souvenirs totaux';

  @override
  String homeStatDestinationsSubtitle(int count) {
    return '$count destinations';
  }

  @override
  String get homeStatPlacesTitle => 'Lieux visités';

  @override
  String get homeStatPlacesUnit => 'pays';

  @override
  String get homeStatsInsightsAction => 'Connaissances';

  @override
  String get homeInsightCardThisMonthTitle => 'Ce mois-ci';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'souvenirs',
      one: 'souvenir',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => 'Ajouté à vos archives';

  @override
  String get homeInsightCardNoNewMemories => 'Aucun souvenir ajouté ce mois-ci';

  @override
  String get homeInsightCardTopDestinationTitle =>
      'Destination avec le plus de souvenirs';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souvenirs',
      one: '1 souvenir',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => 'Monde exploré';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '$percent % exploré';
  }

  @override
  String get homeSuggestionDraftTitle => 'Brouillon de souvenir';

  @override
  String get homeSuggestionDraftHeadline => 'Terminez votre souvenir';

  @override
  String get homeSuggestionDraftSubtitle =>
      'Reprenez là où vous vous êtes arrêté.';

  @override
  String get homeSuggestionOnThisDayTitle => 'À cette date';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return 'il y a $years ans';
  }

  @override
  String get homeSuggestionTravelBookTitle => 'Carnet de voyage';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    return 'Les souvenirs $count sont prêts pour un livre';
  }

  @override
  String get homeSuggestionImportTitle => 'À partir de vos photos';

  @override
  String get homeSuggestionImportHeadline => 'Créer un autre souvenir';

  @override
  String get homeSuggestionImportSubtitle =>
      'Choisissez des photos dans votre photothèque et vérifiez leurs lieux.';

  @override
  String get homeSuggestionFirstTitle => 'Premier souvenir';

  @override
  String get homeSuggestionFirstHeadline => 'Commencer avec des photos';

  @override
  String get homeSuggestionFirstSubtitle =>
      'Choisissez des photos et vérifiez leurs lieux.';

  @override
  String get homeSuggestionCta => 'Ouvrir';

  @override
  String get homeAtlasTitle => 'Vos empreintes à travers le monde';

  @override
  String get homeAtlasSubtitle =>
      'Explorez les lieux que vous avez visités et planifiez de nouveaux itinéraires.';

  @override
  String get homeAtlasCta => 'Voir la carte';

  @override
  String get homeAtlasMetricCountries => 'Pays';

  @override
  String get homeAtlasMetricDestinations => 'Destinations';

  @override
  String get homeAtlasMetricPlaces => 'Lieux';

  @override
  String get homeAtlasMetricExplored => 'Exploré';

  @override
  String get homeTravelBookCalloutCta => 'Voyages ouverts';

  @override
  String get homeTravelBookCalloutSubtitle =>
      'Rassemblez vos souvenirs dans un livre numérique personnel.';

  @override
  String get homeTravelBookCalloutTitle => 'Carnet de voyage';

  @override
  String get homeTravelBooksTitle => 'Carnets de voyage';

  @override
  String get homeTravelBookOpen => 'Ouvrir le livre';

  @override
  String get homeTravelBooksAll => 'Tous les livres';

  @override
  String get homeTravelBookEmptyTitle => 'Pas encore de carnets de voyage';

  @override
  String get homeTravelBookEmptySubtitle =>
      'Transformez un voyage en livre auquel vous pourrez toujours revenir.';

  @override
  String get homeTravelBookCreate => 'Créer un livre';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
      zero: 'Aucune page',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle =>
      'Tous vos voyages, réunis au même endroit.';

  @override
  String get travelBooksLibraryEmptyTitle => 'Pas encore de carnet de voyage';

  @override
  String get travelBooksLibraryEmptySubtitle =>
      'Créez un livre à partir d\'un voyage pour le retrouver ici.';

  @override
  String get travelBooksSearchHint => 'Rechercher des livres de voyage';

  @override
  String get travelBooksSearchEmptyTitle =>
      'Aucun carnet de voyage correspondant';

  @override
  String get travelBooksSearchEmptySubtitle =>
      'Essayez un autre titre ou effacez la recherche.';

  @override
  String get homeTravelProgressDestinations => 'Destinations';

  @override
  String get homeTravelProgressCountriesVisited => 'Pays visités';

  @override
  String get homeTravelProgressMemories => 'Souvenirs';

  @override
  String get homeTravelProgressPlanned => 'Prévus';

  @override
  String get homeTravelProgressTitle => 'Votre parcours';

  @override
  String homeWishlistDestinations(int count) {
    return '$count destinations';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    return '+$count destinations';
  }

  @override
  String get homeWishlistTitle => 'Envies';

  @override
  String importAlbumSuffix(Object albumName) {
    return 'de $albumName';
  }

  @override
  String get importRecentAlbum => 'Récentes';

  @override
  String get importChooseLocationFirst =>
      'Choisissez un lieu avant de créer le souvenir.';

  @override
  String get importChooseManually => 'Choisir manuellement';

  @override
  String get importChoosePhotosSubtitle =>
      'Sélectionnez les photos qui formeront ensemble un souvenir.';

  @override
  String get importChoosePhotosTitle => 'Choisissez vos photos';

  @override
  String get importChoosePlace => 'Confirmer le lieu';

  @override
  String get importClear => 'Effacer';

  @override
  String get searchClear => 'Effacer la recherche';

  @override
  String get importContinueToAddMemory => 'Continuer à modifier le souvenir';

  @override
  String get importLocal => 'Sur cet appareil';

  @override
  String get importManagePhotoSelection => 'Gérer la sélection de photos';

  @override
  String get importLimitedPhotoAccessHint =>
      'Seules les photos que vous avez autorisées sont visibles. Vous pouvez modifier cette sélection ici à tout moment.';

  @override
  String get importManual => 'À la main';

  @override
  String get importManualPickerCountries => 'Pays';

  @override
  String get importManualPickerHint =>
      'Rechercher des pays, destinations ou lieux';

  @override
  String get importManualPickerNoResults => 'Aucun lieu correspondant.';

  @override
  String get importManualPickerOnlinePlaces => 'Lieux en ligne';

  @override
  String get importManualPickerDestinations => 'Destinations';

  @override
  String get importManualPickerPois => 'Lieux';

  @override
  String get importManualPickerSubtitle =>
      'Choisissez le pays, la destination ou le lieu de ce souvenir.';

  @override
  String get importManualPickerTitle => 'Choisir un lieu';

  @override
  String get importMatchErrorTitle =>
      'Impossible de charger les lieux à proximité';

  @override
  String get importMatched => 'Correspondance';

  @override
  String get importMatchingPlaces => 'Recherche de lieux à proximité…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return 'Ces photos contiennent $count lieux. Le lieu choisi s’appliquera à tout le souvenir.';
  }

  @override
  String get importMetaDefaultDate => 'Date suggérée';

  @override
  String get importMetaGpsPhotos => 'Photos avec un lieu';

  @override
  String get importMetaPhotos => 'Photos';

  @override
  String get importMixedLocationsWarning =>
      'Ces photos contiennent plusieurs lieux. Le premier est proposé, mais vous pouvez en choisir un autre.';

  @override
  String get importNoGpsSubtitle =>
      'Ces photos ne contiennent aucun lieu. Choisissez le lieu du souvenir pour continuer.';

  @override
  String get importNoGpsTitle => 'Lieu introuvable';

  @override
  String get importNoPhotosInAlbum => 'Aucune photo trouvée dans cet album.';

  @override
  String get importNoPlacesInRadius =>
      'Aucun lieu trouvé dans ce rayon. Essayez un autre rayon ou choisissez manuellement.';

  @override
  String get importSomeSuggestionsUnavailable =>
      'Certains lieux à proximité n’ont pas pu être chargés. Vous pouvez choisir un lieu manuellement.';

  @override
  String get importPermissionSubtitle =>
      'Vous choisissez les photos à importer. Le lieu et la date sont lus uniquement sur votre appareil.';

  @override
  String get importPermissionTitle => 'Accès aux photos';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    return '$count photos sélectionnées$albumSuffix';
  }

  @override
  String get importPickManually => 'Choisir manuellement';

  @override
  String get importPreparing => 'Préparation de l’import...';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return 'Photos : $photos · Lieux : $groups';
  }

  @override
  String get importReadError => 'Impossible de lire les photos sélectionnées.';

  @override
  String get importSelectLocation => 'Choisir le lieu';

  @override
  String get importSelectedPhotos => 'Photos sélectionnées';

  @override
  String get importTitle => 'Importer des souvenirs';

  @override
  String get importPromiseTitle => 'Emportez vos souvenirs';

  @override
  String get importPromiseBody =>
      'Choisissez les photos qui comptent. Travel Archive les vérifie, affiche les souvenirs prévus et n’ajoute rien sans votre accord.';

  @override
  String get importTrustReview => 'Vérifiez chaque souvenir avant son ajout';

  @override
  String get importTrustDuplicates => 'Les photos déjà présentes sont ignorées';

  @override
  String get importTrustExistingSafe =>
      'Vos souvenirs existants ne sont jamais remplacés ni modifiés';

  @override
  String get importChooseSource => 'Choisissez par où commencer';

  @override
  String get importSourceSystemTitle => 'Choisir des photos';

  @override
  String get importSourceSystemSubtitle =>
      'Utilisez le sélecteur privé de votre téléphone';

  @override
  String get importSourceLibraryTitle => 'Parcourir les albums';

  @override
  String get importSourceLibrarySubtitle =>
      'Choisissez un album, une période ou un grand groupe';

  @override
  String get importSourceFilesTitle => 'Choisir des images';

  @override
  String get importSourceFilesSubtitle =>
      'Ouvrez des images depuis Fichiers ou un service connecté';

  @override
  String get importPrivateProcessingNote =>
      'Dates, lieux et doublons sont vérifiés sur cet appareil. Les fichiers d’origine restent inchangés.';

  @override
  String get importHistoryAction => 'Historique';

  @override
  String get importHistoryTitle => 'Historique des imports';

  @override
  String get importHistoryEmpty =>
      'Les imports terminés apparaîtront ici avec leur résultat et une option d’annulation sûre.';

  @override
  String importHistorySummary(int memories, int photos) {
    return '$memories souvenirs · $photos photos';
  }

  @override
  String get importHistoryUndone => 'Annulé';

  @override
  String get importLibraryAccessTitle => 'Parcourir votre photothèque';

  @override
  String get importLibraryAccessBody =>
      'L’accès sert uniquement à parcourir vos albums ici. Revenez en arrière pour choisir quelques photos sans donner accès à la photothèque.';

  @override
  String get importDateRangeAction => 'Période';

  @override
  String get importSelectAlbumAction => 'Choisir un album';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return 'Photo $position, sélectionnée : $selected';
  }

  @override
  String get importAnalysisTitle => 'Vérification des photos';

  @override
  String get importAnalysisBody =>
      'Lecture des dates et lieux, contrôle des fichiers et détection des photos déjà présentes.';

  @override
  String importAnalysisProgress(int completed, int total) {
    return '$completed sur $total vérifiées';
  }

  @override
  String get importPreviewTitle => 'Votre import est prêt';

  @override
  String get importPreviewBody =>
      'Réglez la création des souvenirs, choisissez éventuellement un voyage et retirez ce que vous ne voulez pas.';

  @override
  String get importSummaryMemories => 'Souvenirs à créer';

  @override
  String get importSummaryNewPhotos => 'Nouvelles photos';

  @override
  String get importSummaryDuplicates => 'Doublons ignorés';

  @override
  String get importSummaryStorage => 'Espace estimé';

  @override
  String get importGroupingTitle => 'Regrouper les photos en';

  @override
  String get importGroupingHelp =>
      'Les groupes suggérés utilisent l’heure et la distance';

  @override
  String get importGroupingEvents => 'Événements suggérés';

  @override
  String get importGroupingDays => 'Un souvenir par jour';

  @override
  String get importGroupingIndividual => 'Un souvenir par photo';

  @override
  String get importDestinationTitle => 'Ajouter au voyage';

  @override
  String get importNoTrip => 'Aucun voyage — conserver dans Souvenirs';

  @override
  String get importNeedsAttention => 'Bon à savoir';

  @override
  String importLowConfidenceDates(int count) {
    return '$count photos utilisent la date du fichier, faute de date de prise de vue.';
  }

  @override
  String importMissingLocations(int count) {
    return '$count photos n’ont pas de lieu. Elles peuvent tout de même être importées.';
  }

  @override
  String importUnsupportedItems(int count) {
    return '$count fichiers ne peuvent pas être lus de manière sûre et seront ignorés.';
  }

  @override
  String get importPlannedMemories => 'Souvenirs prévus';

  @override
  String get importExistingSafeBody =>
      'Seuls les groupes cochés seront ajoutés. Vos souvenirs actuels restent inchangés.';

  @override
  String importGroupPhotoCount(int count) {
    return '$count nouvelles photos';
  }

  @override
  String get importEditMemoryTitle => 'Vérifier le souvenir';

  @override
  String get importMemoryTitleLabel => 'Titre (facultatif)';

  @override
  String get importMemoryDateLabel => 'Date du souvenir';

  @override
  String get importUseSuggestedPlace => 'Utiliser le lieu suggéré';

  @override
  String importActionCount(int memories, int photos) {
    return 'Importer $memories souvenirs · $photos photos';
  }

  @override
  String get importProgressTitle => 'Ajout de vos souvenirs';

  @override
  String importCommitProgress(int completed, int total) {
    return '$completed souvenirs créés sur $total';
  }

  @override
  String get importCancelMeaning =>
      'Vous pouvez arrêter après le souvenir en cours. Ceux déjà ajoutés resteront disponibles et pourront être annulés depuis le résultat.';

  @override
  String get importCompleteTitle => 'Vos souvenirs sont là';

  @override
  String get importPartialTitle => 'Import arrêté sans risque';

  @override
  String importCompleteSummary(int memories, int photos) {
    return '$memories souvenirs avec $photos photos ont été ajoutés.';
  }

  @override
  String importDuplicatesSkipped(int count) {
    return '$count photos déjà présentes ont été ignorées.';
  }

  @override
  String importFailedItems(int count) {
    return '$count photos n’ont pas pu être ajoutées. Aucun souvenir existant n’a été modifié.';
  }

  @override
  String get importViewMemories => 'Voir les souvenirs importés';

  @override
  String get importUndoAction => 'Annuler cet import';

  @override
  String get importUndoing => 'Annulation de l’import…';

  @override
  String get importUndoComplete =>
      'Les souvenirs importés ont été placés dans la corbeille.';

  @override
  String importUndoProtected(int undone, int protected) {
    return '$undone souvenirs ont été annulés. $protected souvenirs modifiés ou indisponibles ont été conservés.';
  }

  @override
  String get importMoreAction => 'Importer davantage';

  @override
  String get importErrorTooMany =>
      'Sélectionnez moins de 5 000 photos à la fois.';

  @override
  String get importErrorTotalTooLarge =>
      'Cette sélection est trop volumineuse pour être préparée en toute sécurité. Choisissez un album ou une période plus restreints.';

  @override
  String get importErrorBusy =>
      'Une autre opération sur les données est en cours. Relancez l’importation une fois celle-ci terminée.';

  @override
  String get importErrorGeneric =>
      'Ces photos n’ont pas pu être préparées en toute sécurité. Aucun élément n’a été ajouté.';

  @override
  String get importErrorStorageUnknown =>
      'L’espace disponible n’a pas pu être vérifié, l’importation n’a donc pas démarré. Libérez de l’espace et réessayez.';

  @override
  String get importErrorStorageInsufficient =>
      'L’espace libre est insuffisant pour cette importation. Sélectionnez moins de photos ou libérez de l’espace.';

  @override
  String get importToday => 'Aujourd’hui';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Continuer avec $count photos',
      one: 'Continuer avec 1 photo',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => 'Impossible de retrouver ce souvenir.';

  @override
  String get memoryDetailOpenPlace => 'Ouvrir le lieu';

  @override
  String get memoryFeedAll => 'Tous';

  @override
  String get memoryFeedApply => 'Appliquer';

  @override
  String get memoryFeedClearFilter => 'Effacer le filtre';

  @override
  String get memoryFeedEmpty => 'Aucun souvenir pour le moment';

  @override
  String get memoryFeedEmptySubtitle =>
      'Commencez à explorer et gardez votre premier souvenir.';

  @override
  String get memoryFeedEmptyTagged =>
      'Aucun souvenir ne correspond à cette étiquette';

  @override
  String get memoryFeedFilterByTag => 'Filtrer par étiquette';

  @override
  String get memoryFeedHighestRated => 'Mieux notés';

  @override
  String get memoryFeedNewestFirst => 'Plus récents d’abord';

  @override
  String get memoryFeedOldestFirst => 'Plus anciens d’abord';

  @override
  String get memoryFeedSortBy => 'Trier par';

  @override
  String get memoryFeedTitle => 'Votre fil de souvenirs';

  @override
  String get memoriesFeedActionTitle => 'Souvenirs';

  @override
  String get memoriesFeedActionSubtitle =>
      'Parcourez tous vos souvenirs enregistrés.';

  @override
  String get memoriesFutureNoteTitle => 'Votre archive de souvenirs';

  @override
  String get memoriesFutureNoteSubtitle =>
      'Les souvenirs à la une, albums et histoires apparaissent ici.';

  @override
  String get memoriesGalleryActionTitle => 'Galerie photo';

  @override
  String get memoriesGalleryActionSubtitle =>
      'Parcourez vos photos enregistrées.';

  @override
  String get memoriesSearchTooltip => 'Rechercher des souvenirs';

  @override
  String get memoriesSubtitle =>
      'Souvenirs, photos, voyages, carnets et statistiques réunis dans vos archives personnelles.';

  @override
  String get memoriesTitle => 'Archives';

  @override
  String get navAtlas => 'Atlas';

  @override
  String get navGlobe => 'Explorer';

  @override
  String get navHome => 'Accueil';

  @override
  String get navMemories => 'Archives';

  @override
  String get navNearby => 'Autour';

  @override
  String get navSearch => 'Recherche';

  @override
  String get navStats => 'Bilan';

  @override
  String get nearbyLoadingLocation => 'Localisation en cours…';

  @override
  String get nearbyOpenLocationSettings =>
      'Ouvrir les réglages de localisation';

  @override
  String get nearbyRecenterTooltip => 'Recentrer et actualiser';

  @override
  String nearbyRefreshFailed(Object error) {
    return 'Actualisation impossible : $error';
  }

  @override
  String get nearbyPermissionUnavailable =>
      'L’accès à la localisation est désactivé';

  @override
  String get nearbyGpsTimeout =>
      'Votre position prend plus de temps que prévu. Rapprochez-vous d’une fenêtre et réessayez.';

  @override
  String get nearbyRefreshLocationFailed =>
      'Impossible d\'actualiser votre position.';

  @override
  String get nearbySheetAddMemory => 'Ajouter un souvenir';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name est déjà enregistré.';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return 'Déjà dans votre liste : $name';
  }

  @override
  String get nearbySheetCollapse => 'Réduire';

  @override
  String get nearbySheetDirections => 'Itinéraire';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      'L’itinéraire à pied s’ouvrira dans une autre app de cartes avec votre position actuelle et les coordonnées de destination.';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return 'Impossible d’ouvrir l’itinéraire : $error';
  }

  @override
  String get nearbySheetEmpty => 'Aucun lieu trouvé à proximité';

  @override
  String get nearbySheetExpand => 'Développer';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lieux trouvés',
      one: '1 lieu trouvé',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => 'Souvenir';

  @override
  String get nearbySheetNoMapsApp => 'Aucune app de cartes n’est disponible.';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return 'Impossible d’ouvrir le formulaire du souvenir : $error';
  }

  @override
  String get nearbySheetRefreshTooltip => 'Actualiser les lieux autour';

  @override
  String get nearbySheetRetry => 'Réessayer';

  @override
  String get nearbySheetSave => 'Enregistrer';

  @override
  String nearbySheetSaveFailed(Object error) {
    return 'Enregistrement impossible : $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name enregistré.';
  }

  @override
  String get nearbySheetSavedAction => 'Enregistré';

  @override
  String get nearbySheetStatusMemory => 'Avec souvenir';

  @override
  String get nearbySheetStatusWishlist => 'Dans votre liste';

  @override
  String get nearbySheetTitle => 'Autour de vous';

  @override
  String get nearbySheetWishlist => 'Liste';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return 'Impossible d’ajouter ce lieu à votre liste : $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return 'Ajouté à votre liste : $name';
  }

  @override
  String get nearbySheetWishlistedAction => 'Dans votre liste';

  @override
  String get nearbyTitle => 'Autour';

  @override
  String get nearbyAddPlace => 'Ajouter un lieu';

  @override
  String get nearbyHeadingMode => 'Mode orientation';

  @override
  String get nearbySearchThisArea => 'Rechercher dans cette zone';

  @override
  String get onThisDayEmptySubtitle =>
      'Dès que vous ajoutez des souvenirs, ils apparaîtront ici à la prochaine date anniversaire.';

  @override
  String get onThisDayEmptyTitle => 'Aucun souvenir pour cette date';

  @override
  String get onThisDayExploreAdd => 'Explorer et ajouter des souvenirs';

  @override
  String get onThisDayTitle => 'Ce jour-là';

  @override
  String get onboardingGetStarted => 'Commencer';

  @override
  String get onboardingNext => 'Suivant';

  @override
  String get onboardingPage1Subtitle =>
      'Marquez les lieux où vous êtes allé et gardez les souvenirs liés à chacun d’eux.';

  @override
  String get onboardingPage1Title => 'Votre vie sur la carte';

  @override
  String get onboardingPage2Subtitle =>
      'Trouvez les lieux autour de vous, gardez-les ou transformez l’instant en souvenir en quelques secondes.';

  @override
  String get onboardingPage2Title => 'Voyez ce qu’il y a autour';

  @override
  String get onboardingPage3Subtitle =>
      'Tout reste sur cet appareil, sauf si vous choisissez de sauvegarder ou de partager.';

  @override
  String get onboardingPage3Title => 'Vos souvenirs restent privés';

  @override
  String get onboardingSkip => 'Passer';

  @override
  String get poiAddFirstMemory =>
      'Ajoutez votre premier souvenir pour ce lieu.';

  @override
  String get poiAddMemory => 'Ajouter un souvenir';

  @override
  String get poiAddedByYou => 'Ajouté par vous';

  @override
  String get poiDeletePlace => 'Placer ce lieu dans la corbeille ?';

  @override
  String poiDeletePlaceMessage(Object name) {
    return 'Voulez-vous vraiment supprimer « $name » ? Tous les souvenirs et toutes les photos seront perdus.';
  }

  @override
  String get poiFromTouristDatabase => 'Issu de la base touristique';

  @override
  String get poiLoadingOnlineDetails => 'Chargement des détails en ligne...';

  @override
  String get poiLoadingDetails => 'Chargement des détails…';

  @override
  String get poiMemories => 'Souvenirs';

  @override
  String get poiNoCachedDescriptionTitle =>
      'Aucune description en cache pour ce lieu pour le moment.';

  @override
  String get poiNoCachedDescriptionBody =>
      'Connectez-vous pour charger plus de détails depuis des sources en ligne.';

  @override
  String get poiNoMemoriesYet => 'Pas encore de souvenirs';

  @override
  String poiPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get poiPlanned => 'Prévu';

  @override
  String get poiQuickAdd => 'Ajout rapide';

  @override
  String get poiReadMore => 'Lire la suite';

  @override
  String get poiShowLess => 'Réduire';

  @override
  String get poiVisitPlanTitle => 'Plan de visite';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name → $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return 'Impossible de passer de $currentStatus à $targetStatus.';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeName contient des souvenirs. Son statut ne peut pas être retiré.';
  }

  @override
  String get poiTouristSpot => 'Lieu touristique';

  @override
  String get poiTypeFood => 'Gastronomie';

  @override
  String get poiTypeGeneral => 'Mixte';

  @override
  String get poiTypeLandmark => 'Emblématique';

  @override
  String get poiTypeMarket => 'Marché';

  @override
  String get poiTypeMonument => 'Monument';

  @override
  String get poiTypeMuseum => 'Musée';

  @override
  String get poiTypeNature => 'Nature';

  @override
  String get poiTypeOther => 'Autre';

  @override
  String get poiTypePark => 'Parc';

  @override
  String get poiTypePlaceMemoryAnchor => 'Lieu';

  @override
  String get poiTypeReligious => 'Religieux';

  @override
  String get poiVisited => 'Visité';

  @override
  String get poiWishlist => 'Envies';

  @override
  String get quickAddAutoTitleHint =>
      'Créé automatiquement à partir du nom du lieu.';

  @override
  String get quickAddAddDetails => 'Ajouter des détails';

  @override
  String get quickAddAutoTitleLabel => 'Enregistré comme';

  @override
  String get quickAddChangePhoto => 'Modifier';

  @override
  String get quickAddChooseFromGallery => 'Choisir dans la galerie';

  @override
  String get quickAddChoosePhoto => 'Ajouter une photo';

  @override
  String get quickAddDefaultTitle => 'Souvenir';

  @override
  String get quickAddNoteHelper => 'Une courte note suffit.';

  @override
  String get quickAddNoteHint => 'Écrire une note (facultatif)';

  @override
  String get quickAddNoteTitle => 'Que s\'est-il passé ?';

  @override
  String get quickAddPhotoHint => 'Ajouter une photo (facultatif)';

  @override
  String get quickAddPhotoTitle => 'Photo';

  @override
  String get quickAddRating => 'Note';

  @override
  String get quickAddRatingTitle => 'Note rapide';

  @override
  String get quickAddRemovePhoto => 'Supprimer la photo';

  @override
  String get quickAddSaveMemory => 'Enregistrer le souvenir';

  @override
  String get quickAddSaved => 'Souvenir enregistré.';

  @override
  String get quickAddSaving => 'Enregistrement…';

  @override
  String get quickAddSubtitle =>
      'Enregistrez le moment maintenant. Ajoutez les détails plus tard.';

  @override
  String get quickAddTags => 'Tags rapides';

  @override
  String get quickAddTakePhoto => 'Prendre une photo';

  @override
  String get quickAddTitle => 'Sauvegarde rapide';

  @override
  String get quickMemorySheetNoDestinations => 'Aucune destination trouvée';

  @override
  String get quickMemorySheetNoPois => 'Aucun lieu trouvé';

  @override
  String get quickMemorySheetSearchHint =>
      'Rechercher des destinations ou des lieux';

  @override
  String get quickMemorySheetSelectLocationFirst =>
      'Choisissez d’abord un pays ou une destination.';

  @override
  String get quickMemorySheetTitle => 'Ajouter un souvenir';

  @override
  String get memoryPlacePickerPlaceTitle => 'Choisir un lieu';

  @override
  String get memoryPlacePickerDestinationTitle => 'Choisir une destination';

  @override
  String get memoryPlacePickerCountryTitle => 'Choisir un pays';

  @override
  String get memoryPlacePickerWorldSubtitle => 'Monde entier';

  @override
  String get quickMemorySheetWithoutPoi => 'Ajouter sans lieu';

  @override
  String get quickMemorySheetWithoutPoiHint =>
      'Choisissez un lieu, ajoutez-en un ou continuez sans lieu.';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return 'Impossible d’ouvrir ce lieu : $error';
  }

  @override
  String get searchCountriesLabel => 'Pays';

  @override
  String searchCountryNotFound(Object countryId) {
    return 'Pays $countryId introuvable';
  }

  @override
  String get searchDiscoveryTip =>
      'Recherche dans vos archives et sur la carte.';

  @override
  String get searchHint =>
      'Rechercher des souvenirs, voyages, destinations ou lieux';

  @override
  String get searchLoad => 'Charger';

  @override
  String searchNoLocalResultsFor(Object query) {
    return 'Aucun résultat local pour « $query »';
  }

  @override
  String searchNoResultsFor(Object query) {
    return 'Aucun résultat pour « $query »';
  }

  @override
  String get searchNoVisitedCountries => 'Aucun pays visité pour le moment';

  @override
  String get searchOpen => 'Ouvrir';

  @override
  String searchPlaceAdded(Object name) {
    return '$name ajouté.';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    return '$name ajouté. $count lieux chargés.';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name existe déjà.';
  }

  @override
  String get searchDestinationsLabel => 'Destinations';

  @override
  String get searchPoisLabel => 'Lieux';

  @override
  String searchPopulation(Object population) {
    return 'Pop. : $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => 'Monument';

  @override
  String get searchQuickChipMuseum => 'Musée';

  @override
  String get searchQuickChipParis => 'Paris';

  @override
  String get searchQuickChipTurkey => 'Turquie';

  @override
  String get searchQuickSearch => 'Recherche rapide';

  @override
  String get searchTitle => 'Recherche';

  @override
  String get searchRecentSearches => 'Recherches récentes';

  @override
  String get searchRemoveRecent => 'Supprimer la recherche récente';

  @override
  String get searchStartExploring => 'Commencez à explorer votre carte';

  @override
  String get searchVisitedCountries => 'Pays visités';

  @override
  String searchVisitedCountriesCount(int count) {
    return 'Pays visités ($count)';
  }

  @override
  String get settingsBackup => 'Sauvegarde';

  @override
  String get settingsContentSubtitle =>
      'Les descriptions privilégient la langue de l’app puis l’anglais.';

  @override
  String get settingsContentTitle => 'Langue du contenu';

  @override
  String get settingsDebugDatabase => 'Base debug';

  @override
  String get settingsGlobeDay => 'Jour';

  @override
  String get settingsGlobeNight => 'Nuit';

  @override
  String get settingsGlobeSubtitle =>
      'Choisissez si le globe 3D s’ouvre en mode jour ou nuit.';

  @override
  String get settingsGlobeTitle => 'Apparence du globe';

  @override
  String get settingsImportMemories => 'Importer des souvenirs';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageEnglish => 'Anglais';

  @override
  String get settingsLanguageFrench => 'Français';

  @override
  String get settingsLanguageGerman => 'Allemand';

  @override
  String get settingsLanguageJapanese => '日本語';

  @override
  String get settingsLanguageKorean => '한국어';

  @override
  String get settingsLanguagePortuguese => 'Portugais';

  @override
  String get settingsLanguageSpanish => 'espagnol';

  @override
  String get settingsLanguageSubtitle =>
      'Choisissez Système ou l’une des langues prises en charge pour l’interface.';

  @override
  String get settingsLanguageSystem => 'Système';

  @override
  String get settingsLanguageTitle => 'Langue de l’app';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsTitle => 'Réglages';

  @override
  String get settingsToolsTitle => 'Outils';

  @override
  String get statsActivityTitle => 'Activité';

  @override
  String get statsDestinationsCount => 'Destinations';

  @override
  String statsDestinationCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinations',
      one: '1 destination',
    );
    return '$_temp0';
  }

  @override
  String get statsCountriesCount => 'Pays';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '$visited sur $total pays';
  }

  @override
  String get statsCoverageTitle => 'Couverture';

  @override
  String get statsCurrentStreak => 'Série en cours';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours',
      one: '1 jour',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => 'Base debug';

  @override
  String get statsLongestStreak => 'Meilleure série';

  @override
  String get statsMemoriesCount => 'Souvenirs';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souvenirs',
      one: '1 souvenir',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => 'Chronologie mensuelle';

  @override
  String get statsMostActiveMonth => 'Meilleur mois';

  @override
  String get statsMostPhotographedTitle => 'Les plus photographiés';

  @override
  String get statsNoMemoriesSubtitle =>
      'Ajoutez des souvenirs pour voir votre activité et vos habitudes de voyage.';

  @override
  String get statsNoMemoriesTitle => 'Tes repères apparaîtront ici';

  @override
  String get statsOverviewTitle => 'Vue d’ensemble';

  @override
  String statsPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String get statsPhotosCount => 'Photos';

  @override
  String statsPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lieux',
      one: '1 lieu',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => 'Lieux';

  @override
  String get statsPlanned => 'Prévu';

  @override
  String get statsRecentlyVisited => 'Récemment visités';

  @override
  String get statsSettingsTooltip => 'Ouvrir les réglages';

  @override
  String get statsStreaksTitle => 'Séries';

  @override
  String get statsThisMonth => 'Ce mois-ci';

  @override
  String get statsThisYear => 'Cette année';

  @override
  String get statsTitle => 'Bilan';

  @override
  String get statsTopCategoriesTitle => 'Catégories principales';

  @override
  String get statsTopDestinationsTab => 'Destinations';

  @override
  String get statsTopListEmpty =>
      'Ajoutez plus de souvenirs pour révéler vos classements.';

  @override
  String get statsTopPlacesTab => 'Lieux';

  @override
  String get statsTopSpotsTitle => 'Meilleurs spots';

  @override
  String get statsVisited => 'Visité';

  @override
  String get statsWishlist => 'Envies';

  @override
  String get statsWorldCoverage => 'Couverture mondiale';

  @override
  String get travelMapDetails => 'Détails';

  @override
  String get travelMapLoadingPois => 'Chargement des lieux…';

  @override
  String get travelMapPlaceNotFound => 'Lieu introuvable';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lieux',
      one: '1 lieu',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    return '$count lieux chargés';
  }

  @override
  String get travelMapSearchHint => 'Rechercher des lieux';

  @override
  String get travelPlaceFilterAll => 'Tout';

  @override
  String get destinationLoadingPlacesSubtitle =>
      'Chargement des lieux de cette destination.';

  @override
  String get travelPlaceLoadingPoisTitle => 'Chargement des lieux...';

  @override
  String get travelPlaceNoPlacesFoundTitle => 'Aucun lieu trouvé';

  @override
  String get travelPlaceNoPoisSubtitle =>
      'Aucun lieu disponible pour le moment. Tirez pour actualiser.';

  @override
  String get travelPlaceRefreshingPois => 'Actualisation des POI...';

  @override
  String get travelPlaceSearchHint => 'Rechercher des lieux';

  @override
  String get destinationTitleFallback => 'Destination';

  @override
  String get commonCreate => 'Créer';

  @override
  String get commonEdit => 'Modifier';

  @override
  String get commonRemove => 'Retirer';

  @override
  String get commonSave => 'Enregistrer';

  @override
  String get tripLabel => 'Voyage';

  @override
  String get tripsLabel => 'Voyages';

  @override
  String get tripNewDialogTitle => 'Nouveau voyage';

  @override
  String get tripEditDialogTitle => 'Modifier le voyage';

  @override
  String get tripTitleHint => 'Titre du voyage';

  @override
  String get tripSelectTitle => 'Choisir un voyage';

  @override
  String get tripNew => 'Nouveau voyage';

  @override
  String get tripBrowse => 'Parcourir les voyages';

  @override
  String get tripRecent => 'Voyages récents';

  @override
  String get tripsSearchHint => 'Rechercher des voyages';

  @override
  String get tripsEmptyTitle => 'Aucun voyage pour le moment';

  @override
  String get tripsEmptySubtitle =>
      'Créez votre premier voyage pour regrouper vos souvenirs.';

  @override
  String get tripsSearchEmptyTitle => 'Aucun voyage correspondant';

  @override
  String get tripsSearchEmptySubtitle =>
      'Essayez un autre titre ou effacez la recherche.';

  @override
  String get tripNoMemories => 'Aucun souvenir pour l\'instant';

  @override
  String get tripDeleteTitle => 'Placer le voyage dans la corbeille ?';

  @override
  String get tripDeleteBody =>
      'Le voyage restera 30 jours dans la corbeille. Ses souvenirs restent dans votre bibliothèque.';

  @override
  String get tripNotFound => 'Voyage introuvable';

  @override
  String get tripMemoriesTitle => 'Souvenirs';

  @override
  String get tripChangeCover => 'Changer la couverture';

  @override
  String tripCreatedOn(Object date) {
    return 'Créé le $date';
  }

  @override
  String get tripCreateBook => 'Créer un carnet de voyage';

  @override
  String get tripSummary => 'Résumé du voyage';

  @override
  String get tripDateRange => 'Période';

  @override
  String get tripDateStart => 'Début';

  @override
  String get tripDateEnd => 'Fin';

  @override
  String get tripEditMemories => 'Modifier les souvenirs';

  @override
  String get tripMemoryRemoved => 'Souvenir retiré du voyage';

  @override
  String get tripAddExistingMemory => 'Ajouter un souvenir';

  @override
  String get tripChooseMemory => 'Choisir un souvenir';

  @override
  String get tripChooseMemorySubtitle =>
      'Ajoutez un souvenir existant à ce voyage. S’il appartient à un autre voyage, il sera déplacé ici.';

  @override
  String get tripMemoryAdded => 'Souvenir ajouté à ce voyage.';

  @override
  String get tripNoAvailableMemories => 'Aucun souvenir à ajouter';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      'Tous les souvenirs de votre bibliothèque font déjà partie de ce voyage.';

  @override
  String get tripNoPhotos => 'Aucune photo';

  @override
  String get tripCoverPickerTitle => 'Choisir la couverture';

  @override
  String get tripCoverPickerSubtitle => 'Choisissez une photo de ce voyage.';

  @override
  String get tripTravelBookSoon =>
      'carnet de voyage sera bientôt disponible ici.';

  @override
  String get tripFilterEmpty =>
      'Aucun souvenir pour ce filtre de voyage pour l\'instant.';

  @override
  String get tripFilterClear => 'Effacer le filtre de voyage';

  @override
  String get tripAllMemories => 'Tous les souvenirs';

  @override
  String get triplessMemories => 'Souvenirs sans voyage';

  @override
  String get statsTopTripsTitle => 'Voyages principaux';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souvenirs',
      one: '$count souvenir',
    );
    return '$_temp0';
  }

  @override
  String tripPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '$count photo',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lieux',
      one: '$count lieu',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => 'Partager la carte';

  @override
  String get shareMapFormatSection => 'Format';

  @override
  String get shareMapThemeSection => 'Thème';

  @override
  String get shareMapLayersSection => 'Calques';

  @override
  String get shareMapStatsSection => 'Statistiques';

  @override
  String get shareMapTitleSection => 'Titre';

  @override
  String get shareMapFormatPost => 'Publication';

  @override
  String get shareMapFormatStory => 'Histoire';

  @override
  String get shareMapThemeDark => 'Sombre';

  @override
  String get shareMapThemeLight => 'Clair';

  @override
  String get shareMapExplored => 'Exploré';

  @override
  String get shareMapDefaultTitle => 'Ma carte de voyage';

  @override
  String get shareMapSave => 'Enregistrer';

  @override
  String get shareMapShare => 'Partager';

  @override
  String get shareMapSavedToGallery => 'Enregistré dans la galerie';

  @override
  String get shareMapExportFailed =>
      'Impossible d’exporter la carte. Réessayez.';

  @override
  String get shareMapCtaTitle => 'Partagez votre carte de voyage';

  @override
  String get shareMapCtaSubtitle =>
      'Créez une affiche cartographique à partager';

  @override
  String get galleryTitle => 'Galerie photo';

  @override
  String get galleryAllPhotos => 'Toutes les photos';

  @override
  String get galleryAll => 'Tout';

  @override
  String get galleryFilterCountry => 'Pays';

  @override
  String get galleryFilterDestination => 'Destination';

  @override
  String get galleryFilterPlace => 'Lieu';

  @override
  String get galleryFilterTrip => 'Voyage';

  @override
  String get galleryFilterSearchHint => 'Rechercher des filtres';

  @override
  String get galleryFilterNoResults => 'Aucune option correspondante.';

  @override
  String get galleryEmptyTitle => 'Pas encore de photos';

  @override
  String get galleryEmptySubtitle =>
      'Ajoutez des photos à un souvenir pour les retrouver ici.';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return 'Aucune photo pour $name';
  }

  @override
  String get galleryFilteredEmptySubtitle => 'Essayez un autre filtre.';

  @override
  String get galleryClearFilter => 'Effacer le filtre';

  @override
  String get galleryLoadMoreFailed => 'Impossible de charger les photos.';

  @override
  String get galleryViewerNotFound => 'Cette photo n’est plus disponible.';

  @override
  String get galleryViewerInfo => 'Infos photo';

  @override
  String get galleryViewerMemory => 'Souvenir';

  @override
  String get galleryViewerExternalMapsMessage =>
      'Cela ouvrira les coordonnées enregistrées dans une autre app de cartes, en dehors de Travel Archive.';

  @override
  String get galleryViewerShowOnMap => 'Afficher sur la carte';

  @override
  String get galleryViewerMapAction => 'Ouvrir dans Cartes';

  @override
  String get galleryViewerMapFailed => 'Impossible d\'ouvrir Cartes.';

  @override
  String get externalMapsDialogTitle => 'Ouvrir une app de cartes externe ?';

  @override
  String get offlineMapNotice =>
      'Vous consultez un plan téléchargé. Les mises à jour en ligne ne sont pas affichées.';

  @override
  String get travelBookPreviewTitle => 'Carnet de voyage';

  @override
  String get travelBookEmptyTitle => 'Aucune page pour le moment';

  @override
  String get travelBookEmptySubtitle =>
      'Ajoutez au moins un souvenir pour transformer ce voyage en livre.';

  @override
  String get travelBookSummaryTitle => 'Résumé du voyage';

  @override
  String get travelBookMemories => 'Souvenirs';

  @override
  String get travelBookPhotos => 'Photos';

  @override
  String get travelBookPlaces => 'Lieux';

  @override
  String get travelBookCountries => 'Pays';

  @override
  String get travelBookSavePdf => 'Enregistrer le PDF';

  @override
  String get travelBookSharePdf => 'Partager le PDF';

  @override
  String get travelBookSavingPdf => 'Préparation du PDF…';

  @override
  String get travelBookPdfSaved => 'PDF enregistré.';

  @override
  String get travelBookPdfFailed => 'Impossible d\'exporter le PDF.';

  @override
  String get travelBookLoading => 'Création de votre livre…';

  @override
  String get travelBookBackCover => 'Créé avec Travel Archive';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return 'Page $current sur $total';
  }

  @override
  String get travelBookCreateTitle => 'Créer un carnet de voyage';

  @override
  String get travelBookCreateFailed =>
      'Impossible de créer le carnet de voyage.';

  @override
  String get travelBookJourneyMapTitle => 'Carte du voyage';

  @override
  String get travelBookUnavailableTitle => 'Carnet de voyage indisponible';

  @override
  String get travelBookUnavailableSubtitle =>
      'Ce voyage n\'a pas pu être chargé pour la génération de livres.';

  @override
  String get travelBookNoTripMemoriesTitle =>
      'Aucun souvenir de voyage pour l\'instant';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      'Ajoutez au moins un souvenir à ce voyage avant de créer un carnet de voyage.';

  @override
  String get travelBookBackToTrip => 'Retour au voyage';

  @override
  String get travelBookWizardChooseMemoriesTitle => 'Choisir les souvenirs';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      'Utilisez tous les souvenirs ou choisissez ceux à inclure dans le livre.';

  @override
  String get travelBookWizardChooseThemeTitle => 'Choisir un thème';

  @override
  String get travelBookWizardChooseThemeSubtitle =>
      'Choisissez la direction visuelle du livre généré.';

  @override
  String get travelBookWizardPickCoverTitle => 'Choisir la couverture';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      'Choisissez une photo de couverture ou laissez Travel Archive en choisir une.';

  @override
  String get travelBookWizardAddSubtitleTitle => 'Ajouter un sous-titre';

  @override
  String get travelBookWizardAddSubtitleSubtitle =>
      'Ajoutez un court sous-titre facultatif pour la page de garde.';

  @override
  String get travelBookWizardMapPagesTitle => 'Pages de carte';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      'Décidez si le livre doit insérer des pages de carte de voyage intelligente.';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return 'Mémoires $memories sélectionnées • Photos $photos disponibles';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle =>
      'Utiliser tous les souvenirs de voyage';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      'Désactivez cette option pour conserver des souvenirs spécifiques pour le livre.';

  @override
  String get travelBookWizardAllIncludedTitle => 'Tout le voyage est inclus';

  @override
  String get travelBookWizardAllIncludedSubtitle =>
      'Vous pouvez modifier la sélection avant de créer le livre.';

  @override
  String get travelBookWizardNoPhotosTitle =>
      'Aucune photo dans cette sélection';

  @override
  String get travelBookWizardNoPhotosSubtitle =>
      'Vous pouvez créer le livre maintenant et choisir une couverture plus tard.';

  @override
  String get travelBookWizardCoverSubtitleLabel =>
      'Sous-titre de la couverture';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      'Facultatif. Utilisez-le pour une courte ligne d’ambiance, de saison ou de contexte.';

  @override
  String get travelBookWizardCoverSubtitleHint =>
      'Exemple : Une semaine tranquille au bord de l’eau';

  @override
  String get travelBookWizardNoSubtitle => 'Pas de sous-titre';

  @override
  String get travelBookWizardInsertMapPagesTitle =>
      'Insérer des pages de carte intelligente';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      'Ajoutez des cartes d’itinéraire lorsque le voyage couvre une distance suffisante.';

  @override
  String get travelBookWizardGenerationSummaryTitle =>
      'Résumé de la génération';

  @override
  String get travelBookWizardCoverAutoNoPhoto =>
      'Auto (aucune photo sélectionnée)';

  @override
  String get travelBookWizardCoverAuto => 'Automatique';

  @override
  String get travelBookWizardCoverCustomPhoto => 'Photo personnalisée';

  @override
  String get travelBookWizardMapsEnabled => 'Activé';

  @override
  String get travelBookWizardMapsDisabled => 'Désactivé';

  @override
  String get travelBookDatesUnavailable => 'Dates indisponibles';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return 'Étape $current de $total';
  }

  @override
  String get travelBookWizardBack => 'Dos';

  @override
  String get travelBookWizardNext => 'Suivant';

  @override
  String get travelBookWizardCreateBook => 'Créer le livre';

  @override
  String get travelBookThemeMinimalName => 'Minimaliste';

  @override
  String get travelBookThemeMinimalDescription =>
      'Propre, moderne et sobre. Idéal pour les livres photo nets.';

  @override
  String get travelBookThemeVintageName => 'Ancien';

  @override
  String get travelBookThemeVintageDescription =>
      'Plus chaleureux et plus archivistique, avec un cadrage plus doux et une sensation de papier.';

  @override
  String get travelBookThemeModernMagazineName => 'Magazine moderne';

  @override
  String get travelBookThemeModernMagazineDescription =>
      'Un contraste plus net, éditorial et plus élevé pour des mises en page plus audacieuses.';

  @override
  String get travelBookAutomaticCoverTitle => 'Couverture automatique';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      'Utilisez la couverture du voyage ou laissez Travel Archive choisir une photo.';

  @override
  String get travelBookSelectedMemoryPhoto => 'Photo mémoire sélectionnée';

  @override
  String travelBookPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '1 photo',
    );
    return '$_temp0';
  }

  @override
  String travelBookMemoriesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souvenirs sélectionnés',
      one: '1 souvenir sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => 'Modifier le carnet de voyage';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Carnet de voyage régénéré avec $count avertissements.',
      one: 'Carnet de voyage régénéré avec 1 avertissement.',
      zero: 'Carnet de voyage régénéré.',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed =>
      'Impossible de régénérer le carnet de voyage.';

  @override
  String get travelBookReorderFailed => 'Impossible de réorganiser les pages.';

  @override
  String get travelBookManualMemoryPageAdded =>
      'Page de mémoire manuelle ajoutée.';

  @override
  String get travelBookManualMapPageAdded => 'Page de carte manuelle ajoutée.';

  @override
  String get travelBookManualQuotePageAdded => 'Page de texte ajoutée.';

  @override
  String get travelBookAddPageFailed => 'Impossible d\'ajouter la page.';

  @override
  String get travelBookAddQuotePageDialogTitle => 'Ajouter une page de texte';

  @override
  String get travelBookAddQuotePageDialogHint => 'Écrivez votre texte';

  @override
  String get travelBookAddQuotePlaceholder => 'Écrivez votre texte.';

  @override
  String get travelBookProjectNotFoundTitle => 'Carnet de voyage introuvable';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      'Ce projet a peut-être été supprimé ou n\'a jamais fini de générer.';

  @override
  String get travelBookBackToTrips => 'Retour aux voyages';

  @override
  String get travelBookPagesTitle => 'Pages';

  @override
  String get travelBookSavingOrder => 'Enregistrement de l’ordre…';

  @override
  String get travelBookNoPagesGenerated => 'Aucune page pour le moment.';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
      zero: 'Aucune page',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => 'Cartes sur';

  @override
  String get travelBookMapsOff => 'Cartes désactivées';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories souvenirs sélectionnés',
      one: '1 souvenir sélectionné',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos photos prêtes',
      one: '1 photo prête',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories =>
      'Chargement des souvenirs et photos sélectionnés…';

  @override
  String get travelBookSourceMemoriesLoadFailed =>
      'Impossible de charger les souvenirs sélectionnés.';

  @override
  String get travelBookRegenerateAll => 'Tout recréer';

  @override
  String get travelBookAddPageTitle => 'Ajouter une page';

  @override
  String get travelBookAddPageButton => 'Ajouter';

  @override
  String get travelBookExportPdf => 'Exporter en PDF';

  @override
  String get travelBookInspect => 'Inspecter';

  @override
  String get travelBookManualTag => 'Personnalisée';

  @override
  String get travelBookAddMemoryPageTitle => 'Page mémoire';

  @override
  String get travelBookAddMemoryPageSubtitle =>
      'Créez une page à partir d’un des souvenirs sélectionnés.';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle =>
      'Les souvenirs sélectionnés n’ont pas de photos pour une page de souvenir.';

  @override
  String get travelBookAddMapPageTitle => 'Page de la carte';

  @override
  String get travelBookAddMapPageSubtitle =>
      'Ajoutez un aperçu de l’itinéraire à partir des souvenirs sélectionnés.';

  @override
  String get travelBookAddMapPageDisabledSubtitle =>
      'Aucune donnée de coordonnées n’est disponible pour une page de carte.';

  @override
  String get travelBookAddQuotePageTitle => 'Page de texte';

  @override
  String get travelBookAddQuotePageSubtitle =>
      'Ajoutez du texte libre entre les chapitres de souvenirs.';

  @override
  String get travelBookChooseMemory => 'Choisir un souvenir';

  @override
  String get travelBookChoosePhoto => 'Choisir une photo';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return 'Emplacement photo $slot';
  }

  @override
  String get travelBookTapChoosePhoto => 'Appuyez pour choisir une photo';

  @override
  String get travelBookUserSelectedPhoto =>
      'Photo sélectionnée par l\'utilisateur';

  @override
  String get travelBookGeneratedPhoto => 'Photo générée';

  @override
  String get travelBookReset => 'Réinitialiser';

  @override
  String get travelBookPageInspectorTitle => 'Détails de la page';

  @override
  String get travelBookTemplateSectionTitle => 'Modèle';

  @override
  String get travelBookPhotosSectionTitle => 'Photos';

  @override
  String get travelBookTextSectionTitle => 'Texte';

  @override
  String get travelBookRemovePage => 'Supprimer la page';

  @override
  String get travelBookSaveChangesFailed =>
      'Impossible d\'enregistrer les modifications de page.';

  @override
  String travelBookEditFieldTitle(Object field) {
    return 'Modifier $field';
  }

  @override
  String get travelBookRemovePageTitle => 'Supprimer la page ?';

  @override
  String get travelBookRemovePageSubtitle =>
      'Cette page sera supprimée du livre. Vous pourrez en ajouter un nouveau plus tard.';

  @override
  String get travelBookTemplateCoverHero => 'Héros de couverture';

  @override
  String get travelBookTemplateSummary => 'Résumé';

  @override
  String get travelBookTemplateFullBleed => 'Fond perdu';

  @override
  String get travelBookTemplateHeroCaption => 'Légende du héros';

  @override
  String get travelBookTemplateDuo => 'Duo';

  @override
  String get travelBookTemplateQuad => 'Grille de 4';

  @override
  String get travelBookTemplateMap => 'Carte';

  @override
  String get travelBookTemplateQuote => 'Texte';

  @override
  String get travelBookTemplateBack => 'Dos';

  @override
  String get travelBookFieldTitle => 'Titre';

  @override
  String get travelBookFieldSubtitle => 'Sous-titre';

  @override
  String get travelBookFieldDate => 'Date';

  @override
  String get travelBookFieldNote => 'Note';

  @override
  String get travelBookFieldQuote => 'Texte';

  @override
  String get travelBookFieldLocation => 'Emplacement';

  @override
  String get travelBookFieldBranding => 'Image de marque';

  @override
  String get travelBookStatusDraft => 'Brouillon';

  @override
  String get travelBookStatusGenerating => 'Générateur';

  @override
  String get travelBookStatusReady => 'Prêt';

  @override
  String get travelBookStatusExporting => 'Exportation';

  @override
  String get travelBookStatusFailed => 'Échoué';

  @override
  String get travelBookPageKindCover => 'Couverture';

  @override
  String get travelBookPageKindSummary => 'Résumé';

  @override
  String get travelBookPageKindMemory => 'Mémoire';

  @override
  String get travelBookPageKindMap => 'Carte';

  @override
  String get travelBookPageKindQuote => 'Texte';

  @override
  String get travelBookPageKindBack => 'Dos';

  @override
  String get travelBookExportSaveSubtitle =>
      'Enregistrez le livre généré en tant que fichier PDF local.';

  @override
  String get travelBookExportShareSubtitle =>
      'Créez un PDF temporaire et ouvrez la feuille de partage système.';

  @override
  String get permissionLocationTitle => 'Accès à la localisation';

  @override
  String get permissionLocationWhy =>
      'Pourquoi nous avons besoin de votre position :';

  @override
  String get permissionLocationNearby => 'Afficher les lieux à proximité';

  @override
  String get permissionLocationAccurateMemories =>
      'Enregistrer les souvenirs avec des lieux précis';

  @override
  String get permissionLocationFasterMemories =>
      'Vous aider à créer des souvenirs plus vite';

  @override
  String get permissionLocationPrivacy =>
      'Votre position est utilisée sur cet appareil pour afficher les lieux à proximité.';

  @override
  String get permissionNotNow => 'Pas maintenant';

  @override
  String get permissionPhotoTitle => 'Accès aux photos';

  @override
  String get permissionPhotoWhy =>
      'Pourquoi nous avons besoin d\'accéder aux photos :';

  @override
  String get permissionPhotoImportPast =>
      'Importer les photos de voyage choisies';

  @override
  String get permissionPhotoAddToMemories =>
      'Ajouter des photos à vos souvenirs';

  @override
  String get permissionPhotoBackupRestore =>
      'Inclure les photos dans les sauvegardes et restaurations';

  @override
  String get permissionPhotoPrivacy =>
      'Les photos restent sur cet appareil, sauf si vous choisissez de les sauvegarder ou de les partager.';

  @override
  String get countrySurfaceRegions => 'Régions';

  @override
  String get countrySurfaceDestinations => 'Destinations';

  @override
  String get travelMapGettingLocation => 'Récupération de votre position...';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      'Vous êtes en dehors de cette destination. Touchez la carte de manière prolongée pour ajouter un lieu.';

  @override
  String travelMapNewPlacesFound(int count) {
    return 'Nouveaux lieux trouvés : $count';
  }

  @override
  String get travelMapPoiAlreadySaved => 'Déjà enregistré';

  @override
  String get commonUndo => 'Annuler';

  @override
  String get commonRedo => 'Rétablir';

  @override
  String get commonClose => 'Fermer';

  @override
  String get a11yPreviousPhoto => 'Photo précédente';

  @override
  String get a11yNextPhoto => 'Photo suivante';

  @override
  String get a11yZoomIn => 'Agrandir';

  @override
  String get a11yZoomOut => 'Réduire';

  @override
  String get a11yResetZoom => 'Réinitialiser le zoom';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current sur $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return 'Zoom à $percent %';
  }

  @override
  String get a11yBrowseCountries => 'Parcourir les pays';

  @override
  String get a11yBrowseList => 'Parcourir la liste';

  @override
  String get a11yShowOnMap => 'Afficher sur la carte';

  @override
  String get a11yOpenCountry => 'Ouvrir le pays';

  @override
  String get a11yMapView => 'Vue de la carte';

  @override
  String get a11yMapViewHint => 'Parcourez les lieux sous forme de liste.';

  @override
  String get a11yExpandList => 'Développer la liste';

  @override
  String get a11yCollapseList => 'Réduire la liste';

  @override
  String get a11yMoveUp => 'Déplacer vers le haut';

  @override
  String get a11yMoveDown => 'Déplacer vers le bas';

  @override
  String get a11ySelected => 'Sélectionné';

  @override
  String get a11yCountryListTitle => 'Pays';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pays',
      one: '1 pays',
      zero: 'Aucun pays',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => 'Explorez votre monde';

  @override
  String get atlasTopSubtitle => 'Vos souvenirs prennent vie sur la carte.';

  @override
  String get atlasSearchTooltip => 'Rechercher';

  @override
  String get atlasTuneTooltip => 'Changer d’affichage';

  @override
  String get atlasModeDay => 'Mode jour';

  @override
  String get atlasModeNight => 'Mode nuit';

  @override
  String get atlasCountryCta => 'Explorer';

  @override
  String get geographicInfoCta => 'Voir le guide';

  @override
  String get geographicInfoCountryTitle => 'Guide du pays';

  @override
  String get geographicInfoGuideTitle => 'Guide';

  @override
  String get geographicInfoDestinationTitle => 'Guide';

  @override
  String get geographicInfoCountryLabel => 'Pays';

  @override
  String get geographicInfoDestinationLabel => 'Destination';

  @override
  String geographicInfoNamedGuide(String name) {
    return 'Guide de $name';
  }

  @override
  String get geographicInfoVisitedPlaces => 'Lieux visités';

  @override
  String get geographicInfoVisitedDestinations => 'Destinations visitées';

  @override
  String get geographicInfoExploreMap => 'Explorer sur la carte';

  @override
  String get atlasCountryLoading => 'Chargement de vos archives...';

  @override
  String get atlasCountryCopyWithMemories =>
      'Une destination remplie de souvenirs.';

  @override
  String get atlasCountryCopyPlanned =>
      'Une nouvelle destination dans vos projets.';

  @override
  String get atlasCountryCopyWishlist =>
      'L’un des lieux que vous souhaitez voir un jour.';

  @override
  String get atlasCountryCopyEmpty =>
      'Vos souvenirs de ce pays apparaîtront ici.';

  @override
  String get atlasCountryMetricMemories => 'Souvenirs';

  @override
  String get atlasCountryMetricDestinations => 'Destinations';

  @override
  String get atlasCountryMetricPlaces => 'Lieux';

  @override
  String get memoryDeleteWarning =>
      'Ce souvenir restera 30 jours dans la corbeille. Vous pourrez le restaurer pendant cette période.';

  @override
  String get memoryMoveToTrashTitle => 'Placer ce souvenir dans la corbeille ?';

  @override
  String get memoryMovedToTrash => 'Souvenir placé dans la corbeille.';

  @override
  String get memoryRestoreFailed => 'Impossible de restaurer le souvenir.';

  @override
  String get memoryPhotoRemoved => 'Photo supprimée de cette mémoire.';

  @override
  String get memoryPhotoRestoreFailed => 'La photo n\'a pas pu être restaurée.';

  @override
  String get memoryDestinationLinkRemoved =>
      'Le lien avec le lieu a été supprimé. La destination est conservée.';

  @override
  String get memoryPlaceLinkRestoreFailed =>
      'Le lien vers le lieu n\'a pas pu être restauré.';

  @override
  String get memoryRemovedFromTrip => 'Mémoire supprimée de Trip.';

  @override
  String get memoryTripLinkRestoreFailed =>
      'Le lien Trip n\'a pas pu être restauré.';

  @override
  String get memoryTripRequired =>
      'Créez un autre voyage avant de déplacer cette mémoire.';

  @override
  String get memoryMoveToTripTitle => 'Déplacer le souvenir vers un voyage';

  @override
  String get memoryMoveToTripSubtitle =>
      'La relation Trip précédente peut être annulée.';

  @override
  String get memoryTripMoved => 'Le souvenir a été déplacé vers le voyage.';

  @override
  String get memoryTripAssignmentRestoreFailed =>
      'L\'affectation du voyage n\'a pas pu être restaurée.';

  @override
  String get memoryDeleteFailed =>
      'Impossible de placer le souvenir dans la corbeille.';

  @override
  String get memoryPhotoRemoveFailed => 'La photo n\'a pas pu être supprimée.';

  @override
  String get memoryPlaceLinkRemoveFailed =>
      'Le lien du lieu n\'a pas pu être supprimé.';

  @override
  String get memoryTripLinkRemoveFailed =>
      'Le lien Trip n\'a pas pu être supprimé.';

  @override
  String get memoryMoveToTripFailed => 'Impossible de déplacer le souvenir.';

  @override
  String get memoryRemoveFromTrip => 'Supprimer du voyage';

  @override
  String get memoryMoveToAnotherTrip => 'Déplacer vers un autre voyage';

  @override
  String get travelBookPageRemoved => 'Page supprimée.';

  @override
  String get travelBookMovedToTrash =>
      'Carnet de voyage placé dans la corbeille.';

  @override
  String get travelBookRestoreFailed =>
      'Le carnet de voyage n\'a pas pu être restauré.';

  @override
  String get travelBookPreparingPdf => 'Préparation du PDF…';

  @override
  String exportPdfProgress(Object percent) {
    return 'Exportation du PDF… $percent %';
  }

  @override
  String get travelBookDeleteTitle =>
      'Placer le carnet de voyage dans la corbeille ?';

  @override
  String get travelBookDeleteWarning =>
      'Le carnet, ses pages et les médias liés peuvent être restaurés pendant 30 jours. Le voyage source et les souvenirs restent inchangés.';

  @override
  String get travelBookDeleteFailed =>
      'Impossible de placer le carnet de voyage dans la corbeille.';

  @override
  String get backupMemories => 'Souvenirs';

  @override
  String backupMemoryCount(int count) {
    return '$count souvenirs';
  }

  @override
  String backupTravelBookCount(int count) {
    return '$count carnets de voyage';
  }

  @override
  String get backupInProgress => 'Sauvegarde en cours…';

  @override
  String get backupPasswordTitle => 'Sauvegarde chiffrée';

  @override
  String get backupPasswordWarning =>
      'Une sauvegarde dont le mot de passe est oublié ne peut pas être restaurée.';

  @override
  String get backupPasswordRestoreInstruction =>
      'Saisissez le mot de passe pour restaurer cette sauvegarde.';

  @override
  String get backupErrorPassword =>
      'Ce mot de passe ne correspond pas à la sauvegarde.';

  @override
  String get backupErrorUnsupported =>
      'Cette version de sauvegarde n\'est pas prise en charge.';

  @override
  String get backupErrorMissing =>
      'Le fichier de sauvegarde sélectionné est introuvable.';

  @override
  String get backupErrorStorage =>
      'L\'espace libre est insuffisant pour terminer cette action.';

  @override
  String get backupErrorCorrupted =>
      'Cette sauvegarde est endommagée ou incomplète.';

  @override
  String get backupErrorGeneric =>
      'Cette sauvegarde n\'a pas pu être ouverte en toute sécurité. Essayez une autre copie.';

  @override
  String get backupErrorCreateGeneric =>
      'La sauvegarde n\'a pas pu être créée. Réessayez.';

  @override
  String get backupErrorBusy =>
      'Une autre opération sur les données est en cours. Réessayez dans quelques instants.';

  @override
  String get backupErrorFileAccess =>
      'Le fichier de sauvegarde n\'a pas pu être lu ou écrit. Vérifiez l\'accès aux fichiers et l\'espace disponible.';

  @override
  String get backupPasswordLabel => 'Mot de passe';

  @override
  String get backupConfirmPasswordLabel => 'Confirmez le mot de passe';

  @override
  String get backupPasswordMismatch =>
      'Les mots de passe ne correspondent pas.';

  @override
  String get backupContinue => 'Continuer';

  @override
  String get a11yRevealEntry => 'Afficher le mot de passe';

  @override
  String get a11yConcealEntry => 'Masquer le mot de passe';

  @override
  String get backupProgressPreparing => 'Préparation de la sauvegarde…';

  @override
  String get backupProgressAddingDatabase => 'Ajout d\'une base de données…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return 'Ajout de photos $current de $total…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return 'Ajout des vignettes $current de $total…';
  }

  @override
  String get backupProgressAddingMetadata => 'Ajout de métadonnées…';

  @override
  String get backupProgressCreatingArchive =>
      'Création d\'une archive de sauvegarde…';

  @override
  String get backupProgressComplete => 'Sauvegarde terminée.';

  @override
  String get backupProgressDerivingKey => 'Création d\'une clé de chiffrement…';

  @override
  String get backupProgressEncrypting => 'Chiffrement de la sauvegarde…';

  @override
  String get backupProgressEncrypted => 'Sauvegarde cryptée terminée.';

  @override
  String get backupProgressReading => 'Sauvegarde de lecture…';

  @override
  String get backupProgressRestoringDatabase =>
      'Restauration de la base de données…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return 'Restauration des photos $current de $total…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return 'Restauration des vignettes $current de $total…';
  }

  @override
  String get backupProgressFinalizing => 'Finalisation de la restauration…';

  @override
  String get backupProgressRestoreComplete => 'Restauration terminée.';

  @override
  String get backupProgressDecrypting => 'Décryptage de la sauvegarde…';

  @override
  String get backupProgressVerified => 'Sauvegarde cryptée vérifiée.';

  @override
  String get travelMapSearchNewPlaces => 'Rechercher de nouveaux lieux';

  @override
  String get travelMapSwitchTo2d => 'Passer à la vue 2D';

  @override
  String get travelMapSwitchTo3d => 'Passer à la vue 3D';

  @override
  String get travelMapResetNorth => 'Réinitialiser au nord';

  @override
  String get travelMapFocusMyLocation => 'Aller à mon emplacement';

  @override
  String get travelMapPlacePinHint =>
      'Déplacez la carte pour placer l\'épingle.';

  @override
  String get travelMapChoosePlaceTitle => 'Est-ce l\'endroit idéal ?';

  @override
  String get travelMapChoosePlaceBody =>
      'Choisissez l\'un des lieux indiqués sur la carte ou ajoutez votre propre épingle.';

  @override
  String get commonSaved => 'Enregistré';

  @override
  String get travelMapAtlasDetail => 'Détails de l\'Atlas';

  @override
  String get backupCreateEncrypted =>
      'Créer une sauvegarde protégée par mot de passe';

  @override
  String get memoryRemovePhoto => 'Retirer la photo du souvenir';

  @override
  String get tripCoverChanged => 'La couverture de voyage a été modifiée.';

  @override
  String get tripCoverChangeFailed =>
      'Impossible de modifier la couverture du voyage.';

  @override
  String get tripCoverRemoved => 'Housse de voyage retirée.';

  @override
  String get tripCoverRemoveFailed =>
      'La couverture de voyage n\'a pas pu être retirée.';

  @override
  String get tripMovedToTrash =>
      'Voyage placé dans la corbeille. Les souvenirs restent dans vos archives.';

  @override
  String get tripRestoreFailed => 'Impossible de restaurer le voyage.';

  @override
  String get tripDeleteFailed =>
      'Impossible de placer le voyage dans la corbeille.';

  @override
  String get tripRemoveCover => 'Retirer le couvercle de voyage';

  @override
  String poiTrashWarning(Object name) {
    return '$name restera dans la Corbeille pendant 30 jours. Les souvenirs conservent leur lien avec la destination et aucune photo n’est supprimée.';
  }

  @override
  String get poiMovedToTrash => 'Le lieu a été déplacé vers la corbeille.';

  @override
  String get poiRestoreFailed => 'Impossible de restaurer le lieu.';

  @override
  String get poiDeleteFailed =>
      'Impossible de placer le lieu dans la corbeille.';

  @override
  String get poiVisitsTitle => 'Visites';

  @override
  String get poiVisitsSubtitle =>
      'Corrigez une date ou supprimez une visite manuelle.';

  @override
  String get poiVisitFromMemory => 'De mémoire';

  @override
  String get poiVisitManual => 'Visite manuelle';

  @override
  String get poiEditVisitDate => 'Modifier la date de la visite';

  @override
  String get poiRemoveVisit => 'Supprimer la visite';

  @override
  String get poiVisitUpdated => 'Visite mise à jour.';

  @override
  String get poiVisitUpdateFailed => 'La visite n\'a pas pu être mise à jour.';

  @override
  String get poiPhotoUnavailable => 'Photo indisponible';

  @override
  String get memoryRemoveSpecificPlace => 'Retirer le lieu';

  @override
  String get restoreRecoveryBlockedMessage =>
      'La récupération nécessite votre attention. Vos données sont protégées. Réessayez avant d’ouvrir l’app.';

  @override
  String get appearanceTitle => 'Apparence';

  @override
  String get appearanceSubtitle => 'Choisissez l’apparence de Travel Archive.';

  @override
  String get themeSystemDefault => 'Réglage du système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get offlineDestinationDownload =>
      'Télécharger pour une utilisation hors ligne';

  @override
  String get offlineDestinationZoom => 'Jusqu’au zoom 13';

  @override
  String offlineDestinationTiles(int count) {
    return '$count tuiles de carte';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return 'Environ $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      'Les données cartographiques déjà en cache seront réutilisées. L’utilisation réelle du réseau peut être inférieure à la taille totale de la carte.';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return 'Téléchargement de la carte hors ligne de $destination';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return 'Télécharger $destination pour une utilisation hors ligne';
  }

  @override
  String get offlineMapFixedZoom =>
      'Inclut les détails de la destination et des environs';

  @override
  String offlineMapTileCount(int count) {
    return '$count tuiles de carte';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return 'Environ $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown =>
      'L’espace disponible n’a pas pu être lu';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return 'Espace disponible : $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      'Cette destination couvre une zone étendue. Confirmez avant le téléchargement.';

  @override
  String get offlineMapCacheReuse =>
      'Les données de carte déjà mises en cache seront réutilisées. L’utilisation réelle du réseau peut être inférieure à la taille totale de la carte.';

  @override
  String offlineMapNetworkState(String network) {
    return 'Réseau : $network';
  }

  @override
  String get offlineMapAllowMobileData =>
      'Autoriser les données mobiles pour ce téléchargement';

  @override
  String get offlineMapWifiDefault =>
      'Le Wi-Fi uniquement est activé par défaut.';

  @override
  String get offlineMapNetworkWifi => 'Wi-Fi';

  @override
  String get offlineMapNetworkMobile => 'Données mobiles';

  @override
  String get offlineMapNetworkOffline => 'Aucune connexion';

  @override
  String get offlineMapNetworkUnknown => 'État du réseau indisponible';

  @override
  String offlineMapProgress(int completed, int required) {
    return '$completed sur $required téléchargés';
  }

  @override
  String get offlineMapCancel => 'Annuler le téléchargement';

  @override
  String get offlineMapDownloadAction =>
      'Télécharger pour une utilisation hors connexion';

  @override
  String get offlineMapErrorInvalidBounds =>
      'Cette destination n’est pas disponible hors ligne.';

  @override
  String get offlineMapErrorRegionTooLarge =>
      'Cette destination ne peut pas être entièrement enregistrée hors ligne.';

  @override
  String get offlineMapErrorTileLimit =>
      'Ce téléchargement dépasse la limite de sécurité des tuiles.';

  @override
  String get offlineMapErrorStorage =>
      'L’espace disponible est insuffisant pour ce téléchargement.';

  @override
  String get offlineMapErrorWifi =>
      'Connectez-vous au Wi-Fi ou autorisez les données mobiles.';

  @override
  String get offlineMapErrorNetwork =>
      'Une connexion réseau est nécessaire pour télécharger cette carte.';

  @override
  String get offlineMapErrorProviderDisabled =>
      'Les téléchargements de plans sont temporairement indisponibles. Réessayez plus tard.';

  @override
  String get offlineMapErrorProviderUnavailable =>
      'Le service de téléchargement des plans est indisponible. Réessayez plus tard.';

  @override
  String get offlineMapErrorRepair => 'Réparez ce plan avant de l’utiliser.';

  @override
  String get offlineMapErrorPartial =>
      'Un seul thème de carte est prêt. Réparez le téléchargement pour terminer l’autre thème.';

  @override
  String get offlineMapErrorDelete =>
      'Impossible de supprimer le plan téléchargé. Réessayez.';

  @override
  String get offlineMapErrorDownload =>
      'Impossible de télécharger le plan. Réessayez.';

  @override
  String get offlineMapSettingsTitle => 'Cartes hors connexion';

  @override
  String get offlineMapSettingsEmpty =>
      'Aucune destination téléchargée pour le moment.';

  @override
  String get offlineMapPause => 'Suspendre';

  @override
  String get offlineMapResume => 'Reprendre';

  @override
  String get offlineMapRepair => 'Réparer';

  @override
  String get offlineMapStateDownloaded => 'Téléchargée';

  @override
  String get offlineMapStateDownloading => 'Téléchargement';

  @override
  String get offlineMapStatePaused => 'En pause';

  @override
  String get offlineMapStateNeedsRepair => 'Réparation nécessaire';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return 'Clair : $light · Sombre : $dark';
  }

  @override
  String get offlineMapThemeReady => 'prêt';

  @override
  String get offlineMapThemeMissing => 'réparation nécessaire';

  @override
  String offlineMapLastValidated(String date) {
    return 'Dernière vérification : $date';
  }

  @override
  String get offlineMapOutsideCoverage =>
      'Vous êtes hors de la zone cartographique téléchargée.';

  @override
  String get offlineMapReturnToCoverage => 'Revenir à la zone téléchargée';

  @override
  String get offlineMapChooseDestinationAction =>
      'Choisir une destination à télécharger';

  @override
  String get offlineMapChooseDestinationTitle => 'Choisir une destination';

  @override
  String get offlineMapChooseDestinationSubtitle =>
      'Choisissez un pays ou recherchez une destination.';

  @override
  String get offlineMapSearchDestinationHint =>
      'Rechercher des destinations ou des pays';

  @override
  String get offlineMapNoDestinationsFound => 'Aucune destination trouvée.';

  @override
  String get onThisDayRemindersTitle => 'Souvenirs de ce jour';

  @override
  String get onThisDayRemindersOff => 'Les rappels sont désactivés.';

  @override
  String get onThisDayRemindersActive =>
      'Les rappels sont programmés sur cet appareil.';

  @override
  String get notificationModeOff => 'Désactivé';

  @override
  String get notificationModeHighlights => 'Moments forts';

  @override
  String get notificationModeEveryMatchingDay => 'Chaque jour correspondant';

  @override
  String get notificationShowDetails =>
      'Afficher le libellé Ce jour dans les notifications';

  @override
  String get notificationPrivacyDescription =>
      'Les détails de souvenir, lieu, note, photo et position ne sont jamais affichés sur l’écran verrouillé.';

  @override
  String get notificationReminderTime => 'Heure du rappel';

  @override
  String get notificationPermissionDenied =>
      'Activez les notifications dans Réglages pour utiliser les rappels.';

  @override
  String get notificationChannelName => 'Rappels Travel Archive';

  @override
  String get notificationChannelDescription =>
      'Rappels privés de souvenirs sur cet appareil';

  @override
  String get offlineMapThemeChoiceTitle => 'Thème de carte à télécharger';

  @override
  String get offlineMapThemeChoiceLight => 'Clair';

  @override
  String get offlineMapThemeChoiceDark => 'Sombre';

  @override
  String get offlineMapThemeChoiceBoth => 'Clair et sombre';

  @override
  String get offlineMapThemeNotSelected => 'non sélectionné';

  @override
  String get offlineMapDownloadsTitle => 'Cartes téléchargées';

  @override
  String get offlineMapDownloadsSubtitle =>
      'Cartes de destinations enregistrées sur cet appareil';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinations téléchargées',
      one: '1 destination téléchargée',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => 'Corbeille';

  @override
  String get trashEmptyBody =>
      'Le contenu supprimé reste ici pendant 30 jours avant sa suppression définitive.';

  @override
  String get trashRestore => 'Restaurer';

  @override
  String get trashDeletePermanently => 'Supprimer définitivement';

  @override
  String get trashEmpty => 'Vider la corbeille';

  @override
  String get trashPermanentDeleteMessage => 'Cette action est irréversible.';

  @override
  String get trashRestored => 'Contenu restauré.';

  @override
  String get trashDeleted => 'Corbeille vidée.';

  @override
  String get trashItemDeleted => 'Contenu supprimé définitivement.';

  @override
  String get trashDeleteBlocked =>
      'Aucun contenu n’a été supprimé, car sa vérification sûre a échoué.';

  @override
  String get trashDeleteRecovery =>
      'Le contenu ne peut pas encore être supprimé définitivement.';

  @override
  String get trashEmptyPartial =>
      'Certains contenus ont été supprimés définitivement.';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sélectionnés',
      one: '1 sélectionné',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => 'Tout désélectionner';

  @override
  String get trashSelectAll => 'Tout sélectionner';

  @override
  String get trashSelect => 'Sélectionner';

  @override
  String get trashMoreOptions => 'Plus d’options';

  @override
  String trashRestorePartial(int restored, int failed) {
    return 'Restaurés : $restored · Non restaurés : $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments restaurés',
      one: '1 élément restauré',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer définitivement $count éléments ?',
      one: 'Supprimer définitivement 1 élément ?',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage =>
      'Ces éléments seront supprimés de l’appareil et ne pourront pas être récupérés.';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Supprimer définitivement $count éléments de la corbeille ?',
      one: 'Supprimer définitivement 1 élément de la corbeille ?',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      'Tout le contenu de la corbeille sera définitivement supprimé de cet appareil. Cette action est irréversible.';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments supprimés définitivement',
      one: '1 élément supprimé définitivement',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '$deleted éléments supprimés',
      one: '1 élément supprimé',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining restent dans la corbeille',
      one: '1 reste dans la corbeille',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count éléments dans la corbeille',
      one: '1 élément dans la corbeille',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary =>
      'Les éléments sont définitivement supprimés après 30 jours. Vous pouvez les restaurer jusque-là.';

  @override
  String get trashEmptyTitle => 'La corbeille est vide';

  @override
  String get trashRecoveryRequired => 'Récupération requise';

  @override
  String get trashPendingPermanentDeletion =>
      'Suppression définitive en attente';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count jours restants',
      one: '1 jour restant',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => 'Souvenir';

  @override
  String get trashKindPhoto => 'Photo';

  @override
  String get trashKindTrip => 'Voyage';

  @override
  String get trashKindPlace => 'Lieu';

  @override
  String get trashKindTravelBook => 'Carnet de voyage';

  @override
  String get trashKindTravelBookPage => 'Page du carnet de voyage';

  @override
  String get trashKindUnknown => 'Élément inconnu';

  @override
  String get trashUntitledMemory => 'Souvenir sans titre';

  @override
  String get trashUntitledPhoto => 'Photo sans titre';

  @override
  String get trashUntitledTrip => 'Voyage sans titre';

  @override
  String get trashUntitledPlace => 'Lieu sans titre';

  @override
  String get trashUntitledTravelBook => 'Carnet de voyage sans titre';

  @override
  String get trashUntitledTravelBookPage => 'Page sans titre';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return 'Supprimer la carte de $destination ?';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      'Le téléchargement en cours sera arrêté et les données de carte hors ligne seront supprimées de cet appareil.';

  @override
  String get offlineMapDeleteMessage =>
      'Les données de la carte hors ligne de cette destination seront supprimées de l’appareil. Vous pourrez les télécharger à nouveau plus tard.';

  @override
  String get offlineMapDeleteAction => 'Supprimer la carte';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent %';
  }

  @override
  String get offlineMapStoredOnDevice =>
      'La zone de la destination sélectionnée est enregistrée uniquement sur cet appareil pour une utilisation hors ligne.';

  @override
  String get travelBookFieldStats => 'Faits du voyage';

  @override
  String get travelBookFieldChapterTitle => 'Titre du lieu';

  @override
  String get travelBookFieldChapterDate => 'Date du lieu';

  @override
  String get travelBookFieldChapterStats => 'Informations sur le lieu';

  @override
  String get travelBookFieldChapterSummary => 'Histoire du lieu';

  @override
  String get travelBookFieldAttribution => 'Crédit';

  @override
  String get travelBookFieldBrandName => 'Nom de l\'application';

  @override
  String get travelBookFieldBookType => 'Etiquette du livre';

  @override
  String get travelBookStudioSource => 'Histoire';

  @override
  String get travelBookStudioPage => 'Page';

  @override
  String get travelBookStudioBook => 'Livre';

  @override
  String get travelBookStudioPreview => 'Aperçu';

  @override
  String get travelBookStudioStoryboard => 'Toutes les pages';

  @override
  String get travelBookStudioDuplicatePage => 'Dupliquer la page';

  @override
  String get travelBookStudioDraftChanged =>
      'Modifications enregistrées · l\'aperçu nécessite une mise à jour';

  @override
  String get travelBookStudioPreviewReady =>
      'Modifications enregistrées · l\'aperçu est prêt';

  @override
  String get travelBookStudioEditPage => 'Modifier la page';

  @override
  String get travelBookStudioPageActions => 'Actions de la page';

  @override
  String get travelBookStudioNoMemories =>
      'Aucune mémoire source n\'est disponible.';

  @override
  String get travelBookStudioIncluded => 'Inclus';

  @override
  String get travelBookStudioExcluded => 'Exclus';

  @override
  String get travelBookStudioBookStyle => 'Style de page';

  @override
  String get travelBookStudioBookStyleDescription =>
      'Modifie la typographie, l\'espacement et le traitement des photos dans tout le livre.';

  @override
  String get travelBookStudioColorMoodDescription =>
      'Modifie la palette d\'accent et de couverture sans réorganiser vos pages.';

  @override
  String get travelBookStudioArrangeMemoryPages =>
      'Choisir les photos et organiser leurs pages';

  @override
  String get travelBookStudioPhotoSelectionHint =>
      'Appuyez sur une photo pour l\'inclure ou la supprimer du livre.';

  @override
  String get travelBookStudioPageDistribution => 'Distribution des pages';

  @override
  String get travelBookStudioPageDistributionHint =>
      'Choisissez une division, puis appuyez sur une photo pour la déplacer ou la réorganiser avec précision.';

  @override
  String get travelBookStudioApplyPagePlan =>
      'Appliquer et mettre à jour les pages';

  @override
  String get travelBookStudioMovePhotoHere => 'Déplacer ici';

  @override
  String get travelBookStudioSelectedPhotoActions => 'Photo sélectionnée';

  @override
  String get travelBookStudioEarlier => 'Plus tôt';

  @override
  String get travelBookStudioLater => 'Plus tard';

  @override
  String get travelBookStudioPreviousPage => 'Page précédente';

  @override
  String get travelBookStudioNextPage => 'Page suivante';

  @override
  String get travelBookStudioMoveToNewPage => 'Passer à une nouvelle page';

  @override
  String get travelBookStudioArrangePhotos => 'Organiser les photos';

  @override
  String get travelBookStudioBookDetails => 'Détails du livre';

  @override
  String get travelBookStudioBookDetailsDescription =>
      'Auteur, couleur de couverture, texte de l\'histoire et page finale';

  @override
  String get travelBookStudioPageStructure => 'Structure du livre';

  @override
  String get travelBookStudioDuplicateFailed =>
      'Impossible de dupliquer la page.';

  @override
  String get travelBookStudioExportCancelled => 'Export PDF annulé';

  @override
  String get travelBookEditorSaved => 'Enregistré';

  @override
  String get travelBookEditorUpdating => 'Mise à jour du livre…';

  @override
  String get travelBookEditorUpdateFailed =>
      'Impossible de mettre à jour l\'aperçu';

  @override
  String get travelBookEditorLayout => 'Disposition';

  @override
  String get travelBookEditorContent => 'Contenu';

  @override
  String get travelBookEditorAppearance => 'Apparence';

  @override
  String get travelBookEditorPages => 'Pages';

  @override
  String get travelBookEditorExport => 'Exporter';

  @override
  String get travelBookEditorCompatibleLayouts =>
      'Mises en page pour cette page';

  @override
  String get travelBookEditorNoAlternateLayouts =>
      'C’est la meilleure disposition pour ces photos.';

  @override
  String get travelBookEditorRecommended => 'Recommandé';

  @override
  String get travelBookEditorApplyLayout => 'Utiliser la mise en page';

  @override
  String get travelBookEditorPageStyle => 'Style de page';

  @override
  String get travelBookEditorAccentColor => 'Couleur d\'accentuation';

  @override
  String get travelBookEditorBackground => 'Arrière-plan';

  @override
  String get travelBookEditorCoverPhoto => 'Photo de couverture';

  @override
  String get travelBookEditorBookOrganizerHint =>
      'Déplacez les chapitres de souvenirs ensemble et les autres pages séparément.';

  @override
  String get travelBookEditorMemoryChapters => 'Chapitres de souvenirs';

  @override
  String get travelBookEditorManualPages => 'Pages ajoutées';

  @override
  String get travelBookEditorFixedPage => 'Section livre fixe';

  @override
  String get travelBookEditorAddedPage => 'Section livre ajoutée';

  @override
  String get travelBookEditorSelectPhoto => 'Sélectionnez une photo';

  @override
  String get travelBookEditorEditEnding => 'Modifier la fin';

  @override
  String get travelBookEditorRemoveEnding => 'Supprimer la page de fin';

  @override
  String get travelBookEditorAddEnding => 'Ajouter une page de fin';

  @override
  String get travelBookEditorEndingPageDescription =>
      'Une réflexion finale que vous pouvez modifier à tout moment.';

  @override
  String get travelBookEditorMapPagesTitle => 'Cartes de parcours';

  @override
  String get travelBookEditorMapPagesSubtitle =>
      'Ajoutez des cartes d’ensemble lorsque les données de localisation sont disponibles.';

  @override
  String get travelBookEditorPhotoHero => 'Utiliser comme photo principale';

  @override
  String get travelBookEditorPhotoExclude => 'Supprimer du livre';

  @override
  String get travelBookEditorKeepOneMemory =>
      'Un carnet de voyage doit conserver au moins un souvenir';

  @override
  String get travelBookEditorMemoryRemoved => 'Souvenir retiré du livre';

  @override
  String get travelBookEditorRemoveMemoryTitle => 'Supprimer cette mémoire ?';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      'Ses pages quittent ce livre. Le souvenir et les photos restent dans vos archives.';

  @override
  String get travelBookEditorPageTools => 'Outils des pages';

  @override
  String get travelBookEditTitle => 'Titre';

  @override
  String get travelBookEditDate => 'Date';

  @override
  String get travelBookEditLocation => 'Localisation';

  @override
  String get travelBookEditStory => 'Histoire';

  @override
  String get travelBookEditCover => 'Modifier la couverture';

  @override
  String get travelBookCoverSubtitle => 'Sous-titre';

  @override
  String get travelBookCoverYear => 'Année';

  @override
  String get travelBookAddTextPageTitle => 'Page de texte';

  @override
  String get travelBookAddTextPageSubtitle =>
      'Ajoutez du texte libre entre les chapitres de souvenirs.';

  @override
  String get travelBookAddTextPageDialogTitle => 'Nouvelle page de texte';

  @override
  String get travelBookAddTextPageDialogHint => 'Écrivez votre texte';

  @override
  String get travelBookAddCoverPageSubtitle =>
      'Restaurez la couverture du livre.';

  @override
  String get travelBookAddSummaryPageSubtitle =>
      'Restaurez la page des statistiques du voyage.';

  @override
  String get travelBookEditorBookUpdated => 'Livre mis à jour';

  @override
  String get travelBookPreviewZoomIn => 'Zoom avant';

  @override
  String get travelBookPreviewZoomOut => 'Zoom arrière';

  @override
  String get travelBookMoveEarlier => 'Déplacer vers la gauche';

  @override
  String get travelBookMoveLater => 'Déplacer vers la droite';

  @override
  String get travelBookMoveToPreviousPage => 'Page précédente';

  @override
  String get travelBookMoveToNextPage => 'Page suivante';

  @override
  String get travelBookMoveToNewPage => 'Nouvelle page';

  @override
  String get travelBookLibraryContinue => 'Continuer';

  @override
  String get travelBookLibraryDuplicate => 'Dupliquer le livre';

  @override
  String get travelBookLibraryLastEdited => 'Dernière modification';

  @override
  String get travelBookExportPreflightReady => 'Prêt à exporter au format PDF';

  @override
  String get travelBookExportPreflightStale =>
      'L\'aperçu sera mis à jour avant l\'export';

  @override
  String get travelBookStudioCoverColorSand => 'Sable';

  @override
  String get travelBookStudioCoverColorWarmWhite => 'Blanc chaud';

  @override
  String get travelBookStudioCoverColorMist => 'Brume';

  @override
  String get travelBookStudioCoverColorSage => 'Sauge';

  @override
  String get travelBookStudioCoverColorStone => 'Pierre';

  @override
  String get travelBookStudioCoverColorMidnight => 'Minuit';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return 'Copie de $title';
  }

  @override
  String get poiCategoryHistoricSite => 'Site historique';

  @override
  String get poiCategoryArchaeologicalSite => 'Site archéologique';

  @override
  String get poiCategoryMonument => 'Monument et mémorial';

  @override
  String get poiCategoryCastle => 'Château et palais';

  @override
  String get poiCategoryHeritageSite => 'Site patrimonial';

  @override
  String get poiCategoryMuseum => 'Musée';

  @override
  String get poiCategoryArtsCulture => 'Arts et culture';

  @override
  String get poiCategoryTheatre => 'Théâtre et arts de la scène';

  @override
  String get poiCategoryReligious => 'Site religieux';

  @override
  String get poiCategoryNaturalSite => 'Nature';

  @override
  String get poiCategoryPark => 'Parc et jardin';

  @override
  String get poiCategoryViewpoint => 'Point de vue';

  @override
  String get poiCategoryPublicSquare => 'Place et espace public';

  @override
  String get poiCategoryLandmark => 'Site emblématique';

  @override
  String get poiCategoryMarket => 'Marché';

  @override
  String get poiCategoryFood => 'Restauration';

  @override
  String get poiCategoryActivity => 'Activités et attractions';

  @override
  String get poiCategoryOther => 'Autre';

  @override
  String get countryDestinationAndPlaceSearchHint =>
      'Rechercher des destinations ou des lieux';

  @override
  String get poiVisitStatusTitle => 'Statut de visite';

  @override
  String get commonContinue => 'Continuer';

  @override
  String get commonSearch => 'Rechercher';

  @override
  String get commonNoResults => 'Aucun résultat';

  @override
  String get commonClear => 'Effacer';

  @override
  String get commonSelectAll => 'Tout sélectionner';

  @override
  String get memoriesFutureNoteBody =>
      'Vos souvenirs, photos, voyages, carnets et statistiques restent réunis dans des archives privées.';

  @override
  String get travelBookSourcePickerTitle => 'Créer un carnet de voyage';

  @override
  String get travelBookSourcePickerHeadline => 'Que racontera ce carnet ?';

  @override
  String get travelBookSourcePickerSubtitle =>
      'Choisissez des souvenirs par voyage, période, pays, destination ou sélection personnelle.';

  @override
  String get travelBookSourceTripTitle => 'À partir d’un voyage';

  @override
  String get travelBookSourceTripSubtitle =>
      'Utilisez les souvenirs déjà regroupés dans un voyage.';

  @override
  String get travelBookSourceDateRangeTitle => 'À partir d’une période';

  @override
  String get travelBookSourceDateRangeSubtitle =>
      'Réunissez tous les souvenirs enregistrés entre deux dates.';

  @override
  String get travelBookSourceDestinationTitle =>
      'Depuis un pays ou une destination';

  @override
  String get travelBookSourceDestinationSubtitle =>
      'Créez un carnet à partir de souvenirs liés à un pays ou une destination.';

  @override
  String get travelBookSourceMemoriesTitle => 'À partir de souvenirs choisis';

  @override
  String get travelBookSourceMemoriesSubtitle =>
      'Choisissez des souvenirs issus de voyages, dates et lieux différents.';

  @override
  String get travelBookSourceChooseTrip => 'Choisir un voyage';

  @override
  String get travelBookSourceChooseDestination =>
      'Choisir un pays ou une destination';

  @override
  String get travelBookSourceChooseMemories => 'Choisir des souvenirs';

  @override
  String get travelBookSourceNoTripsTitle => 'Aucun voyage pour le moment';

  @override
  String get travelBookSourceNoTripsMessage =>
      'Créez d’abord un voyage ou utilisez une période, un lieu ou des souvenirs choisis.';

  @override
  String get travelBookSourceNoMemoriesTitle => 'Aucun souvenir disponible';

  @override
  String get travelBookSourceNoMemoriesMessage =>
      'Ajoutez au moins un souvenir avant de créer un carnet de voyage.';

  @override
  String get travelBookSourceNoDestinationsTitle =>
      'Aucune destination pour le moment';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      'Les carnets par lieu apparaissent lorsque des souvenirs sont liés à un pays ou une destination.';

  @override
  String get travelBookEditorPrimaryToolsTitle => 'Modifier le carnet';

  @override
  String get travelBookEditorPrimaryToolsSubtitle =>
      'Commencez par les actions les plus utilisées.';

  @override
  String get travelBookEditorEditContent => 'Modifier le contenu';

  @override
  String get travelBookEditorThemeTool => 'Choisir le thème';

  @override
  String get shareMapCustomize => 'Personnaliser';

  @override
  String get shareMapPresetSection => 'Préréglage';

  @override
  String get shareMapPresetBalanced => 'Équilibré';

  @override
  String get shareMapPresetClean => 'Épuré';

  @override
  String get shareMapPresetStory => 'Récit';

  @override
  String get backupCloudTitle => 'Enregistrer dans le cloud ou les fichiers';

  @override
  String get backupCloudBody =>
      'Travel Archive crée un fichier .mmbak chiffré. Vous choisissez Drive, iCloud, OneDrive, un dossier ou un autre fournisseur dans le sélecteur système.';

  @override
  String get backupCloudCreateEncrypted => 'Créer une sauvegarde chiffrée';

  @override
  String get backupCreateNewEncrypted =>
      'Créer une nouvelle sauvegarde chiffrée';

  @override
  String get backupCloudSaveAction =>
      'Enregistrer dans le cloud ou les fichiers';

  @override
  String get backupPlainZipTitle => 'Créer un ZIP non chiffré';

  @override
  String get backupPlainZipSubtitle =>
      'À utiliser uniquement pour l’ancien format. Toute personne disposant du fichier peut en lire le contenu.';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souvenirs à cette date',
      one: '1 souvenir à cette date',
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
      other: '$count souvenirs sélectionnés',
      one: '$count souvenir sélectionné',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories souvenirs',
      one: '1 souvenir',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos photos',
      one: '1 photo',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String travelBookSourceMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souvenirs',
      one: '$count souvenir',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '$count sélectionnés';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '$photoCount photos souvenir',
      one: '1 photo souvenir',
    );
    return '$poiName, $_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => 'Ouvrir les souvenirs';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return 'Guide de $entityName';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return 'Destinations en $entityName';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return 'Lieux à $entityName';
  }

  @override
  String get commonMoveToTrash => 'Placer dans la corbeille';

  @override
  String get countryDestinationsLoadingSubtitle =>
      'Chargement des destinations.';

  @override
  String get drilldownEmptyMemorySubtitle =>
      'Ajoutez un souvenir pour le retrouver ici.';

  @override
  String get drilldownEmptyVisitedSubtitle =>
      'Marquez une destination comme visitée pour la retrouver ici.';

  @override
  String get drilldownEmptyPlannedSubtitle =>
      'Ajoutez une destination à vos projets pour la retrouver ici.';

  @override
  String get drilldownEmptyWishlistSubtitle =>
      'Enregistrez une destination dans vos envies pour la retrouver ici.';

  @override
  String get memoryDetailUnavailableSubtitle =>
      'Il a peut-être été supprimé ou n’est plus disponible.';

  @override
  String get galleryLoadingSubtitle => 'Préparation de vos photos.';

  @override
  String get homeSuggestionImportCta => 'Choisir des photos';

  @override
  String get homeSuggestionDraftCta => 'Continuer';

  @override
  String get homeSuggestionLastPlaceCta => 'Ouvrir le lieu';

  @override
  String get homeSuggestionTravelBookCta => 'Ouvrir le carnet';

  @override
  String get searchMemoriesLabel => 'Souvenirs';

  @override
  String poiStatusWishlistAdded(String name) {
    return '$name a été ajouté à votre liste d’envies.';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return '$name a été retiré de votre liste d’envies.';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return '$name a été ajouté à vos projets.';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return '$name a été retiré de vos projets.';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count souvenirs',
      one: '$count souvenir',
    );
    return '$_temp0';
  }

  @override
  String archivePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count photos',
      one: '$count photo',
    );
    return '$_temp0';
  }

  @override
  String archiveTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count voyages',
      one: '$count voyage',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count livres',
      one: '$count livre',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => 'Rayon de recherche';

  @override
  String get welcomeExplore => 'Explorer pour le moment';

  @override
  String get welcomeRestore => 'Restaurer une sauvegarde';

  @override
  String get firstMemoryTitle => 'Ton premier souvenir';

  @override
  String get firstMemorySubtitle => 'Un instant. Un lieu pour le retrouver.';

  @override
  String get firstMemoryWhere => 'Où cela s’est-il passé ?';

  @override
  String get firstMemorySaved => 'Ton premier souvenir est enregistré';

  @override
  String get tourDiscover => 'Découvrir';

  @override
  String get tourCollect => 'Rassembler';

  @override
  String get tourRelive => 'Revivre';

  @override
  String get tourDiscoverTitle => 'Un monde\nà découvrir.';

  @override
  String get tourDiscoverBody =>
      'Explorez pays, villes et lieux dans l’Atlas. Trouvez de nouvelles destinations, près de vous ou au bout du monde.';

  @override
  String get tourCollectTitle => 'Vos lieux.\nVos histoires.';

  @override
  String get tourCollectBody =>
      'Marquez les lieux visités et vos envies. Gardez photos et notes sur votre carte personnelle et dans vos archives.';

  @override
  String get tourReliveTitle => 'Du voyage\nau souvenir.';

  @override
  String get tourReliveBody =>
      'Réunissez vos souvenirs dans un carnet de voyage. Composez ses pages et exportez un PDF à conserver ou à partager.';

  @override
  String get tourNext => 'Continuer';

  @override
  String get tourStart => 'Commencer à explorer';

  @override
  String get tourSample => 'Aperçu d’exemple';

  @override
  String get tourSampleTitle => 'Un matin en Cappadoce';

  @override
  String get tourSampleNote =>
      'Les ballons se sont levés avec le soleil. Nous avons simplement regardé.';

  @override
  String get tourBookLabel => 'CARNET DE VOYAGE';

  @override
  String get tourReplay => 'Découvrir Travel Archive';

  @override
  String get aboutPoweredByFlutter => 'Développé avec Flutter';

  @override
  String get importPhotoAccessSettings => 'Réglages d’accès aux photos';

  @override
  String get importPhotoAccessDenied =>
      'L’accès aux photos est désactivé. Tu peux le modifier dans Réglages ou revenir à l’app et créer un souvenir sans photos.';

  @override
  String get importPhotoAccessRestricted =>
      'L’accès aux photos est restreint sur cet appareil. Tu peux revenir à l’app et créer un souvenir sans photos.';

  @override
  String get importPhotoAccessUnavailable =>
      'Impossible de vérifier l’accès aux photos. Réessaie.';
}

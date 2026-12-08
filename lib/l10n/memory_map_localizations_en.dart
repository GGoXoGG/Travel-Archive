// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class MemoryMapLocalizationsEn extends MemoryMapLocalizations {
  MemoryMapLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get backupFileNameLabel => 'my_backup';

  @override
  String get travelBookPageBackgroundTitle => 'Background color';

  @override
  String get travelBookPageBackgroundHelp =>
      'Sets the background color for every page in the book.';

  @override
  String get travelBookTextColorTitle => 'Text color';

  @override
  String get travelBookTextColorHelp =>
      'Low-contrast combinations show a warning before they can be saved.';

  @override
  String get travelBookCustomColorLabel => 'Custom color';

  @override
  String get travelBookTextContrastBlocked =>
      'This text and background pair is too difficult to read. Choose a stronger contrast.';

  @override
  String get travelBookTextContrastUseAnyway => 'Choose anyway';

  @override
  String get travelBookTextContrastWarningTitle => 'Low text contrast';

  @override
  String get travelBookTextContrastWarningBody =>
      'This color may be difficult to read in the preview, PDF, and print. If you continue, the exact color you selected will be used.';

  @override
  String get travelBookEditorShowStepTextTitle => 'Show photos only';

  @override
  String get travelBookEditorShowStepTextSubtitle =>
      'Shows only photos on memory pages.';

  @override
  String get travelBookEditorShowWeatherTitle => 'Show weather';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Countries',
      one: 'Country',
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
      other: 'Places',
      one: 'Place',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing =>
      'Allow photo location access for automatic place suggestions.';

  @override
  String get aboutTitle => 'About Travel Archive';

  @override
  String get aboutEyebrow => 'PRIVATE, LOCAL, YOURS';

  @override
  String get aboutHeroTitle => 'Your places, your story.';

  @override
  String get aboutHeroBody =>
      'Travel Archive brings the places you discover together with your photos and memories. Create your own map, relive your travels, and turn your memories into personal travel books.';

  @override
  String get aboutPromiseBody =>
      'New maps and online place information require an internet connection.';

  @override
  String get aboutTrustSectionTitle => 'Your memories, your control';

  @override
  String get aboutNoAccountTitle => 'No account needed';

  @override
  String get aboutNoAccountBody =>
      'Use Travel Archive without creating an account or providing an email address.';

  @override
  String get aboutNoTrackingTitle => 'Ad-free';

  @override
  String get aboutNoTrackingBody =>
      'We show no ads and do not build behavioral profiles for advertising.';

  @override
  String get aboutOfflineFirstTitle => 'With you offline';

  @override
  String get aboutOfflineFirstBody =>
      'Access your saved memories, trips, and books without an internet connection. Use your downloaded maps offline.';

  @override
  String get aboutDataStorageTitle => 'Memories on your device';

  @override
  String get aboutDataStorageBody =>
      'Your memories and the photos you add are stored on your device. We do not keep your archive on our servers.';

  @override
  String get aboutBackupTitle => 'Your backup, your choice';

  @override
  String get aboutBackupBody =>
      'An encrypted backup is prepared on your device. Only you decide where to save it.';

  @override
  String get aboutRecoveryNoteTitle => 'Keep a backup';

  @override
  String get aboutRecoveryNoteBody =>
      'With no account, we cannot restore your archive from a server. Back up before changing devices or deleting the app.';

  @override
  String get aboutInformationSectionTitle => 'Information and support';

  @override
  String get aboutWebsite => 'Website';

  @override
  String get aboutPrivacyRequests => 'Privacy requests';

  @override
  String get aboutPrivacyPolicy => 'Privacy policy';

  @override
  String get aboutTerms => 'Terms of use';

  @override
  String get aboutOpenSourceLicenses => 'Licenses';

  @override
  String get aboutSupport => 'App support';

  @override
  String get aboutLegalNotConfigured =>
      'Will be available with the public release';

  @override
  String get aboutLegalUnavailableBadge => 'Not published';

  @override
  String get aboutSupportUnavailableTitle => 'Support information copied';

  @override
  String get aboutSupportUnavailableMessage =>
      'Paste the app version into your support request.';

  @override
  String aboutVersionBuild(String version, String build) {
    return 'Version $version · Build $build';
  }

  @override
  String get addMemoryAddTagHint => 'Add tag...';

  @override
  String get addMemoryCamera => 'Camera';

  @override
  String get addMemoryChangeDate => 'Change';

  @override
  String get addMemoryDetailsSection => 'Details';

  @override
  String get addMemoryContentRequired =>
      'Add a note or photo to save this memory.';

  @override
  String addMemoryError(Object error) {
    return 'Error: $error';
  }

  @override
  String get addMemoryGallery => 'Gallery';

  @override
  String get addMemoryNoteHint => 'Write your memory, notes, thoughts...';

  @override
  String get addMemoryPhotoHelper =>
      'Add one or more photos to turn this into a complete entry.';

  @override
  String get addMemoryPhotoWillBeRemoved =>
      'This photo will be removed when you save.';

  @override
  String get addMemoryPhotos => 'Photos';

  @override
  String get addMemoryRating => 'Rating:';

  @override
  String get memoryDetailNotesSection => 'Notes';

  @override
  String get memoryDetailRating => 'Rating';

  @override
  String get addMemorySave => 'Save';

  @override
  String get addMemorySaved => 'Memory saved!';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count duplicate photos were skipped.',
      one: '1 duplicate photo was skipped.',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => 'Keep this memory draft?';

  @override
  String get addMemoryUnsavedBody =>
      'You have changes that have not been saved yet.';

  @override
  String get addMemoryKeepDraft => 'Keep draft';

  @override
  String get addMemoryDiscardChanges => 'Discard changes';

  @override
  String get addMemorySelectedLocation => 'Selected location';

  @override
  String get addMemoryStorySection => 'Story';

  @override
  String get addMemorySubtitle => 'Add the full story, details, and photos.';

  @override
  String get addMemorySuggestedTags => 'Suggested tags';

  @override
  String get addMemoryTagsSection => 'Tags';

  @override
  String get addMemoryTitle => 'Add Memory';

  @override
  String get addMemoryTitleHint => 'Title';

  @override
  String get addPoiAdded => 'Place added!';

  @override
  String get addPoiCategory => 'Category';

  @override
  String get addPoiCategorySelect => 'Choose category';

  @override
  String get addPoiCoordinatesHint => 'Enter a valid latitude and longitude.';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      'Coordinates must be within the selected destination area.';

  @override
  String get addPoiCoordinatesSuggestion =>
      'Suggestion: You can copy coordinates from Google Maps.';

  @override
  String get addPoiCoordinatesTitle => 'Coordinates';

  @override
  String get addPoiLatitude => 'Latitude';

  @override
  String get addPoiLongitude => 'Longitude';

  @override
  String get addPoiNameHint => 'Example: My favorite cafe';

  @override
  String get addPoiNameLabel => 'Place name *';

  @override
  String get addPoiNameRequired => 'Enter a place name first.';

  @override
  String get addPoiTitle => 'Add new place';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => 'Backup contents';

  @override
  String get backupContentsSummary =>
      'Your memories, photos, trips, and Travel Books are included in one backup.';

  @override
  String get backupCreate => 'Create backup';

  @override
  String get backupCreateNew => 'Create a new backup';

  @override
  String get backupCreated => 'Backup created';

  @override
  String get backupDatabase => 'Database';

  @override
  String get backupDatabaseValue => 'All memories and places';

  @override
  String get backupEstimatedSize => 'Estimated size';

  @override
  String get backupFailed => 'Backup failed';

  @override
  String get backupSave => 'Save to Files';

  @override
  String get backupSaved => 'Backup saved';

  @override
  String get backupSaveFailed => 'Couldn\'t save the backup.';

  @override
  String backupFiles(int count) {
    return '$count photos';
  }

  @override
  String get backupInfo =>
      'Create a local backup of your memories and photos. Save it on your device or share it somewhere safe.';

  @override
  String get backupHeroTitle => 'Keep your memories close';

  @override
  String get backupHeroBody =>
      'Your backup is prepared on this device. Nothing is sent anywhere until you choose to share it.';

  @override
  String get backupLocalOnly =>
      'Backups stay on this device until you choose to share them.';

  @override
  String get backupSecurityTitle => 'Protect with a password';

  @override
  String get backupSecuritySubtitle =>
      'Encrypt this backup with a password only you know.';

  @override
  String get backupRestoreSectionTitle => 'Restore from backup';

  @override
  String get backupRestoreSectionSubtitle =>
      'Choose an unencrypted .zip backup or a password-protected .mmbak backup.';

  @override
  String get backupCancelledTitle => 'Backup cancelled';

  @override
  String get backupCancelledBody =>
      'No backup was created. You can try again whenever you\'re ready.';

  @override
  String get backupEstimateUnavailable =>
      'We couldn\'t estimate the backup size right now.';

  @override
  String backupInvalid(Object error) {
    return 'Invalid backup: $error';
  }

  @override
  String get backupNotesBody =>
      '• Backup includes memories, photos, and travel data\n• Save the ZIP in cloud storage if you want a second copy\n• Import/restore replaces existing data\n• Backups stay local until you share them';

  @override
  String get backupNotesTitle => 'Notes';

  @override
  String get backupPhotos => 'Photos';

  @override
  String get backupRestoreButton => 'Choose backup';

  @override
  String get backupEncryptedSummary =>
      'Only someone with the password can read this backup. If you forget it, the backup cannot be opened.';

  @override
  String get backupRestoreComplete => 'Restore complete';

  @override
  String get backupRestoreConfirmTitle => 'Restore backup?';

  @override
  String get backupRestoreDone =>
      'Backup merged successfully. Existing data was preserved.';

  @override
  String backupRestoreExported(Object date) {
    return 'Exported: $date';
  }

  @override
  String get backupRestoreFailed => 'Restore failed';

  @override
  String backupRestorePhotos(int count) {
    return 'Photos: $count';
  }

  @override
  String backupRestoreSize(Object size) {
    return 'Size: $size';
  }

  @override
  String get backupRestoreStarting => 'Starting restore...';

  @override
  String backupRestoreSummary(int count) {
    return '$count new photos imported. Existing data was preserved and duplicates were skipped.';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return '$memories memories, $places places, and $photos photos added. $duplicates duplicates were safely merged.';
  }

  @override
  String get backupRestoreWarning =>
      'Existing data will be kept. New memories, places, visits, and media will be merged; duplicates will be kept only once.';

  @override
  String get backupRestoring => 'Restoring...';

  @override
  String get backupShare => 'Share backup';

  @override
  String backupShareText(Object size) {
    return 'My Travel Archive backup - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    return 'Size: $size - $count photos';
  }

  @override
  String get backupStarting => 'Starting backup...';

  @override
  String get backupSubject => 'Travel Archive backup';

  @override
  String get backupTitle => 'Backup';

  @override
  String get backupUnknown => 'Unknown';

  @override
  String get createMemoryFromPhotos => 'Create from photos';

  @override
  String get createMemoryFromPhotosSubtitle =>
      'Choose photos and review their locations.';

  @override
  String get createMemoryManual => 'Add memory';

  @override
  String get createMemoryManualSubtitle =>
      'Choose a place, then add the memory details.';

  @override
  String get createMemorySheetSubtitle =>
      'Start from photos or add a place-based memory.';

  @override
  String get createMemorySheetTitle => 'Create a memory';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonDelete => 'Delete';

  @override
  String get connectivityOfflineBanner =>
      'Offline — showing saved data. New places require an internet connection.';

  @override
  String get commonEnable => 'Enable';

  @override
  String get commonError => 'Error';

  @override
  String get commonLoading => 'Loading...';

  @override
  String get commonOpen => 'Open';

  @override
  String get photoAttributionDetails => 'Photo information';

  @override
  String get photoAttributionInlineAction => 'Image details';

  @override
  String get photoAttributionSource => 'Source';

  @override
  String get photoAttributionFile => 'File';

  @override
  String get photoAttributionCreator => 'Creator';

  @override
  String get photoAttributionCredit => 'Credit';

  @override
  String get photoAttributionLicense => 'License';

  @override
  String photoAttributionOpenSource(String source) {
    return 'View on $source';
  }

  @override
  String get photoAttributionOpenLicense => 'View license';

  @override
  String get commonRetry => 'Retry';

  @override
  String get commonSettings => 'Settings';

  @override
  String get commonSomethingWentWrong => 'Something went wrong';

  @override
  String get commonTryAgainLater => 'Please try again in a moment.';

  @override
  String get commonViewAll => 'View all';

  @override
  String get countryLoadingDestinationsSubtitle =>
      'Loading places to explore in this country.';

  @override
  String get countryLoadingPlacesTitle => 'Loading places...';

  @override
  String get countryMapCountryNotFound => 'Country not found';

  @override
  String get countryMapLoadFailedTapRetry =>
      'Could not load places. Tap to retry.';

  @override
  String get countryMapMarkedVisited => 'Marked as visited';

  @override
  String countryMapDestinationsLoaded(int count) {
    return '$count destinations loaded';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return 'Showing $visible of $total destinations';
  }

  @override
  String get countryMapUnmarked => 'Removed visited mark';

  @override
  String get countryNoDestinationsLoadedSubtitle =>
      'Try again to load places to explore in this country.';

  @override
  String get countryNoDestinationsLoadedTitle =>
      'No destinations available yet';

  @override
  String get countryNotVisitedState => 'Not visited';

  @override
  String get countryRefreshingPlaces => 'Refreshing places...';

  @override
  String get countryUnknown => 'Country unavailable';

  @override
  String get countryVisitedState => 'Visited';

  @override
  String get drilldownEmptySubtitle =>
      'Add a few more memories and this view will start to come alive.';

  @override
  String get drilldownEmptyTitle => 'No results yet';

  @override
  String get drilldownMemoryDestinationsTitle => 'Destinations with Memories';

  @override
  String get drilldownMemoryCountriesTitle => 'Countries with Memories';

  @override
  String get drilldownMemoryDetailsTitle => 'Memory';

  @override
  String get drilldownPhotosTitle => 'Photos';

  @override
  String get drilldownPlannedCountriesTitle => 'Planned Countries';

  @override
  String get drilldownPlannedPlacesTitle => 'Planned Places';

  @override
  String get drilldownStoryFallback =>
      'No notes were saved for this memory yet.';

  @override
  String get drilldownVisitedDestinationsTitle => 'Visited Destinations';

  @override
  String get drilldownVisitedCountriesTitle => 'Visited Countries';

  @override
  String get drilldownVisitedPlacesTitle => 'Visited Places';

  @override
  String get drilldownWishlistCountriesTitle => 'Wishlist Countries';

  @override
  String get drilldownWishlistPlacesTitle => 'Wishlist Places';

  @override
  String get globe3dOpen => 'Open';

  @override
  String get globe3dSelectedCountryHint => 'Open to explore destinations';

  @override
  String get globeMarkCountryVisited => 'Mark country as visited';

  @override
  String get globeMarkVisited => 'Mark as visited';

  @override
  String get globeSearchCountryHint => 'Search countries';

  @override
  String get homeAddMemory => 'Add Memory';

  @override
  String get homeBackupTooltip => 'Backup';

  @override
  String get homeContinueDiscoverLabel => 'DISCOVER';

  @override
  String get homeContinueDiscoverSubtitle =>
      'See nearby spots and save the next one.';

  @override
  String get homeContinueDiscoverTitle => 'Places around you';

  @override
  String get homeContinueDraftLabel => 'DRAFT';

  @override
  String get homeContinueDraftSubtitle =>
      'You have an unfinished memory waiting.';

  @override
  String get homeContinueDraftTitle => 'Finish your draft';

  @override
  String get homeContinueLastCountryLabel => 'LAST COUNTRY';

  @override
  String get homeContinueLastCountrySubtitle =>
      'Open the country you were exploring.';

  @override
  String get homeContinueLastCountryTitle => 'Continue exploring';

  @override
  String get homeContinueLastVisitedLabel => 'Last place';

  @override
  String get homeContinueLastVisitedSubtitle =>
      'Open the last place you viewed.';

  @override
  String get homeContinueLastVisitedTitle => 'Continue exploring';

  @override
  String get homeEmptySubtitle =>
      'Add your first memory or explore nearby places.';

  @override
  String get homeEmptyTitle => 'Start Your Travel Map';

  @override
  String get homeDraftCompactSubtitle =>
      'Continue editing your unfinished memory.';

  @override
  String get homeDraftCompactTitle => 'Continue draft';

  @override
  String get homeEditorialGreeting => 'Hello';

  @override
  String get homeEditorialSubtitle =>
      'Memories, places, and trips in one view.';

  @override
  String get homeExploreNearby => 'See Nearby';

  @override
  String get homeGreetingAfternoon => 'Good afternoon';

  @override
  String get homeGreetingEvening => 'Good evening';

  @override
  String get homeGreetingMorning => 'Good morning';

  @override
  String get homeImportTooltip => 'Import';

  @override
  String get homeHeroEmptyCta => 'Create from photos';

  @override
  String get homeHeroEmptySubtitle => 'Choose photos or add a place to begin.';

  @override
  String get homeHeroEmptyTitle => 'No memories yet';

  @override
  String get homeHeroLatestBadge => 'Latest memory';

  @override
  String get homeHeroViewMemory => 'View memory';

  @override
  String get homeInsightActiveDays30 => 'Active Days\n(30d)';

  @override
  String get homeInsightDestinationsExplored => 'Destinations\nVisited';

  @override
  String get homeInsightCountriesVisited => 'Countries\nVisited';

  @override
  String get homeInsightMostActiveMonth => 'Busiest\nMonth';

  @override
  String get homeInsightMostVisited => 'Most\nVisited';

  @override
  String get homeInsightSectionTitle => 'Travel Snapshot';

  @override
  String get homeInsightTopContinent => 'Top\nContinent';

  @override
  String get continentEurope => 'Europe';

  @override
  String get continentAsia => 'Asia';

  @override
  String get continentAfrica => 'Africa';

  @override
  String get continentNorthAmerica => 'North America';

  @override
  String get continentSouthAmerica => 'South America';

  @override
  String get continentOceania => 'Oceania';

  @override
  String get homeInsightTotalMemories => 'Total\nMemories';

  @override
  String get homeInsightTripsPlanned => 'Trips\nPlanned';

  @override
  String get homeNearbyCardTitle => 'Places Worth Exploring Nearby';

  @override
  String homeNearbyCountSubtitle(int count) {
    return '$count places nearby';
  }

  @override
  String get homeNearbyCtaEnable => 'Enable';

  @override
  String get homeNearbyCtaExplore => 'Open';

  @override
  String get homeNearbyCtaSettings => 'Settings';

  @override
  String get homeNearbyDeniedForever =>
      'Allow location access in Settings to show places near you.';

  @override
  String get homeNearbyDiscoverSubtitle => 'See what is around you';

  @override
  String get homeNearbyEnableSubtitle => 'Enable location to see nearby places';

  @override
  String get homeQuickActionAddMemory => 'Add Memory';

  @override
  String get homeQuickActionImport => 'Import';

  @override
  String get homeQuickActionNearby => 'Nearby';

  @override
  String get homeRecentMemoriesTitle => 'Recent memories';

  @override
  String get homeRecentEmptySubtitle => 'Add your first memory to see it here.';

  @override
  String get homeRecentEmptyTitle => 'No memories yet';

  @override
  String get homeSearchTooltip => 'Search';

  @override
  String get homeSettingsTooltip => 'Settings';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '+$count this month';
  }

  @override
  String get homeStatMemoriesTitle => 'Memories';

  @override
  String get homeStatMemoriesTotal => 'Total memories';

  @override
  String homeStatDestinationsSubtitle(int count) {
    return '$count destinations';
  }

  @override
  String get homeStatPlacesTitle => 'Places Visited';

  @override
  String get homeStatPlacesUnit => 'countries';

  @override
  String get homeStatsInsightsAction => 'Insights';

  @override
  String get homeInsightCardThisMonthTitle => 'This month';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'memories',
      one: 'memory',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => 'Added to your archive';

  @override
  String get homeInsightCardNoNewMemories => 'No memories added this month';

  @override
  String get homeInsightCardTopDestinationTitle => 'Most active destination';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memories',
      one: '1 memory',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => 'World explored';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '$percent% explored';
  }

  @override
  String get homeSuggestionDraftTitle => 'Memory draft';

  @override
  String get homeSuggestionDraftHeadline => 'Finish your memory';

  @override
  String get homeSuggestionDraftSubtitle => 'Continue where you left off.';

  @override
  String get homeSuggestionOnThisDayTitle => 'On this day';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years years ago';
  }

  @override
  String get homeSuggestionTravelBookTitle => 'Travel book';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    return '$count memories are ready for a book';
  }

  @override
  String get homeSuggestionImportTitle => 'From your photos';

  @override
  String get homeSuggestionImportHeadline => 'Create another memory';

  @override
  String get homeSuggestionImportSubtitle =>
      'Choose photos from your library and review their locations.';

  @override
  String get homeSuggestionFirstTitle => 'First memory';

  @override
  String get homeSuggestionFirstHeadline => 'Start with photos';

  @override
  String get homeSuggestionFirstSubtitle =>
      'Choose photos and review their locations.';

  @override
  String get homeSuggestionCta => 'Open';

  @override
  String get homeAtlasTitle => 'Your Footprints Around the World';

  @override
  String get homeAtlasSubtitle =>
      'Explore the places you have visited and plan new routes.';

  @override
  String get homeAtlasCta => 'View Map';

  @override
  String get homeAtlasMetricCountries => 'Countries';

  @override
  String get homeAtlasMetricDestinations => 'Destinations';

  @override
  String get homeAtlasMetricPlaces => 'Places';

  @override
  String get homeAtlasMetricExplored => 'Explored';

  @override
  String get homeTravelBookCalloutCta => 'Open trips';

  @override
  String get homeTravelBookCalloutSubtitle =>
      'Collect your memories into a personal digital book.';

  @override
  String get homeTravelBookCalloutTitle => 'Travel Book';

  @override
  String get homeTravelBooksTitle => 'Travel Books';

  @override
  String get homeTravelBookOpen => 'Open book';

  @override
  String get homeTravelBooksAll => 'All books';

  @override
  String get homeTravelBookEmptyTitle => 'No travel books yet';

  @override
  String get homeTravelBookEmptySubtitle =>
      'Turn a trip into a book you can return to.';

  @override
  String get homeTravelBookCreate => 'Create a book';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
      zero: 'No pages',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle =>
      'Every journey, collected in one place.';

  @override
  String get travelBooksLibraryEmptyTitle => 'No travel books yet';

  @override
  String get travelBooksLibraryEmptySubtitle =>
      'Create a book from a trip and it will appear here.';

  @override
  String get travelBooksSearchHint => 'Search travel books';

  @override
  String get travelBooksSearchEmptyTitle => 'No matching travel books';

  @override
  String get travelBooksSearchEmptySubtitle =>
      'Try another title or clear the search.';

  @override
  String get homeTravelProgressDestinations => 'Destinations';

  @override
  String get homeTravelProgressCountriesVisited => 'Countries Visited';

  @override
  String get homeTravelProgressMemories => 'Memories';

  @override
  String get homeTravelProgressPlanned => 'Planned';

  @override
  String get homeTravelProgressTitle => 'Your Travel Journey';

  @override
  String homeWishlistDestinations(int count) {
    return '$count destinations';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    return '+$count more destinations';
  }

  @override
  String get homeWishlistTitle => 'Wishlist';

  @override
  String importAlbumSuffix(Object albumName) {
    return 'from $albumName';
  }

  @override
  String get importRecentAlbum => 'Recent';

  @override
  String get importChooseLocationFirst =>
      'Choose a location before creating the memory.';

  @override
  String get importChooseManually => 'Choose manually';

  @override
  String get importChoosePhotosSubtitle =>
      'Select the photos that will form a memory together.';

  @override
  String get importChoosePhotosTitle => 'Choose your photos';

  @override
  String get importChoosePlace => 'Confirm the place';

  @override
  String get importClear => 'Clear';

  @override
  String get searchClear => 'Clear search';

  @override
  String get importContinueToAddMemory => 'Continue editing your memory';

  @override
  String get importLocal => 'Local';

  @override
  String get importManagePhotoSelection => 'Manage photo selection';

  @override
  String get importLimitedPhotoAccessHint =>
      'Only the photos you allowed are visible. You can change this selection here at any time.';

  @override
  String get importManual => 'Manual';

  @override
  String get importManualPickerCountries => 'Countries';

  @override
  String get importManualPickerHint =>
      'Search countries, destinations, or places';

  @override
  String get importManualPickerNoResults => 'No matching locations.';

  @override
  String get importManualPickerOnlinePlaces => 'Online Places';

  @override
  String get importManualPickerDestinations => 'Destinations';

  @override
  String get importManualPickerPois => 'Places';

  @override
  String get importManualPickerSubtitle =>
      'Choose the country, destination, or place for this memory.';

  @override
  String get importManualPickerTitle => 'Choose a place';

  @override
  String get importMatchErrorTitle => 'Nearby places couldn\'t be loaded';

  @override
  String get importMatched => 'Matched';

  @override
  String get importMatchingPlaces => 'Finding nearby places…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return 'These photos contain $count locations. The place you choose applies to the whole memory.';
  }

  @override
  String get importMetaDefaultDate => 'Default date';

  @override
  String get importMetaGpsPhotos => 'Photos with a location';

  @override
  String get importMetaPhotos => 'Photos';

  @override
  String get importMixedLocationsWarning =>
      'These photos contain more than one location. The first is suggested, and you can choose another.';

  @override
  String get importNoGpsSubtitle =>
      'These photos do not include a location. Choose the memory’s place to continue.';

  @override
  String get importNoGpsTitle => 'Location not found';

  @override
  String get importNoPhotosInAlbum => 'No photos found in this album.';

  @override
  String get importNoPlacesInRadius =>
      'No places found within the selected radius. Try another radius or pick the location manually.';

  @override
  String get importSomeSuggestionsUnavailable =>
      'Some nearby places couldn\'t be loaded. You can choose a place manually.';

  @override
  String get importPermissionSubtitle =>
      'You choose which photos to import. Location and date are read only on your device.';

  @override
  String get importPermissionTitle => 'Photo access';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    return '$count photos selected$albumSuffix';
  }

  @override
  String get importPickManually => 'Pick manually';

  @override
  String get importPreparing => 'Preparing import...';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return 'Photos: $photos · Locations: $groups';
  }

  @override
  String get importReadError => 'Selected photos could not be read.';

  @override
  String get importSelectLocation => 'Select location';

  @override
  String get importSelectedPhotos => 'Selected photos';

  @override
  String get importTitle => 'Import memories';

  @override
  String get importPromiseTitle => 'Bring your life with you';

  @override
  String get importPromiseBody =>
      'Choose the photos that matter. Travel Archive checks them first, shows the planned memories, and adds nothing until you approve.';

  @override
  String get importTrustReview =>
      'Review every planned memory before it is added';

  @override
  String get importTrustDuplicates =>
      'Photos already in Travel Archive are skipped';

  @override
  String get importTrustExistingSafe =>
      'Existing memories are never replaced or edited';

  @override
  String get importChooseSource => 'Choose where to begin';

  @override
  String get importSourceSystemTitle => 'Choose photos';

  @override
  String get importSourceSystemSubtitle =>
      'Use your phone’s private photo picker';

  @override
  String get importSourceLibraryTitle => 'Browse albums';

  @override
  String get importSourceLibrarySubtitle =>
      'Select an album, a date range, or a large group';

  @override
  String get importSourceFilesTitle => 'Choose image files';

  @override
  String get importSourceFilesSubtitle =>
      'Open images from Files or a connected provider';

  @override
  String get importPrivateProcessingNote =>
      'Dates, locations, and duplicates are checked on this device. Source files are never changed.';

  @override
  String get importHistoryAction => 'Import history';

  @override
  String get importHistoryTitle => 'Import history';

  @override
  String get importHistoryEmpty =>
      'Completed imports will appear here with their results and safe undo options.';

  @override
  String importHistorySummary(int memories, int photos) {
    return '$memories memories · $photos photos';
  }

  @override
  String get importHistoryUndone => 'Undone';

  @override
  String get importLibraryAccessTitle => 'Browse your photo library';

  @override
  String get importLibraryAccessBody =>
      'Access is used only while you browse albums here. You can choose a few photos without library access by going back.';

  @override
  String get importDateRangeAction => 'Date range';

  @override
  String get importSelectAlbumAction => 'Select album';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return 'Photo $position, selected: $selected';
  }

  @override
  String get importAnalysisTitle => 'Checking your photos';

  @override
  String get importAnalysisBody =>
      'Reading dates and locations, checking file safety, and finding photos already in Travel Archive.';

  @override
  String importAnalysisProgress(int completed, int total) {
    return 'Checked $completed of $total';
  }

  @override
  String get importPreviewTitle => 'Your import is ready to review';

  @override
  String get importPreviewBody =>
      'Adjust how photos become memories, choose an optional trip, and leave out anything you do not want.';

  @override
  String get importSummaryMemories => 'Memories to create';

  @override
  String get importSummaryNewPhotos => 'New photos';

  @override
  String get importSummaryDuplicates => 'Duplicates skipped';

  @override
  String get importSummaryStorage => 'Estimated storage';

  @override
  String get importGroupingTitle => 'Turn photos into';

  @override
  String get importGroupingHelp => 'Recommended groups use time and distance';

  @override
  String get importGroupingEvents => 'Suggested events';

  @override
  String get importGroupingDays => 'One memory per day';

  @override
  String get importGroupingIndividual => 'One memory per photo';

  @override
  String get importDestinationTitle => 'Add to trip';

  @override
  String get importNoTrip => 'No trip — keep in Memories';

  @override
  String get importNeedsAttention => 'A few details to know';

  @override
  String importLowConfidenceDates(int count) {
    return '$count photos use the file date because no capture date was found.';
  }

  @override
  String importMissingLocations(int count) {
    return '$count photos have no location. They can still be imported.';
  }

  @override
  String importUnsupportedItems(int count) {
    return '$count files cannot be read safely and will be left out.';
  }

  @override
  String get importPlannedMemories => 'Planned memories';

  @override
  String get importExistingSafeBody =>
      'Only the checked groups below will be added. Your current memories stay unchanged.';

  @override
  String importGroupPhotoCount(int count) {
    return '$count new photos';
  }

  @override
  String get importEditMemoryTitle => 'Review memory';

  @override
  String get importMemoryTitleLabel => 'Title (optional)';

  @override
  String get importMemoryDateLabel => 'Memory date';

  @override
  String get importUseSuggestedPlace => 'Use suggested place';

  @override
  String importActionCount(int memories, int photos) {
    return 'Import $memories memories · $photos photos';
  }

  @override
  String get importProgressTitle => 'Adding your memories';

  @override
  String importCommitProgress(int completed, int total) {
    return 'Created $completed of $total memories';
  }

  @override
  String get importCancelMeaning =>
      'You can stop after the current memory. Memories already added will stay available and can be undone from the result.';

  @override
  String get importCompleteTitle => 'Your memories are here';

  @override
  String get importPartialTitle => 'Import stopped safely';

  @override
  String importCompleteSummary(int memories, int photos) {
    return '$memories memories with $photos photos were added.';
  }

  @override
  String importDuplicatesSkipped(int count) {
    return '$count photos already existed and were skipped.';
  }

  @override
  String importFailedItems(int count) {
    return '$count photos could not be added. No existing memories were changed.';
  }

  @override
  String get importViewMemories => 'View imported memories';

  @override
  String get importUndoAction => 'Undo this import';

  @override
  String get importUndoing => 'Undoing import…';

  @override
  String get importUndoComplete => 'The imported memories were moved to Trash.';

  @override
  String importUndoProtected(int undone, int protected) {
    return '$undone memories were undone. $protected changed or unavailable memories were kept safe.';
  }

  @override
  String get importMoreAction => 'Import more';

  @override
  String get importErrorTooMany => 'Choose fewer than 5,000 photos at a time.';

  @override
  String get importErrorTotalTooLarge =>
      'This selection is too large to prepare safely. Choose a smaller album or date range.';

  @override
  String get importErrorBusy =>
      'Another data operation is running. Try the import again when it finishes.';

  @override
  String get importErrorGeneric =>
      'These photos could not be prepared safely. Nothing was added.';

  @override
  String get importErrorStorageUnknown =>
      'Available storage could not be verified, so the import did not start. Free some space and try again.';

  @override
  String get importErrorStorageInsufficient =>
      'There is not enough free storage for this import. Choose fewer photos or free some space.';

  @override
  String get importToday => 'Today';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Continue with $count photos',
      one: 'Continue with 1 photo',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => 'Memory could not be found.';

  @override
  String get memoryDetailOpenPlace => 'Open place';

  @override
  String get memoryFeedAll => 'All';

  @override
  String get memoryFeedApply => 'Apply';

  @override
  String get memoryFeedClearFilter => 'Clear filter';

  @override
  String get memoryFeedEmpty => 'No memories yet';

  @override
  String get memoryFeedEmptySubtitle =>
      'Start exploring and add your first memory.';

  @override
  String get memoryFeedEmptyTagged => 'No memories match this tag';

  @override
  String get memoryFeedFilterByTag => 'Filter by tag';

  @override
  String get memoryFeedHighestRated => 'Highest rated';

  @override
  String get memoryFeedNewestFirst => 'Newest first';

  @override
  String get memoryFeedOldestFirst => 'Oldest first';

  @override
  String get memoryFeedSortBy => 'Sort by';

  @override
  String get memoryFeedTitle => 'Memory timeline';

  @override
  String get memoriesFeedActionTitle => 'Memories';

  @override
  String get memoriesFeedActionSubtitle => 'Browse every saved memory.';

  @override
  String get memoriesFutureNoteTitle => 'Your memory archive';

  @override
  String get memoriesFutureNoteSubtitle =>
      'Featured memories, albums, and stories appear here.';

  @override
  String get memoriesGalleryActionTitle => 'Photo gallery';

  @override
  String get memoriesGalleryActionSubtitle => 'Browse your saved photos.';

  @override
  String get memoriesSearchTooltip => 'Search memories';

  @override
  String get memoriesSubtitle =>
      'Memories, photos, trips, travel books and insights — together in one personal archive.';

  @override
  String get memoriesTitle => 'Archive';

  @override
  String get navAtlas => 'Atlas';

  @override
  String get navGlobe => 'Explore';

  @override
  String get navHome => 'Home';

  @override
  String get navMemories => 'Archive';

  @override
  String get navNearby => 'Nearby';

  @override
  String get navSearch => 'Search';

  @override
  String get navStats => 'Insights';

  @override
  String get nearbyLoadingLocation => 'Getting your location…';

  @override
  String get nearbyOpenLocationSettings => 'Open Location Settings';

  @override
  String get nearbyRecenterTooltip => 'Recenter and refresh';

  @override
  String nearbyRefreshFailed(Object error) {
    return 'Refresh failed: $error';
  }

  @override
  String get nearbyPermissionUnavailable => 'Location access is off';

  @override
  String get nearbyGpsTimeout =>
      'Your location is taking longer than expected. Move near a window and try again.';

  @override
  String get nearbyRefreshLocationFailed => 'Could not refresh your location.';

  @override
  String get nearbySheetAddMemory => 'Add memory';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name is already saved.';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return 'Already on your wishlist: $name';
  }

  @override
  String get nearbySheetCollapse => 'Collapse';

  @override
  String get nearbySheetDirections => 'Directions';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      'Walking directions will open in another maps app with your current location and the destination coordinates.';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return 'Directions failed: $error';
  }

  @override
  String get nearbySheetEmpty => 'No places found nearby';

  @override
  String get nearbySheetExpand => 'Expand';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places found',
      one: '1 place found',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => 'Memory';

  @override
  String get nearbySheetNoMapsApp => 'No maps app available for directions.';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return 'Could not open memory form: $error';
  }

  @override
  String get nearbySheetRefreshTooltip => 'Refresh nearby places';

  @override
  String get nearbySheetRetry => 'Retry';

  @override
  String get nearbySheetSave => 'Save';

  @override
  String nearbySheetSaveFailed(Object error) {
    return 'Save failed: $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name saved.';
  }

  @override
  String get nearbySheetSavedAction => 'Saved';

  @override
  String get nearbySheetStatusMemory => 'Memory';

  @override
  String get nearbySheetStatusWishlist => 'Wishlist';

  @override
  String get nearbySheetTitle => 'Nearby places';

  @override
  String get nearbySheetWishlist => 'Wishlist';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return 'Wishlist failed: $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return 'Added to your wishlist: $name';
  }

  @override
  String get nearbySheetWishlistedAction => 'Wishlisted';

  @override
  String get nearbyTitle => 'Nearby';

  @override
  String get nearbyAddPlace => 'Add place';

  @override
  String get nearbyHeadingMode => 'Heading mode';

  @override
  String get nearbySearchThisArea => 'Search this area';

  @override
  String get onThisDayEmptySubtitle =>
      'Once you add memories, they will show up here on future anniversaries.';

  @override
  String get onThisDayEmptyTitle => 'No memories from this day';

  @override
  String get onThisDayExploreAdd => 'Explore and add memories';

  @override
  String get onThisDayTitle => 'On this day';

  @override
  String get onboardingGetStarted => 'Get started';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingPage1Subtitle =>
      'Mark the places you have been and keep the memories tied to them.';

  @override
  String get onboardingPage1Title => 'Your life on the map';

  @override
  String get onboardingPage2Subtitle =>
      'Find nearby places, save them, or turn the moment into a memory in seconds.';

  @override
  String get onboardingPage2Title => 'See what is around you';

  @override
  String get onboardingPage3Subtitle =>
      'Everything stays on this device unless you choose to back it up or share it.';

  @override
  String get onboardingPage3Title => 'Your memories stay private';

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get poiAddFirstMemory => 'Add your first memory for this place.';

  @override
  String get poiAddMemory => 'Add memory';

  @override
  String get poiAddedByYou => 'Added by you';

  @override
  String get poiDeletePlace => 'Move place to Trash?';

  @override
  String poiDeletePlaceMessage(Object name) {
    return 'Are you sure you want to delete \"$name\"? All memories and photos will be lost.';
  }

  @override
  String get poiFromTouristDatabase => 'From tourist database';

  @override
  String get poiLoadingOnlineDetails => 'Loading online details...';

  @override
  String get poiLoadingDetails => 'Loading details…';

  @override
  String get poiMemories => 'Memories';

  @override
  String get poiNoCachedDescriptionTitle => 'No cached place description yet.';

  @override
  String get poiNoCachedDescriptionBody =>
      'Connect to load more details from online sources.';

  @override
  String get poiNoMemoriesYet => 'No memories yet';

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
  String get poiPlanned => 'Planned';

  @override
  String get poiQuickAdd => 'Quick Save';

  @override
  String get poiReadMore => 'Read more';

  @override
  String get poiShowLess => 'Show less';

  @override
  String get poiVisitPlanTitle => 'Visit plan';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name → $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return 'You can\'t change $currentStatus to $targetStatus.';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeName has memories, so its status can\'t be cleared.';
  }

  @override
  String get poiTouristSpot => 'Tourist Spot';

  @override
  String get poiTypeFood => 'Food';

  @override
  String get poiTypeGeneral => 'General';

  @override
  String get poiTypeLandmark => 'Landmark';

  @override
  String get poiTypeMarket => 'Market';

  @override
  String get poiTypeMonument => 'Monument';

  @override
  String get poiTypeMuseum => 'Museum';

  @override
  String get poiTypeNature => 'Nature';

  @override
  String get poiTypeOther => 'Other';

  @override
  String get poiTypePark => 'Park';

  @override
  String get poiTypePlaceMemoryAnchor => 'Place';

  @override
  String get poiTypeReligious => 'Religious';

  @override
  String get poiVisited => 'Visited';

  @override
  String get poiWishlist => 'Wishlist';

  @override
  String get quickAddAutoTitleHint =>
      'Created automatically from the place name.';

  @override
  String get quickAddAddDetails => 'Add details';

  @override
  String get quickAddAutoTitleLabel => 'Saved as';

  @override
  String get quickAddChangePhoto => 'Change';

  @override
  String get quickAddChooseFromGallery => 'Choose from gallery';

  @override
  String get quickAddChoosePhoto => 'Add a photo';

  @override
  String get quickAddDefaultTitle => 'Memory';

  @override
  String get quickAddNoteHelper => 'A short note is enough.';

  @override
  String get quickAddNoteHint => 'Write a note (optional)';

  @override
  String get quickAddNoteTitle => 'What happened?';

  @override
  String get quickAddPhotoHint => 'Add a photo (optional)';

  @override
  String get quickAddPhotoTitle => 'Photo';

  @override
  String get quickAddRating => 'Rating';

  @override
  String get quickAddRatingTitle => 'Quick rating';

  @override
  String get quickAddRemovePhoto => 'Remove photo';

  @override
  String get quickAddSaveMemory => 'Save memory';

  @override
  String get quickAddSaved => 'Memory saved.';

  @override
  String get quickAddSaving => 'Saving…';

  @override
  String get quickAddSubtitle => 'Save the moment now. Add details later.';

  @override
  String get quickAddTags => 'Quick tags';

  @override
  String get quickAddTakePhoto => 'Take photo';

  @override
  String get quickAddTitle => 'Quick Save';

  @override
  String get quickMemorySheetNoDestinations => 'No destinations found';

  @override
  String get quickMemorySheetNoPois => 'No places found';

  @override
  String get quickMemorySheetSearchHint => 'Search destinations or places';

  @override
  String get quickMemorySheetSelectLocationFirst =>
      'Select a country or destination first.';

  @override
  String get quickMemorySheetTitle => 'Add memory';

  @override
  String get memoryPlacePickerPlaceTitle => 'Choose a place';

  @override
  String get memoryPlacePickerDestinationTitle => 'Choose a destination';

  @override
  String get memoryPlacePickerCountryTitle => 'Choose a country';

  @override
  String get memoryPlacePickerWorldSubtitle => 'Worldwide';

  @override
  String get quickMemorySheetWithoutPoi => 'Add without a place';

  @override
  String get quickMemorySheetWithoutPoiHint =>
      'Choose a place, add a new one, or continue without one.';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return 'Could not open place: $error';
  }

  @override
  String get searchCountriesLabel => 'Countries';

  @override
  String searchCountryNotFound(Object countryId) {
    return 'Country $countryId not found';
  }

  @override
  String get searchDiscoveryTip => 'Searching your archive and map.';

  @override
  String get searchHint => 'Search memories, trips, destinations, or places';

  @override
  String get searchLoad => 'Load';

  @override
  String searchNoLocalResultsFor(Object query) {
    return 'No local results for \"$query\"';
  }

  @override
  String searchNoResultsFor(Object query) {
    return 'No results for \"$query\"';
  }

  @override
  String get searchNoVisitedCountries => 'No visited countries yet';

  @override
  String get searchOpen => 'Open';

  @override
  String searchPlaceAdded(Object name) {
    return '$name added.';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    return '$name added. $count places loaded.';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name already exists!';
  }

  @override
  String get searchDestinationsLabel => 'Destinations';

  @override
  String get searchPoisLabel => 'Places';

  @override
  String searchPopulation(Object population) {
    return 'Pop: $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => 'Monument';

  @override
  String get searchQuickChipMuseum => 'Museum';

  @override
  String get searchQuickChipParis => 'Paris';

  @override
  String get searchQuickChipTurkey => 'Turkey';

  @override
  String get searchQuickSearch => 'Quick search';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchRecentSearches => 'Recent searches';

  @override
  String get searchRemoveRecent => 'Remove recent search';

  @override
  String get searchStartExploring => 'Start exploring your map!';

  @override
  String get searchVisitedCountries => 'Visited Countries';

  @override
  String searchVisitedCountriesCount(int count) {
    return 'Visited Countries ($count)';
  }

  @override
  String get settingsBackup => 'Backup';

  @override
  String get settingsContentSubtitle =>
      'Place descriptions prefer the selected app language and fall back to English.';

  @override
  String get settingsContentTitle => 'Content language';

  @override
  String get settingsDebugDatabase => 'Debug database';

  @override
  String get settingsGlobeDay => 'Day';

  @override
  String get settingsGlobeNight => 'Night';

  @override
  String get settingsGlobeSubtitle =>
      'Choose whether the 3D globe opens in day or night mode.';

  @override
  String get settingsGlobeTitle => 'Globe appearance';

  @override
  String get settingsImportMemories => 'Import memories';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageEnglish => 'English';

  @override
  String get settingsLanguageFrench => 'Français';

  @override
  String get settingsLanguageGerman => 'Deutsch';

  @override
  String get settingsLanguageJapanese => '日本語';

  @override
  String get settingsLanguageKorean => '한국어';

  @override
  String get settingsLanguagePortuguese => 'Português';

  @override
  String get settingsLanguageSpanish => 'Español';

  @override
  String get settingsLanguageSubtitle =>
      'Choose System or one of the supported languages for the interface.';

  @override
  String get settingsLanguageSystem => 'System';

  @override
  String get settingsLanguageTitle => 'App language';

  @override
  String get settingsLanguageTurkish => 'Turkish';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsToolsTitle => 'Tools';

  @override
  String get statsActivityTitle => 'Activity';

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
  String get statsCountriesCount => 'Countries';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '$visited of $total countries';
  }

  @override
  String get statsCoverageTitle => 'Coverage';

  @override
  String get statsCurrentStreak => 'Current streak';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => 'Debug database';

  @override
  String get statsLongestStreak => 'Longest streak';

  @override
  String get statsMemoriesCount => 'Memories';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memories',
      one: '1 memory',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => 'Monthly timeline';

  @override
  String get statsMostActiveMonth => 'Best month';

  @override
  String get statsMostPhotographedTitle => 'Most Photographed';

  @override
  String get statsNoMemoriesSubtitle =>
      'Add memories to see your activity and travel patterns.';

  @override
  String get statsNoMemoriesTitle => 'Your insights will show up here';

  @override
  String get statsOverviewTitle => 'Overview';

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
      other: '$count places',
      one: '1 place',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => 'Places';

  @override
  String get statsPlanned => 'Planned';

  @override
  String get statsRecentlyVisited => 'Recently Visited';

  @override
  String get statsSettingsTooltip => 'Open settings';

  @override
  String get statsStreaksTitle => 'Streaks';

  @override
  String get statsThisMonth => 'This month';

  @override
  String get statsThisYear => 'This year';

  @override
  String get statsTitle => 'Statistics';

  @override
  String get statsTopCategoriesTitle => 'Top categories';

  @override
  String get statsTopDestinationsTab => 'Destinations';

  @override
  String get statsTopListEmpty => 'Add more memories to unlock rankings.';

  @override
  String get statsTopPlacesTab => 'Places';

  @override
  String get statsTopSpotsTitle => 'Top Spots';

  @override
  String get statsVisited => 'Visited';

  @override
  String get statsWishlist => 'Wishlist';

  @override
  String get statsWorldCoverage => 'World coverage';

  @override
  String get travelMapDetails => 'Details';

  @override
  String get travelMapLoadingPois => 'Loading places…';

  @override
  String get travelMapPlaceNotFound => 'Place not found';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    return '$count attractions loaded!';
  }

  @override
  String get travelMapSearchHint => 'Search places';

  @override
  String get travelPlaceFilterAll => 'All';

  @override
  String get destinationLoadingPlacesSubtitle =>
      'Loading places in this destination.';

  @override
  String get travelPlaceLoadingPoisTitle => 'Loading places...';

  @override
  String get travelPlaceNoPlacesFoundTitle => 'No places found';

  @override
  String get travelPlaceNoPoisSubtitle =>
      'No places are available yet. Pull to refresh.';

  @override
  String get travelPlaceRefreshingPois => 'Refreshing POIs...';

  @override
  String get travelPlaceSearchHint => 'Search places';

  @override
  String get destinationTitleFallback => 'Destination';

  @override
  String get commonCreate => 'Create';

  @override
  String get commonEdit => 'Edit';

  @override
  String get commonRemove => 'Remove';

  @override
  String get commonSave => 'Save';

  @override
  String get tripLabel => 'Trip';

  @override
  String get tripsLabel => 'Trips';

  @override
  String get tripNewDialogTitle => 'New trip';

  @override
  String get tripEditDialogTitle => 'Edit trip';

  @override
  String get tripTitleHint => 'Trip title';

  @override
  String get tripSelectTitle => 'Select trip';

  @override
  String get tripNew => 'New trip';

  @override
  String get tripBrowse => 'Browse Trips';

  @override
  String get tripRecent => 'Recent trips';

  @override
  String get tripsSearchHint => 'Search trips';

  @override
  String get tripsEmptyTitle => 'No trips yet';

  @override
  String get tripsEmptySubtitle =>
      'Create your first trip to group memories together.';

  @override
  String get tripsSearchEmptyTitle => 'No matching trips';

  @override
  String get tripsSearchEmptySubtitle =>
      'Try another title or clear the search.';

  @override
  String get tripNoMemories => 'No memories yet';

  @override
  String get tripDeleteTitle => 'Move trip to Trash?';

  @override
  String get tripDeleteBody =>
      'The trip will stay in Trash for 30 days. Its memories remain in your library.';

  @override
  String get tripNotFound => 'Trip not found';

  @override
  String get tripMemoriesTitle => 'Memories';

  @override
  String get tripChangeCover => 'Change cover';

  @override
  String tripCreatedOn(Object date) {
    return 'Created $date';
  }

  @override
  String get tripCreateBook => 'Create travel book';

  @override
  String get tripSummary => 'Trip summary';

  @override
  String get tripDateRange => 'Trip dates';

  @override
  String get tripDateStart => 'Start';

  @override
  String get tripDateEnd => 'End';

  @override
  String get tripEditMemories => 'Edit memories';

  @override
  String get tripMemoryRemoved => 'Memory removed from this trip.';

  @override
  String get tripAddExistingMemory => 'Add memory';

  @override
  String get tripChooseMemory => 'Choose a memory';

  @override
  String get tripChooseMemorySubtitle =>
      'Add an existing memory to this trip. Memories already in another trip will be moved here.';

  @override
  String get tripMemoryAdded => 'Memory added to this trip.';

  @override
  String get tripNoAvailableMemories => 'No memories to add';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      'Every memory in your library is already part of this trip.';

  @override
  String get tripNoPhotos => 'No trip photos yet';

  @override
  String get tripCoverPickerTitle => 'Choose trip cover';

  @override
  String get tripCoverPickerSubtitle =>
      'Choose from the photos already used in this trip.';

  @override
  String get tripTravelBookSoon => 'Travel Book will be available here soon.';

  @override
  String get tripFilterEmpty => 'No memories for this trip filter yet.';

  @override
  String get tripFilterClear => 'Clear trip filter';

  @override
  String get tripAllMemories => 'All memories';

  @override
  String get triplessMemories => 'Tripless memories';

  @override
  String get statsTopTripsTitle => 'Top trips';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memories',
      one: '$count memory',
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
      other: '$count places',
      one: '$count place',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => 'Share map';

  @override
  String get shareMapFormatSection => 'Format';

  @override
  String get shareMapThemeSection => 'Theme';

  @override
  String get shareMapLayersSection => 'Layers';

  @override
  String get shareMapStatsSection => 'Stats';

  @override
  String get shareMapTitleSection => 'Title';

  @override
  String get shareMapFormatPost => 'Post';

  @override
  String get shareMapFormatStory => 'Story';

  @override
  String get shareMapThemeDark => 'Dark';

  @override
  String get shareMapThemeLight => 'Light';

  @override
  String get shareMapExplored => 'Explored';

  @override
  String get shareMapDefaultTitle => 'My Travel Map';

  @override
  String get shareMapSave => 'Save';

  @override
  String get shareMapShare => 'Share';

  @override
  String get shareMapSavedToGallery => 'Saved to gallery';

  @override
  String get shareMapExportFailed =>
      'The map couldn\'t be exported. Try again.';

  @override
  String get shareMapCtaTitle => 'Share your travel map';

  @override
  String get shareMapCtaSubtitle => 'Create a shareable map poster';

  @override
  String get galleryTitle => 'Photo gallery';

  @override
  String get galleryAllPhotos => 'All photos';

  @override
  String get galleryAll => 'All';

  @override
  String get galleryFilterCountry => 'Country';

  @override
  String get galleryFilterDestination => 'Destination';

  @override
  String get galleryFilterPlace => 'Place';

  @override
  String get galleryFilterTrip => 'Trip';

  @override
  String get galleryFilterSearchHint => 'Search filters';

  @override
  String get galleryFilterNoResults => 'No matching options.';

  @override
  String get galleryEmptyTitle => 'No photos yet';

  @override
  String get galleryEmptySubtitle => 'Add photos to a memory to see them here.';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return 'No photos for $name';
  }

  @override
  String get galleryFilteredEmptySubtitle => 'Try another filter.';

  @override
  String get galleryClearFilter => 'Clear filter';

  @override
  String get galleryLoadMoreFailed => 'Photos couldn\'t be loaded.';

  @override
  String get galleryViewerNotFound => 'This photo is no longer available.';

  @override
  String get galleryViewerInfo => 'Photo info';

  @override
  String get galleryViewerMemory => 'Memory';

  @override
  String get galleryViewerExternalMapsMessage =>
      'This opens the saved coordinates in another maps app outside Travel Archive.';

  @override
  String get galleryViewerShowOnMap => 'Show on map';

  @override
  String get galleryViewerMapAction => 'Open in maps';

  @override
  String get galleryViewerMapFailed => 'Could not open maps.';

  @override
  String get externalMapsDialogTitle => 'Open external maps app?';

  @override
  String get offlineMapNotice =>
      'You\'re viewing a downloaded map. Online map updates aren\'t shown.';

  @override
  String get travelBookPreviewTitle => 'Travel book';

  @override
  String get travelBookEmptyTitle => 'No book pages yet';

  @override
  String get travelBookEmptySubtitle =>
      'Add at least one memory to turn this trip into a book.';

  @override
  String get travelBookSummaryTitle => 'Trip Summary';

  @override
  String get travelBookMemories => 'Memories';

  @override
  String get travelBookPhotos => 'Photos';

  @override
  String get travelBookPlaces => 'Places';

  @override
  String get travelBookCountries => 'Countries';

  @override
  String get travelBookSavePdf => 'Save PDF';

  @override
  String get travelBookSharePdf => 'Share PDF';

  @override
  String get travelBookSavingPdf => 'Preparing PDF…';

  @override
  String get travelBookPdfSaved => 'PDF saved.';

  @override
  String get travelBookPdfFailed => 'Couldn\'t export the PDF.';

  @override
  String get travelBookLoading => 'Building your book…';

  @override
  String get travelBookBackCover => 'Made with Travel Archive';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return 'Page $current of $total';
  }

  @override
  String get travelBookCreateTitle => 'Create travel book';

  @override
  String get travelBookCreateFailed => 'Couldn\'t create the travel book.';

  @override
  String get travelBookJourneyMapTitle => 'Journey Map';

  @override
  String get travelBookUnavailableTitle => 'Travel book unavailable';

  @override
  String get travelBookUnavailableSubtitle =>
      'This trip could not be loaded for book generation.';

  @override
  String get travelBookNoTripMemoriesTitle => 'No trip memories yet';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      'Add at least one memory to this trip before creating a travel book.';

  @override
  String get travelBookBackToTrip => 'Back to trip';

  @override
  String get travelBookWizardChooseMemoriesTitle => 'Choose memories';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      'Use every memory or choose which ones belong in this book.';

  @override
  String get travelBookWizardChooseThemeTitle => 'Choose Theme';

  @override
  String get travelBookWizardChooseThemeSubtitle =>
      'Pick the visual direction for the generated book.';

  @override
  String get travelBookWizardPickCoverTitle => 'Choose cover';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      'Choose a cover photo or let Travel Archive choose one.';

  @override
  String get travelBookWizardAddSubtitleTitle => 'Add Subtitle';

  @override
  String get travelBookWizardAddSubtitleSubtitle =>
      'Add a short optional subtitle for the cover page.';

  @override
  String get travelBookWizardMapPagesTitle => 'Map Pages';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      'Decide whether the book should insert smart journey map pages.';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return '$memories memories selected • $photos photos available';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle => 'Use all trip memories';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      'Turn this off to curate specific memories for the book.';

  @override
  String get travelBookWizardAllIncludedTitle =>
      'Everything in the trip is included';

  @override
  String get travelBookWizardAllIncludedSubtitle =>
      'You can change the selection before creating the book.';

  @override
  String get travelBookWizardNoPhotosTitle => 'No photos in this selection';

  @override
  String get travelBookWizardNoPhotosSubtitle =>
      'You can create the book now and choose a cover later.';

  @override
  String get travelBookWizardCoverSubtitleLabel => 'Cover subtitle';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      'Optional. Use this for a short mood, season, or context line.';

  @override
  String get travelBookWizardCoverSubtitleHint =>
      'Example: A quiet week by the water';

  @override
  String get travelBookWizardNoSubtitle => 'No subtitle';

  @override
  String get travelBookWizardInsertMapPagesTitle => 'Insert smart map pages';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      'Add route maps when the trip covers enough distance.';

  @override
  String get travelBookWizardGenerationSummaryTitle => 'Generation summary';

  @override
  String get travelBookWizardCoverAutoNoPhoto => 'Auto (no photo selected)';

  @override
  String get travelBookWizardCoverAuto => 'Auto';

  @override
  String get travelBookWizardCoverCustomPhoto => 'Custom photo';

  @override
  String get travelBookWizardMapsEnabled => 'Enabled';

  @override
  String get travelBookWizardMapsDisabled => 'Disabled';

  @override
  String get travelBookDatesUnavailable => 'Dates unavailable';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return 'Step $current of $total';
  }

  @override
  String get travelBookWizardBack => 'Back';

  @override
  String get travelBookWizardNext => 'Next';

  @override
  String get travelBookWizardCreateBook => 'Create book';

  @override
  String get travelBookThemeMinimalName => 'Minimal';

  @override
  String get travelBookThemeMinimalDescription =>
      'Clean, modern, and restrained. Best for crisp photo-led books.';

  @override
  String get travelBookThemeVintageName => 'Vintage';

  @override
  String get travelBookThemeVintageDescription =>
      'Warmer and more archival, with softer framing and a paper feel.';

  @override
  String get travelBookThemeModernMagazineName => 'Modern Magazine';

  @override
  String get travelBookThemeModernMagazineDescription =>
      'Sharper, editorial, and higher contrast for bolder layouts.';

  @override
  String get travelBookAutomaticCoverTitle => 'Automatic cover';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      'Use the trip cover or let Travel Archive choose a photo.';

  @override
  String get travelBookSelectedMemoryPhoto => 'Selected memory photo';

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
      other: '$count memories selected',
      one: '1 memory selected',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => 'Edit travel book';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Travel book regenerated with $count warnings.',
      one: 'Travel book regenerated with 1 warning.',
      zero: 'Travel book regenerated.',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed =>
      'Couldn\'t regenerate the travel book.';

  @override
  String get travelBookReorderFailed => 'Couldn\'t reorder pages.';

  @override
  String get travelBookManualMemoryPageAdded => 'Manual memory page added.';

  @override
  String get travelBookManualMapPageAdded => 'Manual map page added.';

  @override
  String get travelBookManualQuotePageAdded => 'Text page added.';

  @override
  String get travelBookAddPageFailed => 'Couldn\'t add the page.';

  @override
  String get travelBookAddQuotePageDialogTitle => 'Add text page';

  @override
  String get travelBookAddQuotePageDialogHint => 'Write your text';

  @override
  String get travelBookAddQuotePlaceholder => 'Write your text.';

  @override
  String get travelBookProjectNotFoundTitle => 'Travel Book not found';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      'This project may have been removed or never finished generating.';

  @override
  String get travelBookBackToTrips => 'Back to trips';

  @override
  String get travelBookPagesTitle => 'Pages';

  @override
  String get travelBookSavingOrder => 'Saving order…';

  @override
  String get travelBookNoPagesGenerated => 'No pages yet.';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count pages',
      one: '1 page',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => 'Maps on';

  @override
  String get travelBookMapsOff => 'Maps off';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories memories selected',
      one: '1 memory selected',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos photos ready',
      one: '1 photo ready',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories =>
      'Loading selected memories and photos…';

  @override
  String get travelBookSourceMemoriesLoadFailed =>
      'Couldn\'t load the selected memories.';

  @override
  String get travelBookRegenerateAll => 'Regenerate all';

  @override
  String get travelBookAddPageTitle => 'Add page';

  @override
  String get travelBookAddPageButton => 'Add';

  @override
  String get travelBookExportPdf => 'Export PDF';

  @override
  String get travelBookInspect => 'Inspect';

  @override
  String get travelBookManualTag => 'Custom';

  @override
  String get travelBookAddMemoryPageTitle => 'Memory page';

  @override
  String get travelBookAddMemoryPageSubtitle =>
      'Create a page from one of the selected memories.';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle =>
      'The selected memories don\'t have photos for a memory page.';

  @override
  String get travelBookAddMapPageTitle => 'Map page';

  @override
  String get travelBookAddMapPageSubtitle =>
      'Add a route overview based on the selected memories.';

  @override
  String get travelBookAddMapPageDisabledSubtitle =>
      'No coordinate data is available for a map page.';

  @override
  String get travelBookAddQuotePageTitle => 'Text page';

  @override
  String get travelBookAddQuotePageSubtitle =>
      'Add free-form text between memory chapters.';

  @override
  String get travelBookChooseMemory => 'Choose memory';

  @override
  String get travelBookChoosePhoto => 'Choose photo';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return 'Photo slot $slot';
  }

  @override
  String get travelBookTapChoosePhoto => 'Tap to choose a photo';

  @override
  String get travelBookUserSelectedPhoto => 'User-selected photo';

  @override
  String get travelBookGeneratedPhoto => 'Generated photo';

  @override
  String get travelBookReset => 'Reset';

  @override
  String get travelBookPageInspectorTitle => 'Page details';

  @override
  String get travelBookTemplateSectionTitle => 'Template';

  @override
  String get travelBookPhotosSectionTitle => 'Photos';

  @override
  String get travelBookTextSectionTitle => 'Text';

  @override
  String get travelBookRemovePage => 'Remove page';

  @override
  String get travelBookSaveChangesFailed => 'Couldn\'t save page changes.';

  @override
  String travelBookEditFieldTitle(Object field) {
    return 'Edit $field';
  }

  @override
  String get travelBookRemovePageTitle => 'Remove page?';

  @override
  String get travelBookRemovePageSubtitle =>
      'This page will be removed from the book. You can add a new one later.';

  @override
  String get travelBookTemplateCoverHero => 'Cover Hero';

  @override
  String get travelBookTemplateSummary => 'Summary';

  @override
  String get travelBookTemplateFullBleed => 'Full Bleed';

  @override
  String get travelBookTemplateHeroCaption => 'Hero Caption';

  @override
  String get travelBookTemplateDuo => 'Duo';

  @override
  String get travelBookTemplateQuad => 'Quad';

  @override
  String get travelBookTemplateMap => 'Map';

  @override
  String get travelBookTemplateQuote => 'Text';

  @override
  String get travelBookTemplateBack => 'Back';

  @override
  String get travelBookFieldTitle => 'Title';

  @override
  String get travelBookFieldSubtitle => 'Subtitle';

  @override
  String get travelBookFieldDate => 'Date';

  @override
  String get travelBookFieldNote => 'Note';

  @override
  String get travelBookFieldQuote => 'Text';

  @override
  String get travelBookFieldLocation => 'Location';

  @override
  String get travelBookFieldBranding => 'Branding';

  @override
  String get travelBookStatusDraft => 'Draft';

  @override
  String get travelBookStatusGenerating => 'Generating';

  @override
  String get travelBookStatusReady => 'Ready';

  @override
  String get travelBookStatusExporting => 'Exporting';

  @override
  String get travelBookStatusFailed => 'Failed';

  @override
  String get travelBookPageKindCover => 'Cover';

  @override
  String get travelBookPageKindSummary => 'Summary';

  @override
  String get travelBookPageKindMemory => 'Memory';

  @override
  String get travelBookPageKindMap => 'Map';

  @override
  String get travelBookPageKindQuote => 'Text';

  @override
  String get travelBookPageKindBack => 'Back';

  @override
  String get travelBookExportSaveSubtitle =>
      'Save the generated book as a local PDF file.';

  @override
  String get travelBookExportShareSubtitle =>
      'Create a temporary PDF and open the system share sheet.';

  @override
  String get permissionLocationTitle => 'Location access';

  @override
  String get permissionLocationWhy => 'Why we need your location:';

  @override
  String get permissionLocationNearby => 'Show places near you';

  @override
  String get permissionLocationAccurateMemories =>
      'Save memories with accurate locations';

  @override
  String get permissionLocationFasterMemories =>
      'Help you create memories faster';

  @override
  String get permissionLocationPrivacy =>
      'Your location is used on this device to show nearby places.';

  @override
  String get permissionNotNow => 'Not now';

  @override
  String get permissionPhotoTitle => 'Photo access';

  @override
  String get permissionPhotoWhy => 'Why we need photo access:';

  @override
  String get permissionPhotoImportPast => 'Import travel photos you choose';

  @override
  String get permissionPhotoAddToMemories => 'Add photos to your memories';

  @override
  String get permissionPhotoBackupRestore =>
      'Include photos when you back up or restore';

  @override
  String get permissionPhotoPrivacy =>
      'Photos stay on this device unless you choose to back them up or share them.';

  @override
  String get countrySurfaceRegions => 'Regions';

  @override
  String get countrySurfaceDestinations => 'Destinations';

  @override
  String get travelMapGettingLocation => 'Getting your location...';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      'You\'re outside this destination area. Touch and hold the map to add a location.';

  @override
  String travelMapNewPlacesFound(int count) {
    return 'New places found: $count';
  }

  @override
  String get travelMapPoiAlreadySaved => 'Already saved';

  @override
  String get commonUndo => 'Undo';

  @override
  String get commonRedo => 'Redo';

  @override
  String get commonClose => 'Close';

  @override
  String get a11yPreviousPhoto => 'Previous photo';

  @override
  String get a11yNextPhoto => 'Next photo';

  @override
  String get a11yZoomIn => 'Zoom in';

  @override
  String get a11yZoomOut => 'Zoom out';

  @override
  String get a11yResetZoom => 'Reset zoom';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current of $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return '$percent% zoom';
  }

  @override
  String get a11yBrowseCountries => 'Browse countries';

  @override
  String get a11yBrowseList => 'Browse list';

  @override
  String get a11yShowOnMap => 'Show on map';

  @override
  String get a11yOpenCountry => 'Open country';

  @override
  String get a11yMapView => 'Map view';

  @override
  String get a11yMapViewHint => 'Browse places as a list.';

  @override
  String get a11yExpandList => 'Expand list';

  @override
  String get a11yCollapseList => 'Collapse list';

  @override
  String get a11yMoveUp => 'Move up';

  @override
  String get a11yMoveDown => 'Move down';

  @override
  String get a11ySelected => 'Selected';

  @override
  String get a11yCountryListTitle => 'Countries';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count countries',
      one: '1 country',
      zero: 'No countries',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => 'Explore your world';

  @override
  String get atlasTopSubtitle => 'Your memories come alive on the map.';

  @override
  String get atlasSearchTooltip => 'Search';

  @override
  String get atlasTuneTooltip => 'Change view';

  @override
  String get atlasModeDay => 'Day mode';

  @override
  String get atlasModeNight => 'Night mode';

  @override
  String get atlasCountryCta => 'Explore';

  @override
  String get geographicInfoCta => 'View guide';

  @override
  String get geographicInfoCountryTitle => 'Country guide';

  @override
  String get geographicInfoGuideTitle => 'Guide';

  @override
  String get geographicInfoDestinationTitle => 'Guide';

  @override
  String get geographicInfoCountryLabel => 'Country';

  @override
  String get geographicInfoDestinationLabel => 'Destination';

  @override
  String geographicInfoNamedGuide(String name) {
    return '$name Guide';
  }

  @override
  String get geographicInfoVisitedPlaces => 'Visited places';

  @override
  String get geographicInfoVisitedDestinations => 'Visited destinations';

  @override
  String get geographicInfoExploreMap => 'Explore on map';

  @override
  String get atlasCountryLoading => 'Loading your archive...';

  @override
  String get atlasCountryCopyWithMemories =>
      'A destination filled with your memories.';

  @override
  String get atlasCountryCopyPlanned => 'A destination in your plans.';

  @override
  String get atlasCountryCopyWishlist =>
      'One of the places you want to see one day.';

  @override
  String get atlasCountryCopyEmpty =>
      'Your memories from this country will appear here.';

  @override
  String get atlasCountryMetricMemories => 'Memories';

  @override
  String get atlasCountryMetricDestinations => 'Destinations';

  @override
  String get atlasCountryMetricPlaces => 'Places';

  @override
  String get memoryDeleteWarning =>
      'This memory will stay in Trash for 30 days. You can restore it during that time.';

  @override
  String get memoryMoveToTrashTitle => 'Move this memory to Trash?';

  @override
  String get memoryMovedToTrash => 'Memory moved to Trash.';

  @override
  String get memoryRestoreFailed => 'The memory couldn\'t be restored.';

  @override
  String get memoryPhotoRemoved => 'Photo removed from this Memory.';

  @override
  String get memoryPhotoRestoreFailed => 'The photo could not be restored.';

  @override
  String get memoryDestinationLinkRemoved =>
      'Place link removed. The destination is retained.';

  @override
  String get memoryPlaceLinkRestoreFailed =>
      'The place link could not be restored.';

  @override
  String get memoryRemovedFromTrip => 'Memory removed from Trip.';

  @override
  String get memoryTripLinkRestoreFailed =>
      'The Trip link could not be restored.';

  @override
  String get memoryTripRequired =>
      'Create another Trip before moving this Memory.';

  @override
  String get memoryMoveToTripTitle => 'Move Memory to Trip';

  @override
  String get memoryMoveToTripSubtitle =>
      'The previous Trip relationship can be undone.';

  @override
  String get memoryTripMoved => 'Memory moved to Trip.';

  @override
  String get memoryTripAssignmentRestoreFailed =>
      'The Trip assignment could not be restored.';

  @override
  String get memoryDeleteFailed => 'The memory couldn\'t be moved to Trash.';

  @override
  String get memoryPhotoRemoveFailed => 'The photo could not be removed.';

  @override
  String get memoryPlaceLinkRemoveFailed =>
      'The place link could not be removed.';

  @override
  String get memoryTripLinkRemoveFailed =>
      'The Trip link could not be removed.';

  @override
  String get memoryMoveToTripFailed => 'The Memory could not be moved.';

  @override
  String get memoryRemoveFromTrip => 'Remove from Trip';

  @override
  String get memoryMoveToAnotherTrip => 'Move to another Trip';

  @override
  String get travelBookPageRemoved => 'Page removed.';

  @override
  String get travelBookMovedToTrash => 'Travel book moved to Trash.';

  @override
  String get travelBookRestoreFailed =>
      'The Travel Book could not be restored.';

  @override
  String get travelBookPreparingPdf => 'Preparing PDF…';

  @override
  String exportPdfProgress(Object percent) {
    return 'Exporting PDF… $percent%';
  }

  @override
  String get travelBookDeleteTitle => 'Move travel book to Trash?';

  @override
  String get travelBookDeleteWarning =>
      'The travel book, its pages, and linked media can be restored for 30 days. The source trip and memories remain unchanged.';

  @override
  String get travelBookDeleteFailed =>
      'The travel book couldn\'t be moved to Trash.';

  @override
  String get backupMemories => 'Memories';

  @override
  String backupMemoryCount(int count) {
    return '$count memories';
  }

  @override
  String backupTravelBookCount(int count) {
    return '$count Travel Books';
  }

  @override
  String get backupInProgress => 'Backing up…';

  @override
  String get backupPasswordTitle => 'Encrypted backup';

  @override
  String get backupPasswordWarning =>
      'A backup whose password is forgotten cannot be restored.';

  @override
  String get backupPasswordRestoreInstruction =>
      'Enter the password to restore this backup.';

  @override
  String get backupErrorPassword => 'This password does not match the backup.';

  @override
  String get backupErrorUnsupported => 'This backup version is not supported.';

  @override
  String get backupErrorMissing =>
      'The selected backup file could not be found.';

  @override
  String get backupErrorStorage =>
      'There is not enough free storage to complete this action.';

  @override
  String get backupErrorCorrupted => 'This backup is damaged or incomplete.';

  @override
  String get backupErrorGeneric =>
      'This backup could not be opened safely. Try another copy.';

  @override
  String get backupErrorCreateGeneric =>
      'The backup couldn\'t be created. Try again.';

  @override
  String get backupErrorBusy =>
      'Another data operation is in progress. Try again shortly.';

  @override
  String get backupErrorFileAccess =>
      'The backup file couldn\'t be read or written. Check file access and available storage.';

  @override
  String get backupPasswordLabel => 'Password';

  @override
  String get backupConfirmPasswordLabel => 'Confirm password';

  @override
  String get backupPasswordMismatch => 'Passwords do not match.';

  @override
  String get backupContinue => 'Continue';

  @override
  String get a11yRevealEntry => 'Show password';

  @override
  String get a11yConcealEntry => 'Hide password';

  @override
  String get backupProgressPreparing => 'Preparing backup…';

  @override
  String get backupProgressAddingDatabase => 'Adding database…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return 'Adding photos $current of $total…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return 'Adding thumbnails $current of $total…';
  }

  @override
  String get backupProgressAddingMetadata => 'Adding metadata…';

  @override
  String get backupProgressCreatingArchive => 'Creating backup archive…';

  @override
  String get backupProgressComplete => 'Backup complete.';

  @override
  String get backupProgressDerivingKey => 'Creating encryption key…';

  @override
  String get backupProgressEncrypting => 'Encrypting backup…';

  @override
  String get backupProgressEncrypted => 'Encrypted backup complete.';

  @override
  String get backupProgressReading => 'Reading backup…';

  @override
  String get backupProgressRestoringDatabase => 'Restoring database…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return 'Restoring photos $current of $total…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return 'Restoring thumbnails $current of $total…';
  }

  @override
  String get backupProgressFinalizing => 'Finalizing restore…';

  @override
  String get backupProgressRestoreComplete => 'Restore complete.';

  @override
  String get backupProgressDecrypting => 'Decrypting backup…';

  @override
  String get backupProgressVerified => 'Encrypted backup verified.';

  @override
  String get travelMapSearchNewPlaces => 'Search for new places';

  @override
  String get travelMapSwitchTo2d => 'Switch to 2D view';

  @override
  String get travelMapSwitchTo3d => 'Switch to 3D view';

  @override
  String get travelMapResetNorth => 'Reset to north';

  @override
  String get travelMapFocusMyLocation => 'Go to my location';

  @override
  String get travelMapPlacePinHint => 'Move the map to place the pin.';

  @override
  String get travelMapChoosePlaceTitle => 'Is this the place?';

  @override
  String get travelMapChoosePlaceBody =>
      'Choose one of the places shown on the map or add your own pin.';

  @override
  String get commonSaved => 'Saved';

  @override
  String get travelMapAtlasDetail => 'Atlas details';

  @override
  String get backupCreateEncrypted => 'Create password-protected backup';

  @override
  String get memoryRemovePhoto => 'Remove photo from Memory';

  @override
  String get tripCoverChanged => 'Trip cover changed.';

  @override
  String get tripCoverChangeFailed => 'The trip cover couldn\'t be changed.';

  @override
  String get tripCoverRemoved => 'Trip cover removed.';

  @override
  String get tripCoverRemoveFailed => 'The Trip cover could not be removed.';

  @override
  String get tripMovedToTrash =>
      'Trip moved to Trash. Memories stay in your archive.';

  @override
  String get tripRestoreFailed => 'The trip couldn\'t be restored.';

  @override
  String get tripDeleteFailed => 'The trip couldn\'t be moved to Trash.';

  @override
  String get tripRemoveCover => 'Remove Trip cover';

  @override
  String poiTrashWarning(Object name) {
    return '$name will stay in Trash for 30 days. Memories keep their destination connection, and no photos are deleted.';
  }

  @override
  String get poiMovedToTrash => 'Place moved to Trash.';

  @override
  String get poiRestoreFailed => 'The place couldn\'t be restored.';

  @override
  String get poiDeleteFailed => 'The place couldn\'t be moved to Trash.';

  @override
  String get poiVisitsTitle => 'Visits';

  @override
  String get poiVisitsSubtitle => 'Correct a date or remove a manual visit.';

  @override
  String get poiVisitFromMemory => 'From Memory';

  @override
  String get poiVisitManual => 'Manual visit';

  @override
  String get poiEditVisitDate => 'Edit visit date';

  @override
  String get poiRemoveVisit => 'Remove visit';

  @override
  String get poiVisitUpdated => 'Visit updated.';

  @override
  String get poiVisitUpdateFailed => 'The visit could not be updated.';

  @override
  String get poiPhotoUnavailable => 'Photo unavailable';

  @override
  String get memoryRemoveSpecificPlace => 'Remove place';

  @override
  String get restoreRecoveryBlockedMessage =>
      'Recovery needs attention. Your data is safe. Try recovery again before opening the app.';

  @override
  String get appearanceTitle => 'Appearance';

  @override
  String get appearanceSubtitle => 'Choose how Travel Archive looks.';

  @override
  String get themeSystemDefault => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get offlineDestinationDownload => 'Download for offline use';

  @override
  String get offlineDestinationZoom => 'Up to zoom 13';

  @override
  String offlineDestinationTiles(int count) {
    return '$count map tiles';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return 'About $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      'Previously cached map data will be reused. Actual network usage may be lower than the total map size.';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return 'Offline map download for $destination';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return 'Download $destination for offline use';
  }

  @override
  String get offlineMapFixedZoom => 'Includes destination and nearby detail';

  @override
  String offlineMapTileCount(int count) {
    return '$count map tiles';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return 'About $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown => 'Available storage could not be read';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return 'Available storage: $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      'This destination area is large. Confirm before downloading.';

  @override
  String get offlineMapCacheReuse =>
      'Previously cached map data will be reused. Actual network usage may be lower than the total map size.';

  @override
  String offlineMapNetworkState(String network) {
    return 'Network: $network';
  }

  @override
  String get offlineMapAllowMobileData => 'Allow mobile data for this download';

  @override
  String get offlineMapWifiDefault => 'Wi-Fi only is on by default.';

  @override
  String get offlineMapNetworkWifi => 'Wi-Fi';

  @override
  String get offlineMapNetworkMobile => 'Mobile data';

  @override
  String get offlineMapNetworkOffline => 'No connection';

  @override
  String get offlineMapNetworkUnknown => 'Network status unavailable';

  @override
  String offlineMapProgress(int completed, int required) {
    return 'Downloaded $completed of $required';
  }

  @override
  String get offlineMapCancel => 'Cancel download';

  @override
  String get offlineMapDownloadAction => 'Download for offline use';

  @override
  String get offlineMapErrorInvalidBounds =>
      'This destination isn\'t available for offline use.';

  @override
  String get offlineMapErrorRegionTooLarge =>
      'This destination can\'t be fully saved for offline use.';

  @override
  String get offlineMapErrorTileLimit =>
      'This download exceeds the offline tile safety limit.';

  @override
  String get offlineMapErrorStorage =>
      'There is not enough available storage for this download.';

  @override
  String get offlineMapErrorWifi =>
      'Connect to Wi-Fi or allow mobile data to download this map.';

  @override
  String get offlineMapErrorNetwork =>
      'A network connection is needed to download this map.';

  @override
  String get offlineMapErrorProviderDisabled =>
      'Map downloads are temporarily unavailable. Try again later.';

  @override
  String get offlineMapErrorProviderUnavailable =>
      'The map download service is unavailable. Try again later.';

  @override
  String get offlineMapErrorRepair => 'Repair this map before using it.';

  @override
  String get offlineMapErrorPartial =>
      'Only one map theme is ready. Repair the download to finish the other theme.';

  @override
  String get offlineMapErrorDelete =>
      'The downloaded map couldn\'t be deleted. Try again.';

  @override
  String get offlineMapErrorDownload =>
      'The map couldn\'t be downloaded. Try again.';

  @override
  String get offlineMapSettingsTitle => 'Offline Maps';

  @override
  String get offlineMapSettingsEmpty => 'No destinations downloaded yet.';

  @override
  String get offlineMapPause => 'Pause';

  @override
  String get offlineMapResume => 'Resume';

  @override
  String get offlineMapRepair => 'Repair';

  @override
  String get offlineMapStateDownloaded => 'Downloaded';

  @override
  String get offlineMapStateDownloading => 'Downloading';

  @override
  String get offlineMapStatePaused => 'Paused';

  @override
  String get offlineMapStateNeedsRepair => 'Needs repair';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return 'Light: $light · Dark: $dark';
  }

  @override
  String get offlineMapThemeReady => 'ready';

  @override
  String get offlineMapThemeMissing => 'needs repair';

  @override
  String offlineMapLastValidated(String date) {
    return 'Last checked: $date';
  }

  @override
  String get offlineMapOutsideCoverage =>
      'You are outside the downloaded map area.';

  @override
  String get offlineMapReturnToCoverage => 'Return to downloaded area';

  @override
  String get offlineMapChooseDestinationAction =>
      'Choose a destination to download';

  @override
  String get offlineMapChooseDestinationTitle => 'Choose a destination';

  @override
  String get offlineMapChooseDestinationSubtitle =>
      'Choose a country or search for a destination.';

  @override
  String get offlineMapSearchDestinationHint =>
      'Search destinations or countries';

  @override
  String get offlineMapNoDestinationsFound => 'No destinations found.';

  @override
  String get onThisDayRemindersTitle => 'On This Day reminders';

  @override
  String get onThisDayRemindersOff => 'Reminders are off.';

  @override
  String get onThisDayRemindersActive =>
      'Reminders are scheduled on this device.';

  @override
  String get notificationModeOff => 'Off';

  @override
  String get notificationModeHighlights => 'Highlights';

  @override
  String get notificationModeEveryMatchingDay => 'Every matching day';

  @override
  String get notificationShowDetails =>
      'Show an On This Day label in notifications';

  @override
  String get notificationPrivacyDescription =>
      'Memory, place, note, photo and location details are never shown on the lock screen.';

  @override
  String get notificationReminderTime => 'Reminder time';

  @override
  String get notificationPermissionDenied =>
      'Turn on notifications in Settings to use reminders.';

  @override
  String get notificationChannelName => 'Travel Archive reminders';

  @override
  String get notificationChannelDescription =>
      'Private memory reminders on this device';

  @override
  String get offlineMapThemeChoiceTitle => 'Map theme to download';

  @override
  String get offlineMapThemeChoiceLight => 'Light';

  @override
  String get offlineMapThemeChoiceDark => 'Dark';

  @override
  String get offlineMapThemeChoiceBoth => 'Light and dark';

  @override
  String get offlineMapThemeNotSelected => 'not selected';

  @override
  String get offlineMapDownloadsTitle => 'Downloaded maps';

  @override
  String get offlineMapDownloadsSubtitle =>
      'Destination maps saved on this device';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinations downloaded',
      one: '1 destination downloaded',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => 'Trash';

  @override
  String get trashEmptyBody =>
      'Deleted content stays here for 30 days before it is permanently deleted.';

  @override
  String get trashRestore => 'Restore';

  @override
  String get trashDeletePermanently => 'Delete permanently';

  @override
  String get trashEmpty => 'Empty Trash';

  @override
  String get trashPermanentDeleteMessage => 'This action cannot be undone.';

  @override
  String get trashRestored => 'Content restored.';

  @override
  String get trashDeleted => 'Trash emptied.';

  @override
  String get trashItemDeleted => 'Content permanently deleted.';

  @override
  String get trashDeleteBlocked =>
      'Nothing was deleted because this content could not be safely verified.';

  @override
  String get trashDeleteRecovery =>
      'Content could not be permanently deleted yet.';

  @override
  String get trashEmptyPartial => 'Some content was permanently deleted.';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selected',
      one: '1 selected',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => 'Deselect all';

  @override
  String get trashSelectAll => 'Select all';

  @override
  String get trashSelect => 'Select';

  @override
  String get trashMoreOptions => 'More options';

  @override
  String trashRestorePartial(int restored, int failed) {
    return 'Restored: $restored · Not restored: $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items restored',
      one: '1 item restored',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count items permanently?',
      one: 'Delete 1 item permanently?',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage =>
      'These items will be removed from this device and cannot be recovered.';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Permanently delete $count items from Trash?',
      one: 'Permanently delete 1 item from Trash?',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      'Everything in Trash will be permanently removed from this device. This cannot be undone.';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items permanently deleted',
      one: '1 item permanently deleted',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '$deleted items deleted',
      one: '1 item deleted',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining still in Trash',
      one: '1 still in Trash',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count items in Trash',
      one: '1 item in Trash',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary =>
      'Items are permanently deleted after 30 days. You can restore them until then.';

  @override
  String get trashEmptyTitle => 'Trash is empty';

  @override
  String get trashRecoveryRequired => 'Recovery required';

  @override
  String get trashPendingPermanentDeletion => 'Pending permanent deletion';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days remaining',
      one: '1 day remaining',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => 'Memory';

  @override
  String get trashKindPhoto => 'Photo';

  @override
  String get trashKindTrip => 'Trip';

  @override
  String get trashKindPlace => 'Place';

  @override
  String get trashKindTravelBook => 'Travel Book';

  @override
  String get trashKindTravelBookPage => 'Travel Book page';

  @override
  String get trashKindUnknown => 'Unknown item';

  @override
  String get trashUntitledMemory => 'Untitled memory';

  @override
  String get trashUntitledPhoto => 'Untitled photo';

  @override
  String get trashUntitledTrip => 'Untitled trip';

  @override
  String get trashUntitledPlace => 'Untitled place';

  @override
  String get trashUntitledTravelBook => 'Untitled Travel Book';

  @override
  String get trashUntitledTravelBookPage => 'Untitled Travel Book page';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return 'Delete $destination map?';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      'The current download will stop and its offline map data will be removed from this device.';

  @override
  String get offlineMapDeleteMessage =>
      'The offline map data for this destination will be removed from this device. You can download it again later.';

  @override
  String get offlineMapDeleteAction => 'Delete map';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get offlineMapStoredOnDevice =>
      'The selected destination area is saved only on this device for use without a connection.';

  @override
  String get travelBookFieldStats => 'Journey facts';

  @override
  String get travelBookFieldChapterTitle => 'Place title';

  @override
  String get travelBookFieldChapterDate => 'Place date';

  @override
  String get travelBookFieldChapterStats => 'Place facts';

  @override
  String get travelBookFieldChapterSummary => 'Place story';

  @override
  String get travelBookFieldAttribution => 'Credit';

  @override
  String get travelBookFieldBrandName => 'App name';

  @override
  String get travelBookFieldBookType => 'Book label';

  @override
  String get travelBookStudioSource => 'Story';

  @override
  String get travelBookStudioPage => 'Page';

  @override
  String get travelBookStudioBook => 'Book';

  @override
  String get travelBookStudioPreview => 'Preview';

  @override
  String get travelBookStudioStoryboard => 'All pages';

  @override
  String get travelBookStudioDuplicatePage => 'Duplicate page';

  @override
  String get travelBookStudioDraftChanged =>
      'Changes saved · preview needs an update';

  @override
  String get travelBookStudioPreviewReady => 'Changes saved · preview is ready';

  @override
  String get travelBookStudioEditPage => 'Edit page';

  @override
  String get travelBookStudioPageActions => 'Page actions';

  @override
  String get travelBookStudioNoMemories => 'No source memories are available.';

  @override
  String get travelBookStudioIncluded => 'Included';

  @override
  String get travelBookStudioExcluded => 'Excluded';

  @override
  String get travelBookStudioBookStyle => 'Page character';

  @override
  String get travelBookStudioBookStyleDescription =>
      'Changes typography, spacing and photo treatment across the whole book.';

  @override
  String get travelBookStudioColorMoodDescription =>
      'Changes the accent and cover palette without rearranging your pages.';

  @override
  String get travelBookStudioArrangeMemoryPages =>
      'Choose photos and arrange their pages';

  @override
  String get travelBookStudioPhotoSelectionHint =>
      'Tap a photo to include it in or remove it from the book.';

  @override
  String get travelBookStudioPageDistribution => 'Page distribution';

  @override
  String get travelBookStudioPageDistributionHint =>
      'Choose a split, then tap a photo to move or reorder it precisely.';

  @override
  String get travelBookStudioApplyPagePlan => 'Apply and update pages';

  @override
  String get travelBookStudioMovePhotoHere => 'Move here';

  @override
  String get travelBookStudioSelectedPhotoActions => 'Selected photo';

  @override
  String get travelBookStudioEarlier => 'Earlier';

  @override
  String get travelBookStudioLater => 'Later';

  @override
  String get travelBookStudioPreviousPage => 'Previous page';

  @override
  String get travelBookStudioNextPage => 'Next page';

  @override
  String get travelBookStudioMoveToNewPage => 'Move to a new page';

  @override
  String get travelBookStudioArrangePhotos => 'Arrange photos';

  @override
  String get travelBookStudioBookDetails => 'Book details';

  @override
  String get travelBookStudioBookDetailsDescription =>
      'Author, cover color, story text and final page';

  @override
  String get travelBookStudioPageStructure => 'Book structure';

  @override
  String get travelBookStudioDuplicateFailed => 'Couldn\'t duplicate the page.';

  @override
  String get travelBookStudioExportCancelled => 'PDF export cancelled';

  @override
  String get travelBookEditorSaved => 'Saved';

  @override
  String get travelBookEditorUpdating => 'Updating book…';

  @override
  String get travelBookEditorUpdateFailed => 'Couldn\'t update the preview';

  @override
  String get travelBookEditorLayout => 'Layout';

  @override
  String get travelBookEditorContent => 'Content';

  @override
  String get travelBookEditorAppearance => 'Appearance';

  @override
  String get travelBookEditorPages => 'Pages';

  @override
  String get travelBookEditorExport => 'Export';

  @override
  String get travelBookEditorCompatibleLayouts => 'Layouts for this page';

  @override
  String get travelBookEditorNoAlternateLayouts =>
      'This is the best layout for these photos.';

  @override
  String get travelBookEditorRecommended => 'Recommended';

  @override
  String get travelBookEditorApplyLayout => 'Use layout';

  @override
  String get travelBookEditorPageStyle => 'Page style';

  @override
  String get travelBookEditorAccentColor => 'Accent color';

  @override
  String get travelBookEditorBackground => 'Background';

  @override
  String get travelBookEditorCoverPhoto => 'Cover photo';

  @override
  String get travelBookEditorBookOrganizerHint =>
      'Move memory chapters together. Move other pages individually.';

  @override
  String get travelBookEditorMemoryChapters => 'Memory chapters';

  @override
  String get travelBookEditorManualPages => 'Added pages';

  @override
  String get travelBookEditorFixedPage => 'Fixed book section';

  @override
  String get travelBookEditorAddedPage => 'Added book section';

  @override
  String get travelBookEditorSelectPhoto => 'Select a photo';

  @override
  String get travelBookEditorEditEnding => 'Edit ending';

  @override
  String get travelBookEditorRemoveEnding => 'Remove ending page';

  @override
  String get travelBookEditorAddEnding => 'Add ending page';

  @override
  String get travelBookEditorEndingPageDescription =>
      'A final reflection you can edit anytime.';

  @override
  String get travelBookEditorMapPagesTitle => 'Journey maps';

  @override
  String get travelBookEditorMapPagesSubtitle =>
      'Add overview maps when location data is available.';

  @override
  String get travelBookEditorPhotoHero => 'Use as featured photo';

  @override
  String get travelBookEditorPhotoExclude => 'Remove from book';

  @override
  String get travelBookEditorKeepOneMemory =>
      'A travel book must keep at least one memory';

  @override
  String get travelBookEditorMemoryRemoved => 'Memory removed from the book';

  @override
  String get travelBookEditorRemoveMemoryTitle => 'Remove this memory?';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      'Its pages leave this book. The memory and photos stay in your archive.';

  @override
  String get travelBookEditorPageTools => 'Page tools';

  @override
  String get travelBookEditTitle => 'Title';

  @override
  String get travelBookEditDate => 'Date';

  @override
  String get travelBookEditLocation => 'Location';

  @override
  String get travelBookEditStory => 'Story';

  @override
  String get travelBookEditCover => 'Edit cover';

  @override
  String get travelBookCoverSubtitle => 'Subtitle';

  @override
  String get travelBookCoverYear => 'Year';

  @override
  String get travelBookAddTextPageTitle => 'Text page';

  @override
  String get travelBookAddTextPageSubtitle =>
      'Add free-form text between memory chapters.';

  @override
  String get travelBookAddTextPageDialogTitle => 'New text page';

  @override
  String get travelBookAddTextPageDialogHint => 'Write your text';

  @override
  String get travelBookAddCoverPageSubtitle => 'Restore the book cover.';

  @override
  String get travelBookAddSummaryPageSubtitle =>
      'Restore the journey statistics page.';

  @override
  String get travelBookEditorBookUpdated => 'Book updated';

  @override
  String get travelBookPreviewZoomIn => 'Zoom in';

  @override
  String get travelBookPreviewZoomOut => 'Zoom out';

  @override
  String get travelBookMoveEarlier => 'Move left';

  @override
  String get travelBookMoveLater => 'Move right';

  @override
  String get travelBookMoveToPreviousPage => 'Previous page';

  @override
  String get travelBookMoveToNextPage => 'Next page';

  @override
  String get travelBookMoveToNewPage => 'New page';

  @override
  String get travelBookLibraryContinue => 'Continue';

  @override
  String get travelBookLibraryDuplicate => 'Duplicate book';

  @override
  String get travelBookLibraryLastEdited => 'Last edited';

  @override
  String get travelBookExportPreflightReady => 'Ready to export as a PDF';

  @override
  String get travelBookExportPreflightStale =>
      'The preview will be updated before export';

  @override
  String get travelBookStudioCoverColorSand => 'Sand';

  @override
  String get travelBookStudioCoverColorWarmWhite => 'Warm white';

  @override
  String get travelBookStudioCoverColorMist => 'Mist';

  @override
  String get travelBookStudioCoverColorSage => 'Sage';

  @override
  String get travelBookStudioCoverColorStone => 'Stone';

  @override
  String get travelBookStudioCoverColorMidnight => 'Midnight';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return '$title copy';
  }

  @override
  String get poiCategoryHistoricSite => 'Historic Site';

  @override
  String get poiCategoryArchaeologicalSite => 'Archaeological Site';

  @override
  String get poiCategoryMonument => 'Monument & Memorial';

  @override
  String get poiCategoryCastle => 'Castle & Palace';

  @override
  String get poiCategoryHeritageSite => 'Heritage Site';

  @override
  String get poiCategoryMuseum => 'Museum';

  @override
  String get poiCategoryArtsCulture => 'Arts & Culture';

  @override
  String get poiCategoryTheatre => 'Theatre & Performing Arts';

  @override
  String get poiCategoryReligious => 'Religious Site';

  @override
  String get poiCategoryNaturalSite => 'Nature';

  @override
  String get poiCategoryPark => 'Park & Garden';

  @override
  String get poiCategoryViewpoint => 'Viewpoint';

  @override
  String get poiCategoryPublicSquare => 'Square & Public Space';

  @override
  String get poiCategoryLandmark => 'Landmark';

  @override
  String get poiCategoryMarket => 'Market';

  @override
  String get poiCategoryFood => 'Food & Drink';

  @override
  String get poiCategoryActivity => 'Activities & Attractions';

  @override
  String get poiCategoryOther => 'Other';

  @override
  String get countryDestinationAndPlaceSearchHint =>
      'Search destinations or places';

  @override
  String get poiVisitStatusTitle => 'Visit status';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonSearch => 'Search';

  @override
  String get commonNoResults => 'No results';

  @override
  String get commonClear => 'Clear';

  @override
  String get commonSelectAll => 'Select all';

  @override
  String get memoriesFutureNoteBody =>
      'Your memories, photos, trips, travel books and insights stay together in one private archive.';

  @override
  String get travelBookSourcePickerTitle => 'Create a travel book';

  @override
  String get travelBookSourcePickerHeadline =>
      'What should this book be about?';

  @override
  String get travelBookSourcePickerSubtitle =>
      'Choose memories from a trip, date range, country, destination, or your own selection.';

  @override
  String get travelBookSourceTripTitle => 'From a trip';

  @override
  String get travelBookSourceTripSubtitle =>
      'Use the memories already grouped in one trip.';

  @override
  String get travelBookSourceDateRangeTitle => 'From a date range';

  @override
  String get travelBookSourceDateRangeSubtitle =>
      'Gather every memory recorded between two dates.';

  @override
  String get travelBookSourceDestinationTitle =>
      'From a country or destination';

  @override
  String get travelBookSourceDestinationSubtitle =>
      'Create a book from memories linked to one country or destination.';

  @override
  String get travelBookSourceMemoriesTitle => 'From selected memories';

  @override
  String get travelBookSourceMemoriesSubtitle =>
      'Hand-pick memories across different trips, dates and places.';

  @override
  String get travelBookSourceChooseTrip => 'Choose a trip';

  @override
  String get travelBookSourceChooseDestination =>
      'Choose a country or destination';

  @override
  String get travelBookSourceChooseMemories => 'Choose memories';

  @override
  String get travelBookSourceNoTripsTitle => 'No trips yet';

  @override
  String get travelBookSourceNoTripsMessage =>
      'Create a trip first, or use a date range, place or selected memories.';

  @override
  String get travelBookSourceNoMemoriesTitle => 'No memories available';

  @override
  String get travelBookSourceNoMemoriesMessage =>
      'Add at least one memory before creating a Travel Book.';

  @override
  String get travelBookSourceNoDestinationsTitle => 'No destinations yet';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      'Destination-based books appear after memories are connected to a destination or country.';

  @override
  String get travelBookEditorPrimaryToolsTitle => 'Edit your book';

  @override
  String get travelBookEditorPrimaryToolsSubtitle =>
      'Start with the actions you use most.';

  @override
  String get travelBookEditorEditContent => 'Edit content';

  @override
  String get travelBookEditorThemeTool => 'Choose theme';

  @override
  String get shareMapCustomize => 'Customize';

  @override
  String get shareMapPresetSection => 'Preset';

  @override
  String get shareMapPresetBalanced => 'Balanced';

  @override
  String get shareMapPresetClean => 'Clean';

  @override
  String get shareMapPresetStory => 'Story';

  @override
  String get backupCloudTitle => 'Save to your cloud or files';

  @override
  String get backupCloudBody =>
      'Travel Archive creates an encrypted .mmbak file. You choose Google Drive, iCloud Drive, OneDrive, a device folder or another provider in the system picker.';

  @override
  String get backupCloudCreateEncrypted => 'Create encrypted backup';

  @override
  String get backupCreateNewEncrypted => 'Create a new encrypted backup';

  @override
  String get backupCloudSaveAction => 'Save to cloud or files';

  @override
  String get backupPlainZipTitle => 'Create an unencrypted ZIP';

  @override
  String get backupPlainZipSubtitle =>
      'Use only when you need compatibility with the legacy import format. Anyone with the file can read its contents.';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memories from this day',
      one: '1 memory from this day',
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
      other: '$count selected memories',
      one: '$count selected memory',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories memories',
      one: '1 memory',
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
      other: '$count memories',
      one: '$count memory',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '$count selected';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '$photoCount memory photos',
      one: '1 memory photo',
    );
    return '$poiName, $_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => 'Open memories';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return '$entityName Guide';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return 'Destinations in $entityName';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return 'Places in $entityName';
  }

  @override
  String get commonMoveToTrash => 'Move to Trash';

  @override
  String get countryDestinationsLoadingSubtitle =>
      'Places to explore are loading.';

  @override
  String get drilldownEmptyMemorySubtitle => 'Add a memory to see it here.';

  @override
  String get drilldownEmptyVisitedSubtitle =>
      'Mark a destination as visited to see it here.';

  @override
  String get drilldownEmptyPlannedSubtitle =>
      'Add a destination to your plans to see it here.';

  @override
  String get drilldownEmptyWishlistSubtitle =>
      'Save a destination to your wishlist to see it here.';

  @override
  String get memoryDetailUnavailableSubtitle =>
      'It may have been removed or is no longer available.';

  @override
  String get galleryLoadingSubtitle => 'Preparing your photos.';

  @override
  String get homeSuggestionImportCta => 'Choose photos';

  @override
  String get homeSuggestionDraftCta => 'Continue';

  @override
  String get homeSuggestionLastPlaceCta => 'Open place';

  @override
  String get homeSuggestionTravelBookCta => 'Open book';

  @override
  String get searchMemoriesLabel => 'Memories';

  @override
  String poiStatusWishlistAdded(String name) {
    return 'Added $name to your wishlist.';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return 'Removed $name from your wishlist.';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return 'Added $name to your plans.';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return 'Removed $name from your plans.';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memories',
      one: '$count memory',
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
      other: '$count trips',
      one: '$count trip',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count books',
      one: '$count book',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => 'Search radius';

  @override
  String get welcomeExplore => 'Explore for now';

  @override
  String get welcomeRestore => 'Restore a backup';

  @override
  String get firstMemoryTitle => 'Your first memory';

  @override
  String get firstMemorySubtitle => 'One moment. A place to remember it.';

  @override
  String get firstMemoryWhere => 'Where did it happen?';

  @override
  String get firstMemorySaved => 'Your first memory is saved';

  @override
  String get tourDiscover => 'Discover';

  @override
  String get tourCollect => 'Collect';

  @override
  String get tourRelive => 'Relive';

  @override
  String get tourDiscoverTitle => 'A world worth\ngetting to know.';

  @override
  String get tourDiscoverBody =>
      'Explore countries, cities and places in Atlas. Find somewhere new, nearby or far away.';

  @override
  String get tourCollectTitle => 'Your places.\nYour stories.';

  @override
  String get tourCollectBody =>
      'Mark where you have been and where you want to go. Keep photos and notes together in your personal map and archive.';

  @override
  String get tourReliveTitle => 'From a journey\nto a keepsake.';

  @override
  String get tourReliveBody =>
      'Bring your memories together in a travel book. Design its pages and export a PDF to keep or share.';

  @override
  String get tourNext => 'Continue';

  @override
  String get tourStart => 'Start exploring';

  @override
  String get tourSample => 'Example preview';

  @override
  String get tourSampleTitle => 'A morning in Cappadocia';

  @override
  String get tourSampleNote =>
      'Balloons rose with the sun. For a while, we just watched.';

  @override
  String get tourBookLabel => 'TRAVEL BOOK';

  @override
  String get tourReplay => 'Discover Travel Archive';

  @override
  String get aboutPoweredByFlutter => 'Powered by Flutter';

  @override
  String get importPhotoAccessSettings => 'Photo access settings';

  @override
  String get importPhotoAccessDenied =>
      'Photo access is off. You can change it in Settings, or return to the app and create a memory without photos.';

  @override
  String get importPhotoAccessRestricted =>
      'Photo access is restricted on this device. You can return to the app and create a memory without photos.';

  @override
  String get importPhotoAccessUnavailable =>
      'Photo access could not be checked. Try again.';
}

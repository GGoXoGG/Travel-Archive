import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'memory_map_localizations_de.dart';
import 'memory_map_localizations_en.dart';
import 'memory_map_localizations_es.dart';
import 'memory_map_localizations_fr.dart';
import 'memory_map_localizations_it.dart';
import 'memory_map_localizations_ja.dart';
import 'memory_map_localizations_ko.dart';
import 'memory_map_localizations_pt.dart';
import 'memory_map_localizations_ru.dart';
import 'memory_map_localizations_tr.dart';
import 'memory_map_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of MemoryMapLocalizations
/// returned by `MemoryMapLocalizations.of(context)`.
///
/// Applications need to include `MemoryMapLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/memory_map_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: MemoryMapLocalizations.localizationsDelegates,
///   supportedLocales: MemoryMapLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the MemoryMapLocalizations.supportedLocales
/// property.
abstract class MemoryMapLocalizations {
  MemoryMapLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static MemoryMapLocalizations of(BuildContext context) {
    return Localizations.of<MemoryMapLocalizations>(
      context,
      MemoryMapLocalizations,
    )!;
  }

  static const LocalizationsDelegate<MemoryMapLocalizations> delegate =
      _MemoryMapLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('de'),
    Locale('en'),
    Locale('es'),
    Locale('fr'),
    Locale('it'),
    Locale('ja'),
    Locale('ko'),
    Locale('pt'),
    Locale('ru'),
    Locale('tr'),
    Locale('zh'),
  ];

  /// Localized my backup filename segment. Keep filesystem-safe; underscores separate words.
  ///
  /// In en, this message translates to:
  /// **'my_backup'**
  String get backupFileNameLabel;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Background color'**
  String get travelBookPageBackgroundTitle;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Sets the background color for every page in the book.'**
  String get travelBookPageBackgroundHelp;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Text color'**
  String get travelBookTextColorTitle;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Low-contrast combinations show a warning before they can be saved.'**
  String get travelBookTextColorHelp;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Custom color'**
  String get travelBookCustomColorLabel;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'This text and background pair is too difficult to read. Choose a stronger contrast.'**
  String get travelBookTextContrastBlocked;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Choose anyway'**
  String get travelBookTextContrastUseAnyway;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Low text contrast'**
  String get travelBookTextContrastWarningTitle;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'This color may be difficult to read in the preview, PDF, and print. If you continue, the exact color you selected will be used.'**
  String get travelBookTextContrastWarningBody;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Show photos only'**
  String get travelBookEditorShowStepTextTitle;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Shows only photos on memory pages.'**
  String get travelBookEditorShowStepTextSubtitle;

  /// Travel Book Appearance UI.
  ///
  /// In en, this message translates to:
  /// **'Show weather'**
  String get travelBookEditorShowWeatherTitle;

  /// Atlas counter label with locale-aware grammatical number.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {Country} other {Countries}}'**
  String atlasCountCountries(int count);

  /// Atlas counter label with locale-aware grammatical number.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {Destination} other {Destinations}}'**
  String atlasCountDestinations(int count);

  /// Atlas counter label with locale-aware grammatical number.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {Place} other {Places}}'**
  String atlasCountPlaces(int count);

  /// Explains missing Android media location permission without blocking manual photo import.
  ///
  /// In en, this message translates to:
  /// **'Allow photo location access for automatic place suggestions.'**
  String get importPhotoLocationPermissionMissing;

  /// About screen copy: aboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About Travel Archive'**
  String get aboutTitle;

  /// About screen copy: aboutEyebrow.
  ///
  /// In en, this message translates to:
  /// **'PRIVATE, LOCAL, YOURS'**
  String get aboutEyebrow;

  /// About screen copy: aboutHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Your places, your story.'**
  String get aboutHeroTitle;

  /// About screen copy: aboutHeroBody.
  ///
  /// In en, this message translates to:
  /// **'Travel Archive brings the places you discover together with your photos and memories. Create your own map, relive your travels, and turn your memories into personal travel books.'**
  String get aboutHeroBody;

  /// About screen copy: aboutPromiseBody.
  ///
  /// In en, this message translates to:
  /// **'New maps and online place information require an internet connection.'**
  String get aboutPromiseBody;

  /// About screen copy: aboutTrustSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Your memories, your control'**
  String get aboutTrustSectionTitle;

  /// About screen copy: aboutNoAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'No account needed'**
  String get aboutNoAccountTitle;

  /// About screen copy: aboutNoAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Use Travel Archive without creating an account or providing an email address.'**
  String get aboutNoAccountBody;

  /// About screen copy: aboutNoTrackingTitle.
  ///
  /// In en, this message translates to:
  /// **'Ad-free'**
  String get aboutNoTrackingTitle;

  /// About screen copy: aboutNoTrackingBody.
  ///
  /// In en, this message translates to:
  /// **'We show no ads and do not build behavioral profiles for advertising.'**
  String get aboutNoTrackingBody;

  /// About screen copy: aboutOfflineFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'With you offline'**
  String get aboutOfflineFirstTitle;

  /// About screen copy: aboutOfflineFirstBody.
  ///
  /// In en, this message translates to:
  /// **'Access your saved memories, trips, and books without an internet connection. Use your downloaded maps offline.'**
  String get aboutOfflineFirstBody;

  /// About screen copy: aboutDataStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Memories on your device'**
  String get aboutDataStorageTitle;

  /// About screen copy: aboutDataStorageBody.
  ///
  /// In en, this message translates to:
  /// **'Your memories and the photos you add are stored on your device. We do not keep your archive on our servers.'**
  String get aboutDataStorageBody;

  /// About screen copy: aboutBackupTitle.
  ///
  /// In en, this message translates to:
  /// **'Your backup, your choice'**
  String get aboutBackupTitle;

  /// About screen copy: aboutBackupBody.
  ///
  /// In en, this message translates to:
  /// **'An encrypted backup is prepared on your device. Only you decide where to save it.'**
  String get aboutBackupBody;

  /// About screen copy: aboutRecoveryNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep a backup'**
  String get aboutRecoveryNoteTitle;

  /// About screen copy: aboutRecoveryNoteBody.
  ///
  /// In en, this message translates to:
  /// **'With no account, we cannot restore your archive from a server. Back up before changing devices or deleting the app.'**
  String get aboutRecoveryNoteBody;

  /// About screen copy: aboutInformationSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Information and support'**
  String get aboutInformationSectionTitle;

  /// About screen link to the product website.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get aboutWebsite;

  /// About screen email action for privacy requests.
  ///
  /// In en, this message translates to:
  /// **'Privacy requests'**
  String get aboutPrivacyRequests;

  /// About screen copy: aboutPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get aboutPrivacyPolicy;

  /// About screen copy: aboutTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms of use'**
  String get aboutTerms;

  /// About screen copy: aboutOpenSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Licenses'**
  String get aboutOpenSourceLicenses;

  /// About screen copy: aboutSupport.
  ///
  /// In en, this message translates to:
  /// **'App support'**
  String get aboutSupport;

  /// About screen copy: aboutLegalNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Will be available with the public release'**
  String get aboutLegalNotConfigured;

  /// About screen copy: aboutLegalUnavailableBadge.
  ///
  /// In en, this message translates to:
  /// **'Not published'**
  String get aboutLegalUnavailableBadge;

  /// About screen copy: aboutSupportUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Support information copied'**
  String get aboutSupportUnavailableTitle;

  /// About screen copy: aboutSupportUnavailableMessage.
  ///
  /// In en, this message translates to:
  /// **'Paste the app version into your support request.'**
  String get aboutSupportUnavailableMessage;

  /// App version and build displayed on About.
  ///
  /// In en, this message translates to:
  /// **'Version {version} · Build {build}'**
  String aboutVersionBuild(String version, String build);

  /// Travel Archive UI message: addMemoryAddTagHint.
  ///
  /// In en, this message translates to:
  /// **'Add tag...'**
  String get addMemoryAddTagHint;

  /// Travel Archive UI message: addMemoryCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get addMemoryCamera;

  /// Travel Archive UI message: addMemoryChangeDate.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get addMemoryChangeDate;

  /// Travel Archive UI message: addMemoryDetailsSection.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get addMemoryDetailsSection;

  /// Guidance shown when a memory has no note or photo.
  ///
  /// In en, this message translates to:
  /// **'Add a note or photo to save this memory.'**
  String get addMemoryContentRequired;

  /// Travel Archive UI message: addMemoryError.
  ///
  /// In en, this message translates to:
  /// **'Error: {error}'**
  String addMemoryError(Object error);

  /// Travel Archive UI message: addMemoryGallery.
  ///
  /// In en, this message translates to:
  /// **'Gallery'**
  String get addMemoryGallery;

  /// Travel Archive UI message: addMemoryNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Write your memory, notes, thoughts...'**
  String get addMemoryNoteHint;

  /// Travel Archive UI message: addMemoryPhotoHelper.
  ///
  /// In en, this message translates to:
  /// **'Add one or more photos to turn this into a complete entry.'**
  String get addMemoryPhotoHelper;

  /// Feedback shown after an existing photo is staged for removal while editing a memory.
  ///
  /// In en, this message translates to:
  /// **'This photo will be removed when you save.'**
  String get addMemoryPhotoWillBeRemoved;

  /// Travel Archive UI message: addMemoryPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get addMemoryPhotos;

  /// Travel Archive UI message: addMemoryRating.
  ///
  /// In en, this message translates to:
  /// **'Rating:'**
  String get addMemoryRating;

  /// Section title for notes in a memory detail.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get memoryDetailNotesSection;

  /// Label displayed before a memory rating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get memoryDetailRating;

  /// Travel Archive UI message: addMemorySave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get addMemorySave;

  /// Travel Archive UI message: addMemorySaved.
  ///
  /// In en, this message translates to:
  /// **'Memory saved!'**
  String get addMemorySaved;

  /// Travel Archive UI message: addMemoryDuplicatePhotosSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 duplicate photo was skipped.} other{{count} duplicate photos were skipped.}}'**
  String addMemoryDuplicatePhotosSkipped(int count);

  /// Travel Archive UI message: addMemoryUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep this memory draft?'**
  String get addMemoryUnsavedTitle;

  /// Travel Archive UI message: addMemoryUnsavedBody.
  ///
  /// In en, this message translates to:
  /// **'You have changes that have not been saved yet.'**
  String get addMemoryUnsavedBody;

  /// Travel Archive UI message: addMemoryKeepDraft.
  ///
  /// In en, this message translates to:
  /// **'Keep draft'**
  String get addMemoryKeepDraft;

  /// Travel Archive UI message: addMemoryDiscardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get addMemoryDiscardChanges;

  /// Travel Archive UI message: addMemorySelectedLocation.
  ///
  /// In en, this message translates to:
  /// **'Selected location'**
  String get addMemorySelectedLocation;

  /// Travel Archive UI message: addMemoryStorySection.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get addMemoryStorySection;

  /// Travel Archive UI message: addMemorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add the full story, details, and photos.'**
  String get addMemorySubtitle;

  /// Travel Archive UI message: addMemorySuggestedTags.
  ///
  /// In en, this message translates to:
  /// **'Suggested tags'**
  String get addMemorySuggestedTags;

  /// Travel Archive UI message: addMemoryTagsSection.
  ///
  /// In en, this message translates to:
  /// **'Tags'**
  String get addMemoryTagsSection;

  /// Travel Archive UI message: addMemoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Memory'**
  String get addMemoryTitle;

  /// Travel Archive UI message: addMemoryTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get addMemoryTitleHint;

  /// Travel Archive UI message: addPoiAdded.
  ///
  /// In en, this message translates to:
  /// **'Place added!'**
  String get addPoiAdded;

  /// Travel Archive UI message: addPoiCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get addPoiCategory;

  /// Label for opening the user-created place category picker.
  ///
  /// In en, this message translates to:
  /// **'Choose category'**
  String get addPoiCategorySelect;

  /// Travel Archive UI message: addPoiCoordinatesHint.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid latitude and longitude.'**
  String get addPoiCoordinatesHint;

  /// Validation error shown when POI coordinates fall outside the selected destination.
  ///
  /// In en, this message translates to:
  /// **'Coordinates must be within the selected destination area.'**
  String get addPoiCoordinatesOutsideDestinationArea;

  /// Suggestion shown above the latitude and longitude inputs.
  ///
  /// In en, this message translates to:
  /// **'Suggestion: You can copy coordinates from Google Maps.'**
  String get addPoiCoordinatesSuggestion;

  /// Section title for POI coordinate inputs.
  ///
  /// In en, this message translates to:
  /// **'Coordinates'**
  String get addPoiCoordinatesTitle;

  /// Travel Archive UI message: addPoiLatitude.
  ///
  /// In en, this message translates to:
  /// **'Latitude'**
  String get addPoiLatitude;

  /// Travel Archive UI message: addPoiLongitude.
  ///
  /// In en, this message translates to:
  /// **'Longitude'**
  String get addPoiLongitude;

  /// Travel Archive UI message: addPoiNameHint.
  ///
  /// In en, this message translates to:
  /// **'Example: My favorite cafe'**
  String get addPoiNameHint;

  /// Travel Archive UI message: addPoiNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Place name *'**
  String get addPoiNameLabel;

  /// Travel Archive UI message: addPoiNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a place name first.'**
  String get addPoiNameRequired;

  /// Travel Archive UI message: addPoiTitle.
  ///
  /// In en, this message translates to:
  /// **'Add new place'**
  String get addPoiTitle;

  /// Travel Archive UI message: appTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel Archive'**
  String get appTitle;

  /// Travel Archive UI message: backupContents.
  ///
  /// In en, this message translates to:
  /// **'Backup contents'**
  String get backupContents;

  /// Summary of the data included in a backup.
  ///
  /// In en, this message translates to:
  /// **'Your memories, photos, trips, and Travel Books are included in one backup.'**
  String get backupContentsSummary;

  /// Travel Archive UI message: backupCreate.
  ///
  /// In en, this message translates to:
  /// **'Create backup'**
  String get backupCreate;

  /// Travel Archive UI message: backupCreateNew.
  ///
  /// In en, this message translates to:
  /// **'Create a new backup'**
  String get backupCreateNew;

  /// Travel Archive UI message: backupCreated.
  ///
  /// In en, this message translates to:
  /// **'Backup created'**
  String get backupCreated;

  /// Travel Archive UI message: backupDatabase.
  ///
  /// In en, this message translates to:
  /// **'Database'**
  String get backupDatabase;

  /// Travel Archive UI message: backupDatabaseValue.
  ///
  /// In en, this message translates to:
  /// **'All memories and places'**
  String get backupDatabaseValue;

  /// Travel Archive UI message: backupEstimatedSize.
  ///
  /// In en, this message translates to:
  /// **'Estimated size'**
  String get backupEstimatedSize;

  /// Travel Archive UI message: backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed'**
  String get backupFailed;

  /// Travel Archive UI message: backupSave.
  ///
  /// In en, this message translates to:
  /// **'Save to Files'**
  String get backupSave;

  /// Travel Archive UI message: backupSaved.
  ///
  /// In en, this message translates to:
  /// **'Backup saved'**
  String get backupSaved;

  /// Travel Archive UI message: backupSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the backup.'**
  String get backupSaveFailed;

  /// Localized photo count shown in the backup estimate.
  ///
  /// In en, this message translates to:
  /// **'{count} photos'**
  String backupFiles(int count);

  /// Travel Archive UI message: backupInfo.
  ///
  /// In en, this message translates to:
  /// **'Create a local backup of your memories and photos. Save it on your device or share it somewhere safe.'**
  String get backupInfo;

  /// Travel Archive UI message: backupHeroTitle.
  ///
  /// In en, this message translates to:
  /// **'Keep your memories close'**
  String get backupHeroTitle;

  /// Travel Archive UI message: backupHeroBody.
  ///
  /// In en, this message translates to:
  /// **'Your backup is prepared on this device. Nothing is sent anywhere until you choose to share it.'**
  String get backupHeroBody;

  /// Travel Archive UI message: backupLocalOnly.
  ///
  /// In en, this message translates to:
  /// **'Backups stay on this device until you choose to share them.'**
  String get backupLocalOnly;

  /// Travel Archive UI message: backupSecurityTitle.
  ///
  /// In en, this message translates to:
  /// **'Protect with a password'**
  String get backupSecurityTitle;

  /// Travel Archive UI message: backupSecuritySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Encrypt this backup with a password only you know.'**
  String get backupSecuritySubtitle;

  /// Travel Archive UI message: backupRestoreSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore from backup'**
  String get backupRestoreSectionTitle;

  /// Travel Archive UI message: backupRestoreSectionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose an unencrypted .zip backup or a password-protected .mmbak backup.'**
  String get backupRestoreSectionSubtitle;

  /// Travel Archive UI message: backupCancelledTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup cancelled'**
  String get backupCancelledTitle;

  /// Travel Archive UI message: backupCancelledBody.
  ///
  /// In en, this message translates to:
  /// **'No backup was created. You can try again whenever you\'re ready.'**
  String get backupCancelledBody;

  /// Travel Archive UI message: backupEstimateUnavailable.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t estimate the backup size right now.'**
  String get backupEstimateUnavailable;

  /// Travel Archive UI message: backupInvalid.
  ///
  /// In en, this message translates to:
  /// **'Invalid backup: {error}'**
  String backupInvalid(Object error);

  /// Travel Archive UI message: backupNotesBody.
  ///
  /// In en, this message translates to:
  /// **'• Backup includes memories, photos, and travel data\n• Save the ZIP in cloud storage if you want a second copy\n• Import/restore replaces existing data\n• Backups stay local until you share them'**
  String get backupNotesBody;

  /// Travel Archive UI message: backupNotesTitle.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get backupNotesTitle;

  /// Travel Archive UI message: backupPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get backupPhotos;

  /// Travel Archive UI message: backupRestoreButton.
  ///
  /// In en, this message translates to:
  /// **'Choose backup'**
  String get backupRestoreButton;

  /// Explains encrypted backup access and password loss.
  ///
  /// In en, this message translates to:
  /// **'Only someone with the password can read this backup. If you forget it, the backup cannot be opened.'**
  String get backupEncryptedSummary;

  /// Travel Archive UI message: backupRestoreComplete.
  ///
  /// In en, this message translates to:
  /// **'Restore complete'**
  String get backupRestoreComplete;

  /// Travel Archive UI message: backupRestoreConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore backup?'**
  String get backupRestoreConfirmTitle;

  /// Travel Archive UI message: backupRestoreDone.
  ///
  /// In en, this message translates to:
  /// **'Backup merged successfully. Existing data was preserved.'**
  String get backupRestoreDone;

  /// Travel Archive UI message: backupRestoreExported.
  ///
  /// In en, this message translates to:
  /// **'Exported: {date}'**
  String backupRestoreExported(Object date);

  /// Travel Archive UI message: backupRestoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed'**
  String get backupRestoreFailed;

  /// Travel Archive UI message: backupRestorePhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos: {count}'**
  String backupRestorePhotos(int count);

  /// Travel Archive UI message: backupRestoreSize.
  ///
  /// In en, this message translates to:
  /// **'Size: {size}'**
  String backupRestoreSize(Object size);

  /// Travel Archive UI message: backupRestoreStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting restore...'**
  String get backupRestoreStarting;

  /// Travel Archive UI message: backupRestoreSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} new photos imported. Existing data was preserved and duplicates were skipped.'**
  String backupRestoreSummary(int count);

  /// Additive backup import result summary.
  ///
  /// In en, this message translates to:
  /// **'{memories} memories, {places} places, and {photos} photos added. {duplicates} duplicates were safely merged.'**
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  );

  /// Travel Archive UI message: backupRestoreWarning.
  ///
  /// In en, this message translates to:
  /// **'Existing data will be kept. New memories, places, visits, and media will be merged; duplicates will be kept only once.'**
  String get backupRestoreWarning;

  /// Travel Archive UI message: backupRestoring.
  ///
  /// In en, this message translates to:
  /// **'Restoring...'**
  String get backupRestoring;

  /// Travel Archive UI message: backupShare.
  ///
  /// In en, this message translates to:
  /// **'Share backup'**
  String get backupShare;

  /// Travel Archive UI message: backupShareText.
  ///
  /// In en, this message translates to:
  /// **'My Travel Archive backup - {size}'**
  String backupShareText(Object size);

  /// Travel Archive UI message: backupSizeAndPhotos.
  ///
  /// In en, this message translates to:
  /// **'Size: {size} - {count} photos'**
  String backupSizeAndPhotos(Object size, int count);

  /// Travel Archive UI message: backupStarting.
  ///
  /// In en, this message translates to:
  /// **'Starting backup...'**
  String get backupStarting;

  /// Travel Archive UI message: backupSubject.
  ///
  /// In en, this message translates to:
  /// **'Travel Archive backup'**
  String get backupSubject;

  /// Travel Archive UI message: backupTitle.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get backupTitle;

  /// Travel Archive UI message: backupUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get backupUnknown;

  /// Travel Archive UI message: createMemoryFromPhotos.
  ///
  /// In en, this message translates to:
  /// **'Create from photos'**
  String get createMemoryFromPhotos;

  /// Travel Archive UI message: createMemoryFromPhotosSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose photos and review their locations.'**
  String get createMemoryFromPhotosSubtitle;

  /// Travel Archive UI message: createMemoryManual.
  ///
  /// In en, this message translates to:
  /// **'Add memory'**
  String get createMemoryManual;

  /// Travel Archive UI message: createMemoryManualSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a place, then add the memory details.'**
  String get createMemoryManualSubtitle;

  /// Travel Archive UI message: createMemorySheetSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start from photos or add a place-based memory.'**
  String get createMemorySheetSubtitle;

  /// Travel Archive UI message: createMemorySheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a memory'**
  String get createMemorySheetTitle;

  /// Travel Archive UI message: commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// Travel Archive UI message: commonDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get commonDelete;

  /// Travel Archive UI message: connectivityOfflineBanner.
  ///
  /// In en, this message translates to:
  /// **'Offline — showing saved data. New places require an internet connection.'**
  String get connectivityOfflineBanner;

  /// Travel Archive UI message: commonEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get commonEnable;

  /// Travel Archive UI message: commonError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get commonError;

  /// Travel Archive UI message: commonLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get commonLoading;

  /// Travel Archive UI message: commonOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get commonOpen;

  /// Heading for the remote photo source information sheet.
  ///
  /// In en, this message translates to:
  /// **'Photo information'**
  String get photoAttributionDetails;

  /// Compact action that opens remote photo source information.
  ///
  /// In en, this message translates to:
  /// **'Image details'**
  String get photoAttributionInlineAction;

  /// Label for the source of a remotely sourced photo.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get photoAttributionSource;

  /// Label for a remotely sourced photo file name.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get photoAttributionFile;

  /// Label for the creator of a remotely sourced photo.
  ///
  /// In en, this message translates to:
  /// **'Creator'**
  String get photoAttributionCreator;

  /// Label for a remotely sourced photo credit.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get photoAttributionCredit;

  /// Label for a remotely sourced photo license.
  ///
  /// In en, this message translates to:
  /// **'License'**
  String get photoAttributionLicense;

  /// User-facing action to open a photo source page.
  ///
  /// In en, this message translates to:
  /// **'View on {source}'**
  String photoAttributionOpenSource(String source);

  /// User-facing action to open a photo license.
  ///
  /// In en, this message translates to:
  /// **'View license'**
  String get photoAttributionOpenLicense;

  /// Travel Archive UI message: commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get commonRetry;

  /// Travel Archive UI message: commonSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get commonSettings;

  /// Travel Archive UI message: commonSomethingWentWrong.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong'**
  String get commonSomethingWentWrong;

  /// Travel Archive UI message: commonTryAgainLater.
  ///
  /// In en, this message translates to:
  /// **'Please try again in a moment.'**
  String get commonTryAgainLater;

  /// Travel Archive UI message: commonViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get commonViewAll;

  /// Travel Archive UI message: countryLoadingDestinationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Loading places to explore in this country.'**
  String get countryLoadingDestinationsSubtitle;

  /// Travel Archive UI message: countryLoadingPlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'Loading places...'**
  String get countryLoadingPlacesTitle;

  /// Travel Archive UI message: countryMapCountryNotFound.
  ///
  /// In en, this message translates to:
  /// **'Country not found'**
  String get countryMapCountryNotFound;

  /// Travel Archive UI message: countryMapLoadFailedTapRetry.
  ///
  /// In en, this message translates to:
  /// **'Could not load places. Tap to retry.'**
  String get countryMapLoadFailedTapRetry;

  /// Travel Archive UI message: countryMapMarkedVisited.
  ///
  /// In en, this message translates to:
  /// **'Marked as visited'**
  String get countryMapMarkedVisited;

  /// Travel Archive UI message: countryMapDestinationsLoaded.
  ///
  /// In en, this message translates to:
  /// **'{count} destinations loaded'**
  String countryMapDestinationsLoaded(int count);

  /// Travel Archive UI message: countryMapDestinationsVisible.
  ///
  /// In en, this message translates to:
  /// **'Showing {visible} of {total} destinations'**
  String countryMapDestinationsVisible(Object visible, Object total);

  /// Travel Archive UI message: countryMapUnmarked.
  ///
  /// In en, this message translates to:
  /// **'Removed visited mark'**
  String get countryMapUnmarked;

  /// Travel Archive UI message: countryNoDestinationsLoadedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try again to load places to explore in this country.'**
  String get countryNoDestinationsLoadedSubtitle;

  /// Travel Archive UI message: countryNoDestinationsLoadedTitle.
  ///
  /// In en, this message translates to:
  /// **'No destinations available yet'**
  String get countryNoDestinationsLoadedTitle;

  /// Travel Archive UI message: countryNotVisitedState.
  ///
  /// In en, this message translates to:
  /// **'Not visited'**
  String get countryNotVisitedState;

  /// Travel Archive UI message: countryRefreshingPlaces.
  ///
  /// In en, this message translates to:
  /// **'Refreshing places...'**
  String get countryRefreshingPlaces;

  /// Travel Archive UI message: countryUnknown.
  ///
  /// In en, this message translates to:
  /// **'Country unavailable'**
  String get countryUnknown;

  /// Travel Archive UI message: countryVisitedState.
  ///
  /// In en, this message translates to:
  /// **'Visited'**
  String get countryVisitedState;

  /// Travel Archive UI message: drilldownEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a few more memories and this view will start to come alive.'**
  String get drilldownEmptySubtitle;

  /// Travel Archive UI message: drilldownEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No results yet'**
  String get drilldownEmptyTitle;

  /// Travel Archive UI message: drilldownMemoryDestinationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Destinations with Memories'**
  String get drilldownMemoryDestinationsTitle;

  /// Travel Archive UI message: drilldownMemoryCountriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Countries with Memories'**
  String get drilldownMemoryCountriesTitle;

  /// Travel Archive UI message: drilldownMemoryDetailsTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get drilldownMemoryDetailsTitle;

  /// Travel Archive UI message: drilldownPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get drilldownPhotosTitle;

  /// Travel Archive UI message: drilldownPlannedCountriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Planned Countries'**
  String get drilldownPlannedCountriesTitle;

  /// Travel Archive UI message: drilldownPlannedPlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'Planned Places'**
  String get drilldownPlannedPlacesTitle;

  /// Travel Archive UI message: drilldownStoryFallback.
  ///
  /// In en, this message translates to:
  /// **'No notes were saved for this memory yet.'**
  String get drilldownStoryFallback;

  /// Travel Archive UI message: drilldownVisitedDestinationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Visited Destinations'**
  String get drilldownVisitedDestinationsTitle;

  /// Travel Archive UI message: drilldownVisitedCountriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Visited Countries'**
  String get drilldownVisitedCountriesTitle;

  /// Travel Archive UI message: drilldownVisitedPlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'Visited Places'**
  String get drilldownVisitedPlacesTitle;

  /// Travel Archive UI message: drilldownWishlistCountriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Wishlist Countries'**
  String get drilldownWishlistCountriesTitle;

  /// Travel Archive UI message: drilldownWishlistPlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'Wishlist Places'**
  String get drilldownWishlistPlacesTitle;

  /// Travel Archive UI message: globe3dOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get globe3dOpen;

  /// Travel Archive UI message: globe3dSelectedCountryHint.
  ///
  /// In en, this message translates to:
  /// **'Open to explore destinations'**
  String get globe3dSelectedCountryHint;

  /// Travel Archive UI message: globeMarkCountryVisited.
  ///
  /// In en, this message translates to:
  /// **'Mark country as visited'**
  String get globeMarkCountryVisited;

  /// Travel Archive UI message: globeMarkVisited.
  ///
  /// In en, this message translates to:
  /// **'Mark as visited'**
  String get globeMarkVisited;

  /// Travel Archive UI message: globeSearchCountryHint.
  ///
  /// In en, this message translates to:
  /// **'Search countries'**
  String get globeSearchCountryHint;

  /// Travel Archive UI message: homeAddMemory.
  ///
  /// In en, this message translates to:
  /// **'Add Memory'**
  String get homeAddMemory;

  /// Travel Archive UI message: homeBackupTooltip.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get homeBackupTooltip;

  /// Travel Archive UI message: homeContinueDiscoverLabel.
  ///
  /// In en, this message translates to:
  /// **'DISCOVER'**
  String get homeContinueDiscoverLabel;

  /// Travel Archive UI message: homeContinueDiscoverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'See nearby spots and save the next one.'**
  String get homeContinueDiscoverSubtitle;

  /// Travel Archive UI message: homeContinueDiscoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Places around you'**
  String get homeContinueDiscoverTitle;

  /// Travel Archive UI message: homeContinueDraftLabel.
  ///
  /// In en, this message translates to:
  /// **'DRAFT'**
  String get homeContinueDraftLabel;

  /// Travel Archive UI message: homeContinueDraftSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You have an unfinished memory waiting.'**
  String get homeContinueDraftSubtitle;

  /// Travel Archive UI message: homeContinueDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Finish your draft'**
  String get homeContinueDraftTitle;

  /// Travel Archive UI message: homeContinueLastCountryLabel.
  ///
  /// In en, this message translates to:
  /// **'LAST COUNTRY'**
  String get homeContinueLastCountryLabel;

  /// Travel Archive UI message: homeContinueLastCountrySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open the country you were exploring.'**
  String get homeContinueLastCountrySubtitle;

  /// Travel Archive UI message: homeContinueLastCountryTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue exploring'**
  String get homeContinueLastCountryTitle;

  /// Travel Archive UI message: homeContinueLastVisitedLabel.
  ///
  /// In en, this message translates to:
  /// **'Last place'**
  String get homeContinueLastVisitedLabel;

  /// Travel Archive UI message: homeContinueLastVisitedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open the last place you viewed.'**
  String get homeContinueLastVisitedSubtitle;

  /// Travel Archive UI message: homeContinueLastVisitedTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue exploring'**
  String get homeContinueLastVisitedTitle;

  /// Travel Archive UI message: homeEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first memory or explore nearby places.'**
  String get homeEmptySubtitle;

  /// Travel Archive UI message: homeEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Start Your Travel Map'**
  String get homeEmptyTitle;

  /// Travel Archive UI message: homeDraftCompactSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Continue editing your unfinished memory.'**
  String get homeDraftCompactSubtitle;

  /// Travel Archive UI message: homeDraftCompactTitle.
  ///
  /// In en, this message translates to:
  /// **'Continue draft'**
  String get homeDraftCompactTitle;

  /// Travel Archive UI message: homeEditorialGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get homeEditorialGreeting;

  /// Travel Archive UI message: homeEditorialSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Memories, places, and trips in one view.'**
  String get homeEditorialSubtitle;

  /// Travel Archive UI message: homeExploreNearby.
  ///
  /// In en, this message translates to:
  /// **'See Nearby'**
  String get homeExploreNearby;

  /// Travel Archive UI message: homeGreetingAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get homeGreetingAfternoon;

  /// Travel Archive UI message: homeGreetingEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get homeGreetingEvening;

  /// Travel Archive UI message: homeGreetingMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get homeGreetingMorning;

  /// Travel Archive UI message: homeImportTooltip.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get homeImportTooltip;

  /// Travel Archive UI message: homeHeroEmptyCta.
  ///
  /// In en, this message translates to:
  /// **'Create from photos'**
  String get homeHeroEmptyCta;

  /// Travel Archive UI message: homeHeroEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose photos or add a place to begin.'**
  String get homeHeroEmptySubtitle;

  /// Travel Archive UI message: homeHeroEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No memories yet'**
  String get homeHeroEmptyTitle;

  /// Travel Archive UI message: homeHeroLatestBadge.
  ///
  /// In en, this message translates to:
  /// **'Latest memory'**
  String get homeHeroLatestBadge;

  /// Travel Archive UI message: homeHeroViewMemory.
  ///
  /// In en, this message translates to:
  /// **'View memory'**
  String get homeHeroViewMemory;

  /// Travel Archive UI message: homeInsightActiveDays30.
  ///
  /// In en, this message translates to:
  /// **'Active Days\n(30d)'**
  String get homeInsightActiveDays30;

  /// Travel Archive UI message: homeInsightDestinationsExplored.
  ///
  /// In en, this message translates to:
  /// **'Destinations\nVisited'**
  String get homeInsightDestinationsExplored;

  /// Travel Archive UI message: homeInsightCountriesVisited.
  ///
  /// In en, this message translates to:
  /// **'Countries\nVisited'**
  String get homeInsightCountriesVisited;

  /// Travel Archive UI message: homeInsightMostActiveMonth.
  ///
  /// In en, this message translates to:
  /// **'Busiest\nMonth'**
  String get homeInsightMostActiveMonth;

  /// Travel Archive UI message: homeInsightMostVisited.
  ///
  /// In en, this message translates to:
  /// **'Most\nVisited'**
  String get homeInsightMostVisited;

  /// Travel Archive UI message: homeInsightSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel Snapshot'**
  String get homeInsightSectionTitle;

  /// Travel Archive UI message: homeInsightTopContinent.
  ///
  /// In en, this message translates to:
  /// **'Top\nContinent'**
  String get homeInsightTopContinent;

  /// Travel Archive UI message: continentEurope.
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get continentEurope;

  /// Travel Archive UI message: continentAsia.
  ///
  /// In en, this message translates to:
  /// **'Asia'**
  String get continentAsia;

  /// Travel Archive UI message: continentAfrica.
  ///
  /// In en, this message translates to:
  /// **'Africa'**
  String get continentAfrica;

  /// Travel Archive UI message: continentNorthAmerica.
  ///
  /// In en, this message translates to:
  /// **'North America'**
  String get continentNorthAmerica;

  /// Travel Archive UI message: continentSouthAmerica.
  ///
  /// In en, this message translates to:
  /// **'South America'**
  String get continentSouthAmerica;

  /// Travel Archive UI message: continentOceania.
  ///
  /// In en, this message translates to:
  /// **'Oceania'**
  String get continentOceania;

  /// Travel Archive UI message: homeInsightTotalMemories.
  ///
  /// In en, this message translates to:
  /// **'Total\nMemories'**
  String get homeInsightTotalMemories;

  /// Travel Archive UI message: homeInsightTripsPlanned.
  ///
  /// In en, this message translates to:
  /// **'Trips\nPlanned'**
  String get homeInsightTripsPlanned;

  /// Travel Archive UI message: homeNearbyCardTitle.
  ///
  /// In en, this message translates to:
  /// **'Places Worth Exploring Nearby'**
  String get homeNearbyCardTitle;

  /// Travel Archive UI message: homeNearbyCountSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} places nearby'**
  String homeNearbyCountSubtitle(int count);

  /// Travel Archive UI message: homeNearbyCtaEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get homeNearbyCtaEnable;

  /// Travel Archive UI message: homeNearbyCtaExplore.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get homeNearbyCtaExplore;

  /// Travel Archive UI message: homeNearbyCtaSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeNearbyCtaSettings;

  /// Travel Archive UI message: homeNearbyDeniedForever.
  ///
  /// In en, this message translates to:
  /// **'Allow location access in Settings to show places near you.'**
  String get homeNearbyDeniedForever;

  /// Travel Archive UI message: homeNearbyDiscoverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'See what is around you'**
  String get homeNearbyDiscoverSubtitle;

  /// Travel Archive UI message: homeNearbyEnableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enable location to see nearby places'**
  String get homeNearbyEnableSubtitle;

  /// Travel Archive UI message: homeQuickActionAddMemory.
  ///
  /// In en, this message translates to:
  /// **'Add Memory'**
  String get homeQuickActionAddMemory;

  /// Travel Archive UI message: homeQuickActionImport.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get homeQuickActionImport;

  /// Travel Archive UI message: homeQuickActionNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get homeQuickActionNearby;

  /// Travel Archive UI message: homeRecentMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Recent memories'**
  String get homeRecentMemoriesTitle;

  /// Travel Archive UI message: homeRecentEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add your first memory to see it here.'**
  String get homeRecentEmptySubtitle;

  /// Travel Archive UI message: homeRecentEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No memories yet'**
  String get homeRecentEmptyTitle;

  /// Travel Archive UI message: homeSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get homeSearchTooltip;

  /// Travel Archive UI message: homeSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get homeSettingsTooltip;

  /// Travel Archive UI message: homeStatMemoriesThisMonth.
  ///
  /// In en, this message translates to:
  /// **'+{count} this month'**
  String homeStatMemoriesThisMonth(int count);

  /// Travel Archive UI message: homeStatMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get homeStatMemoriesTitle;

  /// Travel Archive UI message: homeStatMemoriesTotal.
  ///
  /// In en, this message translates to:
  /// **'Total memories'**
  String get homeStatMemoriesTotal;

  /// Travel Archive UI message: homeStatDestinationsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} destinations'**
  String homeStatDestinationsSubtitle(int count);

  /// Travel Archive UI message: homeStatPlacesTitle.
  ///
  /// In en, this message translates to:
  /// **'Places Visited'**
  String get homeStatPlacesTitle;

  /// Travel Archive UI message: homeStatPlacesUnit.
  ///
  /// In en, this message translates to:
  /// **'countries'**
  String get homeStatPlacesUnit;

  /// Travel Archive UI message: homeStatsInsightsAction.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get homeStatsInsightsAction;

  /// Travel Archive UI message: homeInsightCardThisMonthTitle.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get homeInsightCardThisMonthTitle;

  /// Localized memory unit shown after the monthly memory count.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {memory} other {memories}}'**
  String homeInsightCardMemoryUnit(int count);

  /// Travel Archive UI message: homeInsightCardThisMonthSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Added to your archive'**
  String get homeInsightCardThisMonthSubtitle;

  /// Travel Archive UI message: homeInsightCardNoNewMemories.
  ///
  /// In en, this message translates to:
  /// **'No memories added this month'**
  String get homeInsightCardNoNewMemories;

  /// Travel Archive UI message: homeInsightCardTopDestinationTitle.
  ///
  /// In en, this message translates to:
  /// **'Most active destination'**
  String get homeInsightCardTopDestinationTitle;

  /// Travel Archive UI message: homeInsightCardTopDestinationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 memory} other {{count} memories}}'**
  String homeInsightCardTopDestinationSubtitle(int count);

  /// Travel Archive UI message: homeInsightCardWorldProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'World explored'**
  String get homeInsightCardWorldProgressTitle;

  /// Travel Archive UI message: homeInsightCardWorldProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{percent}% explored'**
  String homeInsightCardWorldProgressSubtitle(Object percent);

  /// Travel Archive UI message: homeSuggestionDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory draft'**
  String get homeSuggestionDraftTitle;

  /// Travel Archive UI message: homeSuggestionDraftHeadline.
  ///
  /// In en, this message translates to:
  /// **'Finish your memory'**
  String get homeSuggestionDraftHeadline;

  /// Travel Archive UI message: homeSuggestionDraftSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Continue where you left off.'**
  String get homeSuggestionDraftSubtitle;

  /// Travel Archive UI message: homeSuggestionOnThisDayTitle.
  ///
  /// In en, this message translates to:
  /// **'On this day'**
  String get homeSuggestionOnThisDayTitle;

  /// Travel Archive UI message: homeSuggestionOnThisDayHeadline.
  ///
  /// In en, this message translates to:
  /// **'{years} years ago'**
  String homeSuggestionOnThisDayHeadline(Object years);

  /// Travel Archive UI message: homeSuggestionTravelBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel book'**
  String get homeSuggestionTravelBookTitle;

  /// Travel Archive UI message: homeSuggestionTravelBookSubtitle.
  ///
  /// In en, this message translates to:
  /// **'{count} memories are ready for a book'**
  String homeSuggestionTravelBookSubtitle(int count);

  /// Travel Archive UI message: homeSuggestionImportTitle.
  ///
  /// In en, this message translates to:
  /// **'From your photos'**
  String get homeSuggestionImportTitle;

  /// Travel Archive UI message: homeSuggestionImportHeadline.
  ///
  /// In en, this message translates to:
  /// **'Create another memory'**
  String get homeSuggestionImportHeadline;

  /// Travel Archive UI message: homeSuggestionImportSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose photos from your library and review their locations.'**
  String get homeSuggestionImportSubtitle;

  /// Travel Archive UI message: homeSuggestionFirstTitle.
  ///
  /// In en, this message translates to:
  /// **'First memory'**
  String get homeSuggestionFirstTitle;

  /// Travel Archive UI message: homeSuggestionFirstHeadline.
  ///
  /// In en, this message translates to:
  /// **'Start with photos'**
  String get homeSuggestionFirstHeadline;

  /// Travel Archive UI message: homeSuggestionFirstSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose photos and review their locations.'**
  String get homeSuggestionFirstSubtitle;

  /// Travel Archive UI message: homeSuggestionCta.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get homeSuggestionCta;

  /// Travel Archive UI message: homeAtlasTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Footprints Around the World'**
  String get homeAtlasTitle;

  /// Travel Archive UI message: homeAtlasSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore the places you have visited and plan new routes.'**
  String get homeAtlasSubtitle;

  /// Travel Archive UI message: homeAtlasCta.
  ///
  /// In en, this message translates to:
  /// **'View Map'**
  String get homeAtlasCta;

  /// Travel Archive UI message: homeAtlasMetricCountries.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get homeAtlasMetricCountries;

  /// Travel Archive UI message: homeAtlasMetricDestinations.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get homeAtlasMetricDestinations;

  /// Travel Archive UI message: homeAtlasMetricPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get homeAtlasMetricPlaces;

  /// Travel Archive UI message: homeAtlasMetricExplored.
  ///
  /// In en, this message translates to:
  /// **'Explored'**
  String get homeAtlasMetricExplored;

  /// Travel Archive UI message: homeTravelBookCalloutCta.
  ///
  /// In en, this message translates to:
  /// **'Open trips'**
  String get homeTravelBookCalloutCta;

  /// Travel Archive UI message: homeTravelBookCalloutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Collect your memories into a personal digital book.'**
  String get homeTravelBookCalloutSubtitle;

  /// Travel Archive UI message: homeTravelBookCalloutTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel Book'**
  String get homeTravelBookCalloutTitle;

  /// Travel Archive UI message: Home Travel Books section title.
  ///
  /// In en, this message translates to:
  /// **'Travel Books'**
  String get homeTravelBooksTitle;

  /// Travel Archive UI message: primary action for the featured Travel Book.
  ///
  /// In en, this message translates to:
  /// **'Open book'**
  String get homeTravelBookOpen;

  /// Travel Archive UI message: action that opens the Travel Books library.
  ///
  /// In en, this message translates to:
  /// **'All books'**
  String get homeTravelBooksAll;

  /// Travel Archive UI message: empty featured Travel Book title.
  ///
  /// In en, this message translates to:
  /// **'No travel books yet'**
  String get homeTravelBookEmptyTitle;

  /// Travel Archive UI message: empty featured Travel Book explanation.
  ///
  /// In en, this message translates to:
  /// **'Turn a trip into a book you can return to.'**
  String get homeTravelBookEmptySubtitle;

  /// Travel Archive UI message: action that begins Travel Book creation.
  ///
  /// In en, this message translates to:
  /// **'Create a book'**
  String get homeTravelBookCreate;

  /// Travel Archive UI message: page count for one Travel Book.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {No pages} one {1 page} other {{count} pages}}'**
  String homeTravelBookPageCount(int count);

  /// Travel Archive UI message: Travel Books library introduction.
  ///
  /// In en, this message translates to:
  /// **'Every journey, collected in one place.'**
  String get travelBooksLibrarySubtitle;

  /// Travel Archive UI message: empty Travel Books library title.
  ///
  /// In en, this message translates to:
  /// **'No travel books yet'**
  String get travelBooksLibraryEmptyTitle;

  /// Travel Archive UI message: empty Travel Books library explanation.
  ///
  /// In en, this message translates to:
  /// **'Create a book from a trip and it will appear here.'**
  String get travelBooksLibraryEmptySubtitle;

  /// Placeholder for filtering the travel books library.
  ///
  /// In en, this message translates to:
  /// **'Search travel books'**
  String get travelBooksSearchHint;

  /// Empty state title after filtering the travel books library.
  ///
  /// In en, this message translates to:
  /// **'No matching travel books'**
  String get travelBooksSearchEmptyTitle;

  /// Empty state body after filtering the travel books library.
  ///
  /// In en, this message translates to:
  /// **'Try another title or clear the search.'**
  String get travelBooksSearchEmptySubtitle;

  /// Travel Archive UI message: homeTravelProgressDestinations.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get homeTravelProgressDestinations;

  /// Travel Archive UI message: homeTravelProgressCountriesVisited.
  ///
  /// In en, this message translates to:
  /// **'Countries Visited'**
  String get homeTravelProgressCountriesVisited;

  /// Travel Archive UI message: homeTravelProgressMemories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get homeTravelProgressMemories;

  /// Travel Archive UI message: homeTravelProgressPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get homeTravelProgressPlanned;

  /// Travel Archive UI message: homeTravelProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Your Travel Journey'**
  String get homeTravelProgressTitle;

  /// Travel Archive UI message: homeWishlistDestinations.
  ///
  /// In en, this message translates to:
  /// **'{count} destinations'**
  String homeWishlistDestinations(int count);

  /// Travel Archive UI message: homeWishlistMoreDestinations.
  ///
  /// In en, this message translates to:
  /// **'+{count} more destinations'**
  String homeWishlistMoreDestinations(int count);

  /// Travel Archive UI message: homeWishlistTitle.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get homeWishlistTitle;

  /// Travel Archive UI message: importAlbumSuffix.
  ///
  /// In en, this message translates to:
  /// **'from {albumName}'**
  String importAlbumSuffix(Object albumName);

  /// Localized label for the system all or recent photo album.
  ///
  /// In en, this message translates to:
  /// **'Recent'**
  String get importRecentAlbum;

  /// Travel Archive UI message: importChooseLocationFirst.
  ///
  /// In en, this message translates to:
  /// **'Choose a location before creating the memory.'**
  String get importChooseLocationFirst;

  /// Travel Archive UI message: importChooseManually.
  ///
  /// In en, this message translates to:
  /// **'Choose manually'**
  String get importChooseManually;

  /// Travel Archive UI message: importChoosePhotosSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select the photos that will form a memory together.'**
  String get importChoosePhotosSubtitle;

  /// Travel Archive UI message: importChoosePhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your photos'**
  String get importChoosePhotosTitle;

  /// Travel Archive UI message: importChoosePlace.
  ///
  /// In en, this message translates to:
  /// **'Confirm the place'**
  String get importChoosePlace;

  /// Travel Archive UI message: importClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get importClear;

  /// Accessible label for clearing a search query.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get searchClear;

  /// Travel Archive UI message: importContinueToAddMemory.
  ///
  /// In en, this message translates to:
  /// **'Continue editing your memory'**
  String get importContinueToAddMemory;

  /// Travel Archive UI message: importLocal.
  ///
  /// In en, this message translates to:
  /// **'Local'**
  String get importLocal;

  /// Opens the system flow to revise a limited photo-library grant.
  ///
  /// In en, this message translates to:
  /// **'Manage photo selection'**
  String get importManagePhotoSelection;

  /// Explains the limited photo-library grant on the import screen.
  ///
  /// In en, this message translates to:
  /// **'Only the photos you allowed are visible. You can change this selection here at any time.'**
  String get importLimitedPhotoAccessHint;

  /// Travel Archive UI message: importManual.
  ///
  /// In en, this message translates to:
  /// **'Manual'**
  String get importManual;

  /// Travel Archive UI message: importManualPickerCountries.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get importManualPickerCountries;

  /// Travel Archive UI message: importManualPickerHint.
  ///
  /// In en, this message translates to:
  /// **'Search countries, destinations, or places'**
  String get importManualPickerHint;

  /// Travel Archive UI message: importManualPickerNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching locations.'**
  String get importManualPickerNoResults;

  /// Travel Archive UI message: importManualPickerOnlinePlaces.
  ///
  /// In en, this message translates to:
  /// **'Online Places'**
  String get importManualPickerOnlinePlaces;

  /// Travel Archive UI message: importManualPickerDestinations.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get importManualPickerDestinations;

  /// Travel Archive UI message: importManualPickerPois.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get importManualPickerPois;

  /// Travel Archive UI message: importManualPickerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose the country, destination, or place for this memory.'**
  String get importManualPickerSubtitle;

  /// Travel Archive UI message: importManualPickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a place'**
  String get importManualPickerTitle;

  /// Travel Archive UI message: importMatchErrorTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby places couldn\'t be loaded'**
  String get importMatchErrorTitle;

  /// Travel Archive UI message: importMatched.
  ///
  /// In en, this message translates to:
  /// **'Matched'**
  String get importMatched;

  /// Travel Archive UI message: importMatchingPlaces.
  ///
  /// In en, this message translates to:
  /// **'Finding nearby places…'**
  String get importMatchingPlaces;

  /// Explains that multiple GPS areas contribute suggestions but import still creates one memory.
  ///
  /// In en, this message translates to:
  /// **'These photos contain {count} locations. The place you choose applies to the whole memory.'**
  String importMultipleGpsSuggestions(int count);

  /// Travel Archive UI message: importMetaDefaultDate.
  ///
  /// In en, this message translates to:
  /// **'Default date'**
  String get importMetaDefaultDate;

  /// Travel Archive UI message: importMetaGpsPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos with a location'**
  String get importMetaGpsPhotos;

  /// Travel Archive UI message: importMetaPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get importMetaPhotos;

  /// Travel Archive UI message: importMixedLocationsWarning.
  ///
  /// In en, this message translates to:
  /// **'These photos contain more than one location. The first is suggested, and you can choose another.'**
  String get importMixedLocationsWarning;

  /// Travel Archive UI message: importNoGpsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'These photos do not include a location. Choose the memory’s place to continue.'**
  String get importNoGpsSubtitle;

  /// Travel Archive UI message: importNoGpsTitle.
  ///
  /// In en, this message translates to:
  /// **'Location not found'**
  String get importNoGpsTitle;

  /// Travel Archive UI message: importNoPhotosInAlbum.
  ///
  /// In en, this message translates to:
  /// **'No photos found in this album.'**
  String get importNoPhotosInAlbum;

  /// Travel Archive UI message: importNoPlacesInRadius.
  ///
  /// In en, this message translates to:
  /// **'No places found within the selected radius. Try another radius or pick the location manually.'**
  String get importNoPlacesInRadius;

  /// Non-blocking import notice when only some GPS suggestion lookups fail.
  ///
  /// In en, this message translates to:
  /// **'Some nearby places couldn\'t be loaded. You can choose a place manually.'**
  String get importSomeSuggestionsUnavailable;

  /// Travel Archive UI message: importPermissionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You choose which photos to import. Location and date are read only on your device.'**
  String get importPermissionSubtitle;

  /// Travel Archive UI message: importPermissionTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo access'**
  String get importPermissionTitle;

  /// Travel Archive UI message: importPhotosSelectedLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} photos selected{albumSuffix}'**
  String importPhotosSelectedLabel(int count, Object albumSuffix);

  /// Travel Archive UI message: importPickManually.
  ///
  /// In en, this message translates to:
  /// **'Pick manually'**
  String get importPickManually;

  /// Travel Archive UI message: importPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing import...'**
  String get importPreparing;

  /// Shows how many selected GPS photos contributed a place suggestion.
  ///
  /// In en, this message translates to:
  /// **'Photos: {photos} · Locations: {groups}'**
  String importCandidateSourcePhotos(int photos, int groups);

  /// Travel Archive UI message: importReadError.
  ///
  /// In en, this message translates to:
  /// **'Selected photos could not be read.'**
  String get importReadError;

  /// Travel Archive UI message: importSelectLocation.
  ///
  /// In en, this message translates to:
  /// **'Select location'**
  String get importSelectLocation;

  /// Travel Archive UI message: importSelectedPhotos.
  ///
  /// In en, this message translates to:
  /// **'Selected photos'**
  String get importSelectedPhotos;

  /// Travel Archive UI message: importTitle.
  ///
  /// In en, this message translates to:
  /// **'Import memories'**
  String get importTitle;

  /// Travel Archive Import Memories message: importPromiseTitle.
  ///
  /// In en, this message translates to:
  /// **'Bring your life with you'**
  String get importPromiseTitle;

  /// Travel Archive Import Memories message: importPromiseBody.
  ///
  /// In en, this message translates to:
  /// **'Choose the photos that matter. Travel Archive checks them first, shows the planned memories, and adds nothing until you approve.'**
  String get importPromiseBody;

  /// Travel Archive Import Memories message: importTrustReview.
  ///
  /// In en, this message translates to:
  /// **'Review every planned memory before it is added'**
  String get importTrustReview;

  /// Travel Archive Import Memories message: importTrustDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Photos already in Travel Archive are skipped'**
  String get importTrustDuplicates;

  /// Travel Archive Import Memories message: importTrustExistingSafe.
  ///
  /// In en, this message translates to:
  /// **'Existing memories are never replaced or edited'**
  String get importTrustExistingSafe;

  /// Travel Archive Import Memories message: importChooseSource.
  ///
  /// In en, this message translates to:
  /// **'Choose where to begin'**
  String get importChooseSource;

  /// Travel Archive Import Memories message: importSourceSystemTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose photos'**
  String get importSourceSystemTitle;

  /// Travel Archive Import Memories message: importSourceSystemSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use your phone’s private photo picker'**
  String get importSourceSystemSubtitle;

  /// Travel Archive Import Memories message: importSourceLibraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Browse albums'**
  String get importSourceLibraryTitle;

  /// Travel Archive Import Memories message: importSourceLibrarySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select an album, a date range, or a large group'**
  String get importSourceLibrarySubtitle;

  /// Travel Archive Import Memories message: importSourceFilesTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose image files'**
  String get importSourceFilesTitle;

  /// Travel Archive Import Memories message: importSourceFilesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Open images from Files or a connected provider'**
  String get importSourceFilesSubtitle;

  /// Travel Archive Import Memories message: importPrivateProcessingNote.
  ///
  /// In en, this message translates to:
  /// **'Dates, locations, and duplicates are checked on this device. Source files are never changed.'**
  String get importPrivateProcessingNote;

  /// Travel Archive Import Memories message: importHistoryAction.
  ///
  /// In en, this message translates to:
  /// **'Import history'**
  String get importHistoryAction;

  /// Travel Archive Import Memories message: importHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Import history'**
  String get importHistoryTitle;

  /// Travel Archive Import Memories message: importHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'Completed imports will appear here with their results and safe undo options.'**
  String get importHistoryEmpty;

  /// Travel Archive Import Memories message: importHistorySummary.
  ///
  /// In en, this message translates to:
  /// **'{memories} memories · {photos} photos'**
  String importHistorySummary(int memories, int photos);

  /// Travel Archive Import Memories message: importHistoryUndone.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get importHistoryUndone;

  /// Travel Archive Import Memories message: importLibraryAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Browse your photo library'**
  String get importLibraryAccessTitle;

  /// Travel Archive Import Memories message: importLibraryAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Access is used only while you browse albums here. You can choose a few photos without library access by going back.'**
  String get importLibraryAccessBody;

  /// Travel Archive Import Memories message: importDateRangeAction.
  ///
  /// In en, this message translates to:
  /// **'Date range'**
  String get importDateRangeAction;

  /// Travel Archive Import Memories message: importSelectAlbumAction.
  ///
  /// In en, this message translates to:
  /// **'Select album'**
  String get importSelectAlbumAction;

  /// Travel Archive Import Memories message: importPhotoSelectionSemantic.
  ///
  /// In en, this message translates to:
  /// **'Photo {position}, selected: {selected}'**
  String importPhotoSelectionSemantic(int position, bool selected);

  /// Travel Archive Import Memories message: importAnalysisTitle.
  ///
  /// In en, this message translates to:
  /// **'Checking your photos'**
  String get importAnalysisTitle;

  /// Travel Archive Import Memories message: importAnalysisBody.
  ///
  /// In en, this message translates to:
  /// **'Reading dates and locations, checking file safety, and finding photos already in Travel Archive.'**
  String get importAnalysisBody;

  /// Travel Archive Import Memories message: importAnalysisProgress.
  ///
  /// In en, this message translates to:
  /// **'Checked {completed} of {total}'**
  String importAnalysisProgress(int completed, int total);

  /// Travel Archive Import Memories message: importPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Your import is ready to review'**
  String get importPreviewTitle;

  /// Travel Archive Import Memories message: importPreviewBody.
  ///
  /// In en, this message translates to:
  /// **'Adjust how photos become memories, choose an optional trip, and leave out anything you do not want.'**
  String get importPreviewBody;

  /// Travel Archive Import Memories message: importSummaryMemories.
  ///
  /// In en, this message translates to:
  /// **'Memories to create'**
  String get importSummaryMemories;

  /// Travel Archive Import Memories message: importSummaryNewPhotos.
  ///
  /// In en, this message translates to:
  /// **'New photos'**
  String get importSummaryNewPhotos;

  /// Travel Archive Import Memories message: importSummaryDuplicates.
  ///
  /// In en, this message translates to:
  /// **'Duplicates skipped'**
  String get importSummaryDuplicates;

  /// Travel Archive Import Memories message: importSummaryStorage.
  ///
  /// In en, this message translates to:
  /// **'Estimated storage'**
  String get importSummaryStorage;

  /// Travel Archive Import Memories message: importGroupingTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn photos into'**
  String get importGroupingTitle;

  /// Travel Archive Import Memories message: importGroupingHelp.
  ///
  /// In en, this message translates to:
  /// **'Recommended groups use time and distance'**
  String get importGroupingHelp;

  /// Travel Archive Import Memories message: importGroupingEvents.
  ///
  /// In en, this message translates to:
  /// **'Suggested events'**
  String get importGroupingEvents;

  /// Travel Archive Import Memories message: importGroupingDays.
  ///
  /// In en, this message translates to:
  /// **'One memory per day'**
  String get importGroupingDays;

  /// Travel Archive Import Memories message: importGroupingIndividual.
  ///
  /// In en, this message translates to:
  /// **'One memory per photo'**
  String get importGroupingIndividual;

  /// Travel Archive Import Memories message: importDestinationTitle.
  ///
  /// In en, this message translates to:
  /// **'Add to trip'**
  String get importDestinationTitle;

  /// Travel Archive Import Memories message: importNoTrip.
  ///
  /// In en, this message translates to:
  /// **'No trip — keep in Memories'**
  String get importNoTrip;

  /// Travel Archive Import Memories message: importNeedsAttention.
  ///
  /// In en, this message translates to:
  /// **'A few details to know'**
  String get importNeedsAttention;

  /// Travel Archive Import Memories message: importLowConfidenceDates.
  ///
  /// In en, this message translates to:
  /// **'{count} photos use the file date because no capture date was found.'**
  String importLowConfidenceDates(int count);

  /// Travel Archive Import Memories message: importMissingLocations.
  ///
  /// In en, this message translates to:
  /// **'{count} photos have no location. They can still be imported.'**
  String importMissingLocations(int count);

  /// Travel Archive Import Memories message: importUnsupportedItems.
  ///
  /// In en, this message translates to:
  /// **'{count} files cannot be read safely and will be left out.'**
  String importUnsupportedItems(int count);

  /// Travel Archive Import Memories message: importPlannedMemories.
  ///
  /// In en, this message translates to:
  /// **'Planned memories'**
  String get importPlannedMemories;

  /// Travel Archive Import Memories message: importExistingSafeBody.
  ///
  /// In en, this message translates to:
  /// **'Only the checked groups below will be added. Your current memories stay unchanged.'**
  String get importExistingSafeBody;

  /// Travel Archive Import Memories message: importGroupPhotoCount.
  ///
  /// In en, this message translates to:
  /// **'{count} new photos'**
  String importGroupPhotoCount(int count);

  /// Travel Archive Import Memories message: importEditMemoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Review memory'**
  String get importEditMemoryTitle;

  /// Travel Archive Import Memories message: importMemoryTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Title (optional)'**
  String get importMemoryTitleLabel;

  /// Travel Archive Import Memories message: importMemoryDateLabel.
  ///
  /// In en, this message translates to:
  /// **'Memory date'**
  String get importMemoryDateLabel;

  /// Travel Archive Import Memories message: importUseSuggestedPlace.
  ///
  /// In en, this message translates to:
  /// **'Use suggested place'**
  String get importUseSuggestedPlace;

  /// Travel Archive Import Memories message: importActionCount.
  ///
  /// In en, this message translates to:
  /// **'Import {memories} memories · {photos} photos'**
  String importActionCount(int memories, int photos);

  /// Travel Archive Import Memories message: importProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Adding your memories'**
  String get importProgressTitle;

  /// Travel Archive Import Memories message: importCommitProgress.
  ///
  /// In en, this message translates to:
  /// **'Created {completed} of {total} memories'**
  String importCommitProgress(int completed, int total);

  /// Travel Archive Import Memories message: importCancelMeaning.
  ///
  /// In en, this message translates to:
  /// **'You can stop after the current memory. Memories already added will stay available and can be undone from the result.'**
  String get importCancelMeaning;

  /// Travel Archive Import Memories message: importCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Your memories are here'**
  String get importCompleteTitle;

  /// Travel Archive Import Memories message: importPartialTitle.
  ///
  /// In en, this message translates to:
  /// **'Import stopped safely'**
  String get importPartialTitle;

  /// Travel Archive Import Memories message: importCompleteSummary.
  ///
  /// In en, this message translates to:
  /// **'{memories} memories with {photos} photos were added.'**
  String importCompleteSummary(int memories, int photos);

  /// Travel Archive Import Memories message: importDuplicatesSkipped.
  ///
  /// In en, this message translates to:
  /// **'{count} photos already existed and were skipped.'**
  String importDuplicatesSkipped(int count);

  /// Travel Archive Import Memories message: importFailedItems.
  ///
  /// In en, this message translates to:
  /// **'{count} photos could not be added. No existing memories were changed.'**
  String importFailedItems(int count);

  /// Travel Archive Import Memories message: importViewMemories.
  ///
  /// In en, this message translates to:
  /// **'View imported memories'**
  String get importViewMemories;

  /// Travel Archive Import Memories message: importUndoAction.
  ///
  /// In en, this message translates to:
  /// **'Undo this import'**
  String get importUndoAction;

  /// Travel Archive Import Memories message: importUndoing.
  ///
  /// In en, this message translates to:
  /// **'Undoing import…'**
  String get importUndoing;

  /// Travel Archive Import Memories message: importUndoComplete.
  ///
  /// In en, this message translates to:
  /// **'The imported memories were moved to Trash.'**
  String get importUndoComplete;

  /// Travel Archive Import Memories message: importUndoProtected.
  ///
  /// In en, this message translates to:
  /// **'{undone} memories were undone. {protected} changed or unavailable memories were kept safe.'**
  String importUndoProtected(int undone, int protected);

  /// Travel Archive Import Memories message: importMoreAction.
  ///
  /// In en, this message translates to:
  /// **'Import more'**
  String get importMoreAction;

  /// Travel Archive Import Memories message: importErrorTooMany.
  ///
  /// In en, this message translates to:
  /// **'Choose fewer than 5,000 photos at a time.'**
  String get importErrorTooMany;

  /// Travel Archive Import Memories message: importErrorTotalTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This selection is too large to prepare safely. Choose a smaller album or date range.'**
  String get importErrorTotalTooLarge;

  /// Travel Archive Import Memories message: importErrorBusy.
  ///
  /// In en, this message translates to:
  /// **'Another data operation is running. Try the import again when it finishes.'**
  String get importErrorBusy;

  /// Travel Archive Import Memories message: importErrorGeneric.
  ///
  /// In en, this message translates to:
  /// **'These photos could not be prepared safely. Nothing was added.'**
  String get importErrorGeneric;

  /// Travel Archive Import Memories message: importErrorStorageUnknown.
  ///
  /// In en, this message translates to:
  /// **'Available storage could not be verified, so the import did not start. Free some space and try again.'**
  String get importErrorStorageUnknown;

  /// Travel Archive Import Memories message: importErrorStorageInsufficient.
  ///
  /// In en, this message translates to:
  /// **'There is not enough free storage for this import. Choose fewer photos or free some space.'**
  String get importErrorStorageInsufficient;

  /// Travel Archive UI message: importToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get importToday;

  /// Travel Archive UI message: importUsePhotos.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {Continue with 1 photo} other {Continue with {count} photos}}'**
  String importUsePhotos(int count);

  /// Travel Archive UI message: memoryDetailNotFound.
  ///
  /// In en, this message translates to:
  /// **'Memory could not be found.'**
  String get memoryDetailNotFound;

  /// Travel Archive UI message: memoryDetailOpenPlace.
  ///
  /// In en, this message translates to:
  /// **'Open place'**
  String get memoryDetailOpenPlace;

  /// Travel Archive UI message: memoryFeedAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get memoryFeedAll;

  /// Travel Archive UI message: memoryFeedApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get memoryFeedApply;

  /// Travel Archive UI message: memoryFeedClearFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get memoryFeedClearFilter;

  /// Travel Archive UI message: memoryFeedEmpty.
  ///
  /// In en, this message translates to:
  /// **'No memories yet'**
  String get memoryFeedEmpty;

  /// Travel Archive UI message: memoryFeedEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start exploring and add your first memory.'**
  String get memoryFeedEmptySubtitle;

  /// Travel Archive UI message: memoryFeedEmptyTagged.
  ///
  /// In en, this message translates to:
  /// **'No memories match this tag'**
  String get memoryFeedEmptyTagged;

  /// Travel Archive UI message: memoryFeedFilterByTag.
  ///
  /// In en, this message translates to:
  /// **'Filter by tag'**
  String get memoryFeedFilterByTag;

  /// Travel Archive UI message: memoryFeedHighestRated.
  ///
  /// In en, this message translates to:
  /// **'Highest rated'**
  String get memoryFeedHighestRated;

  /// Travel Archive UI message: memoryFeedNewestFirst.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get memoryFeedNewestFirst;

  /// Travel Archive UI message: memoryFeedOldestFirst.
  ///
  /// In en, this message translates to:
  /// **'Oldest first'**
  String get memoryFeedOldestFirst;

  /// Travel Archive UI message: memoryFeedSortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get memoryFeedSortBy;

  /// Travel Archive UI message: memoryFeedTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory timeline'**
  String get memoryFeedTitle;

  /// Travel Archive UI message: memoriesFeedActionTitle.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get memoriesFeedActionTitle;

  /// Travel Archive UI message: memoriesFeedActionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse every saved memory.'**
  String get memoriesFeedActionSubtitle;

  /// Travel Archive UI message: memoriesFutureNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'Your memory archive'**
  String get memoriesFutureNoteTitle;

  /// Travel Archive UI message: memoriesFutureNoteSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Featured memories, albums, and stories appear here.'**
  String get memoriesFutureNoteSubtitle;

  /// Travel Archive UI message: memoriesGalleryActionTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo gallery'**
  String get memoriesGalleryActionTitle;

  /// Travel Archive UI message: memoriesGalleryActionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse your saved photos.'**
  String get memoriesGalleryActionSubtitle;

  /// Travel Archive UI message: memoriesSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search memories'**
  String get memoriesSearchTooltip;

  /// Travel Archive UI message: memoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Memories, photos, trips, travel books and insights — together in one personal archive.'**
  String get memoriesSubtitle;

  /// Travel Archive UI message: memoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get memoriesTitle;

  /// Travel Archive UI message: navAtlas.
  ///
  /// In en, this message translates to:
  /// **'Atlas'**
  String get navAtlas;

  /// Travel Archive UI message: navGlobe.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navGlobe;

  /// Travel Archive UI message: navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// Travel Archive UI message: navMemories.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get navMemories;

  /// Travel Archive UI message: navNearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get navNearby;

  /// Travel Archive UI message: navSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get navSearch;

  /// Travel Archive UI message: navStats.
  ///
  /// In en, this message translates to:
  /// **'Insights'**
  String get navStats;

  /// Travel Archive UI message: nearbyLoadingLocation.
  ///
  /// In en, this message translates to:
  /// **'Getting your location…'**
  String get nearbyLoadingLocation;

  /// Travel Archive UI message: nearbyOpenLocationSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Location Settings'**
  String get nearbyOpenLocationSettings;

  /// Travel Archive UI message: nearbyRecenterTooltip.
  ///
  /// In en, this message translates to:
  /// **'Recenter and refresh'**
  String get nearbyRecenterTooltip;

  /// Travel Archive UI message: nearbyRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Refresh failed: {error}'**
  String nearbyRefreshFailed(Object error);

  /// Travel Archive UI message: nearbyPermissionUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location access is off'**
  String get nearbyPermissionUnavailable;

  /// Travel Archive UI message: nearbyGpsTimeout.
  ///
  /// In en, this message translates to:
  /// **'Your location is taking longer than expected. Move near a window and try again.'**
  String get nearbyGpsTimeout;

  /// Travel Archive UI message: nearbyRefreshLocationFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not refresh your location.'**
  String get nearbyRefreshLocationFailed;

  /// Travel Archive UI message: nearbySheetAddMemory.
  ///
  /// In en, this message translates to:
  /// **'Add memory'**
  String get nearbySheetAddMemory;

  /// Travel Archive UI message: nearbySheetAlreadySaved.
  ///
  /// In en, this message translates to:
  /// **'{name} is already saved.'**
  String nearbySheetAlreadySaved(Object name);

  /// Travel Archive UI message: nearbySheetAlreadyWishlisted.
  ///
  /// In en, this message translates to:
  /// **'Already on your wishlist: {name}'**
  String nearbySheetAlreadyWishlisted(Object name);

  /// Travel Archive UI message: nearbySheetCollapse.
  ///
  /// In en, this message translates to:
  /// **'Collapse'**
  String get nearbySheetCollapse;

  /// Travel Archive UI message: nearbySheetDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get nearbySheetDirections;

  /// Travel Archive UI message: nearbySheetDirectionsExternalMessage.
  ///
  /// In en, this message translates to:
  /// **'Walking directions will open in another maps app with your current location and the destination coordinates.'**
  String get nearbySheetDirectionsExternalMessage;

  /// Travel Archive UI message: nearbySheetDirectionsFailed.
  ///
  /// In en, this message translates to:
  /// **'Directions failed: {error}'**
  String nearbySheetDirectionsFailed(Object error);

  /// Travel Archive UI message: nearbySheetEmpty.
  ///
  /// In en, this message translates to:
  /// **'No places found nearby'**
  String get nearbySheetEmpty;

  /// Travel Archive UI message: nearbySheetExpand.
  ///
  /// In en, this message translates to:
  /// **'Expand'**
  String get nearbySheetExpand;

  /// Travel Archive UI message: nearbySheetFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 place found} other {{count} places found}}'**
  String nearbySheetFound(int count);

  /// Travel Archive UI message: nearbySheetMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get nearbySheetMemory;

  /// Travel Archive UI message: nearbySheetNoMapsApp.
  ///
  /// In en, this message translates to:
  /// **'No maps app available for directions.'**
  String get nearbySheetNoMapsApp;

  /// Travel Archive UI message: nearbySheetOpenMemoryFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open memory form: {error}'**
  String nearbySheetOpenMemoryFailed(Object error);

  /// Travel Archive UI message: nearbySheetRefreshTooltip.
  ///
  /// In en, this message translates to:
  /// **'Refresh nearby places'**
  String get nearbySheetRefreshTooltip;

  /// Travel Archive UI message: nearbySheetRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get nearbySheetRetry;

  /// Travel Archive UI message: nearbySheetSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get nearbySheetSave;

  /// Travel Archive UI message: nearbySheetSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Save failed: {error}'**
  String nearbySheetSaveFailed(Object error);

  /// Travel Archive UI message: nearbySheetSaved.
  ///
  /// In en, this message translates to:
  /// **'{name} saved.'**
  String nearbySheetSaved(Object name);

  /// Travel Archive UI message: nearbySheetSavedAction.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get nearbySheetSavedAction;

  /// Travel Archive UI message: nearbySheetStatusMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get nearbySheetStatusMemory;

  /// Travel Archive UI message: nearbySheetStatusWishlist.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get nearbySheetStatusWishlist;

  /// Travel Archive UI message: nearbySheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby places'**
  String get nearbySheetTitle;

  /// Travel Archive UI message: nearbySheetWishlist.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get nearbySheetWishlist;

  /// Travel Archive UI message: nearbySheetWishlistFailed.
  ///
  /// In en, this message translates to:
  /// **'Wishlist failed: {error}'**
  String nearbySheetWishlistFailed(Object error);

  /// Travel Archive UI message: nearbySheetWishlisted.
  ///
  /// In en, this message translates to:
  /// **'Added to your wishlist: {name}'**
  String nearbySheetWishlisted(Object name);

  /// Travel Archive UI message: nearbySheetWishlistedAction.
  ///
  /// In en, this message translates to:
  /// **'Wishlisted'**
  String get nearbySheetWishlistedAction;

  /// Travel Archive UI message: nearbyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get nearbyTitle;

  /// Compact label for adding a place from Nearby.
  ///
  /// In en, this message translates to:
  /// **'Add place'**
  String get nearbyAddPlace;

  /// Label for enabling compass-based user-location tracking in Nearby.
  ///
  /// In en, this message translates to:
  /// **'Heading mode'**
  String get nearbyHeadingMode;

  /// Label for refreshing Nearby results within the visible map viewport.
  ///
  /// In en, this message translates to:
  /// **'Search this area'**
  String get nearbySearchThisArea;

  /// Travel Archive UI message: onThisDayEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Once you add memories, they will show up here on future anniversaries.'**
  String get onThisDayEmptySubtitle;

  /// Travel Archive UI message: onThisDayEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No memories from this day'**
  String get onThisDayEmptyTitle;

  /// Travel Archive UI message: onThisDayExploreAdd.
  ///
  /// In en, this message translates to:
  /// **'Explore and add memories'**
  String get onThisDayExploreAdd;

  /// Travel Archive UI message: onThisDayTitle.
  ///
  /// In en, this message translates to:
  /// **'On this day'**
  String get onThisDayTitle;

  /// Travel Archive UI message: onboardingGetStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get onboardingGetStarted;

  /// Travel Archive UI message: onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// Travel Archive UI message: onboardingPage1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Mark the places you have been and keep the memories tied to them.'**
  String get onboardingPage1Subtitle;

  /// Travel Archive UI message: onboardingPage1Title.
  ///
  /// In en, this message translates to:
  /// **'Your life on the map'**
  String get onboardingPage1Title;

  /// Travel Archive UI message: onboardingPage2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Find nearby places, save them, or turn the moment into a memory in seconds.'**
  String get onboardingPage2Subtitle;

  /// Travel Archive UI message: onboardingPage2Title.
  ///
  /// In en, this message translates to:
  /// **'See what is around you'**
  String get onboardingPage2Title;

  /// Travel Archive UI message: onboardingPage3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Everything stays on this device unless you choose to back it up or share it.'**
  String get onboardingPage3Subtitle;

  /// Travel Archive UI message: onboardingPage3Title.
  ///
  /// In en, this message translates to:
  /// **'Your memories stay private'**
  String get onboardingPage3Title;

  /// Travel Archive UI message: onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// Travel Archive UI message: poiAddFirstMemory.
  ///
  /// In en, this message translates to:
  /// **'Add your first memory for this place.'**
  String get poiAddFirstMemory;

  /// Travel Archive UI message: poiAddMemory.
  ///
  /// In en, this message translates to:
  /// **'Add memory'**
  String get poiAddMemory;

  /// Travel Archive UI message: poiAddedByYou.
  ///
  /// In en, this message translates to:
  /// **'Added by you'**
  String get poiAddedByYou;

  /// Travel Archive UI message: poiDeletePlace.
  ///
  /// In en, this message translates to:
  /// **'Move place to Trash?'**
  String get poiDeletePlace;

  /// Travel Archive UI message: poiDeletePlaceMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete \"{name}\"? All memories and photos will be lost.'**
  String poiDeletePlaceMessage(Object name);

  /// Travel Archive UI message: poiFromTouristDatabase.
  ///
  /// In en, this message translates to:
  /// **'From tourist database'**
  String get poiFromTouristDatabase;

  /// Travel Archive UI message: poiLoadingOnlineDetails.
  ///
  /// In en, this message translates to:
  /// **'Loading online details...'**
  String get poiLoadingOnlineDetails;

  /// Travel Archive UI message: poiLoadingDetails.
  ///
  /// In en, this message translates to:
  /// **'Loading details…'**
  String get poiLoadingDetails;

  /// Travel Archive UI message: poiMemories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get poiMemories;

  /// Travel Archive UI message: poiNoCachedDescriptionTitle.
  ///
  /// In en, this message translates to:
  /// **'No cached place description yet.'**
  String get poiNoCachedDescriptionTitle;

  /// Travel Archive UI message: poiNoCachedDescriptionBody.
  ///
  /// In en, this message translates to:
  /// **'Connect to load more details from online sources.'**
  String get poiNoCachedDescriptionBody;

  /// Travel Archive UI message: poiNoMemoriesYet.
  ///
  /// In en, this message translates to:
  /// **'No memories yet'**
  String get poiNoMemoriesYet;

  /// Travel Archive UI message: poiPhotosCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 photo} other {{count} photos}}'**
  String poiPhotosCount(int count);

  /// Travel Archive UI message: poiPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get poiPlanned;

  /// Travel Archive UI message: poiQuickAdd.
  ///
  /// In en, this message translates to:
  /// **'Quick Save'**
  String get poiQuickAdd;

  /// Travel Archive UI message: poiReadMore.
  ///
  /// In en, this message translates to:
  /// **'Read more'**
  String get poiReadMore;

  /// Travel Archive UI message: poiShowLess.
  ///
  /// In en, this message translates to:
  /// **'Show less'**
  String get poiShowLess;

  /// Travel Archive UI message: poiVisitPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Visit plan'**
  String get poiVisitPlanTitle;

  /// Travel Archive UI message: statusPropagationChanged.
  ///
  /// In en, this message translates to:
  /// **'{name} → {status}'**
  String statusPropagationChanged(Object name, Object status);

  /// Travel Archive UI message: statusPropagationBlockedDowngrade.
  ///
  /// In en, this message translates to:
  /// **'You can\'t change {currentStatus} to {targetStatus}.'**
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  );

  /// Travel Archive UI message: statusPropagationBlockedPlaceHasMemories.
  ///
  /// In en, this message translates to:
  /// **'{placeName} has memories, so its status can\'t be cleared.'**
  String statusPropagationBlockedPlaceHasMemories(Object placeName);

  /// Travel Archive UI message: poiTouristSpot.
  ///
  /// In en, this message translates to:
  /// **'Tourist Spot'**
  String get poiTouristSpot;

  /// Travel Archive UI message: poiTypeFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get poiTypeFood;

  /// Travel Archive UI message: poiTypeGeneral.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get poiTypeGeneral;

  /// Travel Archive UI message: poiTypeLandmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark'**
  String get poiTypeLandmark;

  /// Travel Archive UI message: poiTypeMarket.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get poiTypeMarket;

  /// Travel Archive UI message: poiTypeMonument.
  ///
  /// In en, this message translates to:
  /// **'Monument'**
  String get poiTypeMonument;

  /// Travel Archive UI message: poiTypeMuseum.
  ///
  /// In en, this message translates to:
  /// **'Museum'**
  String get poiTypeMuseum;

  /// Travel Archive UI message: poiTypeNature.
  ///
  /// In en, this message translates to:
  /// **'Nature'**
  String get poiTypeNature;

  /// Travel Archive UI message: poiTypeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get poiTypeOther;

  /// Travel Archive UI message: poiTypePark.
  ///
  /// In en, this message translates to:
  /// **'Park'**
  String get poiTypePark;

  /// Travel Archive UI message: poiTypePlaceMemoryAnchor.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get poiTypePlaceMemoryAnchor;

  /// Travel Archive UI message: poiTypeReligious.
  ///
  /// In en, this message translates to:
  /// **'Religious'**
  String get poiTypeReligious;

  /// Travel Archive UI message: poiVisited.
  ///
  /// In en, this message translates to:
  /// **'Visited'**
  String get poiVisited;

  /// Travel Archive UI message: poiWishlist.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get poiWishlist;

  /// Travel Archive UI message: quickAddAutoTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Created automatically from the place name.'**
  String get quickAddAutoTitleHint;

  /// Action that expands quick capture into the detailed memory composer.
  ///
  /// In en, this message translates to:
  /// **'Add details'**
  String get quickAddAddDetails;

  /// Travel Archive UI message: quickAddAutoTitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved as'**
  String get quickAddAutoTitleLabel;

  /// Travel Archive UI message: quickAddChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change'**
  String get quickAddChangePhoto;

  /// Travel Archive UI message: quickAddChooseFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get quickAddChooseFromGallery;

  /// Travel Archive UI message: quickAddChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get quickAddChoosePhoto;

  /// Travel Archive UI message: quickAddDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get quickAddDefaultTitle;

  /// Travel Archive UI message: quickAddNoteHelper.
  ///
  /// In en, this message translates to:
  /// **'A short note is enough.'**
  String get quickAddNoteHelper;

  /// Travel Archive UI message: quickAddNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note (optional)'**
  String get quickAddNoteHint;

  /// Travel Archive UI message: quickAddNoteTitle.
  ///
  /// In en, this message translates to:
  /// **'What happened?'**
  String get quickAddNoteTitle;

  /// Travel Archive UI message: quickAddPhotoHint.
  ///
  /// In en, this message translates to:
  /// **'Add a photo (optional)'**
  String get quickAddPhotoHint;

  /// Travel Archive UI message: quickAddPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get quickAddPhotoTitle;

  /// Travel Archive UI message: quickAddRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get quickAddRating;

  /// Travel Archive UI message: quickAddRatingTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick rating'**
  String get quickAddRatingTitle;

  /// Travel Archive UI message: quickAddRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get quickAddRemovePhoto;

  /// Travel Archive UI message: quickAddSaveMemory.
  ///
  /// In en, this message translates to:
  /// **'Save memory'**
  String get quickAddSaveMemory;

  /// Travel Archive UI message: quickAddSaved.
  ///
  /// In en, this message translates to:
  /// **'Memory saved.'**
  String get quickAddSaved;

  /// Travel Archive UI message: quickAddSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get quickAddSaving;

  /// Travel Archive UI message: quickAddSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save the moment now. Add details later.'**
  String get quickAddSubtitle;

  /// Travel Archive UI message: quickAddTags.
  ///
  /// In en, this message translates to:
  /// **'Quick tags'**
  String get quickAddTags;

  /// Travel Archive UI message: quickAddTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get quickAddTakePhoto;

  /// Travel Archive UI message: quickAddTitle.
  ///
  /// In en, this message translates to:
  /// **'Quick Save'**
  String get quickAddTitle;

  /// Travel Archive UI message: quickMemorySheetNoDestinations.
  ///
  /// In en, this message translates to:
  /// **'No destinations found'**
  String get quickMemorySheetNoDestinations;

  /// Travel Archive UI message: quickMemorySheetNoPois.
  ///
  /// In en, this message translates to:
  /// **'No places found'**
  String get quickMemorySheetNoPois;

  /// Travel Archive UI message: quickMemorySheetSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search destinations or places'**
  String get quickMemorySheetSearchHint;

  /// Travel Archive UI message: quickMemorySheetSelectLocationFirst.
  ///
  /// In en, this message translates to:
  /// **'Select a country or destination first.'**
  String get quickMemorySheetSelectLocationFirst;

  /// Travel Archive UI message: quickMemorySheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Add memory'**
  String get quickMemorySheetTitle;

  /// Title at the POI level of the memory place picker.
  ///
  /// In en, this message translates to:
  /// **'Choose a place'**
  String get memoryPlacePickerPlaceTitle;

  /// Title at the destination level of the memory place picker.
  ///
  /// In en, this message translates to:
  /// **'Choose a destination'**
  String get memoryPlacePickerDestinationTitle;

  /// Title at the country level of the memory place picker.
  ///
  /// In en, this message translates to:
  /// **'Choose a country'**
  String get memoryPlacePickerCountryTitle;

  /// Subtitle at the root level of the memory place picker.
  ///
  /// In en, this message translates to:
  /// **'Worldwide'**
  String get memoryPlacePickerWorldSubtitle;

  /// Travel Archive UI message: quickMemorySheetWithoutPoi.
  ///
  /// In en, this message translates to:
  /// **'Add without a place'**
  String get quickMemorySheetWithoutPoi;

  /// Travel Archive UI message: quickMemorySheetWithoutPoiHint.
  ///
  /// In en, this message translates to:
  /// **'Choose a place, add a new one, or continue without one.'**
  String get quickMemorySheetWithoutPoiHint;

  /// Travel Archive UI message: searchCouldNotOpenPlace.
  ///
  /// In en, this message translates to:
  /// **'Could not open place: {error}'**
  String searchCouldNotOpenPlace(Object error);

  /// Travel Archive UI message: searchCountriesLabel.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get searchCountriesLabel;

  /// Travel Archive UI message: searchCountryNotFound.
  ///
  /// In en, this message translates to:
  /// **'Country {countryId} not found'**
  String searchCountryNotFound(Object countryId);

  /// Travel Archive UI message: searchDiscoveryTip.
  ///
  /// In en, this message translates to:
  /// **'Searching your archive and map.'**
  String get searchDiscoveryTip;

  /// Travel Archive UI message: searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search memories, trips, destinations, or places'**
  String get searchHint;

  /// Travel Archive UI message: searchLoad.
  ///
  /// In en, this message translates to:
  /// **'Load'**
  String get searchLoad;

  /// Travel Archive UI message: searchNoLocalResultsFor.
  ///
  /// In en, this message translates to:
  /// **'No local results for \"{query}\"'**
  String searchNoLocalResultsFor(Object query);

  /// Travel Archive UI message: searchNoResultsFor.
  ///
  /// In en, this message translates to:
  /// **'No results for \"{query}\"'**
  String searchNoResultsFor(Object query);

  /// Travel Archive UI message: searchNoVisitedCountries.
  ///
  /// In en, this message translates to:
  /// **'No visited countries yet'**
  String get searchNoVisitedCountries;

  /// Travel Archive UI message: searchOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get searchOpen;

  /// Travel Archive UI message: searchPlaceAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} added.'**
  String searchPlaceAdded(Object name);

  /// Travel Archive UI message: searchPlaceAddedWithCount.
  ///
  /// In en, this message translates to:
  /// **'{name} added. {count} places loaded.'**
  String searchPlaceAddedWithCount(Object name, int count);

  /// Travel Archive UI message: searchPlaceAlreadyExists.
  ///
  /// In en, this message translates to:
  /// **'{name} already exists!'**
  String searchPlaceAlreadyExists(Object name);

  /// Travel Archive UI message: searchDestinationsLabel.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get searchDestinationsLabel;

  /// Travel Archive UI message: searchPoisLabel.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get searchPoisLabel;

  /// Travel Archive UI message: searchPopulation.
  ///
  /// In en, this message translates to:
  /// **'Pop: {population}'**
  String searchPopulation(Object population);

  /// Travel Archive UI message: searchQuickChipIstanbul.
  ///
  /// In en, this message translates to:
  /// **'Istanbul'**
  String get searchQuickChipIstanbul;

  /// Travel Archive UI message: searchQuickChipMonument.
  ///
  /// In en, this message translates to:
  /// **'Monument'**
  String get searchQuickChipMonument;

  /// Travel Archive UI message: searchQuickChipMuseum.
  ///
  /// In en, this message translates to:
  /// **'Museum'**
  String get searchQuickChipMuseum;

  /// Travel Archive UI message: searchQuickChipParis.
  ///
  /// In en, this message translates to:
  /// **'Paris'**
  String get searchQuickChipParis;

  /// Travel Archive UI message: searchQuickChipTurkey.
  ///
  /// In en, this message translates to:
  /// **'Turkey'**
  String get searchQuickChipTurkey;

  /// Travel Archive UI message: searchQuickSearch.
  ///
  /// In en, this message translates to:
  /// **'Quick search'**
  String get searchQuickSearch;

  /// Title for the main search screen.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// Travel Archive UI message: searchRecentSearches.
  ///
  /// In en, this message translates to:
  /// **'Recent searches'**
  String get searchRecentSearches;

  /// Travel Archive UI message: searchRemoveRecent.
  ///
  /// In en, this message translates to:
  /// **'Remove recent search'**
  String get searchRemoveRecent;

  /// Travel Archive UI message: searchStartExploring.
  ///
  /// In en, this message translates to:
  /// **'Start exploring your map!'**
  String get searchStartExploring;

  /// Travel Archive UI message: searchVisitedCountries.
  ///
  /// In en, this message translates to:
  /// **'Visited Countries'**
  String get searchVisitedCountries;

  /// Travel Archive UI message: searchVisitedCountriesCount.
  ///
  /// In en, this message translates to:
  /// **'Visited Countries ({count})'**
  String searchVisitedCountriesCount(int count);

  /// Travel Archive UI message: settingsBackup.
  ///
  /// In en, this message translates to:
  /// **'Backup'**
  String get settingsBackup;

  /// Travel Archive UI message: settingsContentSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Place descriptions prefer the selected app language and fall back to English.'**
  String get settingsContentSubtitle;

  /// Travel Archive UI message: settingsContentTitle.
  ///
  /// In en, this message translates to:
  /// **'Content language'**
  String get settingsContentTitle;

  /// Travel Archive UI message: settingsDebugDatabase.
  ///
  /// In en, this message translates to:
  /// **'Debug database'**
  String get settingsDebugDatabase;

  /// Travel Archive UI message: settingsGlobeDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get settingsGlobeDay;

  /// Travel Archive UI message: settingsGlobeNight.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get settingsGlobeNight;

  /// Travel Archive UI message: settingsGlobeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose whether the 3D globe opens in day or night mode.'**
  String get settingsGlobeSubtitle;

  /// Travel Archive UI message: settingsGlobeTitle.
  ///
  /// In en, this message translates to:
  /// **'Globe appearance'**
  String get settingsGlobeTitle;

  /// Travel Archive UI message: settingsImportMemories.
  ///
  /// In en, this message translates to:
  /// **'Import memories'**
  String get settingsImportMemories;

  /// Travel Archive UI message: settingsLanguageChinese.
  ///
  /// In en, this message translates to:
  /// **'简体中文'**
  String get settingsLanguageChinese;

  /// Travel Archive UI message: settingsLanguageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEnglish;

  /// Travel Archive UI message: settingsLanguageFrench.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get settingsLanguageFrench;

  /// Travel Archive UI message: settingsLanguageGerman.
  ///
  /// In en, this message translates to:
  /// **'Deutsch'**
  String get settingsLanguageGerman;

  /// Travel Archive UI message: settingsLanguageJapanese.
  ///
  /// In en, this message translates to:
  /// **'日本語'**
  String get settingsLanguageJapanese;

  /// Travel Archive UI message: settingsLanguageKorean.
  ///
  /// In en, this message translates to:
  /// **'한국어'**
  String get settingsLanguageKorean;

  /// Travel Archive UI message: settingsLanguagePortuguese.
  ///
  /// In en, this message translates to:
  /// **'Português'**
  String get settingsLanguagePortuguese;

  /// Travel Archive UI message: settingsLanguageSpanish.
  ///
  /// In en, this message translates to:
  /// **'Español'**
  String get settingsLanguageSpanish;

  /// Travel Archive UI message: settingsLanguageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose System or one of the supported languages for the interface.'**
  String get settingsLanguageSubtitle;

  /// Travel Archive UI message: settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsLanguageSystem;

  /// Travel Archive UI message: settingsLanguageTitle.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get settingsLanguageTitle;

  /// Travel Archive UI message: settingsLanguageTurkish.
  ///
  /// In en, this message translates to:
  /// **'Turkish'**
  String get settingsLanguageTurkish;

  /// Travel Archive UI message: settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// Travel Archive UI message: settingsToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Tools'**
  String get settingsToolsTitle;

  /// Travel Archive UI message: statsActivityTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get statsActivityTitle;

  /// Travel Archive UI message: statsDestinationsCount.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get statsDestinationsCount;

  /// Travel Archive UI message: statsDestinationCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 destination} other {{count} destinations}}'**
  String statsDestinationCountLabel(int count);

  /// Travel Archive UI message: statsCountriesCount.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get statsCountriesCount;

  /// Travel Archive UI message: statsCoverageSummary.
  ///
  /// In en, this message translates to:
  /// **'{visited} of {total} countries'**
  String statsCoverageSummary(Object visited, Object total);

  /// Travel Archive UI message: statsCoverageTitle.
  ///
  /// In en, this message translates to:
  /// **'Coverage'**
  String get statsCoverageTitle;

  /// Travel Archive UI message: statsCurrentStreak.
  ///
  /// In en, this message translates to:
  /// **'Current streak'**
  String get statsCurrentStreak;

  /// Travel Archive UI message: statsDayCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 day} other {{count} days}}'**
  String statsDayCountLabel(int count);

  /// Travel Archive UI message: statsDebugTooltip.
  ///
  /// In en, this message translates to:
  /// **'Debug database'**
  String get statsDebugTooltip;

  /// Travel Archive UI message: statsLongestStreak.
  ///
  /// In en, this message translates to:
  /// **'Longest streak'**
  String get statsLongestStreak;

  /// Travel Archive UI message: statsMemoriesCount.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get statsMemoriesCount;

  /// Travel Archive UI message: statsMemoryCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 memory} other {{count} memories}}'**
  String statsMemoryCountLabel(int count);

  /// Travel Archive UI message: statsMonthlyTimelineTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly timeline'**
  String get statsMonthlyTimelineTitle;

  /// Travel Archive UI message: statsMostActiveMonth.
  ///
  /// In en, this message translates to:
  /// **'Best month'**
  String get statsMostActiveMonth;

  /// Travel Archive UI message: statsMostPhotographedTitle.
  ///
  /// In en, this message translates to:
  /// **'Most Photographed'**
  String get statsMostPhotographedTitle;

  /// Travel Archive UI message: statsNoMemoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add memories to see your activity and travel patterns.'**
  String get statsNoMemoriesSubtitle;

  /// Travel Archive UI message: statsNoMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your insights will show up here'**
  String get statsNoMemoriesTitle;

  /// Travel Archive UI message: statsOverviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get statsOverviewTitle;

  /// Travel Archive UI message: statsPhotoCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 photo} other {{count} photos}}'**
  String statsPhotoCountLabel(int count);

  /// Travel Archive UI message: statsPhotosCount.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get statsPhotosCount;

  /// Travel Archive UI message: statsPlaceCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 place} other {{count} places}}'**
  String statsPlaceCountLabel(int count);

  /// Travel Archive UI message: statsPlacesCount.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get statsPlacesCount;

  /// Travel Archive UI message: statsPlanned.
  ///
  /// In en, this message translates to:
  /// **'Planned'**
  String get statsPlanned;

  /// Travel Archive UI message: statsRecentlyVisited.
  ///
  /// In en, this message translates to:
  /// **'Recently Visited'**
  String get statsRecentlyVisited;

  /// Travel Archive UI message: statsSettingsTooltip.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get statsSettingsTooltip;

  /// Travel Archive UI message: statsStreaksTitle.
  ///
  /// In en, this message translates to:
  /// **'Streaks'**
  String get statsStreaksTitle;

  /// Travel Archive UI message: statsThisMonth.
  ///
  /// In en, this message translates to:
  /// **'This month'**
  String get statsThisMonth;

  /// Travel Archive UI message: statsThisYear.
  ///
  /// In en, this message translates to:
  /// **'This year'**
  String get statsThisYear;

  /// Travel Archive UI message: statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get statsTitle;

  /// Travel Archive UI message: statsTopCategoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Top categories'**
  String get statsTopCategoriesTitle;

  /// Travel Archive UI message: statsTopDestinationsTab.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get statsTopDestinationsTab;

  /// Travel Archive UI message: statsTopListEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add more memories to unlock rankings.'**
  String get statsTopListEmpty;

  /// Travel Archive UI message: statsTopPlacesTab.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get statsTopPlacesTab;

  /// Travel Archive UI message: statsTopSpotsTitle.
  ///
  /// In en, this message translates to:
  /// **'Top Spots'**
  String get statsTopSpotsTitle;

  /// Travel Archive UI message: statsVisited.
  ///
  /// In en, this message translates to:
  /// **'Visited'**
  String get statsVisited;

  /// Travel Archive UI message: statsWishlist.
  ///
  /// In en, this message translates to:
  /// **'Wishlist'**
  String get statsWishlist;

  /// Travel Archive UI message: statsWorldCoverage.
  ///
  /// In en, this message translates to:
  /// **'World coverage'**
  String get statsWorldCoverage;

  /// Travel Archive UI message: travelMapDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get travelMapDetails;

  /// Travel Archive UI message: travelMapLoadingPois.
  ///
  /// In en, this message translates to:
  /// **'Loading places…'**
  String get travelMapLoadingPois;

  /// Travel Archive UI message: travelMapPlaceNotFound.
  ///
  /// In en, this message translates to:
  /// **'Place not found'**
  String get travelMapPlaceNotFound;

  /// Travel Archive UI message: travelMapPlacesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 place} other {{count} places}}'**
  String travelMapPlacesCount(int count);

  /// Travel Archive UI message: travelMapPoisLoaded.
  ///
  /// In en, this message translates to:
  /// **'{count} attractions loaded!'**
  String travelMapPoisLoaded(int count);

  /// Travel Archive UI message: travelMapSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search places'**
  String get travelMapSearchHint;

  /// Travel Archive UI message: travelPlaceFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get travelPlaceFilterAll;

  /// Travel Archive UI message: destinationLoadingPlacesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Loading places in this destination.'**
  String get destinationLoadingPlacesSubtitle;

  /// Travel Archive UI message: travelPlaceLoadingPoisTitle.
  ///
  /// In en, this message translates to:
  /// **'Loading places...'**
  String get travelPlaceLoadingPoisTitle;

  /// Travel Archive UI message: travelPlaceNoPlacesFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'No places found'**
  String get travelPlaceNoPlacesFoundTitle;

  /// Travel Archive UI message: travelPlaceNoPoisSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No places are available yet. Pull to refresh.'**
  String get travelPlaceNoPoisSubtitle;

  /// Travel Archive UI message: travelPlaceRefreshingPois.
  ///
  /// In en, this message translates to:
  /// **'Refreshing POIs...'**
  String get travelPlaceRefreshingPois;

  /// Travel Archive UI message: travelPlaceSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search places'**
  String get travelPlaceSearchHint;

  /// Travel Archive UI message: destinationTitleFallback.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get destinationTitleFallback;

  /// Travel Archive UI message: commonCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get commonCreate;

  /// Travel Archive UI message: commonEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get commonEdit;

  /// Travel Archive UI message: commonRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get commonRemove;

  /// Travel Archive UI message: commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// Travel Archive UI message: tripLabel.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get tripLabel;

  /// Travel Archive UI message: tripsLabel.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get tripsLabel;

  /// Travel Archive UI message: tripNewDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'New trip'**
  String get tripNewDialogTitle;

  /// Travel Archive UI message: tripEditDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit trip'**
  String get tripEditDialogTitle;

  /// Travel Archive UI message: tripTitleHint.
  ///
  /// In en, this message translates to:
  /// **'Trip title'**
  String get tripTitleHint;

  /// Travel Archive UI message: tripSelectTitle.
  ///
  /// In en, this message translates to:
  /// **'Select trip'**
  String get tripSelectTitle;

  /// Travel Archive UI message: tripNew.
  ///
  /// In en, this message translates to:
  /// **'New trip'**
  String get tripNew;

  /// Travel Archive UI message: tripBrowse.
  ///
  /// In en, this message translates to:
  /// **'Browse Trips'**
  String get tripBrowse;

  /// Travel Archive UI message: tripRecent.
  ///
  /// In en, this message translates to:
  /// **'Recent trips'**
  String get tripRecent;

  /// Travel Archive UI message: tripsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search trips'**
  String get tripsSearchHint;

  /// Travel Archive UI message: tripsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No trips yet'**
  String get tripsEmptyTitle;

  /// Travel Archive UI message: tripsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create your first trip to group memories together.'**
  String get tripsEmptySubtitle;

  /// Travel Archive UI message: tripsSearchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching trips'**
  String get tripsSearchEmptyTitle;

  /// Travel Archive UI message: tripsSearchEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Try another title or clear the search.'**
  String get tripsSearchEmptySubtitle;

  /// Travel Archive UI message: tripNoMemories.
  ///
  /// In en, this message translates to:
  /// **'No memories yet'**
  String get tripNoMemories;

  /// Travel Archive UI message: tripDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Move trip to Trash?'**
  String get tripDeleteTitle;

  /// Travel Archive UI message: tripDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'The trip will stay in Trash for 30 days. Its memories remain in your library.'**
  String get tripDeleteBody;

  /// Travel Archive UI message: tripNotFound.
  ///
  /// In en, this message translates to:
  /// **'Trip not found'**
  String get tripNotFound;

  /// Travel Archive UI message: tripMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get tripMemoriesTitle;

  /// Travel Archive UI message: tripChangeCover.
  ///
  /// In en, this message translates to:
  /// **'Change cover'**
  String get tripChangeCover;

  /// Travel Archive UI message: tripCreatedOn.
  ///
  /// In en, this message translates to:
  /// **'Created {date}'**
  String tripCreatedOn(Object date);

  /// Travel Archive UI message: tripCreateBook.
  ///
  /// In en, this message translates to:
  /// **'Create travel book'**
  String get tripCreateBook;

  /// Travel Archive UI message: tripSummary.
  ///
  /// In en, this message translates to:
  /// **'Trip summary'**
  String get tripSummary;

  /// Travel Archive UI message: tripDateRange.
  ///
  /// In en, this message translates to:
  /// **'Trip dates'**
  String get tripDateRange;

  /// Label for a trip start date.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get tripDateStart;

  /// Label for a trip end date.
  ///
  /// In en, this message translates to:
  /// **'End'**
  String get tripDateEnd;

  /// Action that enables removing memories from a trip.
  ///
  /// In en, this message translates to:
  /// **'Edit memories'**
  String get tripEditMemories;

  /// Confirmation after a memory is removed from a trip.
  ///
  /// In en, this message translates to:
  /// **'Memory removed from this trip.'**
  String get tripMemoryRemoved;

  /// Action that opens the existing-memory picker from a trip.
  ///
  /// In en, this message translates to:
  /// **'Add memory'**
  String get tripAddExistingMemory;

  /// Title for choosing an existing memory to associate with a trip.
  ///
  /// In en, this message translates to:
  /// **'Choose a memory'**
  String get tripChooseMemory;

  /// Explains trip association and moving a memory from another trip.
  ///
  /// In en, this message translates to:
  /// **'Add an existing memory to this trip. Memories already in another trip will be moved here.'**
  String get tripChooseMemorySubtitle;

  /// Confirmation after an existing memory is added to a trip.
  ///
  /// In en, this message translates to:
  /// **'Memory added to this trip.'**
  String get tripMemoryAdded;

  /// Empty state title when every memory already belongs to the current trip.
  ///
  /// In en, this message translates to:
  /// **'No memories to add'**
  String get tripNoAvailableMemories;

  /// Empty state explanation for the trip memory picker.
  ///
  /// In en, this message translates to:
  /// **'Every memory in your library is already part of this trip.'**
  String get tripNoAvailableMemoriesSubtitle;

  /// Empty state title for trip photos.
  ///
  /// In en, this message translates to:
  /// **'No trip photos yet'**
  String get tripNoPhotos;

  /// Title for the trip cover photo picker.
  ///
  /// In en, this message translates to:
  /// **'Choose trip cover'**
  String get tripCoverPickerTitle;

  /// Explains that only photos from the current trip may be selected.
  ///
  /// In en, this message translates to:
  /// **'Choose from the photos already used in this trip.'**
  String get tripCoverPickerSubtitle;

  /// Travel Archive UI message: tripTravelBookSoon.
  ///
  /// In en, this message translates to:
  /// **'Travel Book will be available here soon.'**
  String get tripTravelBookSoon;

  /// Travel Archive UI message: tripFilterEmpty.
  ///
  /// In en, this message translates to:
  /// **'No memories for this trip filter yet.'**
  String get tripFilterEmpty;

  /// Travel Archive UI message: tripFilterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear trip filter'**
  String get tripFilterClear;

  /// Travel Archive UI message: tripAllMemories.
  ///
  /// In en, this message translates to:
  /// **'All memories'**
  String get tripAllMemories;

  /// Travel Archive UI message: triplessMemories.
  ///
  /// In en, this message translates to:
  /// **'Tripless memories'**
  String get triplessMemories;

  /// Travel Archive UI message: statsTopTripsTitle.
  ///
  /// In en, this message translates to:
  /// **'Top trips'**
  String get statsTopTripsTitle;

  /// Travel Archive UI message: tripMemoryCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} memory} other{{count} memories}}'**
  String tripMemoryCountLabel(int count);

  /// Travel Archive UI message: tripPhotoCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} photo} other{{count} photos}}'**
  String tripPhotoCountLabel(int count);

  /// Travel Archive UI message: tripPlaceCountLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} place} other{{count} places}}'**
  String tripPlaceCountLabel(int count);

  /// Travel Archive UI message: shareMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Share map'**
  String get shareMapTitle;

  /// Travel Archive UI message: shareMapFormatSection.
  ///
  /// In en, this message translates to:
  /// **'Format'**
  String get shareMapFormatSection;

  /// Travel Archive UI message: shareMapThemeSection.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get shareMapThemeSection;

  /// Travel Archive UI message: shareMapLayersSection.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get shareMapLayersSection;

  /// Travel Archive UI message: shareMapStatsSection.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get shareMapStatsSection;

  /// Travel Archive UI message: shareMapTitleSection.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get shareMapTitleSection;

  /// Travel Archive UI message: shareMapFormatPost.
  ///
  /// In en, this message translates to:
  /// **'Post'**
  String get shareMapFormatPost;

  /// Travel Archive UI message: shareMapFormatStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get shareMapFormatStory;

  /// Travel Archive UI message: shareMapThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get shareMapThemeDark;

  /// Travel Archive UI message: shareMapThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get shareMapThemeLight;

  /// Travel Archive UI message: shareMapExplored.
  ///
  /// In en, this message translates to:
  /// **'Explored'**
  String get shareMapExplored;

  /// Travel Archive UI message: shareMapDefaultTitle.
  ///
  /// In en, this message translates to:
  /// **'My Travel Map'**
  String get shareMapDefaultTitle;

  /// Travel Archive UI message: shareMapSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get shareMapSave;

  /// Travel Archive UI message: shareMapShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get shareMapShare;

  /// Travel Archive UI message: shareMapSavedToGallery.
  ///
  /// In en, this message translates to:
  /// **'Saved to gallery'**
  String get shareMapSavedToGallery;

  /// Safe user-facing error shown when a map export fails.
  ///
  /// In en, this message translates to:
  /// **'The map couldn\'t be exported. Try again.'**
  String get shareMapExportFailed;

  /// Travel Archive UI message: shareMapCtaTitle.
  ///
  /// In en, this message translates to:
  /// **'Share your travel map'**
  String get shareMapCtaTitle;

  /// Travel Archive UI message: shareMapCtaSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a shareable map poster'**
  String get shareMapCtaSubtitle;

  /// Travel Archive UI message: galleryTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo gallery'**
  String get galleryTitle;

  /// Travel Archive UI message: galleryAllPhotos.
  ///
  /// In en, this message translates to:
  /// **'All photos'**
  String get galleryAllPhotos;

  /// Travel Archive UI message: galleryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get galleryAll;

  /// Travel Archive UI message: galleryFilterCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get galleryFilterCountry;

  /// Travel Archive UI message: galleryFilterDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get galleryFilterDestination;

  /// Travel Archive UI message: galleryFilterPlace.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get galleryFilterPlace;

  /// Travel Archive UI message: galleryFilterTrip.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get galleryFilterTrip;

  /// Travel Archive UI message: galleryFilterSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search filters'**
  String get galleryFilterSearchHint;

  /// Travel Archive UI message: galleryFilterNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching options.'**
  String get galleryFilterNoResults;

  /// Travel Archive UI message: galleryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No photos yet'**
  String get galleryEmptyTitle;

  /// Travel Archive UI message: galleryEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add photos to a memory to see them here.'**
  String get galleryEmptySubtitle;

  /// Title shown when a gallery filter has no matching photos.
  ///
  /// In en, this message translates to:
  /// **'No photos for {name}'**
  String galleryFilteredEmptyTitle(String name);

  /// Recovery guidance shown when a gallery filter has no matching photos.
  ///
  /// In en, this message translates to:
  /// **'Try another filter.'**
  String get galleryFilteredEmptySubtitle;

  /// Travel Archive UI message: galleryClearFilter.
  ///
  /// In en, this message translates to:
  /// **'Clear filter'**
  String get galleryClearFilter;

  /// Travel Archive UI message: galleryLoadMoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Photos couldn\'t be loaded.'**
  String get galleryLoadMoreFailed;

  /// Travel Archive UI message: galleryViewerNotFound.
  ///
  /// In en, this message translates to:
  /// **'This photo is no longer available.'**
  String get galleryViewerNotFound;

  /// Travel Archive UI message: galleryViewerInfo.
  ///
  /// In en, this message translates to:
  /// **'Photo info'**
  String get galleryViewerInfo;

  /// Travel Archive UI message: galleryViewerMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get galleryViewerMemory;

  /// Travel Archive UI message: galleryViewerExternalMapsMessage.
  ///
  /// In en, this message translates to:
  /// **'This opens the saved coordinates in another maps app outside Travel Archive.'**
  String get galleryViewerExternalMapsMessage;

  /// Travel Archive UI message: galleryViewerShowOnMap.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get galleryViewerShowOnMap;

  /// Travel Archive UI message: galleryViewerMapAction.
  ///
  /// In en, this message translates to:
  /// **'Open in maps'**
  String get galleryViewerMapAction;

  /// Travel Archive UI message: galleryViewerMapFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open maps.'**
  String get galleryViewerMapFailed;

  /// Travel Archive UI message: externalMapsDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Open external maps app?'**
  String get externalMapsDialogTitle;

  /// Travel Archive UI message: offlineMapNotice.
  ///
  /// In en, this message translates to:
  /// **'You\'re viewing a downloaded map. Online map updates aren\'t shown.'**
  String get offlineMapNotice;

  /// Travel Archive UI message: travelBookPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel book'**
  String get travelBookPreviewTitle;

  /// Travel Archive UI message: travelBookEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No book pages yet'**
  String get travelBookEmptyTitle;

  /// Travel Archive UI message: travelBookEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add at least one memory to turn this trip into a book.'**
  String get travelBookEmptySubtitle;

  /// Travel Archive UI message: travelBookSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip Summary'**
  String get travelBookSummaryTitle;

  /// Travel Archive UI message: travelBookMemories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get travelBookMemories;

  /// Travel Archive UI message: travelBookPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get travelBookPhotos;

  /// Travel Archive UI message: travelBookPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get travelBookPlaces;

  /// Travel Archive UI message: travelBookCountries.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get travelBookCountries;

  /// Travel Archive UI message: travelBookSavePdf.
  ///
  /// In en, this message translates to:
  /// **'Save PDF'**
  String get travelBookSavePdf;

  /// Travel Archive UI message: travelBookSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share PDF'**
  String get travelBookSharePdf;

  /// Travel Archive UI message: travelBookSavingPdf.
  ///
  /// In en, this message translates to:
  /// **'Preparing PDF…'**
  String get travelBookSavingPdf;

  /// Travel Archive UI message: travelBookPdfSaved.
  ///
  /// In en, this message translates to:
  /// **'PDF saved.'**
  String get travelBookPdfSaved;

  /// Travel Archive UI message: travelBookPdfFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t export the PDF.'**
  String get travelBookPdfFailed;

  /// Travel Archive UI message: travelBookLoading.
  ///
  /// In en, this message translates to:
  /// **'Building your book…'**
  String get travelBookLoading;

  /// Travel Archive UI message: travelBookBackCover.
  ///
  /// In en, this message translates to:
  /// **'Made with Travel Archive'**
  String get travelBookBackCover;

  /// Travel Archive UI message: travelBookPageLabel.
  ///
  /// In en, this message translates to:
  /// **'Page {current} of {total}'**
  String travelBookPageLabel(Object current, Object total);

  /// Travel Archive UI message: travelBookCreateTitle.
  ///
  /// In en, this message translates to:
  /// **'Create travel book'**
  String get travelBookCreateTitle;

  /// Travel Archive UI message: travelBookCreateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t create the travel book.'**
  String get travelBookCreateFailed;

  /// Travel Archive UI message: travelBookJourneyMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Journey Map'**
  String get travelBookJourneyMapTitle;

  /// Travel Archive UI message: travelBookUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel book unavailable'**
  String get travelBookUnavailableTitle;

  /// Travel Archive UI message: travelBookUnavailableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This trip could not be loaded for book generation.'**
  String get travelBookUnavailableSubtitle;

  /// Travel Archive UI message: travelBookNoTripMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'No trip memories yet'**
  String get travelBookNoTripMemoriesTitle;

  /// Travel Archive UI message: travelBookNoTripMemoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add at least one memory to this trip before creating a travel book.'**
  String get travelBookNoTripMemoriesSubtitle;

  /// Travel Archive UI message: travelBookBackToTrip.
  ///
  /// In en, this message translates to:
  /// **'Back to trip'**
  String get travelBookBackToTrip;

  /// Travel Archive UI message: travelBookWizardChooseMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose memories'**
  String get travelBookWizardChooseMemoriesTitle;

  /// Travel Archive UI message: travelBookWizardChooseMemoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use every memory or choose which ones belong in this book.'**
  String get travelBookWizardChooseMemoriesSubtitle;

  /// Travel Archive UI message: travelBookWizardChooseThemeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Theme'**
  String get travelBookWizardChooseThemeTitle;

  /// Travel Archive UI message: travelBookWizardChooseThemeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick the visual direction for the generated book.'**
  String get travelBookWizardChooseThemeSubtitle;

  /// Travel Archive UI message: travelBookWizardPickCoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose cover'**
  String get travelBookWizardPickCoverTitle;

  /// Travel Archive UI message: travelBookWizardPickCoverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a cover photo or let Travel Archive choose one.'**
  String get travelBookWizardPickCoverSubtitle;

  /// Travel Archive UI message: travelBookWizardAddSubtitleTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Subtitle'**
  String get travelBookWizardAddSubtitleTitle;

  /// Travel Archive UI message: travelBookWizardAddSubtitleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a short optional subtitle for the cover page.'**
  String get travelBookWizardAddSubtitleSubtitle;

  /// Travel Archive UI message: travelBookWizardMapPagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Map Pages'**
  String get travelBookWizardMapPagesTitle;

  /// Travel Archive UI message: travelBookWizardMapPagesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Decide whether the book should insert smart journey map pages.'**
  String get travelBookWizardMapPagesSubtitle;

  /// Travel Archive UI message: travelBookWizardSelectionSummary.
  ///
  /// In en, this message translates to:
  /// **'{memories} memories selected • {photos} photos available'**
  String travelBookWizardSelectionSummary(Object memories, Object photos);

  /// Travel Archive UI message: travelBookWizardUseAllMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Use all trip memories'**
  String get travelBookWizardUseAllMemoriesTitle;

  /// Travel Archive UI message: travelBookWizardUseAllMemoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Turn this off to curate specific memories for the book.'**
  String get travelBookWizardUseAllMemoriesSubtitle;

  /// Travel Archive UI message: travelBookWizardAllIncludedTitle.
  ///
  /// In en, this message translates to:
  /// **'Everything in the trip is included'**
  String get travelBookWizardAllIncludedTitle;

  /// Travel Archive UI message: travelBookWizardAllIncludedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can change the selection before creating the book.'**
  String get travelBookWizardAllIncludedSubtitle;

  /// Travel Archive UI message: travelBookWizardNoPhotosTitle.
  ///
  /// In en, this message translates to:
  /// **'No photos in this selection'**
  String get travelBookWizardNoPhotosTitle;

  /// Travel Archive UI message: travelBookWizardNoPhotosSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can create the book now and choose a cover later.'**
  String get travelBookWizardNoPhotosSubtitle;

  /// Travel Archive UI message: travelBookWizardCoverSubtitleLabel.
  ///
  /// In en, this message translates to:
  /// **'Cover subtitle'**
  String get travelBookWizardCoverSubtitleLabel;

  /// Travel Archive UI message: travelBookWizardCoverSubtitleHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional. Use this for a short mood, season, or context line.'**
  String get travelBookWizardCoverSubtitleHelp;

  /// Travel Archive UI message: travelBookWizardCoverSubtitleHint.
  ///
  /// In en, this message translates to:
  /// **'Example: A quiet week by the water'**
  String get travelBookWizardCoverSubtitleHint;

  /// Travel Archive UI message: travelBookWizardNoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No subtitle'**
  String get travelBookWizardNoSubtitle;

  /// Travel Archive UI message: travelBookWizardInsertMapPagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Insert smart map pages'**
  String get travelBookWizardInsertMapPagesTitle;

  /// Travel Archive UI message: travelBookWizardInsertMapPagesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add route maps when the trip covers enough distance.'**
  String get travelBookWizardInsertMapPagesSubtitle;

  /// Travel Archive UI message: travelBookWizardGenerationSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Generation summary'**
  String get travelBookWizardGenerationSummaryTitle;

  /// Travel Archive UI message: travelBookWizardCoverAutoNoPhoto.
  ///
  /// In en, this message translates to:
  /// **'Auto (no photo selected)'**
  String get travelBookWizardCoverAutoNoPhoto;

  /// Travel Archive UI message: travelBookWizardCoverAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get travelBookWizardCoverAuto;

  /// Travel Archive UI message: travelBookWizardCoverCustomPhoto.
  ///
  /// In en, this message translates to:
  /// **'Custom photo'**
  String get travelBookWizardCoverCustomPhoto;

  /// Travel Archive UI message: travelBookWizardMapsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get travelBookWizardMapsEnabled;

  /// Travel Archive UI message: travelBookWizardMapsDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get travelBookWizardMapsDisabled;

  /// Travel Archive UI message: travelBookDatesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Dates unavailable'**
  String get travelBookDatesUnavailable;

  /// Travel Archive UI message: travelBookStepOfTotal.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String travelBookStepOfTotal(Object current, Object total);

  /// Travel Archive UI message: travelBookWizardBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get travelBookWizardBack;

  /// Travel Archive UI message: travelBookWizardNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get travelBookWizardNext;

  /// Travel Archive UI message: travelBookWizardCreateBook.
  ///
  /// In en, this message translates to:
  /// **'Create book'**
  String get travelBookWizardCreateBook;

  /// Travel Archive UI message: travelBookThemeMinimalName.
  ///
  /// In en, this message translates to:
  /// **'Minimal'**
  String get travelBookThemeMinimalName;

  /// Travel Archive UI message: travelBookThemeMinimalDescription.
  ///
  /// In en, this message translates to:
  /// **'Clean, modern, and restrained. Best for crisp photo-led books.'**
  String get travelBookThemeMinimalDescription;

  /// Travel Archive UI message: travelBookThemeVintageName.
  ///
  /// In en, this message translates to:
  /// **'Vintage'**
  String get travelBookThemeVintageName;

  /// Travel Archive UI message: travelBookThemeVintageDescription.
  ///
  /// In en, this message translates to:
  /// **'Warmer and more archival, with softer framing and a paper feel.'**
  String get travelBookThemeVintageDescription;

  /// Travel Archive UI message: travelBookThemeModernMagazineName.
  ///
  /// In en, this message translates to:
  /// **'Modern Magazine'**
  String get travelBookThemeModernMagazineName;

  /// Travel Archive UI message: travelBookThemeModernMagazineDescription.
  ///
  /// In en, this message translates to:
  /// **'Sharper, editorial, and higher contrast for bolder layouts.'**
  String get travelBookThemeModernMagazineDescription;

  /// Travel Archive UI message: travelBookAutomaticCoverTitle.
  ///
  /// In en, this message translates to:
  /// **'Automatic cover'**
  String get travelBookAutomaticCoverTitle;

  /// Travel Archive UI message: travelBookAutomaticCoverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use the trip cover or let Travel Archive choose a photo.'**
  String get travelBookAutomaticCoverSubtitle;

  /// Travel Archive UI message: travelBookSelectedMemoryPhoto.
  ///
  /// In en, this message translates to:
  /// **'Selected memory photo'**
  String get travelBookSelectedMemoryPhoto;

  /// Travel Archive UI message: travelBookPhotoCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 photo} other {{count} photos}}'**
  String travelBookPhotoCount(int count);

  /// Travel Archive UI message: travelBookMemoriesSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 memory selected} other {{count} memories selected}}'**
  String travelBookMemoriesSelectedCount(int count);

  /// Travel Archive UI message: travelBookEditorTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit travel book'**
  String get travelBookEditorTitle;

  /// Travel Archive UI message: travelBookRegeneratedResult.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0 {Travel book regenerated.} one {Travel book regenerated with 1 warning.} other {Travel book regenerated with {count} warnings.}}'**
  String travelBookRegeneratedResult(int count);

  /// Travel Archive UI message: travelBookRegenerateFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t regenerate the travel book.'**
  String get travelBookRegenerateFailed;

  /// Travel Archive UI message: travelBookReorderFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reorder pages.'**
  String get travelBookReorderFailed;

  /// Travel Archive UI message: travelBookManualMemoryPageAdded.
  ///
  /// In en, this message translates to:
  /// **'Manual memory page added.'**
  String get travelBookManualMemoryPageAdded;

  /// Travel Archive UI message: travelBookManualMapPageAdded.
  ///
  /// In en, this message translates to:
  /// **'Manual map page added.'**
  String get travelBookManualMapPageAdded;

  /// Travel Archive UI message: travelBookManualQuotePageAdded.
  ///
  /// In en, this message translates to:
  /// **'Text page added.'**
  String get travelBookManualQuotePageAdded;

  /// Travel Archive UI message: travelBookAddPageFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t add the page.'**
  String get travelBookAddPageFailed;

  /// Travel Archive UI message: travelBookAddQuotePageDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Add text page'**
  String get travelBookAddQuotePageDialogTitle;

  /// Travel Archive UI message: travelBookAddQuotePageDialogHint.
  ///
  /// In en, this message translates to:
  /// **'Write your text'**
  String get travelBookAddQuotePageDialogHint;

  /// Travel Archive UI message: travelBookAddQuotePlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Write your text.'**
  String get travelBookAddQuotePlaceholder;

  /// Travel Archive UI message: travelBookProjectNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel Book not found'**
  String get travelBookProjectNotFoundTitle;

  /// Travel Archive UI message: travelBookProjectNotFoundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This project may have been removed or never finished generating.'**
  String get travelBookProjectNotFoundSubtitle;

  /// Travel Archive UI message: travelBookBackToTrips.
  ///
  /// In en, this message translates to:
  /// **'Back to trips'**
  String get travelBookBackToTrips;

  /// Travel Archive UI message: travelBookPagesTitle.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get travelBookPagesTitle;

  /// Travel Archive UI message: travelBookSavingOrder.
  ///
  /// In en, this message translates to:
  /// **'Saving order…'**
  String get travelBookSavingOrder;

  /// Travel Archive UI message: travelBookNoPagesGenerated.
  ///
  /// In en, this message translates to:
  /// **'No pages yet.'**
  String get travelBookNoPagesGenerated;

  /// Travel Archive UI message: travelBookPageCountChip.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 page} other {{count} pages}}'**
  String travelBookPageCountChip(int count);

  /// Travel Archive UI message: travelBookMapsOn.
  ///
  /// In en, this message translates to:
  /// **'Maps on'**
  String get travelBookMapsOn;

  /// Travel Archive UI message: travelBookMapsOff.
  ///
  /// In en, this message translates to:
  /// **'Maps off'**
  String get travelBookMapsOff;

  /// Travel Archive UI message: travelBookSelectedMemoriesPhotosReady.
  ///
  /// In en, this message translates to:
  /// **'{memories, plural, one {1 memory selected} other {{memories} memories selected}} · {photos, plural, one {1 photo ready} other {{photos} photos ready}}'**
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos);

  /// Travel Archive UI message: travelBookLoadingSelectedMemories.
  ///
  /// In en, this message translates to:
  /// **'Loading selected memories and photos…'**
  String get travelBookLoadingSelectedMemories;

  /// Travel Archive UI message: travelBookSourceMemoriesLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t load the selected memories.'**
  String get travelBookSourceMemoriesLoadFailed;

  /// Travel Archive UI message: travelBookRegenerateAll.
  ///
  /// In en, this message translates to:
  /// **'Regenerate all'**
  String get travelBookRegenerateAll;

  /// Travel Archive UI message: travelBookAddPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Add page'**
  String get travelBookAddPageTitle;

  /// Travel Archive UI message: travelBookAddPageButton.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get travelBookAddPageButton;

  /// Travel Archive UI message: travelBookExportPdf.
  ///
  /// In en, this message translates to:
  /// **'Export PDF'**
  String get travelBookExportPdf;

  /// Travel Archive UI message: travelBookInspect.
  ///
  /// In en, this message translates to:
  /// **'Inspect'**
  String get travelBookInspect;

  /// Travel Archive UI message: travelBookManualTag.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get travelBookManualTag;

  /// Travel Archive UI message: travelBookAddMemoryPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Memory page'**
  String get travelBookAddMemoryPageTitle;

  /// Travel Archive UI message: travelBookAddMemoryPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a page from one of the selected memories.'**
  String get travelBookAddMemoryPageSubtitle;

  /// Travel Archive UI message: travelBookAddMemoryPageDisabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'The selected memories don\'t have photos for a memory page.'**
  String get travelBookAddMemoryPageDisabledSubtitle;

  /// Travel Archive UI message: travelBookAddMapPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Map page'**
  String get travelBookAddMapPageTitle;

  /// Travel Archive UI message: travelBookAddMapPageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a route overview based on the selected memories.'**
  String get travelBookAddMapPageSubtitle;

  /// Travel Archive UI message: travelBookAddMapPageDisabledSubtitle.
  ///
  /// In en, this message translates to:
  /// **'No coordinate data is available for a map page.'**
  String get travelBookAddMapPageDisabledSubtitle;

  /// Travel Archive UI message: travelBookAddQuotePageTitle.
  ///
  /// In en, this message translates to:
  /// **'Text page'**
  String get travelBookAddQuotePageTitle;

  /// Travel Archive UI message: travelBookAddQuotePageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add free-form text between memory chapters.'**
  String get travelBookAddQuotePageSubtitle;

  /// Travel Archive UI message: travelBookChooseMemory.
  ///
  /// In en, this message translates to:
  /// **'Choose memory'**
  String get travelBookChooseMemory;

  /// Travel Archive UI message: travelBookChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get travelBookChoosePhoto;

  /// Travel Archive UI message: travelBookPhotoSlotLabel.
  ///
  /// In en, this message translates to:
  /// **'Photo slot {slot}'**
  String travelBookPhotoSlotLabel(Object slot);

  /// Travel Archive UI message: travelBookTapChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Tap to choose a photo'**
  String get travelBookTapChoosePhoto;

  /// Travel Archive UI message: travelBookUserSelectedPhoto.
  ///
  /// In en, this message translates to:
  /// **'User-selected photo'**
  String get travelBookUserSelectedPhoto;

  /// Travel Archive UI message: travelBookGeneratedPhoto.
  ///
  /// In en, this message translates to:
  /// **'Generated photo'**
  String get travelBookGeneratedPhoto;

  /// Travel Archive UI message: travelBookReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get travelBookReset;

  /// Travel Archive UI message: travelBookPageInspectorTitle.
  ///
  /// In en, this message translates to:
  /// **'Page details'**
  String get travelBookPageInspectorTitle;

  /// Travel Archive UI message: travelBookTemplateSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Template'**
  String get travelBookTemplateSectionTitle;

  /// Travel Archive UI message: travelBookPhotosSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get travelBookPhotosSectionTitle;

  /// Travel Archive UI message: travelBookTextSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get travelBookTextSectionTitle;

  /// Travel Archive UI message: travelBookRemovePage.
  ///
  /// In en, this message translates to:
  /// **'Remove page'**
  String get travelBookRemovePage;

  /// Travel Archive UI message: travelBookSaveChangesFailed.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save page changes.'**
  String get travelBookSaveChangesFailed;

  /// Travel Archive UI message: travelBookEditFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {field}'**
  String travelBookEditFieldTitle(Object field);

  /// Travel Archive UI message: travelBookRemovePageTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove page?'**
  String get travelBookRemovePageTitle;

  /// Travel Archive UI message: travelBookRemovePageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'This page will be removed from the book. You can add a new one later.'**
  String get travelBookRemovePageSubtitle;

  /// Travel Archive UI message: travelBookTemplateCoverHero.
  ///
  /// In en, this message translates to:
  /// **'Cover Hero'**
  String get travelBookTemplateCoverHero;

  /// Travel Archive UI message: travelBookTemplateSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get travelBookTemplateSummary;

  /// Travel Archive UI message: travelBookTemplateFullBleed.
  ///
  /// In en, this message translates to:
  /// **'Full Bleed'**
  String get travelBookTemplateFullBleed;

  /// Travel Archive UI message: travelBookTemplateHeroCaption.
  ///
  /// In en, this message translates to:
  /// **'Hero Caption'**
  String get travelBookTemplateHeroCaption;

  /// Travel Archive UI message: travelBookTemplateDuo.
  ///
  /// In en, this message translates to:
  /// **'Duo'**
  String get travelBookTemplateDuo;

  /// Travel Archive UI message: travelBookTemplateQuad.
  ///
  /// In en, this message translates to:
  /// **'Quad'**
  String get travelBookTemplateQuad;

  /// Travel Archive UI message: travelBookTemplateMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get travelBookTemplateMap;

  /// Travel Archive UI message: travelBookTemplateQuote.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get travelBookTemplateQuote;

  /// Travel Archive UI message: travelBookTemplateBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get travelBookTemplateBack;

  /// Travel Archive UI message: travelBookFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get travelBookFieldTitle;

  /// Travel Archive UI message: travelBookFieldSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Subtitle'**
  String get travelBookFieldSubtitle;

  /// Travel Archive UI message: travelBookFieldDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get travelBookFieldDate;

  /// Travel Archive UI message: travelBookFieldNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get travelBookFieldNote;

  /// Travel Archive UI message: travelBookFieldQuote.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get travelBookFieldQuote;

  /// Travel Archive UI message: travelBookFieldLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get travelBookFieldLocation;

  /// Travel Archive UI message: travelBookFieldBranding.
  ///
  /// In en, this message translates to:
  /// **'Branding'**
  String get travelBookFieldBranding;

  /// Travel Archive UI message: travelBookStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get travelBookStatusDraft;

  /// Travel Archive UI message: travelBookStatusGenerating.
  ///
  /// In en, this message translates to:
  /// **'Generating'**
  String get travelBookStatusGenerating;

  /// Travel Archive UI message: travelBookStatusReady.
  ///
  /// In en, this message translates to:
  /// **'Ready'**
  String get travelBookStatusReady;

  /// Travel Archive UI message: travelBookStatusExporting.
  ///
  /// In en, this message translates to:
  /// **'Exporting'**
  String get travelBookStatusExporting;

  /// Travel Archive UI message: travelBookStatusFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed'**
  String get travelBookStatusFailed;

  /// Travel Archive UI message: travelBookPageKindCover.
  ///
  /// In en, this message translates to:
  /// **'Cover'**
  String get travelBookPageKindCover;

  /// Travel Archive UI message: travelBookPageKindSummary.
  ///
  /// In en, this message translates to:
  /// **'Summary'**
  String get travelBookPageKindSummary;

  /// Travel Archive UI message: travelBookPageKindMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get travelBookPageKindMemory;

  /// Travel Archive UI message: travelBookPageKindMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get travelBookPageKindMap;

  /// Travel Archive UI message: travelBookPageKindQuote.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get travelBookPageKindQuote;

  /// Travel Archive UI message: travelBookPageKindBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get travelBookPageKindBack;

  /// Travel Archive UI message: travelBookExportSaveSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save the generated book as a local PDF file.'**
  String get travelBookExportSaveSubtitle;

  /// Travel Archive UI message: travelBookExportShareSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a temporary PDF and open the system share sheet.'**
  String get travelBookExportShareSubtitle;

  /// Travel Archive UI message: permissionLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Location access'**
  String get permissionLocationTitle;

  /// Travel Archive UI message: permissionLocationWhy.
  ///
  /// In en, this message translates to:
  /// **'Why we need your location:'**
  String get permissionLocationWhy;

  /// Travel Archive UI message: permissionLocationNearby.
  ///
  /// In en, this message translates to:
  /// **'Show places near you'**
  String get permissionLocationNearby;

  /// Travel Archive UI message: permissionLocationAccurateMemories.
  ///
  /// In en, this message translates to:
  /// **'Save memories with accurate locations'**
  String get permissionLocationAccurateMemories;

  /// Travel Archive UI message: permissionLocationFasterMemories.
  ///
  /// In en, this message translates to:
  /// **'Help you create memories faster'**
  String get permissionLocationFasterMemories;

  /// Travel Archive UI message: permissionLocationPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your location is used on this device to show nearby places.'**
  String get permissionLocationPrivacy;

  /// Travel Archive UI message: permissionNotNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get permissionNotNow;

  /// Travel Archive UI message: permissionPhotoTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo access'**
  String get permissionPhotoTitle;

  /// Travel Archive UI message: permissionPhotoWhy.
  ///
  /// In en, this message translates to:
  /// **'Why we need photo access:'**
  String get permissionPhotoWhy;

  /// Travel Archive UI message: permissionPhotoImportPast.
  ///
  /// In en, this message translates to:
  /// **'Import travel photos you choose'**
  String get permissionPhotoImportPast;

  /// Travel Archive UI message: permissionPhotoAddToMemories.
  ///
  /// In en, this message translates to:
  /// **'Add photos to your memories'**
  String get permissionPhotoAddToMemories;

  /// Travel Archive UI message: permissionPhotoBackupRestore.
  ///
  /// In en, this message translates to:
  /// **'Include photos when you back up or restore'**
  String get permissionPhotoBackupRestore;

  /// Travel Archive UI message: permissionPhotoPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Photos stay on this device unless you choose to back them up or share them.'**
  String get permissionPhotoPrivacy;

  /// Travel Archive UI message: countrySurfaceRegions.
  ///
  /// In en, this message translates to:
  /// **'Regions'**
  String get countrySurfaceRegions;

  /// Travel Archive UI message: countrySurfaceDestinations.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get countrySurfaceDestinations;

  /// Travel Archive UI message: travelMapGettingLocation.
  ///
  /// In en, this message translates to:
  /// **'Getting your location...'**
  String get travelMapGettingLocation;

  /// Travel Archive UI message: travelMapOutsideDestinationAreaMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'re outside this destination area. Touch and hold the map to add a location.'**
  String get travelMapOutsideDestinationAreaMessage;

  /// Travel Archive UI message: travelMapNewPlacesFound.
  ///
  /// In en, this message translates to:
  /// **'New places found: {count}'**
  String travelMapNewPlacesFound(int count);

  /// Travel Archive UI message: travelMapPoiAlreadySaved.
  ///
  /// In en, this message translates to:
  /// **'Already saved'**
  String get travelMapPoiAlreadySaved;

  /// Travel Archive UI message: commonUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get commonUndo;

  /// Travel Archive UI message: commonRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get commonRedo;

  /// Travel Archive UI message: commonClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get commonClose;

  /// Travel Archive UI message: a11yPreviousPhoto.
  ///
  /// In en, this message translates to:
  /// **'Previous photo'**
  String get a11yPreviousPhoto;

  /// Travel Archive UI message: a11yNextPhoto.
  ///
  /// In en, this message translates to:
  /// **'Next photo'**
  String get a11yNextPhoto;

  /// Travel Archive UI message: a11yZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get a11yZoomIn;

  /// Travel Archive UI message: a11yZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get a11yZoomOut;

  /// Travel Archive UI message: a11yResetZoom.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get a11yResetZoom;

  /// Current position in the photo viewer.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String a11yPhotoPosition(Object current, Object total);

  /// Current zoom level in the photo viewer.
  ///
  /// In en, this message translates to:
  /// **'{percent}% zoom'**
  String a11yZoomValue(Object percent);

  /// Travel Archive UI message: a11yBrowseCountries.
  ///
  /// In en, this message translates to:
  /// **'Browse countries'**
  String get a11yBrowseCountries;

  /// Travel Archive UI message: a11yBrowseList.
  ///
  /// In en, this message translates to:
  /// **'Browse list'**
  String get a11yBrowseList;

  /// Travel Archive UI message: a11yShowOnMap.
  ///
  /// In en, this message translates to:
  /// **'Show on map'**
  String get a11yShowOnMap;

  /// Travel Archive UI message: a11yOpenCountry.
  ///
  /// In en, this message translates to:
  /// **'Open country'**
  String get a11yOpenCountry;

  /// Travel Archive UI message: a11yMapView.
  ///
  /// In en, this message translates to:
  /// **'Map view'**
  String get a11yMapView;

  /// Travel Archive UI message: a11yMapViewHint.
  ///
  /// In en, this message translates to:
  /// **'Browse places as a list.'**
  String get a11yMapViewHint;

  /// Travel Archive UI message: a11yExpandList.
  ///
  /// In en, this message translates to:
  /// **'Expand list'**
  String get a11yExpandList;

  /// Travel Archive UI message: a11yCollapseList.
  ///
  /// In en, this message translates to:
  /// **'Collapse list'**
  String get a11yCollapseList;

  /// Travel Archive UI message: a11yMoveUp.
  ///
  /// In en, this message translates to:
  /// **'Move up'**
  String get a11yMoveUp;

  /// Travel Archive UI message: a11yMoveDown.
  ///
  /// In en, this message translates to:
  /// **'Move down'**
  String get a11yMoveDown;

  /// Travel Archive UI message: a11ySelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get a11ySelected;

  /// Travel Archive UI message: a11yCountryListTitle.
  ///
  /// In en, this message translates to:
  /// **'Countries'**
  String get a11yCountryListTitle;

  /// Number of countries in the accessible Atlas browser.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No countries} one{1 country} other{{count} countries}}'**
  String a11yCountryListSummary(int count);

  /// Accessible Atlas interface text: atlasTopTitle.
  ///
  /// In en, this message translates to:
  /// **'Explore your world'**
  String get atlasTopTitle;

  /// Accessible Atlas interface text: atlasTopSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your memories come alive on the map.'**
  String get atlasTopSubtitle;

  /// Accessible Atlas interface text: atlasSearchTooltip.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get atlasSearchTooltip;

  /// Accessible Atlas interface text: atlasTuneTooltip.
  ///
  /// In en, this message translates to:
  /// **'Change view'**
  String get atlasTuneTooltip;

  /// Accessible Atlas interface text: atlasModeDay.
  ///
  /// In en, this message translates to:
  /// **'Day mode'**
  String get atlasModeDay;

  /// Accessible Atlas interface text: atlasModeNight.
  ///
  /// In en, this message translates to:
  /// **'Night mode'**
  String get atlasModeNight;

  /// Accessible Atlas interface text: atlasCountryCta.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get atlasCountryCta;

  /// Opens the independent country or destination information page.
  ///
  /// In en, this message translates to:
  /// **'View guide'**
  String get geographicInfoCta;

  /// Title for the independent country information page.
  ///
  /// In en, this message translates to:
  /// **'Country guide'**
  String get geographicInfoCountryTitle;

  /// Generic navigation title for the editorial country or destination guide.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get geographicInfoGuideTitle;

  /// Title for the independent destination information page.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get geographicInfoDestinationTitle;

  /// Editorial eyebrow identifying a country.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get geographicInfoCountryLabel;

  /// Editorial eyebrow identifying a destination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get geographicInfoDestinationLabel;

  /// Navigation title for a named country or destination guide.
  ///
  /// In en, this message translates to:
  /// **'{name} Guide'**
  String geographicInfoNamedGuide(String name);

  /// Heading for visited-place progress.
  ///
  /// In en, this message translates to:
  /// **'Visited places'**
  String get geographicInfoVisitedPlaces;

  /// Heading for visited-destination progress.
  ///
  /// In en, this message translates to:
  /// **'Visited destinations'**
  String get geographicInfoVisitedDestinations;

  /// Opens the country or destination map.
  ///
  /// In en, this message translates to:
  /// **'Explore on map'**
  String get geographicInfoExploreMap;

  /// Accessible Atlas interface text: atlasCountryLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading your archive...'**
  String get atlasCountryLoading;

  /// Accessible Atlas interface text: atlasCountryCopyWithMemories.
  ///
  /// In en, this message translates to:
  /// **'A destination filled with your memories.'**
  String get atlasCountryCopyWithMemories;

  /// Accessible Atlas interface text: atlasCountryCopyPlanned.
  ///
  /// In en, this message translates to:
  /// **'A destination in your plans.'**
  String get atlasCountryCopyPlanned;

  /// Accessible Atlas interface text: atlasCountryCopyWishlist.
  ///
  /// In en, this message translates to:
  /// **'One of the places you want to see one day.'**
  String get atlasCountryCopyWishlist;

  /// Accessible Atlas interface text: atlasCountryCopyEmpty.
  ///
  /// In en, this message translates to:
  /// **'Your memories from this country will appear here.'**
  String get atlasCountryCopyEmpty;

  /// Accessible Atlas interface text: atlasCountryMetricMemories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get atlasCountryMetricMemories;

  /// Accessible Atlas interface text: atlasCountryMetricDestinations.
  ///
  /// In en, this message translates to:
  /// **'Destinations'**
  String get atlasCountryMetricDestinations;

  /// Accessible Atlas interface text: atlasCountryMetricPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get atlasCountryMetricPlaces;

  /// Confirmation body for moving a saved journal entry to Trash.
  ///
  /// In en, this message translates to:
  /// **'This memory will stay in Trash for 30 days. You can restore it during that time.'**
  String get memoryDeleteWarning;

  /// Confirmation title shown before moving one memory to Trash.
  ///
  /// In en, this message translates to:
  /// **'Move this memory to Trash?'**
  String get memoryMoveToTrashTitle;

  /// Status after a saved journal entry has been moved to Trash.
  ///
  /// In en, this message translates to:
  /// **'Memory moved to Trash.'**
  String get memoryMovedToTrash;

  /// Error after a journal entry could not be restored from Trash.
  ///
  /// In en, this message translates to:
  /// **'The memory couldn\'t be restored.'**
  String get memoryRestoreFailed;

  /// Status after detaching a photo from a saved journal entry.
  ///
  /// In en, this message translates to:
  /// **'Photo removed from this Memory.'**
  String get memoryPhotoRemoved;

  /// Error when undoing the removal of a photo from an entry fails.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be restored.'**
  String get memoryPhotoRestoreFailed;

  /// Status after detaching a specific place while retaining its broader destination.
  ///
  /// In en, this message translates to:
  /// **'Place link removed. The destination is retained.'**
  String get memoryDestinationLinkRemoved;

  /// Error when the previous place association cannot be restored.
  ///
  /// In en, this message translates to:
  /// **'The place link could not be restored.'**
  String get memoryPlaceLinkRestoreFailed;

  /// Status after removing an entry from a trip while keeping the entry in the archive.
  ///
  /// In en, this message translates to:
  /// **'Memory removed from Trip.'**
  String get memoryRemovedFromTrip;

  /// Error when the previous trip association cannot be restored.
  ///
  /// In en, this message translates to:
  /// **'The Trip link could not be restored.'**
  String get memoryTripLinkRestoreFailed;

  /// Instruction when moving an entry requires another trip.
  ///
  /// In en, this message translates to:
  /// **'Create another Trip before moving this Memory.'**
  String get memoryTripRequired;

  /// Title of the dialog for assigning a journal entry to a different trip.
  ///
  /// In en, this message translates to:
  /// **'Move Memory to Trip'**
  String get memoryMoveToTripTitle;

  /// Explains that the trip assignment can be undone.
  ///
  /// In en, this message translates to:
  /// **'The previous Trip relationship can be undone.'**
  String get memoryMoveToTripSubtitle;

  /// Status after moving a journal entry to another trip.
  ///
  /// In en, this message translates to:
  /// **'Memory moved to Trip.'**
  String get memoryTripMoved;

  /// Error when undoing a move to another trip fails.
  ///
  /// In en, this message translates to:
  /// **'The Trip assignment could not be restored.'**
  String get memoryTripAssignmentRestoreFailed;

  /// Error when moving an entry to Trash fails.
  ///
  /// In en, this message translates to:
  /// **'The memory couldn\'t be moved to Trash.'**
  String get memoryDeleteFailed;

  /// Error when detaching a photo from an entry fails.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be removed.'**
  String get memoryPhotoRemoveFailed;

  /// Error when detaching the place associated with an entry fails.
  ///
  /// In en, this message translates to:
  /// **'The place link could not be removed.'**
  String get memoryPlaceLinkRemoveFailed;

  /// Error when detaching an entry from a trip fails.
  ///
  /// In en, this message translates to:
  /// **'The Trip link could not be removed.'**
  String get memoryTripLinkRemoveFailed;

  /// Error when reassigning an entry to another trip fails.
  ///
  /// In en, this message translates to:
  /// **'The Memory could not be moved.'**
  String get memoryMoveToTripFailed;

  /// Action that removes a journal entry from a trip and keeps it in the archive.
  ///
  /// In en, this message translates to:
  /// **'Remove from Trip'**
  String get memoryRemoveFromTrip;

  /// Action that opens the trip selection dialog for a journal entry.
  ///
  /// In en, this message translates to:
  /// **'Move to another Trip'**
  String get memoryMoveToAnotherTrip;

  /// Status after removing one page from the current Travel Book.
  ///
  /// In en, this message translates to:
  /// **'Page removed.'**
  String get travelBookPageRemoved;

  /// Status after moving a Travel Book to Trash.
  ///
  /// In en, this message translates to:
  /// **'Travel book moved to Trash.'**
  String get travelBookMovedToTrash;

  /// Error when restoring a Travel Book from Trash fails.
  ///
  /// In en, this message translates to:
  /// **'The Travel Book could not be restored.'**
  String get travelBookRestoreFailed;

  /// Activity label before PDF export progress can be measured.
  ///
  /// In en, this message translates to:
  /// **'Preparing PDF…'**
  String get travelBookPreparingPdf;

  /// PDF export status with the percentage in the percent placeholder.
  ///
  /// In en, this message translates to:
  /// **'Exporting PDF… {percent}%'**
  String exportPdfProgress(Object percent);

  /// Confirmation title for moving a Travel Book to Trash.
  ///
  /// In en, this message translates to:
  /// **'Move travel book to Trash?'**
  String get travelBookDeleteTitle;

  /// Explains the restore period and which material remains in the archive.
  ///
  /// In en, this message translates to:
  /// **'The travel book, its pages, and linked media can be restored for 30 days. The source trip and memories remain unchanged.'**
  String get travelBookDeleteWarning;

  /// Error when moving a Travel Book to Trash fails.
  ///
  /// In en, this message translates to:
  /// **'The travel book couldn\'t be moved to Trash.'**
  String get travelBookDeleteFailed;

  /// Label for the backup memory-count row.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get backupMemories;

  /// Number of memories included in a backup.
  ///
  /// In en, this message translates to:
  /// **'{count} memories'**
  String backupMemoryCount(int count);

  /// Number of Travel Books included in a backup.
  ///
  /// In en, this message translates to:
  /// **'{count} Travel Books'**
  String backupTravelBookCount(int count);

  /// Title used by the blocking backup progress dialog.
  ///
  /// In en, this message translates to:
  /// **'Backing up…'**
  String get backupInProgress;

  /// Dialog title when creating a password-protected archive.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup'**
  String get backupPasswordTitle;

  /// Explains that restore requires the password selected for the backup.
  ///
  /// In en, this message translates to:
  /// **'A backup whose password is forgotten cannot be restored.'**
  String get backupPasswordWarning;

  /// Instruction shown before entering an encrypted backup password.
  ///
  /// In en, this message translates to:
  /// **'Enter the password to restore this backup.'**
  String get backupPasswordRestoreInstruction;

  /// Encrypted backup password was rejected.
  ///
  /// In en, this message translates to:
  /// **'This password does not match the backup.'**
  String get backupErrorPassword;

  /// Backup format or database version is unsupported.
  ///
  /// In en, this message translates to:
  /// **'This backup version is not supported.'**
  String get backupErrorUnsupported;

  /// Selected backup file no longer exists.
  ///
  /// In en, this message translates to:
  /// **'The selected backup file could not be found.'**
  String get backupErrorMissing;

  /// Backup or restore cannot continue because of storage.
  ///
  /// In en, this message translates to:
  /// **'There is not enough free storage to complete this action.'**
  String get backupErrorStorage;

  /// Backup validation or integrity check failed.
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged or incomplete.'**
  String get backupErrorCorrupted;

  /// Fallback backup error without technical details.
  ///
  /// In en, this message translates to:
  /// **'This backup could not be opened safely. Try another copy.'**
  String get backupErrorGeneric;

  /// User-safe fallback shown when backup creation fails.
  ///
  /// In en, this message translates to:
  /// **'The backup couldn\'t be created. Try again.'**
  String get backupErrorCreateGeneric;

  /// Shown when another data operation blocks backup or restore.
  ///
  /// In en, this message translates to:
  /// **'Another data operation is in progress. Try again shortly.'**
  String get backupErrorBusy;

  /// Shown when backup file-system access fails without a confirmed low-space cause.
  ///
  /// In en, this message translates to:
  /// **'The backup file couldn\'t be read or written. Check file access and available storage.'**
  String get backupErrorFileAccess;

  /// Label for the first password field when creating an encrypted backup.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get backupPasswordLabel;

  /// Label for entering the same backup password a second time.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get backupConfirmPasswordLabel;

  /// Validation error when the two backup password fields differ.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get backupPasswordMismatch;

  /// Button that submits the password form and continues the backup operation.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get backupContinue;

  /// Accessible action to make the password field readable.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get a11yRevealEntry;

  /// Accessible action to mask the password field.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get a11yConcealEntry;

  /// Progress label while setting up a backup.
  ///
  /// In en, this message translates to:
  /// **'Preparing backup…'**
  String get backupProgressPreparing;

  /// Progress label while copying the archive database into the backup.
  ///
  /// In en, this message translates to:
  /// **'Adding database…'**
  String get backupProgressAddingDatabase;

  /// Progress while copying photos. Current and total count photo files.
  ///
  /// In en, this message translates to:
  /// **'Adding photos {current} of {total}…'**
  String backupProgressAddingPhotos(Object current, Object total);

  /// Progress while copying previews. Current and total count thumbnail files.
  ///
  /// In en, this message translates to:
  /// **'Adding thumbnails {current} of {total}…'**
  String backupProgressAddingThumbnails(Object current, Object total);

  /// Progress label while writing backup metadata.
  ///
  /// In en, this message translates to:
  /// **'Adding metadata…'**
  String get backupProgressAddingMetadata;

  /// Progress label while assembling the backup file.
  ///
  /// In en, this message translates to:
  /// **'Creating backup archive…'**
  String get backupProgressCreatingArchive;

  /// Status when a backup file has been written.
  ///
  /// In en, this message translates to:
  /// **'Backup complete.'**
  String get backupProgressComplete;

  /// Progress label while deriving an encryption key from the backup password.
  ///
  /// In en, this message translates to:
  /// **'Creating encryption key…'**
  String get backupProgressDerivingKey;

  /// Progress label while encrypting archive contents.
  ///
  /// In en, this message translates to:
  /// **'Encrypting backup…'**
  String get backupProgressEncrypting;

  /// Status when the encrypted backup file has been published.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup complete.'**
  String get backupProgressEncrypted;

  /// Progress label while inspecting a selected backup file.
  ///
  /// In en, this message translates to:
  /// **'Reading backup…'**
  String get backupProgressReading;

  /// Progress label while restoring the local archive database.
  ///
  /// In en, this message translates to:
  /// **'Restoring database…'**
  String get backupProgressRestoringDatabase;

  /// Progress while restoring photos. Current and total count photo files.
  ///
  /// In en, this message translates to:
  /// **'Restoring photos {current} of {total}…'**
  String backupProgressRestoringPhotos(Object current, Object total);

  /// Progress while restoring previews. Current and total count thumbnail files.
  ///
  /// In en, this message translates to:
  /// **'Restoring thumbnails {current} of {total}…'**
  String backupProgressRestoringThumbnails(Object current, Object total);

  /// Progress label while committing a verified restore.
  ///
  /// In en, this message translates to:
  /// **'Finalizing restore…'**
  String get backupProgressFinalizing;

  /// Status after replacing or merging local archive data successfully.
  ///
  /// In en, this message translates to:
  /// **'Restore complete.'**
  String get backupProgressRestoreComplete;

  /// Progress label while opening the encrypted archive with its password.
  ///
  /// In en, this message translates to:
  /// **'Decrypting backup…'**
  String get backupProgressDecrypting;

  /// Status after authenticating a password-protected backup.
  ///
  /// In en, this message translates to:
  /// **'Encrypted backup verified.'**
  String get backupProgressVerified;

  /// Action to look for additional places on the destination map.
  ///
  /// In en, this message translates to:
  /// **'Search for new places'**
  String get travelMapSearchNewPlaces;

  /// Accessible action for switching the map to a flat view.
  ///
  /// In en, this message translates to:
  /// **'Switch to 2D view'**
  String get travelMapSwitchTo2d;

  /// Accessible action for switching the map to a pitched view.
  ///
  /// In en, this message translates to:
  /// **'Switch to 3D view'**
  String get travelMapSwitchTo3d;

  /// Accessible action for rotating the map so north is at the top.
  ///
  /// In en, this message translates to:
  /// **'Reset to north'**
  String get travelMapResetNorth;

  /// Accessible action for centering the map on the current location.
  ///
  /// In en, this message translates to:
  /// **'Go to my location'**
  String get travelMapFocusMyLocation;

  /// Instruction while moving the map beneath a stationary placement pin.
  ///
  /// In en, this message translates to:
  /// **'Move the map to place the pin.'**
  String get travelMapPlacePinHint;

  /// Heading when confirming a place suggested from map or photo context.
  ///
  /// In en, this message translates to:
  /// **'Is this the place?'**
  String get travelMapChoosePlaceTitle;

  /// Instructions for selecting a displayed place or placing a personal pin.
  ///
  /// In en, this message translates to:
  /// **'Choose one of the places shown on the map or add your own pin.'**
  String get travelMapChoosePlaceBody;

  /// Short confirmation after a change has been saved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get commonSaved;

  /// Accessible action for opening the selected place in Atlas.
  ///
  /// In en, this message translates to:
  /// **'Atlas details'**
  String get travelMapAtlasDetail;

  /// Action for creating a backup protected by a user-selected password.
  ///
  /// In en, this message translates to:
  /// **'Create password-protected backup'**
  String get backupCreateEncrypted;

  /// Action to detach a photo from the selected journal entry.
  ///
  /// In en, this message translates to:
  /// **'Remove photo from Memory'**
  String get memoryRemovePhoto;

  /// Status after replacing the cover image of a trip.
  ///
  /// In en, this message translates to:
  /// **'Trip cover changed.'**
  String get tripCoverChanged;

  /// Error when saving a different cover image for a trip fails.
  ///
  /// In en, this message translates to:
  /// **'The trip cover couldn\'t be changed.'**
  String get tripCoverChangeFailed;

  /// Status after removing the cover image of a trip.
  ///
  /// In en, this message translates to:
  /// **'Trip cover removed.'**
  String get tripCoverRemoved;

  /// Error when removing the cover image of a trip fails.
  ///
  /// In en, this message translates to:
  /// **'The Trip cover could not be removed.'**
  String get tripCoverRemoveFailed;

  /// Status after moving a trip to Trash while preserving its journal entries.
  ///
  /// In en, this message translates to:
  /// **'Trip moved to Trash. Memories stay in your archive.'**
  String get tripMovedToTrash;

  /// Error when restoring a trip from Trash fails.
  ///
  /// In en, this message translates to:
  /// **'The trip couldn\'t be restored.'**
  String get tripRestoreFailed;

  /// Error when moving a trip to Trash fails.
  ///
  /// In en, this message translates to:
  /// **'The trip couldn\'t be moved to Trash.'**
  String get tripDeleteFailed;

  /// Action to remove a trip cover image.
  ///
  /// In en, this message translates to:
  /// **'Remove Trip cover'**
  String get tripRemoveCover;

  /// Confirmation body for moving a personal place to Trash. Name is the selected place.
  ///
  /// In en, this message translates to:
  /// **'{name} will stay in Trash for 30 days. Memories keep their destination connection, and no photos are deleted.'**
  String poiTrashWarning(Object name);

  /// Status after moving a personal place to Trash.
  ///
  /// In en, this message translates to:
  /// **'Place moved to Trash.'**
  String get poiMovedToTrash;

  /// Error when restoring a personal place from Trash fails.
  ///
  /// In en, this message translates to:
  /// **'The place couldn\'t be restored.'**
  String get poiRestoreFailed;

  /// Error when moving a personal place to Trash fails.
  ///
  /// In en, this message translates to:
  /// **'The place couldn\'t be moved to Trash.'**
  String get poiDeleteFailed;

  /// Heading for the saved visit events at the selected place.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get poiVisitsTitle;

  /// Explains which details a user can edit for a manually recorded visit.
  ///
  /// In en, this message translates to:
  /// **'Correct a date or remove a manual visit.'**
  String get poiVisitsSubtitle;

  /// Badge for a visit inferred from a saved journal entry.
  ///
  /// In en, this message translates to:
  /// **'From Memory'**
  String get poiVisitFromMemory;

  /// Badge for a visit recorded explicitly by the user.
  ///
  /// In en, this message translates to:
  /// **'Manual visit'**
  String get poiVisitManual;

  /// Action for changing the date of a manually recorded visit.
  ///
  /// In en, this message translates to:
  /// **'Edit visit date'**
  String get poiEditVisitDate;

  /// Action for removing a manually recorded visit.
  ///
  /// In en, this message translates to:
  /// **'Remove visit'**
  String get poiRemoveVisit;

  /// Status after saving the updated visit.
  ///
  /// In en, this message translates to:
  /// **'Visit updated.'**
  String get poiVisitUpdated;

  /// Error when saving an updated visit fails.
  ///
  /// In en, this message translates to:
  /// **'The visit could not be updated.'**
  String get poiVisitUpdateFailed;

  /// Fallback for a photo that could not be displayed.
  ///
  /// In en, this message translates to:
  /// **'Photo unavailable'**
  String get poiPhotoUnavailable;

  /// Action that removes the selected place link from a Memory.
  ///
  /// In en, this message translates to:
  /// **'Remove place'**
  String get memoryRemoveSpecificPlace;

  /// Privacy-safe startup message shown when interrupted restore recovery is not safe.
  ///
  /// In en, this message translates to:
  /// **'Recovery needs attention. Your data is safe. Try recovery again before opening the app.'**
  String get restoreRecoveryBlockedMessage;

  /// Heading for the application appearance setting.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearanceTitle;

  /// Explanation for the application appearance setting.
  ///
  /// In en, this message translates to:
  /// **'Choose how Travel Archive looks.'**
  String get appearanceSubtitle;

  /// Theme choice that follows the device appearance.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get themeSystemDefault;

  /// Light application theme choice.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// Dark application theme choice.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// Action to download a destination map.
  ///
  /// In en, this message translates to:
  /// **'Download for offline use'**
  String get offlineDestinationDownload;

  /// Fixed offline map detail level.
  ///
  /// In en, this message translates to:
  /// **'Up to zoom 13'**
  String get offlineDestinationZoom;

  /// Exact calculated offline tile count.
  ///
  /// In en, this message translates to:
  /// **'{count} map tiles'**
  String offlineDestinationTiles(int count);

  /// Conservative offline storage range.
  ///
  /// In en, this message translates to:
  /// **'About {min}–{max}'**
  String offlineDestinationEstimate(String min, String max);

  /// Cache reuse explanation without unmeasured byte claim.
  ///
  /// In en, this message translates to:
  /// **'Previously cached map data will be reused. Actual network usage may be lower than the total map size.'**
  String get offlineDestinationCacheReuse;

  /// Accessible label for the offline map confirmation sheet.
  ///
  /// In en, this message translates to:
  /// **'Offline map download for {destination}'**
  String offlineMapConfirmationSemantics(String destination);

  /// Offline destination download title.
  ///
  /// In en, this message translates to:
  /// **'Download {destination} for offline use'**
  String offlineMapDownloadDestinationTitle(String destination);

  /// The one fixed offline detail profile.
  ///
  /// In en, this message translates to:
  /// **'Includes destination and nearby detail'**
  String get offlineMapFixedZoom;

  /// Exact calculated unique tile count.
  ///
  /// In en, this message translates to:
  /// **'{count} map tiles'**
  String offlineMapTileCount(int count);

  /// Estimated download size range.
  ///
  /// In en, this message translates to:
  /// **'About {minimum}–{maximum}'**
  String offlineMapEstimate(String minimum, String maximum);

  /// Storage probe could not return a value.
  ///
  /// In en, this message translates to:
  /// **'Available storage could not be read'**
  String get offlineMapStorageUnknown;

  /// Available device storage.
  ///
  /// In en, this message translates to:
  /// **'Available storage: {bytes}'**
  String offlineMapAvailableStorage(String bytes);

  /// Soft tile-cap confirmation warning.
  ///
  /// In en, this message translates to:
  /// **'This destination area is large. Confirm before downloading.'**
  String get offlineMapLargeCoverageWarning;

  /// Accurate shared ambient-cache explanation.
  ///
  /// In en, this message translates to:
  /// **'Previously cached map data will be reused. Actual network usage may be lower than the total map size.'**
  String get offlineMapCacheReuse;

  /// Current network state shown before download.
  ///
  /// In en, this message translates to:
  /// **'Network: {network}'**
  String offlineMapNetworkState(String network);

  /// Explicit cellular-data override.
  ///
  /// In en, this message translates to:
  /// **'Allow mobile data for this download'**
  String get offlineMapAllowMobileData;

  /// Default offline download network policy.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi only is on by default.'**
  String get offlineMapWifiDefault;

  /// Wi-Fi network kind.
  ///
  /// In en, this message translates to:
  /// **'Wi-Fi'**
  String get offlineMapNetworkWifi;

  /// Cellular network kind.
  ///
  /// In en, this message translates to:
  /// **'Mobile data'**
  String get offlineMapNetworkMobile;

  /// Offline network kind.
  ///
  /// In en, this message translates to:
  /// **'No connection'**
  String get offlineMapNetworkOffline;

  /// Unknown network kind.
  ///
  /// In en, this message translates to:
  /// **'Network status unavailable'**
  String get offlineMapNetworkUnknown;

  /// Offline native resource progress.
  ///
  /// In en, this message translates to:
  /// **'Downloaded {completed} of {required}'**
  String offlineMapProgress(int completed, int required);

  /// Cancels an incomplete offline map download.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get offlineMapCancel;

  /// Starts the fixed z13 offline destination download.
  ///
  /// In en, this message translates to:
  /// **'Download for offline use'**
  String get offlineMapDownloadAction;

  /// Invalid destination bounds error.
  ///
  /// In en, this message translates to:
  /// **'This destination isn\'t available for offline use.'**
  String get offlineMapErrorInvalidBounds;

  /// Region too large error.
  ///
  /// In en, this message translates to:
  /// **'This destination can\'t be fully saved for offline use.'**
  String get offlineMapErrorRegionTooLarge;

  /// Tile cap error.
  ///
  /// In en, this message translates to:
  /// **'This download exceeds the offline tile safety limit.'**
  String get offlineMapErrorTileLimit;

  /// Storage safety error.
  ///
  /// In en, this message translates to:
  /// **'There is not enough available storage for this download.'**
  String get offlineMapErrorStorage;

  /// Wi-Fi-only policy error.
  ///
  /// In en, this message translates to:
  /// **'Connect to Wi-Fi or allow mobile data to download this map.'**
  String get offlineMapErrorWifi;

  /// Network unavailable error.
  ///
  /// In en, this message translates to:
  /// **'A network connection is needed to download this map.'**
  String get offlineMapErrorNetwork;

  /// Provider capability gate disabled error.
  ///
  /// In en, this message translates to:
  /// **'Map downloads are temporarily unavailable. Try again later.'**
  String get offlineMapErrorProviderDisabled;

  /// Provider unavailable error.
  ///
  /// In en, this message translates to:
  /// **'The map download service is unavailable. Try again later.'**
  String get offlineMapErrorProviderUnavailable;

  /// Native region repair error.
  ///
  /// In en, this message translates to:
  /// **'Repair this map before using it.'**
  String get offlineMapErrorRepair;

  /// Partial light/dark coverage error.
  ///
  /// In en, this message translates to:
  /// **'Only one map theme is ready. Repair the download to finish the other theme.'**
  String get offlineMapErrorPartial;

  /// Offline map deletion error.
  ///
  /// In en, this message translates to:
  /// **'The downloaded map couldn\'t be deleted. Try again.'**
  String get offlineMapErrorDelete;

  /// Generic offline download error.
  ///
  /// In en, this message translates to:
  /// **'The map couldn\'t be downloaded. Try again.'**
  String get offlineMapErrorDownload;

  /// Settings section title for offline map management.
  ///
  /// In en, this message translates to:
  /// **'Offline Maps'**
  String get offlineMapSettingsTitle;

  /// Empty state for offline maps settings.
  ///
  /// In en, this message translates to:
  /// **'No destinations downloaded yet.'**
  String get offlineMapSettingsEmpty;

  /// Pauses an offline map download.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get offlineMapPause;

  /// Resumes an offline map download.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get offlineMapResume;

  /// Repairs partial offline map theme coverage.
  ///
  /// In en, this message translates to:
  /// **'Repair'**
  String get offlineMapRepair;

  /// Completed logical offline destination state.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get offlineMapStateDownloaded;

  /// Active logical offline destination state.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get offlineMapStateDownloading;

  /// Paused logical offline destination state.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get offlineMapStatePaused;

  /// Logical offline destination repair state.
  ///
  /// In en, this message translates to:
  /// **'Needs repair'**
  String get offlineMapStateNeedsRepair;

  /// Per-theme offline readiness in a logical destination.
  ///
  /// In en, this message translates to:
  /// **'Light: {light} · Dark: {dark}'**
  String offlineMapThemeStatus(String light, String dark);

  /// A native theme region is ready.
  ///
  /// In en, this message translates to:
  /// **'ready'**
  String get offlineMapThemeReady;

  /// A native theme region needs repair.
  ///
  /// In en, this message translates to:
  /// **'needs repair'**
  String get offlineMapThemeMissing;

  /// Last native-region reconciliation date.
  ///
  /// In en, this message translates to:
  /// **'Last checked: {date}'**
  String offlineMapLastValidated(String date);

  /// Subtle offline map notice outside a completed destination footprint.
  ///
  /// In en, this message translates to:
  /// **'You are outside the downloaded map area.'**
  String get offlineMapOutsideCoverage;

  /// Returns the offline map camera to a completed destination footprint.
  ///
  /// In en, this message translates to:
  /// **'Return to downloaded area'**
  String get offlineMapReturnToCoverage;

  /// Opens the destination-only offline map picker from settings.
  ///
  /// In en, this message translates to:
  /// **'Choose a destination to download'**
  String get offlineMapChooseDestinationAction;

  /// Title for the destination-only offline map picker.
  ///
  /// In en, this message translates to:
  /// **'Choose a destination'**
  String get offlineMapChooseDestinationTitle;

  /// Explains that the offline map picker contains destinations, not POIs.
  ///
  /// In en, this message translates to:
  /// **'Choose a country or search for a destination.'**
  String get offlineMapChooseDestinationSubtitle;

  /// destination-only offline picker search field hint.
  ///
  /// In en, this message translates to:
  /// **'Search destinations or countries'**
  String get offlineMapSearchDestinationHint;

  /// Empty state for the destination-only offline picker.
  ///
  /// In en, this message translates to:
  /// **'No destinations found.'**
  String get offlineMapNoDestinationsFound;

  /// Settings section for private local On This Day reminders.
  ///
  /// In en, this message translates to:
  /// **'On This Day reminders'**
  String get onThisDayRemindersTitle;

  /// Reminder status when disabled.
  ///
  /// In en, this message translates to:
  /// **'Reminders are off.'**
  String get onThisDayRemindersOff;

  /// Privacy-safe active reminder status.
  ///
  /// In en, this message translates to:
  /// **'Reminders are scheduled on this device.'**
  String get onThisDayRemindersActive;

  /// Disabled reminder mode.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get notificationModeOff;

  /// Low-frequency reminder mode.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get notificationModeHighlights;

  /// Reminder mode for each eligible calendar day.
  ///
  /// In en, this message translates to:
  /// **'Every matching day'**
  String get notificationModeEveryMatchingDay;

  /// Optional non-sensitive notification label preference.
  ///
  /// In en, this message translates to:
  /// **'Show an On This Day label in notifications'**
  String get notificationShowDetails;

  /// Explains privacy protection for local reminders.
  ///
  /// In en, this message translates to:
  /// **'Memory, place, note, photo and location details are never shown on the lock screen.'**
  String get notificationPrivacyDescription;

  /// Preferred local reminder time.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get notificationReminderTime;

  /// Permission error for local reminders.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications in Settings to use reminders.'**
  String get notificationPermissionDenied;

  /// Android notification channel name for private local reminders.
  ///
  /// In en, this message translates to:
  /// **'Travel Archive reminders'**
  String get notificationChannelName;

  /// Android notification channel description for private local reminders.
  ///
  /// In en, this message translates to:
  /// **'Private memory reminders on this device'**
  String get notificationChannelDescription;

  /// Choice of offline map style variants to retain.
  ///
  /// In en, this message translates to:
  /// **'Map theme to download'**
  String get offlineMapThemeChoiceTitle;

  /// Download only the light map style.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get offlineMapThemeChoiceLight;

  /// Download only the dark map style.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get offlineMapThemeChoiceDark;

  /// Download both map style variants.
  ///
  /// In en, this message translates to:
  /// **'Light and dark'**
  String get offlineMapThemeChoiceBoth;

  /// A map theme intentionally omitted from a destination download.
  ///
  /// In en, this message translates to:
  /// **'not selected'**
  String get offlineMapThemeNotSelected;

  /// Dedicated screen for downloaded offline destination maps.
  ///
  /// In en, this message translates to:
  /// **'Downloaded maps'**
  String get offlineMapDownloadsTitle;

  /// Explains the downloaded maps management entry.
  ///
  /// In en, this message translates to:
  /// **'Destination maps saved on this device'**
  String get offlineMapDownloadsSubtitle;

  /// Number of logical destination map downloads.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 destination downloaded} other {{count} destinations downloaded}}'**
  String offlineMapDownloadsCount(int count);

  /// User-accessible deleted content screen title.
  ///
  /// In en, this message translates to:
  /// **'Trash'**
  String get trashTitle;

  /// Explains the empty Trash retention policy.
  ///
  /// In en, this message translates to:
  /// **'Deleted content stays here for 30 days before it is permanently deleted.'**
  String get trashEmptyBody;

  /// Restores an item from Trash.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get trashRestore;

  /// Irreversibly deletes a Trash item.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get trashDeletePermanently;

  /// Irreversibly deletes every visible Trash item.
  ///
  /// In en, this message translates to:
  /// **'Empty Trash'**
  String get trashEmpty;

  /// Confirmation copy for irreversible Trash deletion.
  ///
  /// In en, this message translates to:
  /// **'This action cannot be undone.'**
  String get trashPermanentDeleteMessage;

  /// Confirms successful Trash restoration.
  ///
  /// In en, this message translates to:
  /// **'Content restored.'**
  String get trashRestored;

  /// Confirms successful permanent Trash deletion.
  ///
  /// In en, this message translates to:
  /// **'Trash emptied.'**
  String get trashDeleted;

  /// Confirms one Trash item was permanently deleted.
  ///
  /// In en, this message translates to:
  /// **'Content permanently deleted.'**
  String get trashItemDeleted;

  /// Explains that permanent deletion was safely blocked.
  ///
  /// In en, this message translates to:
  /// **'Nothing was deleted because this content could not be safely verified.'**
  String get trashDeleteBlocked;

  /// Explains that permanent deletion needs a later retry.
  ///
  /// In en, this message translates to:
  /// **'Content could not be permanently deleted yet.'**
  String get trashDeleteRecovery;

  /// Confirms a partial Empty Trash result.
  ///
  /// In en, this message translates to:
  /// **'Some content was permanently deleted.'**
  String get trashEmptyPartial;

  /// Travel Archive message: trashSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 selected} other {{count} selected}}'**
  String trashSelectedCount(int count);

  /// Travel Archive message: trashDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect all'**
  String get trashDeselectAll;

  /// Travel Archive message: trashSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get trashSelectAll;

  /// Travel Archive message: trashSelect.
  ///
  /// In en, this message translates to:
  /// **'Select'**
  String get trashSelect;

  /// Travel Archive message: trashMoreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get trashMoreOptions;

  /// Travel Archive message: trashRestorePartial.
  ///
  /// In en, this message translates to:
  /// **'Restored: {restored} · Not restored: {failed}'**
  String trashRestorePartial(int restored, int failed);

  /// Travel Archive message: trashRestoredCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 item restored} other {{count} items restored}}'**
  String trashRestoredCount(int count);

  /// Travel Archive message: trashDeleteSelectedTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {Delete 1 item permanently?} other {Delete {count} items permanently?}}'**
  String trashDeleteSelectedTitle(int count);

  /// Travel Archive message: trashDeleteSelectedMessage.
  ///
  /// In en, this message translates to:
  /// **'These items will be removed from this device and cannot be recovered.'**
  String get trashDeleteSelectedMessage;

  /// Travel Archive message: trashEmptyConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {Permanently delete 1 item from Trash?} other {Permanently delete {count} items from Trash?}}'**
  String trashEmptyConfirmTitle(int count);

  /// Travel Archive message: trashEmptyConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Everything in Trash will be permanently removed from this device. This cannot be undone.'**
  String get trashEmptyConfirmMessage;

  /// Travel Archive message: trashDeletedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 item permanently deleted} other {{count} items permanently deleted}}'**
  String trashDeletedCount(int count);

  /// Travel Archive message: trashDeletePartial.
  ///
  /// In en, this message translates to:
  /// **'{deleted, plural, one {1 item deleted} other {{deleted} items deleted}} · {remaining, plural, one {1 still in Trash} other {{remaining} still in Trash}}'**
  String trashDeletePartial(int deleted, int remaining);

  /// Travel Archive message: trashItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 item in Trash} other {{count} items in Trash}}'**
  String trashItemCount(int count);

  /// Travel Archive message: trashRetentionSummary.
  ///
  /// In en, this message translates to:
  /// **'Items are permanently deleted after 30 days. You can restore them until then.'**
  String get trashRetentionSummary;

  /// Travel Archive message: trashEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Trash is empty'**
  String get trashEmptyTitle;

  /// Travel Archive message: trashRecoveryRequired.
  ///
  /// In en, this message translates to:
  /// **'Recovery required'**
  String get trashRecoveryRequired;

  /// Travel Archive message: trashPendingPermanentDeletion.
  ///
  /// In en, this message translates to:
  /// **'Pending permanent deletion'**
  String get trashPendingPermanentDeletion;

  /// Travel Archive message: trashDaysRemaining.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 day remaining} other {{count} days remaining}}'**
  String trashDaysRemaining(int count);

  /// Travel Archive message: trashKindMemory.
  ///
  /// In en, this message translates to:
  /// **'Memory'**
  String get trashKindMemory;

  /// Travel Archive message: trashKindPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get trashKindPhoto;

  /// Travel Archive message: trashKindTrip.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get trashKindTrip;

  /// Travel Archive message: trashKindPlace.
  ///
  /// In en, this message translates to:
  /// **'Place'**
  String get trashKindPlace;

  /// Travel Archive message: trashKindTravelBook.
  ///
  /// In en, this message translates to:
  /// **'Travel Book'**
  String get trashKindTravelBook;

  /// Travel Archive message: trashKindTravelBookPage.
  ///
  /// In en, this message translates to:
  /// **'Travel Book page'**
  String get trashKindTravelBookPage;

  /// Travel Archive message: trashKindUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown item'**
  String get trashKindUnknown;

  /// Travel Archive message: trashUntitledMemory.
  ///
  /// In en, this message translates to:
  /// **'Untitled memory'**
  String get trashUntitledMemory;

  /// Travel Archive message: trashUntitledPhoto.
  ///
  /// In en, this message translates to:
  /// **'Untitled photo'**
  String get trashUntitledPhoto;

  /// Travel Archive message: trashUntitledTrip.
  ///
  /// In en, this message translates to:
  /// **'Untitled trip'**
  String get trashUntitledTrip;

  /// Travel Archive message: trashUntitledPlace.
  ///
  /// In en, this message translates to:
  /// **'Untitled place'**
  String get trashUntitledPlace;

  /// Travel Archive message: trashUntitledTravelBook.
  ///
  /// In en, this message translates to:
  /// **'Untitled Travel Book'**
  String get trashUntitledTravelBook;

  /// Travel Archive message: trashUntitledTravelBookPage.
  ///
  /// In en, this message translates to:
  /// **'Untitled Travel Book page'**
  String get trashUntitledTravelBookPage;

  /// Travel Archive message: offlineMapDeleteDestinationTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {destination} map?'**
  String offlineMapDeleteDestinationTitle(String destination);

  /// Travel Archive message: offlineMapDeleteActiveMessage.
  ///
  /// In en, this message translates to:
  /// **'The current download will stop and its offline map data will be removed from this device.'**
  String get offlineMapDeleteActiveMessage;

  /// Travel Archive message: offlineMapDeleteMessage.
  ///
  /// In en, this message translates to:
  /// **'The offline map data for this destination will be removed from this device. You can download it again later.'**
  String get offlineMapDeleteMessage;

  /// Travel Archive message: offlineMapDeleteAction.
  ///
  /// In en, this message translates to:
  /// **'Delete map'**
  String get offlineMapDeleteAction;

  /// Travel Archive message: offlineMapProgressPercent.
  ///
  /// In en, this message translates to:
  /// **'{percent}%'**
  String offlineMapProgressPercent(int percent);

  /// Travel Archive message: offlineMapStoredOnDevice.
  ///
  /// In en, this message translates to:
  /// **'The selected destination area is saved only on this device for use without a connection.'**
  String get offlineMapStoredOnDevice;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Journey facts'**
  String get travelBookFieldStats;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Place title'**
  String get travelBookFieldChapterTitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Place date'**
  String get travelBookFieldChapterDate;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Place facts'**
  String get travelBookFieldChapterStats;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Place story'**
  String get travelBookFieldChapterSummary;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Credit'**
  String get travelBookFieldAttribution;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'App name'**
  String get travelBookFieldBrandName;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Book label'**
  String get travelBookFieldBookType;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get travelBookStudioSource;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Page'**
  String get travelBookStudioPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get travelBookStudioBook;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get travelBookStudioPreview;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'All pages'**
  String get travelBookStudioStoryboard;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Duplicate page'**
  String get travelBookStudioDuplicatePage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Changes saved · preview needs an update'**
  String get travelBookStudioDraftChanged;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Changes saved · preview is ready'**
  String get travelBookStudioPreviewReady;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Edit page'**
  String get travelBookStudioEditPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Page actions'**
  String get travelBookStudioPageActions;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'No source memories are available.'**
  String get travelBookStudioNoMemories;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get travelBookStudioIncluded;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Excluded'**
  String get travelBookStudioExcluded;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Page character'**
  String get travelBookStudioBookStyle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Changes typography, spacing and photo treatment across the whole book.'**
  String get travelBookStudioBookStyleDescription;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Changes the accent and cover palette without rearranging your pages.'**
  String get travelBookStudioColorMoodDescription;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Choose photos and arrange their pages'**
  String get travelBookStudioArrangeMemoryPages;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Tap a photo to include it in or remove it from the book.'**
  String get travelBookStudioPhotoSelectionHint;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Page distribution'**
  String get travelBookStudioPageDistribution;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Choose a split, then tap a photo to move or reorder it precisely.'**
  String get travelBookStudioPageDistributionHint;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Apply and update pages'**
  String get travelBookStudioApplyPagePlan;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Move here'**
  String get travelBookStudioMovePhotoHere;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Selected photo'**
  String get travelBookStudioSelectedPhotoActions;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Earlier'**
  String get travelBookStudioEarlier;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get travelBookStudioLater;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get travelBookStudioPreviousPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get travelBookStudioNextPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Move to a new page'**
  String get travelBookStudioMoveToNewPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Arrange photos'**
  String get travelBookStudioArrangePhotos;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Book details'**
  String get travelBookStudioBookDetails;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Author, cover color, story text and final page'**
  String get travelBookStudioBookDetailsDescription;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Book structure'**
  String get travelBookStudioPageStructure;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t duplicate the page.'**
  String get travelBookStudioDuplicateFailed;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'PDF export cancelled'**
  String get travelBookStudioExportCancelled;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get travelBookEditorSaved;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Updating book…'**
  String get travelBookEditorUpdating;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t update the preview'**
  String get travelBookEditorUpdateFailed;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get travelBookEditorLayout;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Content'**
  String get travelBookEditorContent;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get travelBookEditorAppearance;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Pages'**
  String get travelBookEditorPages;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get travelBookEditorExport;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Layouts for this page'**
  String get travelBookEditorCompatibleLayouts;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'This is the best layout for these photos.'**
  String get travelBookEditorNoAlternateLayouts;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Recommended'**
  String get travelBookEditorRecommended;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Use layout'**
  String get travelBookEditorApplyLayout;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Page style'**
  String get travelBookEditorPageStyle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get travelBookEditorAccentColor;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get travelBookEditorBackground;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Cover photo'**
  String get travelBookEditorCoverPhoto;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Move memory chapters together. Move other pages individually.'**
  String get travelBookEditorBookOrganizerHint;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Memory chapters'**
  String get travelBookEditorMemoryChapters;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Added pages'**
  String get travelBookEditorManualPages;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Fixed book section'**
  String get travelBookEditorFixedPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Added book section'**
  String get travelBookEditorAddedPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Select a photo'**
  String get travelBookEditorSelectPhoto;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Edit ending'**
  String get travelBookEditorEditEnding;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Remove ending page'**
  String get travelBookEditorRemoveEnding;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Add ending page'**
  String get travelBookEditorAddEnding;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'A final reflection you can edit anytime.'**
  String get travelBookEditorEndingPageDescription;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Journey maps'**
  String get travelBookEditorMapPagesTitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Add overview maps when location data is available.'**
  String get travelBookEditorMapPagesSubtitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Use as featured photo'**
  String get travelBookEditorPhotoHero;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Remove from book'**
  String get travelBookEditorPhotoExclude;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'A travel book must keep at least one memory'**
  String get travelBookEditorKeepOneMemory;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Memory removed from the book'**
  String get travelBookEditorMemoryRemoved;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Remove this memory?'**
  String get travelBookEditorRemoveMemoryTitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Its pages leave this book. The memory and photos stay in your archive.'**
  String get travelBookEditorRemoveMemorySubtitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Page tools'**
  String get travelBookEditorPageTools;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get travelBookEditTitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get travelBookEditDate;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get travelBookEditLocation;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get travelBookEditStory;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Edit cover'**
  String get travelBookEditCover;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Subtitle'**
  String get travelBookCoverSubtitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get travelBookCoverYear;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Text page'**
  String get travelBookAddTextPageTitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Add free-form text between memory chapters.'**
  String get travelBookAddTextPageSubtitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'New text page'**
  String get travelBookAddTextPageDialogTitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Write your text'**
  String get travelBookAddTextPageDialogHint;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Restore the book cover.'**
  String get travelBookAddCoverPageSubtitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Restore the journey statistics page.'**
  String get travelBookAddSummaryPageSubtitle;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Book updated'**
  String get travelBookEditorBookUpdated;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get travelBookPreviewZoomIn;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get travelBookPreviewZoomOut;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get travelBookMoveEarlier;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get travelBookMoveLater;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Previous page'**
  String get travelBookMoveToPreviousPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Next page'**
  String get travelBookMoveToNextPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'New page'**
  String get travelBookMoveToNewPage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get travelBookLibraryContinue;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Duplicate book'**
  String get travelBookLibraryDuplicate;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Last edited'**
  String get travelBookLibraryLastEdited;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Ready to export as a PDF'**
  String get travelBookExportPreflightReady;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'The preview will be updated before export'**
  String get travelBookExportPreflightStale;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Sand'**
  String get travelBookStudioCoverColorSand;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Warm white'**
  String get travelBookStudioCoverColorWarmWhite;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Mist'**
  String get travelBookStudioCoverColorMist;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Sage'**
  String get travelBookStudioCoverColorSage;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Stone'**
  String get travelBookStudioCoverColorStone;

  /// Travel Book editor text.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get travelBookStudioCoverColorMidnight;

  /// Title used for a duplicated Travel Book.
  ///
  /// In en, this message translates to:
  /// **'{title} copy'**
  String travelBookLibraryCopyTitle(String title);

  /// User-facing label for the final POI category poiCategoryHistoricSite.
  ///
  /// In en, this message translates to:
  /// **'Historic Site'**
  String get poiCategoryHistoricSite;

  /// User-facing label for the final POI category poiCategoryArchaeologicalSite.
  ///
  /// In en, this message translates to:
  /// **'Archaeological Site'**
  String get poiCategoryArchaeologicalSite;

  /// User-facing label for the final POI category poiCategoryMonument.
  ///
  /// In en, this message translates to:
  /// **'Monument & Memorial'**
  String get poiCategoryMonument;

  /// User-facing label for the final POI category poiCategoryCastle.
  ///
  /// In en, this message translates to:
  /// **'Castle & Palace'**
  String get poiCategoryCastle;

  /// User-facing label for the final POI category poiCategoryHeritageSite.
  ///
  /// In en, this message translates to:
  /// **'Heritage Site'**
  String get poiCategoryHeritageSite;

  /// User-facing label for the final POI category poiCategoryMuseum.
  ///
  /// In en, this message translates to:
  /// **'Museum'**
  String get poiCategoryMuseum;

  /// User-facing label for the final POI category poiCategoryArtsCulture.
  ///
  /// In en, this message translates to:
  /// **'Arts & Culture'**
  String get poiCategoryArtsCulture;

  /// User-facing label for the final POI category poiCategoryTheatre.
  ///
  /// In en, this message translates to:
  /// **'Theatre & Performing Arts'**
  String get poiCategoryTheatre;

  /// User-facing label for the final POI category poiCategoryReligious.
  ///
  /// In en, this message translates to:
  /// **'Religious Site'**
  String get poiCategoryReligious;

  /// User-facing label for the final POI category poiCategoryNaturalSite.
  ///
  /// In en, this message translates to:
  /// **'Nature'**
  String get poiCategoryNaturalSite;

  /// User-facing label for the final POI category poiCategoryPark.
  ///
  /// In en, this message translates to:
  /// **'Park & Garden'**
  String get poiCategoryPark;

  /// User-facing label for the final POI category poiCategoryViewpoint.
  ///
  /// In en, this message translates to:
  /// **'Viewpoint'**
  String get poiCategoryViewpoint;

  /// User-facing label for the final POI category poiCategoryPublicSquare.
  ///
  /// In en, this message translates to:
  /// **'Square & Public Space'**
  String get poiCategoryPublicSquare;

  /// User-facing label for the final POI category poiCategoryLandmark.
  ///
  /// In en, this message translates to:
  /// **'Landmark'**
  String get poiCategoryLandmark;

  /// User-facing label for the final POI category poiCategoryMarket.
  ///
  /// In en, this message translates to:
  /// **'Market'**
  String get poiCategoryMarket;

  /// User-facing label for the final POI category poiCategoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food & Drink'**
  String get poiCategoryFood;

  /// User-facing label for the final POI category poiCategoryActivity.
  ///
  /// In en, this message translates to:
  /// **'Activities & Attractions'**
  String get poiCategoryActivity;

  /// User-facing label for the final POI category poiCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get poiCategoryOther;

  /// Reviewed product copy for countryDestinationAndPlaceSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search destinations or places'**
  String get countryDestinationAndPlaceSearchHint;

  /// Reviewed product copy for poiVisitStatusTitle.
  ///
  /// In en, this message translates to:
  /// **'Visit status'**
  String get poiVisitStatusTitle;

  /// Reviewed product copy for commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// Reviewed product copy for commonSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get commonSearch;

  /// Reviewed product copy for commonNoResults.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get commonNoResults;

  /// Reviewed product copy for commonClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get commonClear;

  /// Reviewed product copy for commonSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get commonSelectAll;

  /// Reviewed product copy for memoriesFutureNoteBody.
  ///
  /// In en, this message translates to:
  /// **'Your memories, photos, trips, travel books and insights stay together in one private archive.'**
  String get memoriesFutureNoteBody;

  /// Reviewed product copy for travelBookSourcePickerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create a travel book'**
  String get travelBookSourcePickerTitle;

  /// Reviewed product copy for travelBookSourcePickerHeadline.
  ///
  /// In en, this message translates to:
  /// **'What should this book be about?'**
  String get travelBookSourcePickerHeadline;

  /// Reviewed product copy for travelBookSourcePickerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose memories from a trip, date range, country, destination, or your own selection.'**
  String get travelBookSourcePickerSubtitle;

  /// Reviewed product copy for travelBookSourceTripTitle.
  ///
  /// In en, this message translates to:
  /// **'From a trip'**
  String get travelBookSourceTripTitle;

  /// Reviewed product copy for travelBookSourceTripSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use the memories already grouped in one trip.'**
  String get travelBookSourceTripSubtitle;

  /// Reviewed product copy for travelBookSourceDateRangeTitle.
  ///
  /// In en, this message translates to:
  /// **'From a date range'**
  String get travelBookSourceDateRangeTitle;

  /// Reviewed product copy for travelBookSourceDateRangeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Gather every memory recorded between two dates.'**
  String get travelBookSourceDateRangeSubtitle;

  /// Reviewed product copy for travelBookSourceDestinationTitle.
  ///
  /// In en, this message translates to:
  /// **'From a country or destination'**
  String get travelBookSourceDestinationTitle;

  /// Reviewed product copy for travelBookSourceDestinationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Create a book from memories linked to one country or destination.'**
  String get travelBookSourceDestinationSubtitle;

  /// Reviewed product copy for travelBookSourceMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'From selected memories'**
  String get travelBookSourceMemoriesTitle;

  /// Reviewed product copy for travelBookSourceMemoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hand-pick memories across different trips, dates and places.'**
  String get travelBookSourceMemoriesSubtitle;

  /// Reviewed product copy for travelBookSourceChooseTrip.
  ///
  /// In en, this message translates to:
  /// **'Choose a trip'**
  String get travelBookSourceChooseTrip;

  /// Reviewed product copy for travelBookSourceChooseDestination.
  ///
  /// In en, this message translates to:
  /// **'Choose a country or destination'**
  String get travelBookSourceChooseDestination;

  /// Reviewed product copy for travelBookSourceChooseMemories.
  ///
  /// In en, this message translates to:
  /// **'Choose memories'**
  String get travelBookSourceChooseMemories;

  /// Reviewed product copy for travelBookSourceNoTripsTitle.
  ///
  /// In en, this message translates to:
  /// **'No trips yet'**
  String get travelBookSourceNoTripsTitle;

  /// Reviewed product copy for travelBookSourceNoTripsMessage.
  ///
  /// In en, this message translates to:
  /// **'Create a trip first, or use a date range, place or selected memories.'**
  String get travelBookSourceNoTripsMessage;

  /// Reviewed product copy for travelBookSourceNoMemoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'No memories available'**
  String get travelBookSourceNoMemoriesTitle;

  /// Reviewed product copy for travelBookSourceNoMemoriesMessage.
  ///
  /// In en, this message translates to:
  /// **'Add at least one memory before creating a Travel Book.'**
  String get travelBookSourceNoMemoriesMessage;

  /// Reviewed product copy for travelBookSourceNoDestinationsTitle.
  ///
  /// In en, this message translates to:
  /// **'No destinations yet'**
  String get travelBookSourceNoDestinationsTitle;

  /// Reviewed product copy for travelBookSourceNoDestinationsMessage.
  ///
  /// In en, this message translates to:
  /// **'Destination-based books appear after memories are connected to a destination or country.'**
  String get travelBookSourceNoDestinationsMessage;

  /// Reviewed product copy for travelBookEditorPrimaryToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit your book'**
  String get travelBookEditorPrimaryToolsTitle;

  /// Reviewed product copy for travelBookEditorPrimaryToolsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start with the actions you use most.'**
  String get travelBookEditorPrimaryToolsSubtitle;

  /// Reviewed product copy for travelBookEditorEditContent.
  ///
  /// In en, this message translates to:
  /// **'Edit content'**
  String get travelBookEditorEditContent;

  /// Reviewed product copy for travelBookEditorThemeTool.
  ///
  /// In en, this message translates to:
  /// **'Choose theme'**
  String get travelBookEditorThemeTool;

  /// Reviewed product copy for shareMapCustomize.
  ///
  /// In en, this message translates to:
  /// **'Customize'**
  String get shareMapCustomize;

  /// Reviewed product copy for shareMapPresetSection.
  ///
  /// In en, this message translates to:
  /// **'Preset'**
  String get shareMapPresetSection;

  /// Reviewed product copy for shareMapPresetBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get shareMapPresetBalanced;

  /// Reviewed product copy for shareMapPresetClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get shareMapPresetClean;

  /// Reviewed product copy for shareMapPresetStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get shareMapPresetStory;

  /// Reviewed product copy for backupCloudTitle.
  ///
  /// In en, this message translates to:
  /// **'Save to your cloud or files'**
  String get backupCloudTitle;

  /// Reviewed product copy for backupCloudBody.
  ///
  /// In en, this message translates to:
  /// **'Travel Archive creates an encrypted .mmbak file. You choose Google Drive, iCloud Drive, OneDrive, a device folder or another provider in the system picker.'**
  String get backupCloudBody;

  /// Reviewed product copy for backupCloudCreateEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Create encrypted backup'**
  String get backupCloudCreateEncrypted;

  /// Reviewed product copy for backupCreateNewEncrypted.
  ///
  /// In en, this message translates to:
  /// **'Create a new encrypted backup'**
  String get backupCreateNewEncrypted;

  /// Reviewed product copy for backupCloudSaveAction.
  ///
  /// In en, this message translates to:
  /// **'Save to cloud or files'**
  String get backupCloudSaveAction;

  /// Reviewed product copy for backupPlainZipTitle.
  ///
  /// In en, this message translates to:
  /// **'Create an unencrypted ZIP'**
  String get backupPlainZipTitle;

  /// Reviewed product copy for backupPlainZipSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Use only when you need compatibility with the legacy import format. Anyone with the file can read its contents.'**
  String get backupPlainZipSubtitle;

  /// Reviewed product copy for homeOnThisDayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {1 memory from this day} other {{count} memories from this day}}'**
  String homeOnThisDayCount(int count);

  /// Reviewed product copy for travelBookSourceDateRangeName.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end}'**
  String travelBookSourceDateRangeName(String end, String start);

  /// Reviewed product copy for travelBookSourceSelectedMemoriesName.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} selected memory} other{{count} selected memories}}'**
  String travelBookSourceSelectedMemoriesName(int count);

  /// Reviewed product copy for travelBookSourceTripCounts.
  ///
  /// In en, this message translates to:
  /// **'{memories, plural, one {1 memory} other {{memories} memories}} · {photos, plural, one {1 photo} other {{photos} photos}}'**
  String travelBookSourceTripCounts(int memories, int photos);

  /// Reviewed product copy for travelBookSourceMemoryCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{{count} memory} other{{count} memories}}'**
  String travelBookSourceMemoryCount(int count);

  /// Reviewed product copy for travelBookSourceSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String travelBookSourceSelectedCount(int count);

  /// Accessible label for the selected POI personal-memory photo preview.
  ///
  /// In en, this message translates to:
  /// **'{poiName}, {photoCount, plural, =1{1 memory photo} other{{photoCount} memory photos}}'**
  String mapMemoryPreviewSemantics(String poiName, int photoCount);

  /// Accessible action hint for opening the selected POI memories.
  ///
  /// In en, this message translates to:
  /// **'Open memories'**
  String get mapMemoryPreviewOpenMemories;

  /// Guide title including the current country or destination name.
  ///
  /// In en, this message translates to:
  /// **'{entityName} Guide'**
  String geographicInfoEntityGuideTitle(String entityName);

  /// Opens the named country's destination list.
  ///
  /// In en, this message translates to:
  /// **'Destinations in {entityName}'**
  String geographicInfoCountryDestinationsAction(String entityName);

  /// Opens the named destination's place list.
  ///
  /// In en, this message translates to:
  /// **'Places in {entityName}'**
  String geographicInfoDestinationPlacesAction(String entityName);

  /// Action that moves recoverable content to Trash.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get commonMoveToTrash;

  /// Travel Archive UI message: countryDestinationsLoadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Places to explore are loading.'**
  String get countryDestinationsLoadingSubtitle;

  /// Travel Archive UI message: drilldownEmptyMemorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a memory to see it here.'**
  String get drilldownEmptyMemorySubtitle;

  /// Travel Archive UI message: drilldownEmptyVisitedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mark a destination as visited to see it here.'**
  String get drilldownEmptyVisitedSubtitle;

  /// Travel Archive UI message: drilldownEmptyPlannedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a destination to your plans to see it here.'**
  String get drilldownEmptyPlannedSubtitle;

  /// Travel Archive UI message: drilldownEmptyWishlistSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Save a destination to your wishlist to see it here.'**
  String get drilldownEmptyWishlistSubtitle;

  /// Travel Archive UI message: memoryDetailUnavailableSubtitle.
  ///
  /// In en, this message translates to:
  /// **'It may have been removed or is no longer available.'**
  String get memoryDetailUnavailableSubtitle;

  /// Travel Archive UI message: galleryLoadingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Preparing your photos.'**
  String get galleryLoadingSubtitle;

  /// Context-specific Home suggestion action: homeSuggestionImportCta.
  ///
  /// In en, this message translates to:
  /// **'Choose photos'**
  String get homeSuggestionImportCta;

  /// Context-specific Home suggestion action: homeSuggestionDraftCta.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get homeSuggestionDraftCta;

  /// Context-specific Home suggestion action: homeSuggestionLastPlaceCta.
  ///
  /// In en, this message translates to:
  /// **'Open place'**
  String get homeSuggestionLastPlaceCta;

  /// Context-specific Home suggestion action: homeSuggestionTravelBookCta.
  ///
  /// In en, this message translates to:
  /// **'Open book'**
  String get homeSuggestionTravelBookCta;

  /// Search results section label for memories.
  ///
  /// In en, this message translates to:
  /// **'Memories'**
  String get searchMemoriesLabel;

  /// Confirms that a POI was added to the wishlist.
  ///
  /// In en, this message translates to:
  /// **'Added {name} to your wishlist.'**
  String poiStatusWishlistAdded(String name);

  /// Confirms that a POI was removed from the wishlist.
  ///
  /// In en, this message translates to:
  /// **'Removed {name} from your wishlist.'**
  String poiStatusWishlistRemoved(String name);

  /// Confirms that a POI was added to the user's plans.
  ///
  /// In en, this message translates to:
  /// **'Added {name} to your plans.'**
  String poiStatusPlannedAdded(String name);

  /// Confirms that a POI was removed from the user's plans.
  ///
  /// In en, this message translates to:
  /// **'Removed {name} from your plans.'**
  String poiStatusPlannedRemoved(String name);

  /// Number of saved items in the personal archive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {{count} memory} other {{count} memories}}'**
  String archiveMemoryCount(int count);

  /// Number of saved items in the personal archive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {{count} photo} other {{count} photos}}'**
  String archivePhotoCount(int count);

  /// Number of saved items in the personal archive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {{count} trip} other {{count} trips}}'**
  String archiveTripCount(int count);

  /// Number of saved items in the personal archive.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one {{count} book} other {{count} books}}'**
  String archiveBookCount(int count);

  /// Title and accessibility label for the Nearby distance selection sheet.
  ///
  /// In en, this message translates to:
  /// **'Search radius'**
  String get nearbyRadiusTitle;

  /// Travel Archive first-use experience: welcomeExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore for now'**
  String get welcomeExplore;

  /// Travel Archive first-use experience: welcomeRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore a backup'**
  String get welcomeRestore;

  /// Travel Archive first-use experience: firstMemoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your first memory'**
  String get firstMemoryTitle;

  /// Travel Archive first-use experience: firstMemorySubtitle.
  ///
  /// In en, this message translates to:
  /// **'One moment. A place to remember it.'**
  String get firstMemorySubtitle;

  /// Travel Archive first-use experience: firstMemoryWhere.
  ///
  /// In en, this message translates to:
  /// **'Where did it happen?'**
  String get firstMemoryWhere;

  /// Travel Archive first-use experience: firstMemorySaved.
  ///
  /// In en, this message translates to:
  /// **'Your first memory is saved'**
  String get firstMemorySaved;

  /// Product discovery onboarding: tourDiscover
  ///
  /// In en, this message translates to:
  /// **'Discover'**
  String get tourDiscover;

  /// Product discovery onboarding: tourCollect
  ///
  /// In en, this message translates to:
  /// **'Collect'**
  String get tourCollect;

  /// Product discovery onboarding: tourRelive
  ///
  /// In en, this message translates to:
  /// **'Relive'**
  String get tourRelive;

  /// Product discovery onboarding: tourDiscoverTitle
  ///
  /// In en, this message translates to:
  /// **'A world worth\ngetting to know.'**
  String get tourDiscoverTitle;

  /// Product discovery onboarding: tourDiscoverBody
  ///
  /// In en, this message translates to:
  /// **'Explore countries, cities and places in Atlas. Find somewhere new, nearby or far away.'**
  String get tourDiscoverBody;

  /// Product discovery onboarding: tourCollectTitle
  ///
  /// In en, this message translates to:
  /// **'Your places.\nYour stories.'**
  String get tourCollectTitle;

  /// Product discovery onboarding: tourCollectBody
  ///
  /// In en, this message translates to:
  /// **'Mark where you have been and where you want to go. Keep photos and notes together in your personal map and archive.'**
  String get tourCollectBody;

  /// Product discovery onboarding: tourReliveTitle
  ///
  /// In en, this message translates to:
  /// **'From a journey\nto a keepsake.'**
  String get tourReliveTitle;

  /// Product discovery onboarding: tourReliveBody
  ///
  /// In en, this message translates to:
  /// **'Bring your memories together in a travel book. Design its pages and export a PDF to keep or share.'**
  String get tourReliveBody;

  /// Product discovery onboarding: tourNext
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get tourNext;

  /// Product discovery onboarding: tourStart
  ///
  /// In en, this message translates to:
  /// **'Start exploring'**
  String get tourStart;

  /// Product discovery onboarding: tourSample
  ///
  /// In en, this message translates to:
  /// **'Example preview'**
  String get tourSample;

  /// Product discovery onboarding: tourSampleTitle
  ///
  /// In en, this message translates to:
  /// **'A morning in Cappadocia'**
  String get tourSampleTitle;

  /// Product discovery onboarding: tourSampleNote
  ///
  /// In en, this message translates to:
  /// **'Balloons rose with the sun. For a while, we just watched.'**
  String get tourSampleNote;

  /// Product discovery onboarding: tourBookLabel
  ///
  /// In en, this message translates to:
  /// **'TRAVEL BOOK'**
  String get tourBookLabel;

  /// Product discovery onboarding: tourReplay
  ///
  /// In en, this message translates to:
  /// **'Discover Travel Archive'**
  String get tourReplay;

  /// Framework attribution in the open-source licenses screen.
  ///
  /// In en, this message translates to:
  /// **'Powered by Flutter'**
  String get aboutPoweredByFlutter;

  /// Opens system settings to manage existing photo access; does not grant access.
  ///
  /// In en, this message translates to:
  /// **'Photo access settings'**
  String get importPhotoAccessSettings;

  /// Shown after photo access was denied; explains the optional settings and photo-free alternatives.
  ///
  /// In en, this message translates to:
  /// **'Photo access is off. You can change it in Settings, or return to the app and create a memory without photos.'**
  String get importPhotoAccessDenied;

  /// Shown when device policy restricts photo access; does not suggest the user can grant access.
  ///
  /// In en, this message translates to:
  /// **'Photo access is restricted on this device. You can return to the app and create a memory without photos.'**
  String get importPhotoAccessRestricted;

  /// Recoverable error when querying photo authorization failed.
  ///
  /// In en, this message translates to:
  /// **'Photo access could not be checked. Try again.'**
  String get importPhotoAccessUnavailable;
}

class _MemoryMapLocalizationsDelegate
    extends LocalizationsDelegate<MemoryMapLocalizations> {
  const _MemoryMapLocalizationsDelegate();

  @override
  Future<MemoryMapLocalizations> load(Locale locale) {
    return SynchronousFuture<MemoryMapLocalizations>(
      lookupMemoryMapLocalizations(locale),
    );
  }

  @override
  bool isSupported(Locale locale) => <String>[
    'de',
    'en',
    'es',
    'fr',
    'it',
    'ja',
    'ko',
    'pt',
    'ru',
    'tr',
    'zh',
  ].contains(locale.languageCode);

  @override
  bool shouldReload(_MemoryMapLocalizationsDelegate old) => false;
}

MemoryMapLocalizations lookupMemoryMapLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'de':
      return MemoryMapLocalizationsDe();
    case 'en':
      return MemoryMapLocalizationsEn();
    case 'es':
      return MemoryMapLocalizationsEs();
    case 'fr':
      return MemoryMapLocalizationsFr();
    case 'it':
      return MemoryMapLocalizationsIt();
    case 'ja':
      return MemoryMapLocalizationsJa();
    case 'ko':
      return MemoryMapLocalizationsKo();
    case 'pt':
      return MemoryMapLocalizationsPt();
    case 'ru':
      return MemoryMapLocalizationsRu();
    case 'tr':
      return MemoryMapLocalizationsTr();
    case 'zh':
      return MemoryMapLocalizationsZh();
  }

  throw FlutterError(
    'MemoryMapLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}

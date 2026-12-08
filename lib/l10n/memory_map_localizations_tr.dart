// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class MemoryMapLocalizationsTr extends MemoryMapLocalizations {
  MemoryMapLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get backupFileNameLabel => 'yedeğim';

  @override
  String get travelBookPageBackgroundTitle => 'Arka plan rengi';

  @override
  String get travelBookPageBackgroundHelp =>
      'Kitabın bütün sayfalarındaki arka plan rengini belirler.';

  @override
  String get travelBookTextColorTitle => 'Metin rengi';

  @override
  String get travelBookTextColorHelp =>
      'Düşük kontrastlı eşleşmeler kaydedilmeden önce uyarı gösterilir.';

  @override
  String get travelBookCustomColorLabel => 'Özel renk';

  @override
  String get travelBookTextContrastBlocked =>
      'Bu metin ve zemin eşleşmesi yeterince okunaklı değil. Daha güçlü bir kontrast seç.';

  @override
  String get travelBookTextContrastUseAnyway => 'Yine de seç';

  @override
  String get travelBookTextContrastWarningTitle => 'Düşük metin kontrastı';

  @override
  String get travelBookTextContrastWarningBody =>
      'Bu renk önizlemede, PDF’de ve baskıda zor okunabilir. Devam edersen seçtiğin renk aynen kullanılacak.';

  @override
  String get travelBookEditorShowStepTextTitle => 'Sadece fotoğrafları göster';

  @override
  String get travelBookEditorShowStepTextSubtitle =>
      'Anı sayfalarında yalnızca fotoğrafları gösterir.';

  @override
  String get travelBookEditorShowWeatherTitle => 'Hava durumunu göster';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Ülke',
    );
    return '$_temp0';
  }

  @override
  String atlasCountDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Yer',
    );
    return '$_temp0';
  }

  @override
  String atlasCountPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mekan',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing =>
      'Otomatik yer önerileri için fotoğraf konumuna erişim izni gerekiyor.';

  @override
  String get aboutTitle => 'Travel Archive Hakkında';

  @override
  String get aboutEyebrow => 'ÖZEL, YEREL, SİZE AİT';

  @override
  String get aboutHeroTitle => 'Gittiğiniz yerler, sizin hikâyeniz.';

  @override
  String get aboutHeroBody =>
      'Travel Archive, keşfettiğiniz yerleri fotoğraflarınız ve anılarınızla bir araya getirir. Kendi haritanızı oluşturun, gezilerinizi yeniden yaşayın ve anılarınızı size özel gezi kitaplarına dönüştürün.';

  @override
  String get aboutPromiseBody =>
      'Yeni haritalar ve çevrimiçi yer bilgileri için internet bağlantısı gerekir.';

  @override
  String get aboutTrustSectionTitle => 'Anılarınızın kontrolü sizde';

  @override
  String get aboutNoAccountTitle => 'Hesap gerekmez';

  @override
  String get aboutNoAccountBody =>
      'Hesap oluşturmadan ve e-posta adresi vermeden kullanabilirsiniz.';

  @override
  String get aboutNoTrackingTitle => 'Reklamsız kullanım';

  @override
  String get aboutNoTrackingBody =>
      'Reklam göstermez; reklam amacıyla davranış profili oluşturmayız.';

  @override
  String get aboutOfflineFirstTitle => 'İnternetsiz de yanınızda';

  @override
  String get aboutOfflineFirstBody =>
      'Kayıtlı anılarınıza, gezilerinize ve kitaplarınıza internet olmadan erişebilirsiniz. İndirdiğiniz haritaları çevrimdışı kullanabilirsiniz.';

  @override
  String get aboutDataStorageTitle => 'Anılarınız cihazınızda';

  @override
  String get aboutDataStorageBody =>
      'Anılarınız ve eklediğiniz fotoğraflar cihazınızda saklanır. Arşivinizi sunucularımızda tutmayız.';

  @override
  String get aboutBackupTitle => 'Yedeğiniz de size ait';

  @override
  String get aboutBackupBody =>
      'Şifreli yedek cihazınızda hazırlanır. Nereye kaydedileceğine yalnızca siz karar verirsiniz.';

  @override
  String get aboutRecoveryNoteTitle => 'Bir yedeğiniz olsun';

  @override
  String get aboutRecoveryNoteBody =>
      'Hesap olmadığı için arşivinizi bir sunucudan geri getiremeyiz. Cihaz değiştirirken veya uygulamayı silmeden önce yedek alın.';

  @override
  String get aboutInformationSectionTitle => 'Bilgi ve destek';

  @override
  String get aboutWebsite => 'Web sitesi';

  @override
  String get aboutPrivacyRequests => 'Gizlilik talepleri';

  @override
  String get aboutPrivacyPolicy => 'Gizlilik politikası';

  @override
  String get aboutTerms => 'Kullanım koşulları';

  @override
  String get aboutOpenSourceLicenses => 'Lisanslar';

  @override
  String get aboutSupport => 'Uygulama desteği';

  @override
  String get aboutLegalNotConfigured =>
      'Herkese açık sürümle birlikte yayınlanacak';

  @override
  String get aboutLegalUnavailableBadge => 'Yayında değil';

  @override
  String get aboutSupportUnavailableTitle => 'Destek bilgisi kopyalandı';

  @override
  String get aboutSupportUnavailableMessage =>
      'Uygulama sürümünü destek talebine yapıştır.';

  @override
  String aboutVersionBuild(String version, String build) {
    return 'Sürüm $version · Derleme $build';
  }

  @override
  String get addMemoryAddTagHint => 'Etiket ekle...';

  @override
  String get addMemoryCamera => 'Kamera';

  @override
  String get addMemoryChangeDate => 'Değiştir';

  @override
  String get addMemoryDetailsSection => 'Detaylar';

  @override
  String get addMemoryContentRequired =>
      'Bu anıyı kaydetmek için bir not veya fotoğraf ekle.';

  @override
  String addMemoryError(Object error) {
    return 'Hata: $error';
  }

  @override
  String get addMemoryGallery => 'Galeri';

  @override
  String get addMemoryNoteHint => 'Anını, notlarını, düşüncelerini yaz...';

  @override
  String get addMemoryPhotoHelper =>
      'Bu anıyı tamamlamak için bir veya daha fazla fotoğraf ekle.';

  @override
  String get addMemoryPhotoWillBeRemoved =>
      'Kaydettiğinde bu fotoğraf kaldırılacak.';

  @override
  String get addMemoryPhotos => 'Fotoğraflar';

  @override
  String get addMemoryRating => 'Puan:';

  @override
  String get memoryDetailNotesSection => 'Notlar';

  @override
  String get memoryDetailRating => 'Puan';

  @override
  String get addMemorySave => 'Kaydet';

  @override
  String get addMemorySaved => 'Anı kaydedildi!';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yinelenen fotoğraf atlandı.',
      one: '1 yinelenen fotoğraf atlandı.',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => 'Anı taslağı korunsun mu?';

  @override
  String get addMemoryUnsavedBody => 'Henüz kaydedilmemiş değişikliklerin var.';

  @override
  String get addMemoryKeepDraft => 'Taslağı koru';

  @override
  String get addMemoryDiscardChanges => 'Değişiklikleri sil';

  @override
  String get addMemorySelectedLocation => 'Seçilen konum';

  @override
  String get addMemoryStorySection => 'Hikaye';

  @override
  String get addMemorySubtitle =>
      'Tam kaydı not, tarih, etiket ve fotoğraflarla oluştur.';

  @override
  String get addMemorySuggestedTags => 'Önerilen etiketler';

  @override
  String get addMemoryTagsSection => 'Etiketler';

  @override
  String get addMemoryTitle => 'Anı Ekle';

  @override
  String get addMemoryTitleHint => 'Başlık';

  @override
  String get addPoiAdded => 'Mekan eklendi!';

  @override
  String get addPoiCategory => 'Kategori';

  @override
  String get addPoiCategorySelect => 'Kategori seç';

  @override
  String get addPoiCoordinatesHint => 'Geçerli enlem ve boylam gir.';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      'Koordinatlar seçilen yerin sınırları içinde olmalı.';

  @override
  String get addPoiCoordinatesSuggestion =>
      'Öneri: Koordinatları Google Maps üzerinden kopyalayabilirsin.';

  @override
  String get addPoiCoordinatesTitle => 'Koordinatlar';

  @override
  String get addPoiLatitude => 'Enlem';

  @override
  String get addPoiLongitude => 'Boylam';

  @override
  String get addPoiNameHint => 'Örnek: En sevdiğim kafe';

  @override
  String get addPoiNameLabel => 'Mekan adı *';

  @override
  String get addPoiNameRequired => 'Önce bir mekan adı gir.';

  @override
  String get addPoiTitle => 'Yeni mekan ekle';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => 'Yedek içeriği';

  @override
  String get backupContentsSummary =>
      'Tüm anıların, fotoğrafların, gezilerin ve seyahat kitapların yedekte yer alır.';

  @override
  String get backupCreate => 'Yedek oluştur';

  @override
  String get backupCreateNew => 'Yeni bir yedek oluştur';

  @override
  String get backupCreated => 'Yedek hazır';

  @override
  String get backupDatabase => 'Veritabanı';

  @override
  String get backupDatabaseValue => 'Tüm anılar ve kayıtlı yerler';

  @override
  String get backupEstimatedSize => 'Tahmini boyut';

  @override
  String get backupFailed => 'Yedek alınamadı';

  @override
  String get backupSave => 'Dosyalara kaydet';

  @override
  String get backupSaved => 'Yedek kaydedildi';

  @override
  String get backupSaveFailed => 'Yedek kaydedilemedi.';

  @override
  String backupFiles(int count) {
    return '$count fotoğraf';
  }

  @override
  String get backupInfo =>
      'Anılarını ve fotoğraflarını cihazında yedekle. İstersen telefonda tut, istersen güvenli bir yere paylaş.';

  @override
  String get backupHeroTitle => 'Anılarını yanında taşı';

  @override
  String get backupHeroBody =>
      'Yedek bu cihazda hazırlanır. Sen paylaşana kadar hiçbir yere gönderilmez.';

  @override
  String get backupLocalOnly =>
      'Yedekler, sen paylaşana kadar bu cihazda kalır.';

  @override
  String get backupSecurityTitle => 'Parolayla koru';

  @override
  String get backupSecuritySubtitle =>
      'Bu yedeği yalnızca senin bildiğin bir parolayla şifrele.';

  @override
  String get backupRestoreSectionTitle => 'Yedekten geri yükle';

  @override
  String get backupRestoreSectionSubtitle =>
      'Şifresiz bir .zip yedeği veya parola korumalı bir .mmbak yedeğini seç.';

  @override
  String get backupCancelledTitle => 'Yedekleme iptal edildi';

  @override
  String get backupCancelledBody =>
      'Yedek oluşturulmadı. Hazır olduğunda yeniden deneyebilirsin.';

  @override
  String get backupEstimateUnavailable => 'Yedek boyutu şu anda hesaplanamadı.';

  @override
  String backupInvalid(Object error) {
    return 'Geçersiz yedek: $error';
  }

  @override
  String get backupNotesBody =>
      '• Yedek; anıları, fotoğrafları ve seyahat verilerini içerir\n• İkinci bir kopya istiyorsan ZIP dosyasını buluta kaydet\n• Geri yükleme mevcut verileri değiştirir\n• Sen paylaşana kadar yedek cihazda kalır';

  @override
  String get backupNotesTitle => 'Notlar';

  @override
  String get backupPhotos => 'Fotoğraflar';

  @override
  String get backupRestoreButton => 'Yedeği seç';

  @override
  String get backupEncryptedSummary =>
      'Parolayı unutursan yedeğe erişemezsin. Dosyayı saklayan hizmetler ve parolayı bilmeyen hiç kimse içeriğini göremez.';

  @override
  String get backupRestoreComplete => 'Geri yükleme tamamlandı';

  @override
  String get backupRestoreConfirmTitle => 'Yedek geri yüklensin mi?';

  @override
  String get backupRestoreDone =>
      'Yedek başarıyla birleştirildi. Mevcut veriler korundu.';

  @override
  String backupRestoreExported(Object date) {
    return 'Dışa aktarma tarihi: $date';
  }

  @override
  String get backupRestoreFailed => 'Geri yükleme başarısız';

  @override
  String backupRestorePhotos(int count) {
    return 'Fotoğraflar: $count';
  }

  @override
  String backupRestoreSize(Object size) {
    return 'Boyut: $size';
  }

  @override
  String get backupRestoreStarting => 'Yedek geri yükleniyor...';

  @override
  String backupRestoreSummary(int count) {
    return '$count yeni fotoğraf içe aktarıldı. Mevcut veriler korundu ve tekrarlar atlandı.';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return '$memories anı, $places yer ve $photos fotoğraf eklendi. $duplicates tekrar güvenle birleştirildi.';
  }

  @override
  String get backupRestoreWarning =>
      'Mevcut veriler korunur. Yeni anılar, yerler, ziyaretler ve medyalar birleştirilir; tekrar eden kayıtlar yalnızca bir kez tutulur.';

  @override
  String get backupRestoring => 'Geri yükleniyor...';

  @override
  String get backupShare => 'Yedeği paylaş';

  @override
  String backupShareText(Object size) {
    return 'Travel Archive yedeğim - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    return 'Boyut: $size - $count fotoğraf';
  }

  @override
  String get backupStarting => 'Yedek hazırlanıyor...';

  @override
  String get backupSubject => 'Travel Archive yedeği';

  @override
  String get backupTitle => 'Yedekleme';

  @override
  String get backupUnknown => 'Bilinmiyor';

  @override
  String get createMemoryFromPhotos => 'Fotoğraflardan Oluştur';

  @override
  String get createMemoryFromPhotosSubtitle =>
      'Fotoğrafları seç ve konumlarını gözden geçir.';

  @override
  String get createMemoryManual => 'Anı Ekle';

  @override
  String get createMemoryManualSubtitle =>
      'Bir yer seç, ardından anı detaylarını ekle.';

  @override
  String get createMemorySheetSubtitle =>
      'Fotoğraflardan başla veya bir yere bağlı anı ekle.';

  @override
  String get createMemorySheetTitle => 'Yeni bir anı oluştur';

  @override
  String get commonCancel => 'İptal';

  @override
  String get commonDelete => 'Sil';

  @override
  String get connectivityOfflineBanner =>
      'Çevrimdışısın — kayıtlı veriler gösteriliyor. Yeni mekânlar için internet bağlantısı gerekiyor.';

  @override
  String get commonEnable => 'Aç';

  @override
  String get commonError => 'Hata';

  @override
  String get commonLoading => 'Yükleniyor...';

  @override
  String get commonOpen => 'Aç';

  @override
  String get photoAttributionDetails => 'Fotoğraf bilgileri';

  @override
  String get photoAttributionInlineAction => 'Görsel bilgileri';

  @override
  String get photoAttributionSource => 'Kaynak';

  @override
  String get photoAttributionFile => 'Dosya';

  @override
  String get photoAttributionCreator => 'Oluşturan';

  @override
  String get photoAttributionCredit => 'Atıf';

  @override
  String get photoAttributionLicense => 'Lisans';

  @override
  String photoAttributionOpenSource(String source) {
    return '$source üzerinde görüntüle';
  }

  @override
  String get photoAttributionOpenLicense => 'Lisansı görüntüle';

  @override
  String get commonRetry => 'Tekrar dene';

  @override
  String get commonSettings => 'Ayarlar';

  @override
  String get commonSomethingWentWrong => 'Bir şeyler ters gitti';

  @override
  String get commonTryAgainLater => 'Birazdan tekrar dene.';

  @override
  String get commonViewAll => 'Tümü';

  @override
  String get countryLoadingDestinationsSubtitle =>
      'Bu ülkede keşfedilecek yerler yükleniyor.';

  @override
  String get countryLoadingPlacesTitle => 'Yerler yükleniyor...';

  @override
  String get countryMapCountryNotFound => 'Ülke bulunamadı';

  @override
  String get countryMapLoadFailedTapRetry =>
      'Yerler yüklenemedi. Tekrar denemek için dokun.';

  @override
  String get countryMapMarkedVisited => 'Gezildi olarak işaretlendi';

  @override
  String countryMapDestinationsLoaded(int count) {
    return '$count yer yüklendi';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return 'Toplam $total yerden $visible tanesi gösteriliyor';
  }

  @override
  String get countryMapUnmarked => 'Gezildi işareti kaldırıldı';

  @override
  String get countryNoDestinationsLoadedSubtitle =>
      'Bu ülkedeki yerleri yeniden yüklemeyi dene.';

  @override
  String get countryNoDestinationsLoadedTitle => 'Henüz gösterilecek yer yok';

  @override
  String get countryNotVisitedState => 'Gezilmedi';

  @override
  String get countryRefreshingPlaces => 'Yerler yenileniyor...';

  @override
  String get countryUnknown => 'Ülke kullanılamıyor';

  @override
  String get countryVisitedState => 'Gezildi';

  @override
  String get drilldownEmptySubtitle =>
      'Biraz daha anı eklediğinde bu alan kendiliğinden dolmaya başlayacak.';

  @override
  String get drilldownEmptyTitle => 'Henüz sonuç yok';

  @override
  String get drilldownMemoryDestinationsTitle => 'Anıların olan yerler';

  @override
  String get drilldownMemoryCountriesTitle => 'Anı olan ülkeler';

  @override
  String get drilldownMemoryDetailsTitle => 'Anı';

  @override
  String get drilldownPhotosTitle => 'Fotoğraflar';

  @override
  String get drilldownPlannedCountriesTitle => 'Planlanan ülkeler';

  @override
  String get drilldownPlannedPlacesTitle => 'Planlanan mekanlar';

  @override
  String get drilldownStoryFallback => 'Bu anı için henüz not kaydedilmemiş.';

  @override
  String get drilldownVisitedDestinationsTitle => 'Gezdiğin yerler';

  @override
  String get drilldownVisitedCountriesTitle => 'Gezilen ülkeler';

  @override
  String get drilldownVisitedPlacesTitle => 'Gezilen mekanlar';

  @override
  String get drilldownWishlistCountriesTitle => 'Kaydedilen ülkeler';

  @override
  String get drilldownWishlistPlacesTitle => 'Kaydedilen mekanlar';

  @override
  String get globe3dOpen => 'Aç';

  @override
  String get globe3dSelectedCountryHint =>
      'Keşfedilecek yerleri görmek için aç';

  @override
  String get globeMarkCountryVisited => 'Ülkeyi gezildi olarak işaretle';

  @override
  String get globeMarkVisited => 'Gezildi olarak işaretle';

  @override
  String get globeSearchCountryHint => 'Ülke ara';

  @override
  String get homeAddMemory => 'Anı Ekle';

  @override
  String get homeBackupTooltip => 'Yedekle';

  @override
  String get homeContinueDiscoverLabel => 'KEŞFET';

  @override
  String get homeContinueDiscoverSubtitle =>
      'Etrafındaki mekanlara göz at ve yenilerini kaydet.';

  @override
  String get homeContinueDiscoverTitle => 'Yakınında neler var?';

  @override
  String get homeContinueDraftLabel => 'TASLAK';

  @override
  String get homeContinueDraftSubtitle =>
      'Seni bekleyen yarım kalmış bir anı var.';

  @override
  String get homeContinueDraftTitle => 'Taslağını bitir';

  @override
  String get homeContinueLastCountryLabel => 'SON ÜLKE';

  @override
  String get homeContinueLastCountrySubtitle =>
      'Keşfetmeyi bıraktığın ülkeyi aç.';

  @override
  String get homeContinueLastCountryTitle => 'Keşfetmeye devam et';

  @override
  String get homeContinueLastVisitedLabel => 'Son mekân';

  @override
  String get homeContinueLastVisitedSubtitle =>
      'En son görüntülediğin mekânı aç.';

  @override
  String get homeContinueLastVisitedTitle => 'Keşfetmeye devam et';

  @override
  String get homeEmptySubtitle =>
      'İlk anını ekle veya yakınındaki yerleri keşfet.';

  @override
  String get homeEmptyTitle => 'Seyahat Haritanı Başlat';

  @override
  String get homeDraftCompactSubtitle =>
      'Yarım kalan anını düzenlemeye devam et.';

  @override
  String get homeDraftCompactTitle => 'Taslağı sürdür';

  @override
  String get homeEditorialGreeting => 'Merhaba';

  @override
  String get homeEditorialSubtitle =>
      'Anıların, mekânların ve gezilerin bir arada.';

  @override
  String get homeExploreNearby => 'Yakınımdakileri Gör';

  @override
  String get homeGreetingAfternoon => 'İyi günler';

  @override
  String get homeGreetingEvening => 'İyi akşamlar';

  @override
  String get homeGreetingMorning => 'Günaydın';

  @override
  String get homeImportTooltip => 'İçe aktar';

  @override
  String get homeHeroEmptyCta => 'Fotoğraflardan Oluştur';

  @override
  String get homeHeroEmptySubtitle =>
      'Başlamak için fotoğraf seç veya bir mekân ekle.';

  @override
  String get homeHeroEmptyTitle => 'Henüz anı yok';

  @override
  String get homeHeroLatestBadge => 'Son anı';

  @override
  String get homeHeroViewMemory => 'Anıyı gör';

  @override
  String get homeInsightActiveDays30 => 'Aktif Gün\n(30g)';

  @override
  String get homeInsightDestinationsExplored => 'Gezilen\nYerler';

  @override
  String get homeInsightCountriesVisited => 'Gezilen\nÜlke';

  @override
  String get homeInsightMostActiveMonth => 'En Yoğun\nAy';

  @override
  String get homeInsightMostVisited => 'En Sık\nGidilen';

  @override
  String get homeInsightSectionTitle => 'Seyahat Özeti';

  @override
  String get homeInsightTopContinent => 'En Sık\nKıta';

  @override
  String get continentEurope => 'Avrupa';

  @override
  String get continentAsia => 'Asya';

  @override
  String get continentAfrica => 'Afrika';

  @override
  String get continentNorthAmerica => 'Kuzey Amerika';

  @override
  String get continentSouthAmerica => 'Güney Amerika';

  @override
  String get continentOceania => 'Okyanusya';

  @override
  String get homeInsightTotalMemories => 'Toplam\nAnı';

  @override
  String get homeInsightTripsPlanned => 'Planlanan\nGezi';

  @override
  String get homeNearbyCardTitle => 'Yakında Keşfedilecek Yerler';

  @override
  String homeNearbyCountSubtitle(int count) {
    return 'Yakınında $count mekan var';
  }

  @override
  String get homeNearbyCtaEnable => 'Konumu Aç';

  @override
  String get homeNearbyCtaExplore => 'Aç';

  @override
  String get homeNearbyCtaSettings => 'Ayarlar';

  @override
  String get homeNearbyDeniedForever =>
      'Yakınındaki mekânları görmek için Ayarlar\'dan konum erişimine izin ver.';

  @override
  String get homeNearbyDiscoverSubtitle => 'Etrafındaki mekanlara göz at';

  @override
  String get homeNearbyEnableSubtitle =>
      'Yakındaki yerleri görmek için konumunu aç';

  @override
  String get homeQuickActionAddMemory => 'Anı Ekle';

  @override
  String get homeQuickActionImport => 'İçe Aktar';

  @override
  String get homeQuickActionNearby => 'Yakınımda';

  @override
  String get homeRecentMemoriesTitle => 'Son anılar';

  @override
  String get homeRecentEmptySubtitle => 'İlk anını eklediğinde burada görünür.';

  @override
  String get homeRecentEmptyTitle => 'Henüz anı yok';

  @override
  String get homeSearchTooltip => 'Ara';

  @override
  String get homeSettingsTooltip => 'Ayarlar';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '+$count bu ay';
  }

  @override
  String get homeStatMemoriesTitle => 'Anılar';

  @override
  String get homeStatMemoriesTotal => 'Toplam anı';

  @override
  String homeStatDestinationsSubtitle(int count) {
    return '$count yer';
  }

  @override
  String get homeStatPlacesTitle => 'Gezdiğin Yerler';

  @override
  String get homeStatPlacesUnit => 'ülke';

  @override
  String get homeStatsInsightsAction => 'İçgörüler';

  @override
  String get homeInsightCardThisMonthTitle => 'Bu ay';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'anı',
      one: 'anı',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => 'Arşivine eklendi';

  @override
  String get homeInsightCardNoNewMemories => 'Bu ay anı eklenmedi';

  @override
  String get homeInsightCardTopDestinationTitle => 'En çok anı';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anı',
      one: '1 anı',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => 'Keşfedilen dünya';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '%$percent keşfedildi';
  }

  @override
  String get homeSuggestionDraftTitle => 'Anı taslağı';

  @override
  String get homeSuggestionDraftHeadline => 'Anını tamamla';

  @override
  String get homeSuggestionDraftSubtitle => 'Kaldığın yerden devam et.';

  @override
  String get homeSuggestionOnThisDayTitle => 'Bu günde';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years yıl önce';
  }

  @override
  String get homeSuggestionTravelBookTitle => 'Seyahat kitabı';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    return '$count anı kitap için hazır';
  }

  @override
  String get homeSuggestionImportTitle => 'Fotoğrafların';

  @override
  String get homeSuggestionImportHeadline => 'Yeni bir anı oluştur';

  @override
  String get homeSuggestionImportSubtitle =>
      'Galerinden fotoğraf seç ve konumlarını gözden geçir.';

  @override
  String get homeSuggestionFirstTitle => 'İlk anı';

  @override
  String get homeSuggestionFirstHeadline => 'Fotoğraflarla başla';

  @override
  String get homeSuggestionFirstSubtitle =>
      'Fotoğrafları seç ve konumlarını gözden geçir.';

  @override
  String get homeSuggestionCta => 'Aç';

  @override
  String get homeAtlasTitle => 'Dünyadaki İzlerin';

  @override
  String get homeAtlasSubtitle =>
      'Gezdiğin yerleri keşfet, sıradaki yerini planla.';

  @override
  String get homeAtlasCta => 'Haritayı Gör';

  @override
  String get homeAtlasMetricCountries => 'Ülke';

  @override
  String get homeAtlasMetricDestinations => 'Yerler';

  @override
  String get homeAtlasMetricPlaces => 'Mekan';

  @override
  String get homeAtlasMetricExplored => 'Keşfedildi';

  @override
  String get homeTravelBookCalloutCta => 'Gezileri Aç';

  @override
  String get homeTravelBookCalloutSubtitle =>
      'Anılarını kişisel bir dijital kitapta topla.';

  @override
  String get homeTravelBookCalloutTitle => 'Seyahat Kitabı';

  @override
  String get homeTravelBooksTitle => 'Seyahat kitapları';

  @override
  String get homeTravelBookOpen => 'Kitabı aç';

  @override
  String get homeTravelBooksAll => 'Tüm kitaplar';

  @override
  String get homeTravelBookEmptyTitle => 'Henüz seyahat kitabı yok';

  @override
  String get homeTravelBookEmptySubtitle =>
      'Bir geziyi her zaman dönebileceğin bir kitaba dönüştür.';

  @override
  String get homeTravelBookCreate => 'Kitap oluştur';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa',
      one: '1 sayfa',
      zero: 'Sayfa yok',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle => 'Tüm yolculukların tek bir yerde.';

  @override
  String get travelBooksLibraryEmptyTitle => 'Henüz seyahat kitabın yok';

  @override
  String get travelBooksLibraryEmptySubtitle =>
      'Bir geziden kitap oluşturduğunda burada görünecek.';

  @override
  String get travelBooksSearchHint => 'Seyahat kitaplarında ara';

  @override
  String get travelBooksSearchEmptyTitle => 'Eşleşen seyahat kitabı yok';

  @override
  String get travelBooksSearchEmptySubtitle =>
      'Başka bir başlık dene veya aramayı temizle.';

  @override
  String get homeTravelProgressDestinations => 'Yerler';

  @override
  String get homeTravelProgressCountriesVisited => 'Gezilen Ülkeler';

  @override
  String get homeTravelProgressMemories => 'Anı';

  @override
  String get homeTravelProgressPlanned => 'Plan';

  @override
  String get homeTravelProgressTitle => 'Seyahat Yolculuğun';

  @override
  String homeWishlistDestinations(int count) {
    return '$count yer';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    return '+$count yer daha';
  }

  @override
  String get homeWishlistTitle => 'Gitmek İstediklerim';

  @override
  String importAlbumSuffix(Object albumName) {
    return '$albumName albümünden';
  }

  @override
  String get importRecentAlbum => 'Son Eklenenler';

  @override
  String get importChooseLocationFirst =>
      'Anı oluşturmadan önce bir konum seç.';

  @override
  String get importChooseManually => 'Manuel seç';

  @override
  String get importChoosePhotosSubtitle =>
      'Birlikte anı oluşturacak fotoğrafları seç.';

  @override
  String get importChoosePhotosTitle => 'Fotoğraflarını seç';

  @override
  String get importChoosePlace => 'Yeri doğrula';

  @override
  String get importClear => 'Temizle';

  @override
  String get searchClear => 'Aramayı temizle';

  @override
  String get importContinueToAddMemory => 'Anıyı düzenlemeye devam et';

  @override
  String get importLocal => 'Yerel';

  @override
  String get importManagePhotoSelection => 'Fotoğraf seçimini düzenle';

  @override
  String get importLimitedPhotoAccessHint =>
      'Yalnızca izin verdiğin fotoğraflar görünüyor. Seçimi buradan istediğin zaman değiştirebilirsin.';

  @override
  String get importManual => 'Manuel';

  @override
  String get importManualPickerCountries => 'Ülkeler';

  @override
  String get importManualPickerHint => 'Ülke, gezi yeri veya mekân ara';

  @override
  String get importManualPickerNoResults => 'Eşleşen konum yok.';

  @override
  String get importManualPickerOnlinePlaces => 'Online Yerler';

  @override
  String get importManualPickerDestinations => 'Gezi yerleri';

  @override
  String get importManualPickerPois => 'Mekânlar';

  @override
  String get importManualPickerSubtitle =>
      'Bu anının ülkesini, gezi yerini veya mekânını seç.';

  @override
  String get importManualPickerTitle => 'Bir yer seç';

  @override
  String get importMatchErrorTitle => 'Yakındaki mekânlar yüklenemedi';

  @override
  String get importMatched => 'Eşleşti';

  @override
  String get importMatchingPlaces => 'Yakındaki mekânlar bulunuyor…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return 'Bu fotoğraflarda $count farklı konum var. Seçtiğin mekân anının tamamına uygulanır.';
  }

  @override
  String get importMetaDefaultDate => 'Varsayılan tarih';

  @override
  String get importMetaGpsPhotos => 'Konumu olan fotoğraflar';

  @override
  String get importMetaPhotos => 'Fotoğraflar';

  @override
  String get importMixedLocationsWarning =>
      'Bu fotoğraflarda birden fazla konum var. İlk konum önerilir; istersen başka bir konum seçebilirsin.';

  @override
  String get importNoGpsSubtitle =>
      'Bu fotoğraflarda konum bilgisi yok. Devam etmek için anının yerini seç.';

  @override
  String get importNoGpsTitle => 'Konum bilgisi bulunamadı';

  @override
  String get importNoPhotosInAlbum => 'Bu albümde fotoğraf bulunamadı.';

  @override
  String get importNoPlacesInRadius =>
      'Seçilen yarıçap içinde yer bulunamadı. Başka bir yarıçap dene veya konumu manuel seç.';

  @override
  String get importSomeSuggestionsUnavailable =>
      'Yakındaki bazı mekânlar yüklenemedi. Mekânı elle seçebilirsin.';

  @override
  String get importPermissionSubtitle =>
      'İçe aktaracağın fotoğrafları sen seçersin. Konum ve tarih bilgileri yalnızca cihazında okunur.';

  @override
  String get importPermissionTitle => 'Fotoğraf erişimi';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    return '$count fotoğraf seçildi$albumSuffix';
  }

  @override
  String get importPickManually => 'Manuel seç';

  @override
  String get importPreparing => 'İçe aktarma hazırlanıyor...';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return 'Fotoğraf: $photos · Konum: $groups';
  }

  @override
  String get importReadError => 'Seçilen fotoğraflar okunamadı.';

  @override
  String get importSelectLocation => 'Konum seç';

  @override
  String get importSelectedPhotos => 'Seçilen fotoğraflar';

  @override
  String get importTitle => 'Anıları içe aktar';

  @override
  String get importPromiseTitle => 'Hayatını yanında getir';

  @override
  String get importPromiseBody =>
      'Senin için önemli fotoğrafları seç. Travel Archive önce onları kontrol eder, oluşturulacak anıları gösterir ve sen onaylamadan hiçbir şey eklemez.';

  @override
  String get importTrustReview =>
      'Eklenmeden önce planlanan her anıyı gözden geçir';

  @override
  String get importTrustDuplicates =>
      'Travel Archive’te bulunan fotoğraflar atlanır';

  @override
  String get importTrustExistingSafe =>
      'Mevcut anılar asla değiştirilmez veya üzerine yazılmaz';

  @override
  String get importChooseSource => 'Nereden başlayacağını seç';

  @override
  String get importSourceSystemTitle => 'Fotoğraf seç';

  @override
  String get importSourceSystemSubtitle =>
      'Telefonunun gizlilik odaklı fotoğraf seçicisini kullan';

  @override
  String get importSourceLibraryTitle => 'Albümlere göz at';

  @override
  String get importSourceLibrarySubtitle =>
      'Bir albüm, tarih aralığı veya büyük bir grup seç';

  @override
  String get importSourceFilesTitle => 'Görüntü dosyaları seç';

  @override
  String get importSourceFilesSubtitle =>
      'Dosyalar’dan veya bağlı bir sağlayıcıdan görüntü aç';

  @override
  String get importPrivateProcessingNote =>
      'Tarihler, konumlar ve kopyalar bu cihazda kontrol edilir. Kaynak dosyalar asla değiştirilmez.';

  @override
  String get importHistoryAction => 'İçe aktarma geçmişi';

  @override
  String get importHistoryTitle => 'İçe aktarma geçmişi';

  @override
  String get importHistoryEmpty =>
      'Tamamlanan içe aktarmalar, sonuçları ve güvenli geri alma seçenekleriyle burada görünür.';

  @override
  String importHistorySummary(int memories, int photos) {
    return '$memories anı · $photos fotoğraf';
  }

  @override
  String get importHistoryUndone => 'Geri alındı';

  @override
  String get importLibraryAccessTitle => 'Fotoğraf arşivine göz at';

  @override
  String get importLibraryAccessBody =>
      'Erişim yalnızca burada albümlere göz atarken kullanılır. Geri dönerek arşiv erişimi vermeden birkaç fotoğraf seçebilirsin.';

  @override
  String get importDateRangeAction => 'Tarih aralığı';

  @override
  String get importSelectAlbumAction => 'Albümü seç';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return 'Fotoğraf $position, seçili: $selected';
  }

  @override
  String get importAnalysisTitle => 'Fotoğrafların kontrol ediliyor';

  @override
  String get importAnalysisBody =>
      'Tarihler ve konumlar okunuyor, dosya güvenliği denetleniyor ve Travel Archive’te bulunan fotoğraflar aranıyor.';

  @override
  String importAnalysisProgress(int completed, int total) {
    return '$total öğeden $completed tanesi kontrol edildi';
  }

  @override
  String get importPreviewTitle => 'İçe aktarman gözden geçirmeye hazır';

  @override
  String get importPreviewBody =>
      'Fotoğrafların nasıl anılara dönüşeceğini ayarla, istersen bir seyahat seç ve istemediklerini dışarıda bırak.';

  @override
  String get importSummaryMemories => 'Oluşturulacak anılar';

  @override
  String get importSummaryNewPhotos => 'Yeni fotoğraflar';

  @override
  String get importSummaryDuplicates => 'Atlanan kopyalar';

  @override
  String get importSummaryStorage => 'Tahmini depolama';

  @override
  String get importGroupingTitle => 'Fotoğrafları şuna dönüştür';

  @override
  String get importGroupingHelp =>
      'Önerilen gruplar zaman ve mesafeyi kullanır';

  @override
  String get importGroupingEvents => 'Önerilen etkinlikler';

  @override
  String get importGroupingDays => 'Her gün için bir anı';

  @override
  String get importGroupingIndividual => 'Her fotoğraf için bir anı';

  @override
  String get importDestinationTitle => 'Seyahate ekle';

  @override
  String get importNoTrip => 'Seyahat yok — Anılar’da tut';

  @override
  String get importNeedsAttention => 'Bilmen gereken birkaç ayrıntı';

  @override
  String importLowConfidenceDates(int count) {
    return '$count fotoğrafta çekim tarihi bulunamadığı için dosya tarihi kullanılıyor.';
  }

  @override
  String importMissingLocations(int count) {
    return '$count fotoğrafta konum yok. Yine de içe aktarılabilirler.';
  }

  @override
  String importUnsupportedItems(int count) {
    return '$count dosya güvenle okunamıyor ve dışarıda bırakılacak.';
  }

  @override
  String get importPlannedMemories => 'Planlanan anılar';

  @override
  String get importExistingSafeBody =>
      'Yalnızca aşağıda işaretli gruplar eklenecek. Mevcut anıların değişmeden kalır.';

  @override
  String importGroupPhotoCount(int count) {
    return '$count yeni fotoğraf';
  }

  @override
  String get importEditMemoryTitle => 'Anıyı gözden geçir';

  @override
  String get importMemoryTitleLabel => 'Başlık (isteğe bağlı)';

  @override
  String get importMemoryDateLabel => 'Anı tarihi';

  @override
  String get importUseSuggestedPlace => 'Önerilen yeri kullan';

  @override
  String importActionCount(int memories, int photos) {
    return '$memories anıyı · $photos fotoğrafı içe aktar';
  }

  @override
  String get importProgressTitle => 'Anıların ekleniyor';

  @override
  String importCommitProgress(int completed, int total) {
    return '$total anıdan $completed tanesi oluşturuldu';
  }

  @override
  String get importCancelMeaning =>
      'Geçerli anıdan sonra durdurabilirsin. Eklenen anılar kalır ve sonuç ekranından geri alınabilir.';

  @override
  String get importCompleteTitle => 'Anıların artık burada';

  @override
  String get importPartialTitle => 'İçe aktarma güvenle durduruldu';

  @override
  String importCompleteSummary(int memories, int photos) {
    return '$photos fotoğraf içeren $memories anı eklendi.';
  }

  @override
  String importDuplicatesSkipped(int count) {
    return 'Zaten bulunan $count fotoğraf atlandı.';
  }

  @override
  String importFailedItems(int count) {
    return '$count fotoğraf eklenemedi. Mevcut anıların hiçbirine dokunulmadı.';
  }

  @override
  String get importViewMemories => 'İçe aktarılan anıları gör';

  @override
  String get importUndoAction => 'Bu içe aktarmayı geri al';

  @override
  String get importUndoing => 'İçe aktarma geri alınıyor…';

  @override
  String get importUndoComplete =>
      'İçe aktarılan anılar Çöp Kutusu’na taşındı.';

  @override
  String importUndoProtected(int undone, int protected) {
    return '$undone anı geri alındı. Değiştirilmiş veya kullanılamayan $protected anı güvenle korundu.';
  }

  @override
  String get importMoreAction => 'Daha fazla içe aktar';

  @override
  String get importErrorTooMany => 'Tek seferde 5.000’den az fotoğraf seç.';

  @override
  String get importErrorTotalTooLarge =>
      'Bu seçim güvenle hazırlanamayacak kadar büyük. Daha küçük bir albüm veya tarih aralığı seç.';

  @override
  String get importErrorBusy =>
      'Başka bir veri işlemi çalışıyor. Tamamlandığında içe aktarmayı yeniden dene.';

  @override
  String get importErrorGeneric =>
      'Bu fotoğraflar güvenle hazırlanamadı. Hiçbir şey eklenmedi.';

  @override
  String get importErrorStorageUnknown =>
      'Kullanılabilir depolama doğrulanamadığı için içe aktarma başlamadı. Yer açıp yeniden dene.';

  @override
  String get importErrorStorageInsufficient =>
      'Bu içe aktarma için yeterli boş alan yok. Daha az fotoğraf seç veya yer aç.';

  @override
  String get importToday => 'Bugün';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğrafla devam et',
      one: '1 fotoğrafla devam et',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => 'Anı bulunamadı.';

  @override
  String get memoryDetailOpenPlace => 'Mekanı aç';

  @override
  String get memoryFeedAll => 'Tümü';

  @override
  String get memoryFeedApply => 'Uygula';

  @override
  String get memoryFeedClearFilter => 'Filtreyi temizle';

  @override
  String get memoryFeedEmpty => 'Henüz anı yok';

  @override
  String get memoryFeedEmptySubtitle => 'Keşfetmeye başla ve ilk anını ekle.';

  @override
  String get memoryFeedEmptyTagged => 'Bu etikete ait anı yok';

  @override
  String get memoryFeedFilterByTag => 'Etikete göre filtrele';

  @override
  String get memoryFeedHighestRated => 'Puanı yüksek olanlar';

  @override
  String get memoryFeedNewestFirst => 'En yeni önce';

  @override
  String get memoryFeedOldestFirst => 'En eski önce';

  @override
  String get memoryFeedSortBy => 'Sırala';

  @override
  String get memoryFeedTitle => 'Anı akışı';

  @override
  String get memoriesFeedActionTitle => 'Anılar';

  @override
  String get memoriesFeedActionSubtitle => 'Kaydedilen tüm anılara göz at.';

  @override
  String get memoriesFutureNoteTitle => 'Anı arşivin';

  @override
  String get memoriesFutureNoteSubtitle =>
      'Öne çıkan anılar, albümler ve hikâyeler burada görünür.';

  @override
  String get memoriesGalleryActionTitle => 'Fotoğraf galerisi';

  @override
  String get memoriesGalleryActionSubtitle =>
      'Kaydedilen fotoğraflarına göz at.';

  @override
  String get memoriesSearchTooltip => 'Anılarda ara';

  @override
  String get memoriesSubtitle =>
      'Anıların, fotoğrafların, gezilerin, seyahat kitapların ve istatistiklerin tek bir kişisel arşivde.';

  @override
  String get memoriesTitle => 'Arşiv';

  @override
  String get navAtlas => 'Atlas';

  @override
  String get navGlobe => 'Keşfet';

  @override
  String get navHome => 'Ana Sayfa';

  @override
  String get navMemories => 'Arşiv';

  @override
  String get navNearby => 'Yakınımda';

  @override
  String get navSearch => 'Ara';

  @override
  String get navStats => 'Özet';

  @override
  String get nearbyLoadingLocation => 'Konumun alınıyor…';

  @override
  String get nearbyOpenLocationSettings => 'Konum ayarlarını aç';

  @override
  String get nearbyRecenterTooltip => 'Ortala ve yenile';

  @override
  String nearbyRefreshFailed(Object error) {
    return 'Yenileme başarısız: $error';
  }

  @override
  String get nearbyPermissionUnavailable => 'Konum erişimi kapalı';

  @override
  String get nearbyGpsTimeout =>
      'Konumun beklenenden uzun sürede alınıyor. Pencereye yaklaşarak tekrar dene.';

  @override
  String get nearbyRefreshLocationFailed => 'Konumun yenilenemedi.';

  @override
  String get nearbySheetAddMemory => 'Anı ekle';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name zaten kayıtlı.';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return 'Zaten istek listende: $name';
  }

  @override
  String get nearbySheetCollapse => 'Daralt';

  @override
  String get nearbySheetDirections => 'Yol tarifi';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      'Yürüyüş yol tarifi, mevcut konumun ve hedef koordinatlarıyla başka bir harita uygulamasında açılır.';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return 'Yol tarifi açılamadı: $error';
  }

  @override
  String get nearbySheetEmpty => 'Yakında gösterilecek yer bulunamadı';

  @override
  String get nearbySheetExpand => 'Genişlet';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mekân bulundu',
      one: '1 mekân bulundu',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => 'Anı';

  @override
  String get nearbySheetNoMapsApp =>
      'Yol tarifi açacak bir harita uygulaması bulunamadı.';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return 'Anı formu açılamadı: $error';
  }

  @override
  String get nearbySheetRefreshTooltip => 'Yakındaki yerleri yenile';

  @override
  String get nearbySheetRetry => 'Tekrar dene';

  @override
  String get nearbySheetSave => 'Kaydet';

  @override
  String nearbySheetSaveFailed(Object error) {
    return 'Kaydetme başarısız: $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name kaydedildi.';
  }

  @override
  String get nearbySheetSavedAction => 'Kayıtlı';

  @override
  String get nearbySheetStatusMemory => 'Anı';

  @override
  String get nearbySheetStatusWishlist => 'İstek listesi';

  @override
  String get nearbySheetTitle => 'Yakındaki yerler';

  @override
  String get nearbySheetWishlist => 'İstek listesi';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return 'İstek listesi işlemi başarısız: $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return 'İstek listene eklendi: $name';
  }

  @override
  String get nearbySheetWishlistedAction => 'Listede';

  @override
  String get nearbyTitle => 'Yakınımda';

  @override
  String get nearbyAddPlace => 'Mekan ekle';

  @override
  String get nearbyHeadingMode => 'Yön takip modu';

  @override
  String get nearbySearchThisArea => 'Bu alanda ara';

  @override
  String get onThisDayEmptySubtitle =>
      'Anı ekledikçe aynı tarihe denk gelen kayıtlar burada görünür.';

  @override
  String get onThisDayEmptyTitle => 'Bu güne ait anı yok';

  @override
  String get onThisDayExploreAdd => 'Keşfet ve anı ekle';

  @override
  String get onThisDayTitle => 'Tarihte Bugün';

  @override
  String get onboardingGetStarted => 'Başla';

  @override
  String get onboardingNext => 'İleri';

  @override
  String get onboardingPage1Subtitle =>
      'Gittiğin yerleri işle, anılarını o yerlere bağlı şekilde sakla.';

  @override
  String get onboardingPage1Title => 'Hayatın haritada';

  @override
  String get onboardingPage2Subtitle =>
      'Yakındaki yerleri bul, kaydet ya da o anı birkaç dokunuşta anıya dönüştür.';

  @override
  String get onboardingPage2Title => 'Etrafındakileri gör';

  @override
  String get onboardingPage3Subtitle =>
      'Yedeklemeyi veya paylaşmayı seçmediğin sürece her şey bu cihazda kalır.';

  @override
  String get onboardingPage3Title => 'Anıların sende kalır';

  @override
  String get onboardingSkip => 'Geç';

  @override
  String get poiAddFirstMemory => 'Bu mekândaki ilk anını ekle.';

  @override
  String get poiAddMemory => 'Anı ekle';

  @override
  String get poiAddedByYou => 'Sen ekledin';

  @override
  String get poiDeletePlace => 'Mekân Çöp Kutusu’na taşınsın mı?';

  @override
  String poiDeletePlaceMessage(Object name) {
    return '\"$name\" silinsin mi? Tüm anılar ve fotoğraflar kaybolacak.';
  }

  @override
  String get poiFromTouristDatabase => 'Turistik veritabanından';

  @override
  String get poiLoadingOnlineDetails => 'Çevrimiçi detaylar yükleniyor...';

  @override
  String get poiLoadingDetails => 'Ayrıntılar yükleniyor…';

  @override
  String get poiMemories => 'Anılar';

  @override
  String get poiNoCachedDescriptionTitle =>
      'Bu yer için henüz önbelleğe alınmış bir açıklama yok.';

  @override
  String get poiNoCachedDescriptionBody =>
      'Çevrimiçi kaynaklardan daha fazla ayrıntı yüklemek için internete bağlan.';

  @override
  String get poiNoMemoriesYet => 'Henüz anı yok';

  @override
  String poiPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğraf',
      one: '1 fotoğraf',
    );
    return '$_temp0';
  }

  @override
  String get poiPlanned => 'Planlandı';

  @override
  String get poiQuickAdd => 'Hızlı Kaydet';

  @override
  String get poiReadMore => 'Devamını oku';

  @override
  String get poiShowLess => 'Daha az göster';

  @override
  String get poiVisitPlanTitle => 'Ziyaret planı';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name → $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return '$currentStatus durumu $targetStatus olarak değiştirilemez.';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeName anılar içerdiği için durumu kaldırılamaz.';
  }

  @override
  String get poiTouristSpot => 'Turistik nokta';

  @override
  String get poiTypeFood => 'Yeme içme';

  @override
  String get poiTypeGeneral => 'Genel';

  @override
  String get poiTypeLandmark => 'Simge nokta';

  @override
  String get poiTypeMarket => 'Pazar';

  @override
  String get poiTypeMonument => 'Anıt';

  @override
  String get poiTypeMuseum => 'Müze';

  @override
  String get poiTypeNature => 'Doğa';

  @override
  String get poiTypeOther => 'Diğer';

  @override
  String get poiTypePark => 'Park Alanı';

  @override
  String get poiTypePlaceMemoryAnchor => 'Yer';

  @override
  String get poiTypeReligious => 'Dini';

  @override
  String get poiVisited => 'Gezildi';

  @override
  String get poiWishlist => 'İstek listesi';

  @override
  String get quickAddAutoTitleHint => 'Mekân adından otomatik oluşturulur.';

  @override
  String get quickAddAddDetails => 'Ayrıntı ekle';

  @override
  String get quickAddAutoTitleLabel => 'Kayıt başlığı';

  @override
  String get quickAddChangePhoto => 'Değiştir';

  @override
  String get quickAddChooseFromGallery => 'Galeriden seç';

  @override
  String get quickAddChoosePhoto => 'Fotoğraf ekle';

  @override
  String get quickAddDefaultTitle => 'Anı';

  @override
  String get quickAddNoteHelper => 'Kısa bir not yeterli.';

  @override
  String get quickAddNoteHint => 'Not yaz (isteğe bağlı)';

  @override
  String get quickAddNoteTitle => 'Ne oldu?';

  @override
  String get quickAddPhotoHint => 'Fotoğraf ekle (isteğe bağlı)';

  @override
  String get quickAddPhotoTitle => 'Fotoğraf';

  @override
  String get quickAddRating => 'Puan';

  @override
  String get quickAddRatingTitle => 'Hızlı puan';

  @override
  String get quickAddRemovePhoto => 'Fotoğrafı kaldır';

  @override
  String get quickAddSaveMemory => 'Anıyı kaydet';

  @override
  String get quickAddSaved => 'Anı kaydedildi.';

  @override
  String get quickAddSaving => 'Kaydediliyor…';

  @override
  String get quickAddSubtitle => 'Anı şimdi kaydet, ayrıntıları sonra ekle.';

  @override
  String get quickAddTags => 'Hızlı etiketler';

  @override
  String get quickAddTakePhoto => 'Fotoğraf çek';

  @override
  String get quickAddTitle => 'Hızlı Kaydet';

  @override
  String get quickMemorySheetNoDestinations => 'Gezi yeri bulunamadı';

  @override
  String get quickMemorySheetNoPois => 'Mekân bulunamadı';

  @override
  String get quickMemorySheetSearchHint => 'Gezi yeri veya mekân ara';

  @override
  String get quickMemorySheetSelectLocationFirst =>
      'Önce bir ülke ya da gezi yeri seç.';

  @override
  String get quickMemorySheetTitle => 'Anı ekle';

  @override
  String get memoryPlacePickerPlaceTitle => 'Mekân seç';

  @override
  String get memoryPlacePickerDestinationTitle => 'Gezi yeri seç';

  @override
  String get memoryPlacePickerCountryTitle => 'Ülke seç';

  @override
  String get memoryPlacePickerWorldSubtitle => 'Tüm dünya';

  @override
  String get quickMemorySheetWithoutPoi => 'Mekân seçmeden ekle';

  @override
  String get quickMemorySheetWithoutPoiHint =>
      'Bir mekân seç, yenisini ekle veya mekânsız devam et.';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return 'Mekan açılamadı: $error';
  }

  @override
  String get searchCountriesLabel => 'Ülkeler';

  @override
  String searchCountryNotFound(Object countryId) {
    return '$countryId ülkesi bulunamadı';
  }

  @override
  String get searchDiscoveryTip => 'Arşivinde ve haritada aranıyor.';

  @override
  String get searchHint => 'Anı, gezi veya yer ara';

  @override
  String get searchLoad => 'Yükle';

  @override
  String searchNoLocalResultsFor(Object query) {
    return '\"$query\" için yerel sonuç yok';
  }

  @override
  String searchNoResultsFor(Object query) {
    return '\"$query\" için sonuç yok';
  }

  @override
  String get searchNoVisitedCountries => 'Henüz gezilen ülke yok';

  @override
  String get searchOpen => 'Aç';

  @override
  String searchPlaceAdded(Object name) {
    return '$name eklendi.';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    return '$name eklendi. $count mekan yüklendi.';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name zaten var!';
  }

  @override
  String get searchDestinationsLabel => 'Gezi yerleri';

  @override
  String get searchPoisLabel => 'Mekânlar';

  @override
  String searchPopulation(Object population) {
    return 'Nüfus: $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => 'Anıt';

  @override
  String get searchQuickChipMuseum => 'Müze';

  @override
  String get searchQuickChipParis => 'Paris';

  @override
  String get searchQuickChipTurkey => 'Türkiye';

  @override
  String get searchQuickSearch => 'Hızlı arama';

  @override
  String get searchTitle => 'Arama';

  @override
  String get searchRecentSearches => 'Son aramalar';

  @override
  String get searchRemoveRecent => 'Son aramayı kaldır';

  @override
  String get searchStartExploring => 'Haritanı doldurmaya başla!';

  @override
  String get searchVisitedCountries => 'Gezilen ülkeler';

  @override
  String searchVisitedCountriesCount(int count) {
    return 'Gezilen ülkeler ($count)';
  }

  @override
  String get settingsBackup => 'Yedekleme';

  @override
  String get settingsContentSubtitle =>
      'Mekan açıklamaları önce seçilen uygulama dilini, sonra İngilizceyi dener.';

  @override
  String get settingsContentTitle => 'İçerik dili';

  @override
  String get settingsDebugDatabase => 'Veritabanı debug';

  @override
  String get settingsGlobeDay => 'Gündüz';

  @override
  String get settingsGlobeNight => 'Gece';

  @override
  String get settingsGlobeSubtitle =>
      '3B dünya görünümünün varsayılan olarak gündüz mü gece mi açılacağını seç.';

  @override
  String get settingsGlobeTitle => 'Dünya görünümü';

  @override
  String get settingsImportMemories => 'Anıları içe aktar';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageEnglish => 'İngilizce';

  @override
  String get settingsLanguageFrench => 'Fransızca';

  @override
  String get settingsLanguageGerman => 'Almanca';

  @override
  String get settingsLanguageJapanese => '日本語';

  @override
  String get settingsLanguageKorean => '한국어';

  @override
  String get settingsLanguagePortuguese => 'Portekizce';

  @override
  String get settingsLanguageSpanish => 'İspanyolca';

  @override
  String get settingsLanguageSubtitle =>
      'Arayüz için sistem dilini ya da desteklenen dillerden birini seç.';

  @override
  String get settingsLanguageSystem => 'Sistem';

  @override
  String get settingsLanguageTitle => 'Uygulama dili';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsTitle => 'Ayarlar';

  @override
  String get settingsToolsTitle => 'Araçlar';

  @override
  String get statsActivityTitle => 'Aktivite';

  @override
  String get statsDestinationsCount => 'Yerler';

  @override
  String statsDestinationCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count yer',
      one: '1 yer',
    );
    return '$_temp0';
  }

  @override
  String get statsCountriesCount => 'Ülkeler';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '$visited / $total ülke';
  }

  @override
  String get statsCoverageTitle => 'Kapsama';

  @override
  String get statsCurrentStreak => 'Güncel seri';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün',
      one: '1 gün',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => 'Veritabanı debug';

  @override
  String get statsLongestStreak => 'En uzun seri';

  @override
  String get statsMemoriesCount => 'Anılar';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anı',
      one: '1 anı',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => 'Aylık zaman çizelgesi';

  @override
  String get statsMostActiveMonth => 'En iyi ay';

  @override
  String get statsMostPhotographedTitle => 'En çok fotoğraflananlar';

  @override
  String get statsNoMemoriesSubtitle =>
      'Etkinliğini ve gezi örüntülerini görmek için anı ekle.';

  @override
  String get statsNoMemoriesTitle => 'İçgörülerin yakında burada olacak';

  @override
  String get statsOverviewTitle => 'Genel bakış';

  @override
  String statsPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğraf',
      one: '1 fotoğraf',
    );
    return '$_temp0';
  }

  @override
  String get statsPhotosCount => 'Fotoğraflar';

  @override
  String statsPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mekân',
      one: '1 mekân',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => 'Mekanlar';

  @override
  String get statsPlanned => 'Planlanan';

  @override
  String get statsRecentlyVisited => 'Son gezilenler';

  @override
  String get statsSettingsTooltip => 'Ayarları aç';

  @override
  String get statsStreaksTitle => 'Seriler';

  @override
  String get statsThisMonth => 'Bu ay';

  @override
  String get statsThisYear => 'Bu yıl';

  @override
  String get statsTitle => 'İstatistikler';

  @override
  String get statsTopCategoriesTitle => 'Öne çıkan kategoriler';

  @override
  String get statsTopDestinationsTab => 'Yerler';

  @override
  String get statsTopListEmpty => 'Sıralamalar için biraz daha anı ekle.';

  @override
  String get statsTopPlacesTab => 'Mekanlar';

  @override
  String get statsTopSpotsTitle => 'Öne çıkan yerler';

  @override
  String get statsVisited => 'Gezilen';

  @override
  String get statsWishlist => 'İstek Listesi';

  @override
  String get statsWorldCoverage => 'Dünya kapsamı';

  @override
  String get travelMapDetails => 'Detay';

  @override
  String get travelMapLoadingPois => 'Mekânlar yükleniyor…';

  @override
  String get travelMapPlaceNotFound => 'Mekân bulunamadı';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mekân',
      one: '1 mekân',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    return '$count mekan yüklendi!';
  }

  @override
  String get travelMapSearchHint => 'Mekân ara';

  @override
  String get travelPlaceFilterAll => 'Tümü';

  @override
  String get destinationLoadingPlacesSubtitle =>
      'Bu gezi yerindeki mekânlar yükleniyor.';

  @override
  String get travelPlaceLoadingPoisTitle => 'Yerler yükleniyor...';

  @override
  String get travelPlaceNoPlacesFoundTitle => 'Yer bulunamadı';

  @override
  String get travelPlaceNoPoisSubtitle =>
      'Henüz kullanılabilir mekân yok. Yenilemek için aşağı çek.';

  @override
  String get travelPlaceRefreshingPois => 'Mekan listesi yenileniyor...';

  @override
  String get travelPlaceSearchHint => 'Mekân ara';

  @override
  String get destinationTitleFallback => 'Gezi yeri';

  @override
  String get commonCreate => 'Oluştur';

  @override
  String get commonEdit => 'Düzenle';

  @override
  String get commonRemove => 'Kaldır';

  @override
  String get commonSave => 'Kaydet';

  @override
  String get tripLabel => 'Gezi';

  @override
  String get tripsLabel => 'Geziler';

  @override
  String get tripNewDialogTitle => 'Yeni gezi';

  @override
  String get tripEditDialogTitle => 'Geziyi düzenle';

  @override
  String get tripTitleHint => 'Gezi başlığı';

  @override
  String get tripSelectTitle => 'Gezi seç';

  @override
  String get tripNew => 'Yeni gezi';

  @override
  String get tripBrowse => 'Gezileri Gör';

  @override
  String get tripRecent => 'Son geziler';

  @override
  String get tripsSearchHint => 'Gezilerde ara';

  @override
  String get tripsEmptyTitle => 'Henüz gezi yok';

  @override
  String get tripsEmptySubtitle => 'Anıları gruplamak için ilk gezini oluştur.';

  @override
  String get tripsSearchEmptyTitle => 'Eşleşen gezi yok';

  @override
  String get tripsSearchEmptySubtitle =>
      'Başka bir başlık dene veya aramayı temizle.';

  @override
  String get tripNoMemories => 'Henüz anı yok';

  @override
  String get tripDeleteTitle => 'Gezi Çöp Kutusu’na taşınsın mı?';

  @override
  String get tripDeleteBody =>
      'Gezi 30 gün boyunca Çöp Kutusu’nda kalır. Anıları arşivinde kalmaya devam eder.';

  @override
  String get tripNotFound => 'Gezi bulunamadı';

  @override
  String get tripMemoriesTitle => 'Anılar';

  @override
  String get tripChangeCover => 'Kapak değiştir';

  @override
  String tripCreatedOn(Object date) {
    return 'Oluşturulma: $date';
  }

  @override
  String get tripCreateBook => 'Seyahat kitabı oluştur';

  @override
  String get tripSummary => 'Gezi özeti';

  @override
  String get tripDateRange => 'Gezi tarihleri';

  @override
  String get tripDateStart => 'Başlangıç';

  @override
  String get tripDateEnd => 'Bitiş';

  @override
  String get tripEditMemories => 'Anıları düzenle';

  @override
  String get tripMemoryRemoved => 'Anı bu geziden çıkarıldı.';

  @override
  String get tripAddExistingMemory => 'Anı ekle';

  @override
  String get tripChooseMemory => 'Bir anı seç';

  @override
  String get tripChooseMemorySubtitle =>
      'Arşivindeki mevcut bir anıyı bu geziye ekle. Başka bir gezideki anı buraya taşınır.';

  @override
  String get tripMemoryAdded => 'Anı bu geziye eklendi.';

  @override
  String get tripNoAvailableMemories => 'Eklenecek anı yok';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      'Arşivindeki tüm anılar zaten bu gezide.';

  @override
  String get tripNoPhotos => 'Bu gezide henüz fotoğraf yok';

  @override
  String get tripCoverPickerTitle => 'Gezi kapağını seç';

  @override
  String get tripCoverPickerSubtitle =>
      'Yalnızca bu gezide kullanılan fotoğraflardan seçim yapabilirsin.';

  @override
  String get tripTravelBookSoon =>
      'Seyahat kitabı yakında burada kullanılabilecek.';

  @override
  String get tripFilterEmpty => 'Bu gezi filtresi için henüz anı yok.';

  @override
  String get tripFilterClear => 'Gezi filtresini temizle';

  @override
  String get tripAllMemories => 'Tüm anılar';

  @override
  String get triplessMemories => 'Gezisiz anılar';

  @override
  String get statsTopTripsTitle => 'Öne çıkan geziler';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anı',
      one: '1 anı',
    );
    return '$_temp0';
  }

  @override
  String tripPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğraf',
      one: '1 fotoğraf',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mekân',
      one: '1 mekân',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => 'Haritayı paylaş';

  @override
  String get shareMapFormatSection => 'Biçim';

  @override
  String get shareMapThemeSection => 'Tema';

  @override
  String get shareMapLayersSection => 'Katmanlar';

  @override
  String get shareMapStatsSection => 'İstatistikler';

  @override
  String get shareMapTitleSection => 'Başlık';

  @override
  String get shareMapFormatPost => 'Gönderi';

  @override
  String get shareMapFormatStory => 'Hikaye';

  @override
  String get shareMapThemeDark => 'Koyu';

  @override
  String get shareMapThemeLight => 'Açık';

  @override
  String get shareMapExplored => 'Keşfedilen';

  @override
  String get shareMapDefaultTitle => 'Benim Seyahat Haritam';

  @override
  String get shareMapSave => 'Kaydet';

  @override
  String get shareMapShare => 'Paylaş';

  @override
  String get shareMapSavedToGallery => 'Galeriye kaydedildi';

  @override
  String get shareMapExportFailed => 'Harita dışa aktarılamadı. Tekrar dene.';

  @override
  String get shareMapCtaTitle => 'Seyahat haritanı paylaş';

  @override
  String get shareMapCtaSubtitle => 'Paylaşılabilir bir harita posteri oluştur';

  @override
  String get galleryTitle => 'Fotoğraf galerisi';

  @override
  String get galleryAllPhotos => 'Tüm fotoğraflar';

  @override
  String get galleryAll => 'Tümü';

  @override
  String get galleryFilterCountry => 'Ülke';

  @override
  String get galleryFilterDestination => 'Gezi yeri';

  @override
  String get galleryFilterPlace => 'Yer';

  @override
  String get galleryFilterTrip => 'Gezi';

  @override
  String get galleryFilterSearchHint => 'Filtre ara';

  @override
  String get galleryFilterNoResults => 'Eşleşen seçenek yok.';

  @override
  String get galleryEmptyTitle => 'Henüz fotoğraf yok';

  @override
  String get galleryEmptySubtitle =>
      'Burada görmek için bir anıya fotoğraf ekle.';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return '$name için fotoğraf yok';
  }

  @override
  String get galleryFilteredEmptySubtitle => 'Başka bir filtre dene.';

  @override
  String get galleryClearFilter => 'Filtreyi temizle';

  @override
  String get galleryLoadMoreFailed => 'Fotoğraflar yüklenemedi.';

  @override
  String get galleryViewerNotFound => 'Bu fotoğraf artık kullanılamıyor.';

  @override
  String get galleryViewerInfo => 'Fotoğraf bilgisi';

  @override
  String get galleryViewerMemory => 'Anı';

  @override
  String get galleryViewerExternalMapsMessage =>
      'Bu işlem, kaydedilmiş koordinatları Travel Archive dışındaki başka bir harita uygulamasında açar.';

  @override
  String get galleryViewerShowOnMap => 'Haritada göster';

  @override
  String get galleryViewerMapAction => 'Haritalarda aç';

  @override
  String get galleryViewerMapFailed => 'Haritalar açılamadı.';

  @override
  String get externalMapsDialogTitle => 'Harici harita uygulaması açılsın mı?';

  @override
  String get offlineMapNotice =>
      'İndirilmiş bir haritayı görüntülüyorsun. Çevrimiçi harita güncellemeleri gösterilmez.';

  @override
  String get travelBookPreviewTitle => 'Seyahat kitabı';

  @override
  String get travelBookEmptyTitle => 'Henüz kitap sayfası yok';

  @override
  String get travelBookEmptySubtitle =>
      'Bu geziyi kitaba dönüştürmek için en az bir anı ekle.';

  @override
  String get travelBookSummaryTitle => 'Gezi özeti';

  @override
  String get travelBookMemories => 'Anılar';

  @override
  String get travelBookPhotos => 'Fotoğraflar';

  @override
  String get travelBookPlaces => 'Mekanlar';

  @override
  String get travelBookCountries => 'Ülkeler';

  @override
  String get travelBookSavePdf => 'PDF’yi kaydet';

  @override
  String get travelBookSharePdf => 'PDF’yi paylaş';

  @override
  String get travelBookSavingPdf => 'PDF hazırlanıyor…';

  @override
  String get travelBookPdfSaved => 'PDF kaydedildi.';

  @override
  String get travelBookPdfFailed => 'PDF dışa aktarılamadı.';

  @override
  String get travelBookLoading => 'Kitabın hazırlanıyor…';

  @override
  String get travelBookBackCover => 'Travel Archive ile oluşturuldu';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return 'Sayfa $current / $total';
  }

  @override
  String get travelBookCreateTitle => 'Seyahat kitabı oluştur';

  @override
  String get travelBookCreateFailed => 'Seyahat kitabı oluşturulamadı.';

  @override
  String get travelBookJourneyMapTitle => 'Seyahat Haritası';

  @override
  String get travelBookUnavailableTitle => 'Seyahat kitabı kullanılamıyor';

  @override
  String get travelBookUnavailableSubtitle =>
      'Bu gezi kitap oluşturmak için yüklenemedi.';

  @override
  String get travelBookNoTripMemoriesTitle => 'Bu gezide henüz anı yok';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      'Bu geziye en az bir anı ekle.';

  @override
  String get travelBookBackToTrip => 'Geziye dön';

  @override
  String get travelBookWizardChooseMemoriesTitle => 'Anıları seç';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      'Tüm anıları kullan veya kitaba eklenecek anıları seç.';

  @override
  String get travelBookWizardChooseThemeTitle => 'Temayı Seç';

  @override
  String get travelBookWizardChooseThemeSubtitle =>
      'Kitabına uygun bir görünüm seç.';

  @override
  String get travelBookWizardPickCoverTitle => 'Kapağı seç';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      'Kapak fotoğrafını seç veya Travel Archive seçsin.';

  @override
  String get travelBookWizardAddSubtitleTitle => 'Alt Başlık Ekle';

  @override
  String get travelBookWizardAddSubtitleSubtitle =>
      'Kapağa istersen kısa bir alt başlık ekle.';

  @override
  String get travelBookWizardMapPagesTitle => 'Harita Sayfaları';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      'Kitabın akıllı yolculuk haritası sayfaları ekleyip eklemeyeceğine karar verin.';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return '$memories anı seçildi • $photos fotoğraf kullanılabilir';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle =>
      'Geziye ait tüm anıları kullan';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      'Yalnızca belirli anıları kullanmak istiyorsan kapat.';

  @override
  String get travelBookWizardAllIncludedTitle =>
      'Gezideki her şey kitaba eklenecek';

  @override
  String get travelBookWizardAllIncludedSubtitle =>
      'Kitabı oluşturmadan önce seçimi değiştirebilirsin.';

  @override
  String get travelBookWizardNoPhotosTitle => 'Bu seçimde fotoğraf yok';

  @override
  String get travelBookWizardNoPhotosSubtitle =>
      'Kitabı şimdi oluşturup kapağı daha sonra seçebilirsin.';

  @override
  String get travelBookWizardCoverSubtitleLabel => 'Kapak alt başlığı';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      'Kapağa istersen kısa bir alt başlık ekle.';

  @override
  String get travelBookWizardCoverSubtitleHint =>
      'Örnek: Su kenarında sakin bir hafta';

  @override
  String get travelBookWizardNoSubtitle => 'Alt başlık yok';

  @override
  String get travelBookWizardInsertMapPagesTitle =>
      'Akıllı harita sayfaları ekle';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      'Gezi yeterli mesafeyi kapsıyorsa rota haritaları ekle.';

  @override
  String get travelBookWizardGenerationSummaryTitle => 'Oluşturma özeti';

  @override
  String get travelBookWizardCoverAutoNoPhoto =>
      'Otomatik (fotoğraf seçilmedi)';

  @override
  String get travelBookWizardCoverAuto => 'Otomatik';

  @override
  String get travelBookWizardCoverCustomPhoto => 'Özel fotoğraf';

  @override
  String get travelBookWizardMapsEnabled => 'Açık';

  @override
  String get travelBookWizardMapsDisabled => 'Kapalı';

  @override
  String get travelBookDatesUnavailable => 'Tarihler yok';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return 'Adım $current / $total';
  }

  @override
  String get travelBookWizardBack => 'Geri';

  @override
  String get travelBookWizardNext => 'İleri';

  @override
  String get travelBookWizardCreateBook => 'Kitabı oluştur';

  @override
  String get travelBookThemeMinimalName => 'Asgari';

  @override
  String get travelBookThemeMinimalDescription =>
      'Temiz, modern ve sade. Fotoğraf odaklı net kitaplar için en iyi seçim.';

  @override
  String get travelBookThemeVintageName => 'Nostaljik';

  @override
  String get travelBookThemeVintageDescription =>
      'Daha sıcak ve arşiv hissi veren, yumuşak çerçeveli ve kağıt dokulu.';

  @override
  String get travelBookThemeModernMagazineName => 'Modern Dergi';

  @override
  String get travelBookThemeModernMagazineDescription =>
      'Daha keskin, editoryal ve daha cesur düzenler için yüksek kontrastlı.';

  @override
  String get travelBookAutomaticCoverTitle => 'Otomatik kapak';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      'Gezi kapağını kullan veya fotoğrafı Travel Archive seçsin.';

  @override
  String get travelBookSelectedMemoryPhoto => 'Seçilen anı fotoğrafı';

  @override
  String travelBookPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğraf',
      one: '1 fotoğraf',
    );
    return '$_temp0';
  }

  @override
  String travelBookMemoriesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anı seçildi',
      one: '1 anı seçildi',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => 'Seyahat kitabını düzenle';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Seyahat kitabı $count uyarıyla yeniden oluşturuldu.',
      one: 'Seyahat kitabı 1 uyarıyla yeniden oluşturuldu.',
      zero: 'Seyahat kitabı yeniden oluşturuldu.',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed =>
      'Seyahat kitabı yeniden oluşturulamadı.';

  @override
  String get travelBookReorderFailed => 'Sayfalar yeniden sıralanamadı.';

  @override
  String get travelBookManualMemoryPageAdded => 'Elle anı sayfası eklendi.';

  @override
  String get travelBookManualMapPageAdded => 'Elle harita sayfası eklendi.';

  @override
  String get travelBookManualQuotePageAdded => 'Metin sayfası eklendi.';

  @override
  String get travelBookAddPageFailed => 'Sayfa eklenemedi.';

  @override
  String get travelBookAddQuotePageDialogTitle => 'Metin sayfası ekle';

  @override
  String get travelBookAddQuotePageDialogHint => 'Metnini yaz';

  @override
  String get travelBookAddQuotePlaceholder => 'Metnini yaz.';

  @override
  String get travelBookProjectNotFoundTitle => 'Seyahat kitabı bulunamadı';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      'Bu proje kaldırılmış olabilir veya oluşturma hiç tamamlanmamış olabilir.';

  @override
  String get travelBookBackToTrips => 'Gezilere dön';

  @override
  String get travelBookPagesTitle => 'Sayfalar';

  @override
  String get travelBookSavingOrder => 'Sıralama kaydediliyor…';

  @override
  String get travelBookNoPagesGenerated => 'Henüz sayfa yok.';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sayfa',
      one: '1 sayfa',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => 'Haritalar açık';

  @override
  String get travelBookMapsOff => 'Haritalar kapalı';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories anı seçildi',
      one: '1 anı seçildi',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos fotoğraf hazır',
      one: '1 fotoğraf hazır',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories =>
      'Seçilen anılar ve fotoğraflar yükleniyor…';

  @override
  String get travelBookSourceMemoriesLoadFailed =>
      'Seçilen anılar yüklenemedi.';

  @override
  String get travelBookRegenerateAll => 'Tümünü yeniden oluştur';

  @override
  String get travelBookAddPageTitle => 'Sayfa ekle';

  @override
  String get travelBookAddPageButton => 'Ekle';

  @override
  String get travelBookExportPdf => 'PDF olarak dışa aktar';

  @override
  String get travelBookInspect => 'İncele';

  @override
  String get travelBookManualTag => 'Özel';

  @override
  String get travelBookAddMemoryPageTitle => 'Anı sayfası';

  @override
  String get travelBookAddMemoryPageSubtitle =>
      'Seçilen anılardan biriyle yeni bir sayfa oluştur.';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle =>
      'Seçilen anılarda anı sayfasına uygun fotoğraf yok.';

  @override
  String get travelBookAddMapPageTitle => 'Harita sayfası';

  @override
  String get travelBookAddMapPageSubtitle =>
      'Seçilen anılara göre bir rota özeti ekle.';

  @override
  String get travelBookAddMapPageDisabledSubtitle =>
      'Harita sayfası için koordinat verisi yok.';

  @override
  String get travelBookAddQuotePageTitle => 'Metin sayfası';

  @override
  String get travelBookAddQuotePageSubtitle =>
      'Anı bölümleri arasına serbest bir metin ekle.';

  @override
  String get travelBookChooseMemory => 'Anı seç';

  @override
  String get travelBookChoosePhoto => 'Fotoğraf seç';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return 'Fotoğraf yuvası $slot';
  }

  @override
  String get travelBookTapChoosePhoto => 'Fotoğraf seçmek için dokun';

  @override
  String get travelBookUserSelectedPhoto =>
      'Kullanıcı tarafından seçilen fotoğraf';

  @override
  String get travelBookGeneratedPhoto => 'Oluşturulan fotoğraf';

  @override
  String get travelBookReset => 'Sıfırla';

  @override
  String get travelBookPageInspectorTitle => 'Sayfa ayrıntıları';

  @override
  String get travelBookTemplateSectionTitle => 'Şablon';

  @override
  String get travelBookPhotosSectionTitle => 'Fotoğraflar';

  @override
  String get travelBookTextSectionTitle => 'Metin';

  @override
  String get travelBookRemovePage => 'Sayfayı kaldır';

  @override
  String get travelBookSaveChangesFailed =>
      'Sayfa değişiklikleri kaydedilemedi.';

  @override
  String travelBookEditFieldTitle(Object field) {
    return '$field düzenle';
  }

  @override
  String get travelBookRemovePageTitle => 'Sayfa kaldırılsın mı?';

  @override
  String get travelBookRemovePageSubtitle =>
      'Bu sayfayı daha sonra yeniden ekleyebilirsin.';

  @override
  String get travelBookTemplateCoverHero => 'Kapak';

  @override
  String get travelBookTemplateSummary => 'Özet';

  @override
  String get travelBookTemplateFullBleed => 'Tam Sayfa';

  @override
  String get travelBookTemplateHeroCaption => 'Büyük Görsel + Başlık';

  @override
  String get travelBookTemplateDuo => 'İkili';

  @override
  String get travelBookTemplateQuad => 'Dörtlü';

  @override
  String get travelBookTemplateMap => 'Harita';

  @override
  String get travelBookTemplateQuote => 'Metin';

  @override
  String get travelBookTemplateBack => 'Arka Kapak';

  @override
  String get travelBookFieldTitle => 'Başlık';

  @override
  String get travelBookFieldSubtitle => 'Alt başlık';

  @override
  String get travelBookFieldDate => 'Tarih';

  @override
  String get travelBookFieldNote => 'Not';

  @override
  String get travelBookFieldQuote => 'Metin';

  @override
  String get travelBookFieldLocation => 'Konum';

  @override
  String get travelBookFieldBranding => 'Marka Metni';

  @override
  String get travelBookStatusDraft => 'Taslak';

  @override
  String get travelBookStatusGenerating => 'Oluşturuluyor';

  @override
  String get travelBookStatusReady => 'Hazır';

  @override
  String get travelBookStatusExporting => 'Dışa Aktarılıyor';

  @override
  String get travelBookStatusFailed => 'Başarısız';

  @override
  String get travelBookPageKindCover => 'Kapak';

  @override
  String get travelBookPageKindSummary => 'Özet';

  @override
  String get travelBookPageKindMemory => 'Anı';

  @override
  String get travelBookPageKindMap => 'Harita';

  @override
  String get travelBookPageKindQuote => 'Metin';

  @override
  String get travelBookPageKindBack => 'Arka Kapak';

  @override
  String get travelBookExportSaveSubtitle =>
      'Oluşturulan kitabı yerel bir PDF dosyası olarak kaydedin.';

  @override
  String get travelBookExportShareSubtitle =>
      'Geçici bir PDF oluşturup sistem paylaşım sayfasını açın.';

  @override
  String get permissionLocationTitle => 'Konum erişimi';

  @override
  String get permissionLocationWhy => 'Konumuna neden ihtiyacımız var:';

  @override
  String get permissionLocationNearby => 'Yakınındaki mekânları göster';

  @override
  String get permissionLocationAccurateMemories =>
      'Anıları doğru konumlarla kaydet';

  @override
  String get permissionLocationFasterMemories =>
      'Daha hızlı anı oluşturmanı sağla';

  @override
  String get permissionLocationPrivacy =>
      'Konumun, yakındaki mekânları göstermek için bu cihazda kullanılır.';

  @override
  String get permissionNotNow => 'Şimdi değil';

  @override
  String get permissionPhotoTitle => 'Fotoğraf erişimi';

  @override
  String get permissionPhotoWhy => 'Fotoğraf erişimine neden ihtiyacımız var:';

  @override
  String get permissionPhotoImportPast =>
      'Seçtiğin seyahat fotoğraflarını içe aktar';

  @override
  String get permissionPhotoAddToMemories => 'Anılarına fotoğraf ekle';

  @override
  String get permissionPhotoBackupRestore =>
      'Yedekleme ve geri yüklemeye fotoğrafları da ekle';

  @override
  String get permissionPhotoPrivacy =>
      'Yedeklemeyi veya paylaşmayı seçmediğin sürece fotoğraflar bu cihazda kalır.';

  @override
  String get countrySurfaceRegions => 'Bölgeler';

  @override
  String get countrySurfaceDestinations => 'Keşfedilecek yerler';

  @override
  String get travelMapGettingLocation => 'Konum alınıyor...';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      'Seçilen alanın dışındasın. Konum eklemek için haritaya dokunup basılı tut.';

  @override
  String travelMapNewPlacesFound(int count) {
    return 'Yeni bulunan mekanlar: $count';
  }

  @override
  String get travelMapPoiAlreadySaved => 'Zaten kayıtlı';

  @override
  String get commonUndo => 'Geri al';

  @override
  String get commonRedo => 'Yinele';

  @override
  String get commonClose => 'Kapat';

  @override
  String get a11yPreviousPhoto => 'Önceki fotoğraf';

  @override
  String get a11yNextPhoto => 'Sonraki fotoğraf';

  @override
  String get a11yZoomIn => 'Yakınlaştır';

  @override
  String get a11yZoomOut => 'Uzaklaştır';

  @override
  String get a11yResetZoom => 'Yakınlaştırmayı sıfırla';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current / $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return '%$percent yakınlaştırma';
  }

  @override
  String get a11yBrowseCountries => 'Ülkeleri tara';

  @override
  String get a11yBrowseList => 'Listeyi tara';

  @override
  String get a11yShowOnMap => 'Haritada göster';

  @override
  String get a11yOpenCountry => 'Ülkeyi aç';

  @override
  String get a11yMapView => 'Harita görünümü';

  @override
  String get a11yMapViewHint => 'Mekânları liste olarak tarayın.';

  @override
  String get a11yExpandList => 'Listeyi genişlet';

  @override
  String get a11yCollapseList => 'Listeyi daralt';

  @override
  String get a11yMoveUp => 'Yukarı taşı';

  @override
  String get a11yMoveDown => 'Aşağı taşı';

  @override
  String get a11ySelected => 'Seçili';

  @override
  String get a11yCountryListTitle => 'Ülkeler';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ülke',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => 'Dünyanı keşfet';

  @override
  String get atlasTopSubtitle => 'Anıların haritada canlanıyor.';

  @override
  String get atlasSearchTooltip => 'Ara';

  @override
  String get atlasTuneTooltip => 'Görünümü değiştir';

  @override
  String get atlasModeDay => 'Gündüz modu';

  @override
  String get atlasModeNight => 'Gece modu';

  @override
  String get atlasCountryCta => 'Keşfet';

  @override
  String get geographicInfoCta => 'Rehberi gör';

  @override
  String get geographicInfoCountryTitle => 'Ülke rehberi';

  @override
  String get geographicInfoGuideTitle => 'Rehber';

  @override
  String get geographicInfoDestinationTitle => 'Rehber';

  @override
  String get geographicInfoCountryLabel => 'Ülke';

  @override
  String get geographicInfoDestinationLabel => 'Gezi yeri';

  @override
  String geographicInfoNamedGuide(String name) {
    return '$name Rehberi';
  }

  @override
  String get geographicInfoVisitedPlaces => 'Ziyaret edilen mekanlar';

  @override
  String get geographicInfoVisitedDestinations => 'Gezilen yerler';

  @override
  String get geographicInfoExploreMap => 'Haritada keşfet';

  @override
  String get atlasCountryLoading => 'Arşivin yükleniyor...';

  @override
  String get atlasCountryCopyWithMemories => 'Anılarının biriktiği bir yer.';

  @override
  String get atlasCountryCopyPlanned => 'Planlarındaki yeni yer.';

  @override
  String get atlasCountryCopyWishlist =>
      'Bir gün görmek istediğin yerlerden biri.';

  @override
  String get atlasCountryCopyEmpty =>
      'Bu ülkeye ait anılarını burada göreceksin.';

  @override
  String get atlasCountryMetricMemories => 'Anılar';

  @override
  String get atlasCountryMetricDestinations => 'Yerler';

  @override
  String get atlasCountryMetricPlaces => 'Mekânlar';

  @override
  String get memoryDeleteWarning =>
      'Bu anı 30 gün boyunca Çöp Kutusu’nda kalır. Bu süre içinde geri yükleyebilirsin.';

  @override
  String get memoryMoveToTrashTitle => 'Bu anı Çöp Kutusu’na taşınsın mı?';

  @override
  String get memoryMovedToTrash => 'Anı Çöp Kutusu’na taşındı.';

  @override
  String get memoryRestoreFailed => 'Anı geri yüklenemedi.';

  @override
  String get memoryPhotoRemoved => 'Fotoğraf bu Anıdan kaldırıldı.';

  @override
  String get memoryPhotoRestoreFailed => 'Fotoğraf geri yüklenemedi.';

  @override
  String get memoryDestinationLinkRemoved =>
      'Mekân bağlantısı kaldırıldı. Gezi yeri bağlantısı korunuyor.';

  @override
  String get memoryPlaceLinkRestoreFailed =>
      'Mekân bağlantısı geri yüklenemedi.';

  @override
  String get memoryRemovedFromTrip => 'Anı Geziden kaldırıldı.';

  @override
  String get memoryTripLinkRestoreFailed => 'Gezi bağlantısı geri yüklenemedi.';

  @override
  String get memoryTripRequired =>
      'Bu Anıyı taşımadan önce başka bir Gezi oluşturun.';

  @override
  String get memoryMoveToTripTitle => 'Anıyı Geziye taşı';

  @override
  String get memoryMoveToTripSubtitle =>
      'Önceki Gezi ilişkisi geri alınabilir.';

  @override
  String get memoryTripMoved => 'Anı Geziye taşındı.';

  @override
  String get memoryTripAssignmentRestoreFailed =>
      'Gezi ataması geri yüklenemedi.';

  @override
  String get memoryDeleteFailed => 'Anı Çöp Kutusu’na taşınamadı.';

  @override
  String get memoryPhotoRemoveFailed => 'Fotoğraf kaldırılamadı.';

  @override
  String get memoryPlaceLinkRemoveFailed => 'Mekân bağlantısı kaldırılamadı.';

  @override
  String get memoryTripLinkRemoveFailed => 'Gezi bağlantısı kaldırılamadı.';

  @override
  String get memoryMoveToTripFailed => 'Anı Geziye taşınamadı.';

  @override
  String get memoryRemoveFromTrip => 'Geziden kaldır';

  @override
  String get memoryMoveToAnotherTrip => 'Başka bir Geziye taşı';

  @override
  String get travelBookPageRemoved => 'Sayfa kaldırıldı.';

  @override
  String get travelBookMovedToTrash => 'Seyahat kitabı Çöp Kutusu’na taşındı.';

  @override
  String get travelBookRestoreFailed => 'Seyahat Kitabı geri yüklenemedi.';

  @override
  String get travelBookPreparingPdf => 'PDF hazırlanıyor…';

  @override
  String exportPdfProgress(Object percent) {
    return 'PDF dışa aktarılıyor… %$percent';
  }

  @override
  String get travelBookDeleteTitle =>
      'Seyahat kitabı Çöp Kutusu’na taşınsın mı?';

  @override
  String get travelBookDeleteWarning =>
      'Seyahat kitabı, sayfaları ve bağlı medyası 30 gün boyunca geri yüklenebilir. Kaynak gezi ve anılar değişmez.';

  @override
  String get travelBookDeleteFailed =>
      'Seyahat kitabı Çöp Kutusu’na taşınamadı.';

  @override
  String get backupMemories => 'Anılar';

  @override
  String backupMemoryCount(int count) {
    return '$count anı';
  }

  @override
  String backupTravelBookCount(int count) {
    return '$count seyahat kitabı';
  }

  @override
  String get backupInProgress => 'Yedekleniyor…';

  @override
  String get backupPasswordTitle => 'Şifreli yedek';

  @override
  String get backupPasswordWarning => 'Şifresi unutulan yedek geri yüklenemez.';

  @override
  String get backupPasswordRestoreInstruction =>
      'Bu yedeği açmak için parolanı gir.';

  @override
  String get backupErrorPassword => 'Bu parola yedekle eşleşmiyor.';

  @override
  String get backupErrorUnsupported => 'Bu yedek sürümü desteklenmiyor.';

  @override
  String get backupErrorMissing => 'Seçilen yedek dosyası bulunamadı.';

  @override
  String get backupErrorStorage => 'Bu işlem için yeterli boş alan yok.';

  @override
  String get backupErrorCorrupted => 'Bu yedek bozuk veya eksik.';

  @override
  String get backupErrorGeneric =>
      'Bu yedek güvenle açılamadı. Başka bir kopyayı deneyin.';

  @override
  String get backupErrorCreateGeneric => 'Yedek oluşturulamadı. Tekrar dene.';

  @override
  String get backupErrorBusy =>
      'Başka bir yedekleme işlemi sürüyor. Bitince tekrar dene.';

  @override
  String get backupErrorFileAccess =>
      'Dosyaya erişilemedi. Depolama erişimini kontrol et.';

  @override
  String get backupPasswordLabel => 'Parola';

  @override
  String get backupConfirmPasswordLabel => 'Parolayı doğrula';

  @override
  String get backupPasswordMismatch => 'Parolalar eşleşmiyor.';

  @override
  String get backupContinue => 'Devam et';

  @override
  String get a11yRevealEntry => 'Parolayı göster';

  @override
  String get a11yConcealEntry => 'Parolayı gizle';

  @override
  String get backupProgressPreparing => 'Yedek hazırlanıyor…';

  @override
  String get backupProgressAddingDatabase => 'Veritabanı ekleniyor…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return '$total fotoğrafın $current tanesi ekleniyor…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return '$total küçük resmin $current tanesi ekleniyor…';
  }

  @override
  String get backupProgressAddingMetadata => 'Meta veriler ekleniyor…';

  @override
  String get backupProgressCreatingArchive => 'Yedek arşivi oluşturuluyor…';

  @override
  String get backupProgressComplete => 'Yedekleme tamamlandı.';

  @override
  String get backupProgressDerivingKey => 'Şifreleme anahtarı oluşturuluyor…';

  @override
  String get backupProgressEncrypting => 'Yedek şifreleniyor…';

  @override
  String get backupProgressEncrypted => 'Şifrelenmiş yedekleme tamamlandı.';

  @override
  String get backupProgressReading => 'Yedek okunuyor…';

  @override
  String get backupProgressRestoringDatabase => 'Veritabanı geri yükleniyor…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return '$total fotoğrafın $current tanesi geri yükleniyor…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return '$total küçük resmin $current tanesi geri yükleniyor…';
  }

  @override
  String get backupProgressFinalizing => 'Geri yükleme tamamlanıyor…';

  @override
  String get backupProgressRestoreComplete => 'Geri yükleme tamamlandı.';

  @override
  String get backupProgressDecrypting => 'Yedek şifresi çözülüyor…';

  @override
  String get backupProgressVerified => 'Şifrelenmiş yedek doğrulandı.';

  @override
  String get travelMapSearchNewPlaces => 'Yeni mekânları ara';

  @override
  String get travelMapSwitchTo2d => '2B görünüme geç';

  @override
  String get travelMapSwitchTo3d => '3B görünüme geç';

  @override
  String get travelMapResetNorth => 'Kuzeye dön';

  @override
  String get travelMapFocusMyLocation => 'Konumuma git';

  @override
  String get travelMapPlacePinHint =>
      'Pini yerleştirmek için haritayı kaydırın.';

  @override
  String get travelMapChoosePlaceTitle => 'Buradaki mekân bu mu?';

  @override
  String get travelMapChoosePlaceBody =>
      'Haritadan bir yer seç veya yeni bir mekan ekle.';

  @override
  String get commonSaved => 'Kaydedildi';

  @override
  String get travelMapAtlasDetail => 'Atlas ayrıntıları';

  @override
  String get backupCreateEncrypted => 'Parola korumalı yedek oluştur';

  @override
  String get memoryRemovePhoto => 'Fotoğrafı Anıdan kaldır';

  @override
  String get tripCoverChanged => 'Gezi kapağı değiştirildi.';

  @override
  String get tripCoverChangeFailed => 'Gezi kapağı değiştirilemedi.';

  @override
  String get tripCoverRemoved => 'Gezi kapağı kaldırıldı.';

  @override
  String get tripCoverRemoveFailed => 'Gezi kapağı kaldırılamadı.';

  @override
  String get tripMovedToTrash =>
      'Gezi Çöp Kutusu’na taşındı. Anılar arşivinde kalır.';

  @override
  String get tripRestoreFailed => 'Gezi geri yüklenemedi.';

  @override
  String get tripDeleteFailed => 'Gezi Çöp Kutusu’na taşınamadı.';

  @override
  String get tripRemoveCover => 'Gezi kapağını kaldır';

  @override
  String poiTrashWarning(Object name) {
    return '$name 30 gün boyunca Çöp Kutusu’nda kalır. Anıların gezi yeri bağlantısı korunur ve hiçbir fotoğraf silinmez.';
  }

  @override
  String get poiMovedToTrash => 'Mekân Çöp Kutusu’na taşındı.';

  @override
  String get poiRestoreFailed => 'Mekân geri yüklenemedi.';

  @override
  String get poiDeleteFailed => 'Mekân Çöp Kutusu’na taşınamadı.';

  @override
  String get poiVisitsTitle => 'Ziyaretler';

  @override
  String get poiVisitsSubtitle =>
      'Bir tarihi düzeltin veya elle eklenen ziyareti kaldırın.';

  @override
  String get poiVisitFromMemory => 'Anıdan';

  @override
  String get poiVisitManual => 'Elle eklenen ziyaret';

  @override
  String get poiEditVisitDate => 'Ziyaret tarihini düzenle';

  @override
  String get poiRemoveVisit => 'Ziyareti kaldır';

  @override
  String get poiVisitUpdated => 'Ziyaret güncellendi.';

  @override
  String get poiVisitUpdateFailed => 'Ziyaret güncellenemedi.';

  @override
  String get poiPhotoUnavailable => 'Fotoğraf kullanılamıyor';

  @override
  String get memoryRemoveSpecificPlace => 'Mekânı kaldır';

  @override
  String get restoreRecoveryBlockedMessage =>
      'Kurtarma işlemi tamamlanamadı. Verilerin güvende. Uygulamayı açmadan önce yeniden dene.';

  @override
  String get appearanceTitle => 'Görünüm';

  @override
  String get appearanceSubtitle => 'Uygulamanın görünümünü seç.';

  @override
  String get themeSystemDefault => 'Sistem varsayılanı';

  @override
  String get themeLight => 'Açık';

  @override
  String get themeDark => 'Koyu';

  @override
  String get offlineDestinationDownload => 'Çevrimdışı kullanım için indir';

  @override
  String get offlineDestinationZoom => 'Zoom 13’e kadar';

  @override
  String offlineDestinationTiles(int count) {
    return '$count harita parçası';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return 'Yaklaşık $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      'Daha önce önbelleğe alınan harita verileri yeniden kullanılacaktır. Gerçek ağ kullanımı toplam harita boyutundan daha düşük olabilir.';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return '$destination için çevrimdışı harita indirmesi';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return '$destination haritasını çevrimdışı indir';
  }

  @override
  String get offlineMapFixedZoom =>
      'Gezi yeri ve yakın çevresinin ayrıntılarını içerir';

  @override
  String offlineMapTileCount(int count) {
    return '$count harita parçası';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return 'Yaklaşık $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown => 'Kullanılabilir depolama okunamadı';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return 'Kullanılabilir depolama: $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      'Bu gezi alanı büyük bir indirme gerektiriyor. Devam etmek için onayla.';

  @override
  String get offlineMapCacheReuse =>
      'Daha önce önbelleğe alınmış harita verileri yeniden kullanılacaktır. Gerçek ağ kullanımı toplam harita boyutundan daha düşük olabilir.';

  @override
  String offlineMapNetworkState(String network) {
    return 'Ağ: $network';
  }

  @override
  String get offlineMapAllowMobileData =>
      'Bu indirme için mobil veriye izin ver';

  @override
  String get offlineMapWifiDefault =>
      'Varsayılan olarak yalnızca Wi-Fi açıktır.';

  @override
  String get offlineMapNetworkWifi => 'Wi-Fi';

  @override
  String get offlineMapNetworkMobile => 'Mobil veri';

  @override
  String get offlineMapNetworkOffline => 'Bağlantı yok';

  @override
  String get offlineMapNetworkUnknown => 'Ağ durumu kullanılamıyor';

  @override
  String offlineMapProgress(int completed, int required) {
    return '$required öğenin $completed kadarı indirildi';
  }

  @override
  String get offlineMapCancel => 'İndirmeyi iptal et';

  @override
  String get offlineMapDownloadAction => 'Çevrimdışı kullanım için indir';

  @override
  String get offlineMapErrorInvalidBounds =>
      'Bu gezi yeri çevrimdışı kullanım için sunulmuyor.';

  @override
  String get offlineMapErrorRegionTooLarge =>
      'Bu gezi yerinin tamamı çevrimdışı kullanım için kaydedilemiyor.';

  @override
  String get offlineMapErrorTileLimit =>
      'Bu indirme çevrimdışı harita parçası güvenlik sınırını aşıyor.';

  @override
  String get offlineMapErrorStorage =>
      'Bu indirme için yeterli kullanılabilir depolama yok.';

  @override
  String get offlineMapErrorWifi =>
      'Wi-Fi ağına bağlan veya mobil veriyle indirmeye izin ver.';

  @override
  String get offlineMapErrorNetwork =>
      'Bu haritayı indirmek için ağ bağlantısı gerekiyor.';

  @override
  String get offlineMapErrorProviderDisabled =>
      'Harita indirme geçici olarak kullanılamıyor. Daha sonra tekrar dene.';

  @override
  String get offlineMapErrorProviderUnavailable =>
      'Harita indirme hizmetine ulaşılamıyor. Daha sonra tekrar dene.';

  @override
  String get offlineMapErrorRepair => 'Kullanmadan önce bu haritayı onar.';

  @override
  String get offlineMapErrorPartial =>
      'Yalnızca bir harita teması hazır. Diğer temayı tamamlamak için indirmeyi onarın.';

  @override
  String get offlineMapErrorDelete =>
      'İndirilen harita silinemedi. Tekrar dene.';

  @override
  String get offlineMapErrorDownload => 'Harita indirilemedi. Tekrar dene.';

  @override
  String get offlineMapSettingsTitle => 'Çevrimdışı Haritalar';

  @override
  String get offlineMapSettingsEmpty => 'Henüz indirilmiş gezi yeri yok.';

  @override
  String get offlineMapPause => 'Duraklat';

  @override
  String get offlineMapResume => 'Sürdür';

  @override
  String get offlineMapRepair => 'Onar';

  @override
  String get offlineMapStateDownloaded => 'İndirildi';

  @override
  String get offlineMapStateDownloading => 'İndiriliyor';

  @override
  String get offlineMapStatePaused => 'Duraklatıldı';

  @override
  String get offlineMapStateNeedsRepair => 'Onarım gerekiyor';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return 'Açık: $light · Koyu: $dark';
  }

  @override
  String get offlineMapThemeReady => 'hazır';

  @override
  String get offlineMapThemeMissing => 'onarım gerekiyor';

  @override
  String offlineMapLastValidated(String date) {
    return 'Son denetim: $date';
  }

  @override
  String get offlineMapOutsideCoverage =>
      'İndirilen harita alanının dışındasın.';

  @override
  String get offlineMapReturnToCoverage => 'İndirilen alana dön';

  @override
  String get offlineMapChooseDestinationAction => 'İndirmek için gezi yeri seç';

  @override
  String get offlineMapChooseDestinationTitle => 'Gezi yeri seç';

  @override
  String get offlineMapChooseDestinationSubtitle =>
      'Bir ülke seç veya gezi yeri ara.';

  @override
  String get offlineMapSearchDestinationHint => 'Gezi yeri veya ülke ara';

  @override
  String get offlineMapNoDestinationsFound => 'Gezi yeri bulunamadı.';

  @override
  String get onThisDayRemindersTitle => 'Bu Günde bildirimleri';

  @override
  String get onThisDayRemindersOff => 'Anımsatıcılar kapalı.';

  @override
  String get onThisDayRemindersActive => 'Anımsatıcılar bu cihazda planlandı.';

  @override
  String get notificationModeOff => 'Kapalı';

  @override
  String get notificationModeHighlights => 'Öne çıkanlar';

  @override
  String get notificationModeEveryMatchingDay => 'Her eşleşen gün';

  @override
  String get notificationShowDetails => 'Bildirimde Bu Günde etiketini göster';

  @override
  String get notificationPrivacyDescription =>
      'Bellek, yer, not, fotoğraf ve konum ayrıntıları kilit ekranında hiçbir zaman gösterilmez.';

  @override
  String get notificationReminderTime => 'Bildirim saati';

  @override
  String get notificationPermissionDenied =>
      'Anımsatıcıları kullanmak için Ayarlar’dan bildirimleri aç.';

  @override
  String get notificationChannelName => 'Travel Archive anı bildirimleri';

  @override
  String get notificationChannelDescription =>
      'Bu cihazdaki özel anı bildirimleri';

  @override
  String get offlineMapThemeChoiceTitle => 'İndirilecek harita teması';

  @override
  String get offlineMapThemeChoiceLight => 'Açık';

  @override
  String get offlineMapThemeChoiceDark => 'Koyu';

  @override
  String get offlineMapThemeChoiceBoth => 'Açık ve koyu';

  @override
  String get offlineMapThemeNotSelected => 'seçilmedi';

  @override
  String get offlineMapDownloadsTitle => 'İndirilen haritalar';

  @override
  String get offlineMapDownloadsSubtitle =>
      'Bu cihazda kayıtlı gezi yeri haritaları';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gezi yeri indirildi',
      one: '1 gezi yeri indirildi',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => 'Çöp Kutusu';

  @override
  String get trashEmptyBody =>
      'Silinen içerikler kalıcı olarak silinmeden önce burada 30 gün tutulur.';

  @override
  String get trashRestore => 'Geri yükle';

  @override
  String get trashDeletePermanently => 'Kalıcı olarak sil';

  @override
  String get trashEmpty => 'Çöp Kutusunu boşalt';

  @override
  String get trashPermanentDeleteMessage => 'Bu işlem geri alınamaz.';

  @override
  String get trashRestored => 'İçerik geri yüklendi.';

  @override
  String get trashDeleted => 'Çöp Kutusu boşaltıldı.';

  @override
  String get trashItemDeleted => 'İçerik kalıcı olarak silindi.';

  @override
  String get trashDeleteBlocked =>
      'İçerik güvenle doğrulanamadığı için hiçbir şey silinmedi.';

  @override
  String get trashDeleteRecovery => 'İçerik henüz kalıcı olarak silinemedi.';

  @override
  String get trashEmptyPartial => 'Bazı içerikler kalıcı olarak silindi.';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe seçildi',
      one: '1 öğe seçildi',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => 'Seçimi kaldır';

  @override
  String get trashSelectAll => 'Tümünü seç';

  @override
  String get trashSelect => 'Seç';

  @override
  String get trashMoreOptions => 'Diğer seçenekler';

  @override
  String trashRestorePartial(int restored, int failed) {
    return 'Geri yüklendi: $restored · Yüklenemedi: $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe geri yüklendi',
      one: '1 öğe geri yüklendi',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe kalıcı olarak silinsin mi?',
      one: '1 öğe kalıcı olarak silinsin mi?',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage =>
      'Bu öğeler cihazdan kaldırılacak ve geri getirilemeyecek.';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Çöp Kutusu’ndaki $count öğe kalıcı olarak silinsin mi?',
      one: 'Çöp Kutusu’ndaki 1 öğe kalıcı olarak silinsin mi?',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      'Çöp Kutusu’ndaki her şey bu cihazdan kalıcı olarak kaldırılacak. Bu işlem geri alınamaz.';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count öğe kalıcı olarak silindi',
      one: '1 öğe kalıcı olarak silindi',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '$deleted öğe silindi',
      one: '1 öğe silindi',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining öğe Çöp Kutusu’nda kaldı',
      one: '1 öğe Çöp Kutusu’nda kaldı',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Çöp Kutusu’nda $count öğe',
      one: 'Çöp Kutusu’nda 1 öğe',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary =>
      'Öğeler 30 gün sonra kalıcı olarak silinir. O zamana kadar geri yükleyebilirsin.';

  @override
  String get trashEmptyTitle => 'Çöp Kutusu boş';

  @override
  String get trashRecoveryRequired => 'Kurtarma gerekiyor';

  @override
  String get trashPendingPermanentDeletion => 'Kalıcı silme bekleniyor';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gün kaldı',
      one: '1 gün kaldı',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => 'Anı';

  @override
  String get trashKindPhoto => 'Fotoğraf';

  @override
  String get trashKindTrip => 'Gezi';

  @override
  String get trashKindPlace => 'Mekân';

  @override
  String get trashKindTravelBook => 'Seyahat Kitabı';

  @override
  String get trashKindTravelBookPage => 'Seyahat Kitabı sayfası';

  @override
  String get trashKindUnknown => 'Bilinmeyen öğe';

  @override
  String get trashUntitledMemory => 'Başlıksız anı';

  @override
  String get trashUntitledPhoto => 'Başlıksız fotoğraf';

  @override
  String get trashUntitledTrip => 'Başlıksız gezi';

  @override
  String get trashUntitledPlace => 'Başlıksız mekân';

  @override
  String get trashUntitledTravelBook => 'Başlıksız Seyahat Kitabı';

  @override
  String get trashUntitledTravelBookPage => 'Başlıksız Seyahat Kitabı sayfası';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return '$destination haritası silinsin mi?';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      'Devam eden indirme durdurulacak ve çevrimdışı harita verileri bu cihazdan kaldırılacak.';

  @override
  String get offlineMapDeleteMessage =>
      'Bu gezi yerinin çevrimdışı harita verileri cihazdan kaldırılacak. Daha sonra yeniden indirebilirsin.';

  @override
  String get offlineMapDeleteAction => 'Haritayı sil';

  @override
  String offlineMapProgressPercent(int percent) {
    return '%$percent';
  }

  @override
  String get offlineMapStoredOnDevice =>
      'Seçilen gezi alanı, bağlantı olmadan kullanılmak üzere yalnızca bu cihaza kaydedilir.';

  @override
  String get travelBookFieldStats => 'Yolculuk bilgileri';

  @override
  String get travelBookFieldChapterTitle => 'Yer başlığı';

  @override
  String get travelBookFieldChapterDate => 'Yer tarihi';

  @override
  String get travelBookFieldChapterStats => 'Yer bilgileri';

  @override
  String get travelBookFieldChapterSummary => 'Yer hikâyesi';

  @override
  String get travelBookFieldAttribution => 'Kaynak';

  @override
  String get travelBookFieldBrandName => 'Uygulama adı';

  @override
  String get travelBookFieldBookType => 'Kitap etiketi';

  @override
  String get travelBookStudioSource => 'Hikâye';

  @override
  String get travelBookStudioPage => 'Sayfa';

  @override
  String get travelBookStudioBook => 'Kitap';

  @override
  String get travelBookStudioPreview => 'Önizle';

  @override
  String get travelBookStudioStoryboard => 'Tüm sayfalar';

  @override
  String get travelBookStudioDuplicatePage => 'Sayfayı çoğalt';

  @override
  String get travelBookStudioDraftChanged =>
      'Değişiklikler kaydedildi · önizleme güncellenmeli';

  @override
  String get travelBookStudioPreviewReady =>
      'Değişiklikler kaydedildi · önizleme hazır';

  @override
  String get travelBookStudioEditPage => 'Sayfayı düzenle';

  @override
  String get travelBookStudioPageActions => 'Sayfa işlemleri';

  @override
  String get travelBookStudioNoMemories => 'Kaynak anı bulunamadı.';

  @override
  String get travelBookStudioIncluded => 'Kitapta';

  @override
  String get travelBookStudioExcluded => 'Dışarıda';

  @override
  String get travelBookStudioBookStyle => 'Sayfa karakteri';

  @override
  String get travelBookStudioBookStyleDescription =>
      'Tüm kitapta yazı karakterini, boşlukları ve fotoğraf sunumunu değiştirir.';

  @override
  String get travelBookStudioColorMoodDescription =>
      'Sayfaları yeniden düzenlemeden vurgu ve kapak renklerini değiştirir.';

  @override
  String get travelBookStudioArrangeMemoryPages =>
      'Fotoğrafları seç ve sayfalara dağıt';

  @override
  String get travelBookStudioPhotoSelectionHint =>
      'Kitaba eklemek veya kitaptan çıkarmak için fotoğrafa dokun.';

  @override
  String get travelBookStudioPageDistribution => 'Sayfa dağılımı';

  @override
  String get travelBookStudioPageDistributionHint =>
      'Bir dağılım seç; ardından taşımak veya sıralamak için fotoğrafa dokun.';

  @override
  String get travelBookStudioApplyPagePlan => 'Uygula ve sayfaları güncelle';

  @override
  String get travelBookStudioMovePhotoHere => 'Buraya taşı';

  @override
  String get travelBookStudioSelectedPhotoActions => 'Seçili fotoğraf';

  @override
  String get travelBookStudioEarlier => 'Öne al';

  @override
  String get travelBookStudioLater => 'Arkaya al';

  @override
  String get travelBookStudioPreviousPage => 'Önceki sayfa';

  @override
  String get travelBookStudioNextPage => 'Sonraki sayfa';

  @override
  String get travelBookStudioMoveToNewPage => 'Yeni sayfaya taşı';

  @override
  String get travelBookStudioArrangePhotos => 'Fotoğrafları düzenle';

  @override
  String get travelBookStudioBookDetails => 'Kitap ayrıntıları';

  @override
  String get travelBookStudioBookDetailsDescription =>
      'Yazar, kapak rengi, hikâye metni ve son sayfa';

  @override
  String get travelBookStudioPageStructure => 'Kitap yapısı';

  @override
  String get travelBookStudioDuplicateFailed => 'Sayfa çoğaltılamadı.';

  @override
  String get travelBookStudioExportCancelled => 'PDF dışa aktarma iptal edildi';

  @override
  String get travelBookEditorSaved => 'Kaydedildi';

  @override
  String get travelBookEditorUpdating => 'Kitap güncelleniyor…';

  @override
  String get travelBookEditorUpdateFailed => 'Önizleme güncellenemedi';

  @override
  String get travelBookEditorLayout => 'Düzen';

  @override
  String get travelBookEditorContent => 'İçerik';

  @override
  String get travelBookEditorAppearance => 'Görünüm';

  @override
  String get travelBookEditorPages => 'Sayfalar';

  @override
  String get travelBookEditorExport => 'Dışa aktar';

  @override
  String get travelBookEditorCompatibleLayouts => 'Bu sayfaya uygun düzenler';

  @override
  String get travelBookEditorNoAlternateLayouts =>
      'Bu fotoğraflar için en uygun düzen bu.';

  @override
  String get travelBookEditorRecommended => 'Önerilen';

  @override
  String get travelBookEditorApplyLayout => 'Düzeni kullan';

  @override
  String get travelBookEditorPageStyle => 'Sayfa stili';

  @override
  String get travelBookEditorAccentColor => 'Vurgu rengi';

  @override
  String get travelBookEditorBackground => 'Arka plan';

  @override
  String get travelBookEditorCoverPhoto => 'Kapak fotoğrafı';

  @override
  String get travelBookEditorBookOrganizerHint =>
      'Anı bölümlerini birlikte, diğer sayfaları tek tek taşı.';

  @override
  String get travelBookEditorMemoryChapters => 'Anı bölümleri';

  @override
  String get travelBookEditorManualPages => 'Eklenen sayfalar';

  @override
  String get travelBookEditorFixedPage => 'Sabit kitap bölümü';

  @override
  String get travelBookEditorAddedPage => 'Eklenen kitap bölümü';

  @override
  String get travelBookEditorSelectPhoto => 'Bir fotoğraf seç';

  @override
  String get travelBookEditorEditEnding => 'Son sayfayı düzenle';

  @override
  String get travelBookEditorRemoveEnding => 'Son sayfayı kaldır';

  @override
  String get travelBookEditorAddEnding => 'Son sayfa ekle';

  @override
  String get travelBookEditorEndingPageDescription =>
      'İstediğin zaman düzenleyebileceğin bir kapanış yazısı.';

  @override
  String get travelBookEditorMapPagesTitle => 'Yolculuk haritaları';

  @override
  String get travelBookEditorMapPagesSubtitle =>
      'Konum bilgisi varsa genel görünüm haritaları ekle.';

  @override
  String get travelBookEditorPhotoHero => 'Öne çıkan fotoğraf yap';

  @override
  String get travelBookEditorPhotoExclude => 'Kitaptan çıkar';

  @override
  String get travelBookEditorKeepOneMemory =>
      'Seyahat kitabında en az bir anı kalmalı';

  @override
  String get travelBookEditorMemoryRemoved => 'Anı kitaptan kaldırıldı';

  @override
  String get travelBookEditorRemoveMemoryTitle =>
      'Bu anı kitaptan kaldırılsın mı?';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      'Sayfaları bu kitaptan çıkarılır. Anı ve fotoğraflar arşivinde kalır.';

  @override
  String get travelBookEditorPageTools => 'Sayfa araçları';

  @override
  String get travelBookEditTitle => 'Başlık';

  @override
  String get travelBookEditDate => 'Tarih';

  @override
  String get travelBookEditLocation => 'Konum';

  @override
  String get travelBookEditStory => 'Hikâye';

  @override
  String get travelBookEditCover => 'Kapağı düzenle';

  @override
  String get travelBookCoverSubtitle => 'Alt başlık';

  @override
  String get travelBookCoverYear => 'Yıl';

  @override
  String get travelBookAddTextPageTitle => 'Metin sayfası';

  @override
  String get travelBookAddTextPageSubtitle =>
      'Anı bölümleri arasına serbest bir metin ekle.';

  @override
  String get travelBookAddTextPageDialogTitle => 'Yeni metin sayfası';

  @override
  String get travelBookAddTextPageDialogHint => 'Metnini yaz';

  @override
  String get travelBookAddCoverPageSubtitle => 'Kitap kapağını yeniden ekle.';

  @override
  String get travelBookAddSummaryPageSubtitle =>
      'Yolculuk istatistikleri sayfasını geri getir.';

  @override
  String get travelBookEditorBookUpdated => 'Kitap güncellendi';

  @override
  String get travelBookPreviewZoomIn => 'Yakınlaştır';

  @override
  String get travelBookPreviewZoomOut => 'Uzaklaştır';

  @override
  String get travelBookMoveEarlier => 'Sola al';

  @override
  String get travelBookMoveLater => 'Sağa al';

  @override
  String get travelBookMoveToPreviousPage => 'Önceki sayfa';

  @override
  String get travelBookMoveToNextPage => 'Sonraki sayfa';

  @override
  String get travelBookMoveToNewPage => 'Yeni sayfa';

  @override
  String get travelBookLibraryContinue => 'Devam et';

  @override
  String get travelBookLibraryDuplicate => 'Kitabı çoğalt';

  @override
  String get travelBookLibraryLastEdited => 'Son düzenleme';

  @override
  String get travelBookExportPreflightReady =>
      'PDF olarak dışa aktarmaya hazır';

  @override
  String get travelBookExportPreflightStale =>
      'Dışa aktarmadan önce önizleme güncellenecek';

  @override
  String get travelBookStudioCoverColorSand => 'Kum';

  @override
  String get travelBookStudioCoverColorWarmWhite => 'Sıcak beyaz';

  @override
  String get travelBookStudioCoverColorMist => 'Sis';

  @override
  String get travelBookStudioCoverColorSage => 'Adaçayı';

  @override
  String get travelBookStudioCoverColorStone => 'Taş';

  @override
  String get travelBookStudioCoverColorMidnight => 'Gece';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return '$title kopyası';
  }

  @override
  String get poiCategoryHistoricSite => 'Tarihî yer';

  @override
  String get poiCategoryArchaeologicalSite => 'Arkeolojik alan';

  @override
  String get poiCategoryMonument => 'Anıt ve anma yeri';

  @override
  String get poiCategoryCastle => 'Kale ve saray';

  @override
  String get poiCategoryHeritageSite => 'Miras alanı';

  @override
  String get poiCategoryMuseum => 'Müze';

  @override
  String get poiCategoryArtsCulture => 'Sanat ve kültür';

  @override
  String get poiCategoryTheatre => 'Tiyatro ve sahne sanatları';

  @override
  String get poiCategoryReligious => 'Dini yer';

  @override
  String get poiCategoryNaturalSite => 'Doğa';

  @override
  String get poiCategoryPark => 'Park ve bahçe';

  @override
  String get poiCategoryViewpoint => 'Seyir noktası';

  @override
  String get poiCategoryPublicSquare => 'Meydan ve kamusal alan';

  @override
  String get poiCategoryLandmark => 'Simge yapı';

  @override
  String get poiCategoryMarket => 'Pazar';

  @override
  String get poiCategoryFood => 'Yeme içme';

  @override
  String get poiCategoryActivity => 'Gezi ve aktivite';

  @override
  String get poiCategoryOther => 'Diğer';

  @override
  String get countryDestinationAndPlaceSearchHint => 'Gezi yeri veya mekân ara';

  @override
  String get poiVisitStatusTitle => 'Ziyaret durumu';

  @override
  String get commonContinue => 'Devam et';

  @override
  String get commonSearch => 'Ara';

  @override
  String get commonNoResults => 'Sonuç yok';

  @override
  String get commonClear => 'Temizle';

  @override
  String get commonSelectAll => 'Tümünü seç';

  @override
  String get memoriesFutureNoteBody =>
      'Anıların, fotoğrafların, gezilerin, seyahat kitapların ve istatistiklerin tek bir özel arşivde birlikte kalır.';

  @override
  String get travelBookSourcePickerTitle => 'Seyahat kitabı oluştur';

  @override
  String get travelBookSourcePickerHeadline => 'Bu kitap neyi anlatsın?';

  @override
  String get travelBookSourcePickerSubtitle =>
      'Bir gezi, tarih aralığı, ülke, gezi yeri veya kendi seçtiğin anıları kullan.';

  @override
  String get travelBookSourceTripTitle => 'Bir geziden';

  @override
  String get travelBookSourceTripSubtitle =>
      'Bir gezide zaten gruplanmış anıları kullan.';

  @override
  String get travelBookSourceDateRangeTitle => 'Bir tarih aralığından';

  @override
  String get travelBookSourceDateRangeSubtitle =>
      'İki tarih arasında kaydedilen tüm anıları bir araya getir.';

  @override
  String get travelBookSourceDestinationTitle => 'Bir ülke veya gezi yerinden';

  @override
  String get travelBookSourceDestinationSubtitle =>
      'Tek bir ülke veya gezi yerine bağlı anılardan kitap oluştur.';

  @override
  String get travelBookSourceMemoriesTitle => 'Seçtiğim anılardan';

  @override
  String get travelBookSourceMemoriesSubtitle =>
      'Farklı gezi, tarih ve yerlerden anıları tek tek seç.';

  @override
  String get travelBookSourceChooseTrip => 'Bir gezi seç';

  @override
  String get travelBookSourceChooseDestination => 'Ülke veya gezi yeri seç';

  @override
  String get travelBookSourceChooseMemories => 'Anıları seç';

  @override
  String get travelBookSourceNoTripsTitle => 'Henüz gezi yok';

  @override
  String get travelBookSourceNoTripsMessage =>
      'Önce bir gezi oluştur veya tarih aralığı, yer ya da seçili anıları kullan.';

  @override
  String get travelBookSourceNoMemoriesTitle => 'Kullanılabilir anı yok';

  @override
  String get travelBookSourceNoMemoriesMessage =>
      'Seyahat Kitabı oluşturmadan önce en az bir anı ekle.';

  @override
  String get travelBookSourceNoDestinationsTitle => 'Henüz gezi yeri yok';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      'Anılarını bir ülkeye veya gezi yerine bağladığında konuma dayalı kitap oluşturabilirsin.';

  @override
  String get travelBookEditorPrimaryToolsTitle => 'Kitabını düzenle';

  @override
  String get travelBookEditorPrimaryToolsSubtitle =>
      'En sık kullandığın işlemlerle başla.';

  @override
  String get travelBookEditorEditContent => 'İçeriği düzenle';

  @override
  String get travelBookEditorThemeTool => 'Tema seç';

  @override
  String get shareMapCustomize => 'Özelleştir';

  @override
  String get shareMapPresetSection => 'Hazır stil';

  @override
  String get shareMapPresetBalanced => 'Dengeli';

  @override
  String get shareMapPresetClean => 'Sade';

  @override
  String get shareMapPresetStory => 'Hikâye';

  @override
  String get backupCloudTitle => 'Buluta veya dosyalarına kaydet';

  @override
  String get backupCloudBody =>
      'Travel Archive şifreli bir .mmbak dosyası oluşturur. Sistem seçicisinden Google Drive, iCloud Drive, OneDrive, cihaz klasörü veya başka bir sağlayıcıyı sen seçersin.';

  @override
  String get backupCloudCreateEncrypted => 'Şifreli yedek oluştur';

  @override
  String get backupCreateNewEncrypted => 'Yeni şifreli yedek oluştur';

  @override
  String get backupCloudSaveAction => 'Buluta veya dosyalara kaydet';

  @override
  String get backupPlainZipTitle => 'Şifresiz ZIP oluştur';

  @override
  String get backupPlainZipSubtitle =>
      'Dosyaya erişen herkes yedeğin içeriğini okuyabilir.';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Bugünden $count anı',
      one: 'Bugünden 1 anı',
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
      other: 'Seçilen $count anı',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories anı',
      one: '1 anı',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos fotoğraf',
      one: '1 fotoğraf',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String travelBookSourceMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anı',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '$count seçildi';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '$photoCount anı fotoğrafı',
    );
    return '$poiName, $_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => 'Anıları aç';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return '$entityName Rehberi';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return '$entityName içinde keşfedilecek yerler';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return '$entityName mekânları';
  }

  @override
  String get commonMoveToTrash => 'Çöp Kutusu’na taşı';

  @override
  String get countryDestinationsLoadingSubtitle =>
      'Keşfedilecek yerler yükleniyor.';

  @override
  String get drilldownEmptyMemorySubtitle => 'Burada görmek için bir anı ekle.';

  @override
  String get drilldownEmptyVisitedSubtitle =>
      'Bir yeri gezildi olarak işaretlediğinde burada görünür.';

  @override
  String get drilldownEmptyPlannedSubtitle =>
      'Bir yeri planlarına eklediğinde burada görünür.';

  @override
  String get drilldownEmptyWishlistSubtitle =>
      'Bir yeri istek listene kaydettiğinde burada görünür.';

  @override
  String get memoryDetailUnavailableSubtitle =>
      'Silinmiş veya artık kullanılamıyor olabilir.';

  @override
  String get galleryLoadingSubtitle => 'Fotoğrafların hazırlanıyor.';

  @override
  String get homeSuggestionImportCta => 'Fotoğraf seç';

  @override
  String get homeSuggestionDraftCta => 'Devam et';

  @override
  String get homeSuggestionLastPlaceCta => 'Mekânı aç';

  @override
  String get homeSuggestionTravelBookCta => 'Kitabı aç';

  @override
  String get searchMemoriesLabel => 'Anılar';

  @override
  String poiStatusWishlistAdded(String name) {
    return '$name istek listene eklendi.';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return '$name istek listenden çıkarıldı.';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return '$name planlarına eklendi.';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return '$name planlarından çıkarıldı.';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count anı',
    );
    return '$_temp0';
  }

  @override
  String archivePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotoğraf',
    );
    return '$_temp0';
  }

  @override
  String archiveTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count gezi',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count kitap',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => 'Arama mesafesi';

  @override
  String get welcomeExplore => 'Şimdilik keşfet';

  @override
  String get welcomeRestore => 'Yedeği geri yükle';

  @override
  String get firstMemoryTitle => 'İlk anın';

  @override
  String get firstMemorySubtitle => 'Bir an. Onu hatırlayacağın bir yer.';

  @override
  String get firstMemoryWhere => 'Nerede yaşandı?';

  @override
  String get firstMemorySaved => 'İlk anın kaydedildi';

  @override
  String get tourDiscover => 'Keşfet';

  @override
  String get tourCollect => 'Biriktir';

  @override
  String get tourRelive => 'Yeniden yaşa';

  @override
  String get tourDiscoverTitle => 'Tanımaya değer\nbir dünya.';

  @override
  String get tourDiscoverBody =>
      'Atlas’ta ülkeleri, şehirleri ve yerleri keşfet. Yakınında ya da dünyanın öbür ucunda, yeni bir yer bul.';

  @override
  String get tourCollectTitle => 'Senin yerlerin.\nSenin hikâyelerin.';

  @override
  String get tourCollectBody =>
      'Gittiğin ve gitmek istediğin yerleri işaretle. Fotoğraflarını ve notlarını kişisel haritanda ve arşivinde bir arada tut.';

  @override
  String get tourReliveTitle => 'Bir yolculuktan\nbir hatıraya.';

  @override
  String get tourReliveBody =>
      'Anılarını bir seyahat kitabında buluştur. Sayfalarını tasarla, saklamak ya da paylaşmak için PDF olarak dışa aktar.';

  @override
  String get tourNext => 'Devam et';

  @override
  String get tourStart => 'Keşfetmeye başla';

  @override
  String get tourSample => 'Örnek önizleme';

  @override
  String get tourSampleTitle => 'Kapadokya’da bir sabah';

  @override
  String get tourSampleNote =>
      'Gün doğarken balonlar yükseldi. Bir süre sadece izledik.';

  @override
  String get tourBookLabel => 'SEYAHAT KİTABI';

  @override
  String get tourReplay => 'Travel Archive’i tanı';

  @override
  String get aboutPoweredByFlutter => 'Flutter ile geliştirildi';

  @override
  String get importPhotoAccessSettings => 'Fotoğraf erişimi ayarları';

  @override
  String get importPhotoAccessDenied =>
      'Fotoğraf erişimi kapalı. Ayarlar’dan değiştirebilir veya uygulamaya dönüp fotoğrafsız bir anı oluşturabilirsin.';

  @override
  String get importPhotoAccessRestricted =>
      'Bu cihazda fotoğraf erişimi kısıtlanmış. Uygulamaya dönüp fotoğrafsız bir anı oluşturabilirsin.';

  @override
  String get importPhotoAccessUnavailable =>
      'Fotoğraf erişimi kontrol edilemedi. Yeniden dene.';
}

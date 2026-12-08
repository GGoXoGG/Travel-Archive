// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class MemoryMapLocalizationsKo extends MemoryMapLocalizations {
  MemoryMapLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get backupFileNameLabel => '내_백업';

  @override
  String get travelBookPageBackgroundTitle => '배경색';

  @override
  String get travelBookPageBackgroundHelp => '책의 모든 페이지에 적용할 배경색을 설정합니다.';

  @override
  String get travelBookTextColorTitle => '글자색';

  @override
  String get travelBookTextColorHelp => '대비가 낮은 색 조합은 저장 전에 경고가 표시됩니다.';

  @override
  String get travelBookCustomColorLabel => '사용자 지정 색상';

  @override
  String get travelBookTextContrastBlocked =>
      '이 글자색과 배경색 조합은 읽기 어렵습니다. 대비가 더 높은 조합을 선택하세요.';

  @override
  String get travelBookTextContrastUseAnyway => '그래도 선택';

  @override
  String get travelBookTextContrastWarningTitle => '낮은 글자 대비';

  @override
  String get travelBookTextContrastWarningBody =>
      '이 색상은 미리보기, PDF 및 인쇄물에서 읽기 어려울 수 있습니다. 계속하면 선택한 색상이 그대로 사용됩니다.';

  @override
  String get travelBookEditorShowStepTextTitle => '사진만 표시';

  @override
  String get travelBookEditorShowStepTextSubtitle => '추억 페이지에 사진만 표시합니다.';

  @override
  String get travelBookEditorShowWeatherTitle => '날씨 표시';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '개국',
    );
    return '$_temp0';
  }

  @override
  String atlasCountDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '곳의 여행지',
    );
    return '$_temp0';
  }

  @override
  String atlasCountPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '곳의 장소',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing =>
      '장소를 자동으로 추천받으려면 사진 위치 정보 접근을 허용하세요.';

  @override
  String get aboutTitle => 'Travel Archive 정보';

  @override
  String get aboutEyebrow => '비공개, 로컬, 오직 나의 것';

  @override
  String get aboutHeroTitle => '방문한 장소가 나만의 이야기로.';

  @override
  String get aboutHeroBody =>
      'Travel Archive은 발견한 장소를 사진과 추억으로 연결합니다. 나만의 지도를 만들고, 여행을 다시 돌아보며, 추억을 나만의 여행 책으로 만들어 보세요.';

  @override
  String get aboutPromiseBody => '새 지도와 온라인 장소 정보를 가져오려면 인터넷 연결이 필요합니다.';

  @override
  String get aboutTrustSectionTitle => '추억의 관리 권한은 나에게';

  @override
  String get aboutNoAccountTitle => '계정 없이 사용';

  @override
  String get aboutNoAccountBody => '계정을 만들거나 이메일 주소를 제공하지 않고 사용할 수 있습니다.';

  @override
  String get aboutNoTrackingTitle => '광고 없는 사용';

  @override
  String get aboutNoTrackingBody => '광고를 표시하지 않으며 광고 목적으로 행동 프로필을 만들지 않습니다.';

  @override
  String get aboutOfflineFirstTitle => '오프라인에서도 함께';

  @override
  String get aboutOfflineFirstBody =>
      '저장된 추억, 여행, 책은 인터넷 없이 볼 수 있습니다. 다운로드한 지도도 오프라인에서 사용할 수 있습니다.';

  @override
  String get aboutDataStorageTitle => '추억은 내 기기에';

  @override
  String get aboutDataStorageBody =>
      '추억과 추가한 사진은 기기에 저장됩니다. 저희 서버에 보관함을 저장하지 않습니다.';

  @override
  String get aboutBackupTitle => '백업도 내가 선택';

  @override
  String get aboutBackupBody => '암호화된 백업은 기기에서 만들어집니다. 저장 위치는 나만 결정합니다.';

  @override
  String get aboutRecoveryNoteTitle => '백업을 보관하세요';

  @override
  String get aboutRecoveryNoteBody =>
      '계정이 없으므로 서버에서 보관함을 복구해 드릴 수 없습니다. 기기를 바꾸거나 앱을 삭제하기 전에 백업하세요.';

  @override
  String get aboutInformationSectionTitle => '정보 및 지원';

  @override
  String get aboutWebsite => '웹사이트';

  @override
  String get aboutPrivacyRequests => '개인정보 관련 문의';

  @override
  String get aboutPrivacyPolicy => '개인정보 처리방침';

  @override
  String get aboutTerms => '이용 약관';

  @override
  String get aboutOpenSourceLicenses => '라이선스';

  @override
  String get aboutSupport => '앱 지원';

  @override
  String get aboutLegalNotConfigured => '공개 버전과 함께 제공 예정';

  @override
  String get aboutLegalUnavailableBadge => '미공개';

  @override
  String get aboutSupportUnavailableTitle => '지원 정보가 복사됐어요';

  @override
  String get aboutSupportUnavailableMessage => '앱 버전을 지원 요청에 붙여 넣으세요.';

  @override
  String aboutVersionBuild(String version, String build) {
    return '버전 $version · 빌드 $build';
  }

  @override
  String get addMemoryAddTagHint => '태그 추가...';

  @override
  String get addMemoryCamera => '카메라';

  @override
  String get addMemoryChangeDate => '변경';

  @override
  String get addMemoryDetailsSection => '세부 정보';

  @override
  String get addMemoryContentRequired => '이 추억을 저장하려면 메모나 사진을 추가하세요.';

  @override
  String addMemoryError(Object error) {
    return '문제가 발생했어요: $error';
  }

  @override
  String get addMemoryGallery => '갤러리';

  @override
  String get addMemoryNoteHint => '추억, 메모, 그날의 생각을 남겨보세요...';

  @override
  String get addMemoryPhotoHelper => '사진을 한 장 이상 추가해 이 순간을 더 완전하게 남겨보세요.';

  @override
  String get addMemoryPhotoWillBeRemoved => '저장하면 이 사진이 삭제됩니다.';

  @override
  String get addMemoryPhotos => '사진';

  @override
  String get addMemoryRating => '평점:';

  @override
  String get memoryDetailNotesSection => '메모';

  @override
  String get memoryDetailRating => '평점';

  @override
  String get addMemorySave => '저장';

  @override
  String get addMemorySaved => '추억을 저장했어요!';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '중복 사진 $count장을 건너뛰었습니다.',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => '이 초안을 보관할까요?';

  @override
  String get addMemoryUnsavedBody => '아직 저장하지 않은 변경 사항이 있습니다.';

  @override
  String get addMemoryKeepDraft => '초안 보관';

  @override
  String get addMemoryDiscardChanges => '변경 사항 삭제';

  @override
  String get addMemorySelectedLocation => '선택한 장소';

  @override
  String get addMemoryStorySection => '이야기';

  @override
  String get addMemorySubtitle => '세부 정보를 채우고 이 추억을 지도에 남기세요.';

  @override
  String get addMemorySuggestedTags => '추천 태그';

  @override
  String get addMemoryTagsSection => '태그';

  @override
  String get addMemoryTitle => '추억 저장';

  @override
  String get addMemoryTitleHint => '제목';

  @override
  String get addPoiAdded => '장소를 추가했어요!';

  @override
  String get addPoiCategory => '카테고리';

  @override
  String get addPoiCategorySelect => '카테고리 선택';

  @override
  String get addPoiCoordinatesHint => '올바른 위도와 경도를 입력하세요.';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      '좌표는 선택한 여행지 범위 안에 있어야 해요.';

  @override
  String get addPoiCoordinatesSuggestion => '추천: Google 지도에서 좌표를 복사할 수 있어요.';

  @override
  String get addPoiCoordinatesTitle => '좌표';

  @override
  String get addPoiLatitude => '위도';

  @override
  String get addPoiLongitude => '경도';

  @override
  String get addPoiNameHint => '예: 내가 좋아하는 카페';

  @override
  String get addPoiNameLabel => '장소 이름 *';

  @override
  String get addPoiNameRequired => '먼저 장소 이름을 입력해 주세요.';

  @override
  String get addPoiTitle => '새 장소 추가';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => '백업 내용';

  @override
  String get backupContentsSummary => '모든 추억, 사진, 여행, 여행 기록집이 포함됩니다.';

  @override
  String get backupCreate => '백업 만들기';

  @override
  String get backupCreateNew => '새 백업 만들기';

  @override
  String get backupCreated => '백업을 만들었어요';

  @override
  String get backupDatabase => '데이터베이스';

  @override
  String get backupDatabaseValue => '모든 추억과 장소';

  @override
  String get backupEstimatedSize => '예상 크기';

  @override
  String get backupFailed => '백업에 실패했어요';

  @override
  String get backupSave => '파일에 저장';

  @override
  String get backupSaved => '백업을 저장했습니다';

  @override
  String get backupSaveFailed => '백업을 저장할 수 없습니다.';

  @override
  String backupFiles(int count) {
    return '사진 $count장';
  }

  @override
  String get backupInfo =>
      '추억과 사진을 로컬 백업으로 저장하세요. 기기에 보관하거나 안전한 곳에 공유해 둘 수 있어요.';

  @override
  String get backupHeroTitle => '추억을 곁에 간직하세요';

  @override
  String get backupHeroBody =>
      '백업은 이 기기에서 준비됩니다. 공유하기로 선택할 때까지 어디에도 전송되지 않습니다.';

  @override
  String get backupLocalOnly => '백업은 공유하기로 선택할 때까지 이 기기에 보관됩니다.';

  @override
  String get backupSecurityTitle => '비밀번호로 보호';

  @override
  String get backupSecuritySubtitle => '나만 아는 비밀번호로 이 백업을 암호화합니다.';

  @override
  String get backupRestoreSectionTitle => '추억 옮기기';

  @override
  String get backupRestoreSectionSubtitle =>
      '다른 기기에서 .zip 또는 비밀번호로 보호된 .mmbak 파일을 선택하세요.';

  @override
  String get backupCancelledTitle => '백업이 취소됨';

  @override
  String get backupCancelledBody => '백업이 생성되지 않았습니다. 준비되면 다시 시도할 수 있습니다.';

  @override
  String get backupEstimateUnavailable => '현재 백업 크기를 추정할 수 없습니다.';

  @override
  String backupInvalid(Object error) {
    return '유효하지 않은 백업이에요: $error';
  }

  @override
  String get backupNotesBody =>
      '• 백업에는 추억, 사진, 여행 데이터가 포함돼요\n• 사본을 하나 더 보관하고 싶다면 ZIP 파일을 클라우드에 저장해 두세요\n• 가져오기/복원 시 기존 데이터가 교체돼요\n• 직접 공유하기 전까지 백업은 기기에만 머물러요';

  @override
  String get backupNotesTitle => '알아둘 점';

  @override
  String get backupPhotos => '사진';

  @override
  String get backupRestoreButton => '백업 복원';

  @override
  String get backupEncryptedSummary =>
      '비밀번호를 아는 사람만 이 백업을 열 수 있습니다. 비밀번호를 잊으면 복원할 수 없습니다.';

  @override
  String get backupRestoreComplete => '복원이 완료되었어요';

  @override
  String get backupRestoreConfirmTitle => '백업을 복원할까요?';

  @override
  String get backupRestoreDone => '백업을 성공적으로 병합했습니다. 기존 데이터는 그대로 유지되었습니다.';

  @override
  String backupRestoreExported(Object date) {
    return '내보낸 날짜: $date';
  }

  @override
  String get backupRestoreFailed => '복원에 실패했어요';

  @override
  String backupRestorePhotos(int count) {
    return '사진 $count장';
  }

  @override
  String backupRestoreSize(Object size) {
    return '크기: $size';
  }

  @override
  String get backupRestoreStarting => '복원을 시작하는 중...';

  @override
  String backupRestoreSummary(int count) {
    return '새 사진 $count장을 가져왔습니다. 기존 데이터는 유지되고 중복 항목은 건너뛰었습니다.';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return '추억 $memories개, 장소 $places곳, 사진 $photos장을 추가했습니다. 중복 $duplicates개를 안전하게 병합했습니다.';
  }

  @override
  String get backupRestoreWarning =>
      '기존 데이터는 유지됩니다. 새로운 추억, 장소, 방문 기록과 미디어를 병합하며 중복 항목은 하나만 보관합니다.';

  @override
  String get backupRestoring => '복원하는 중...';

  @override
  String get backupShare => '공유';

  @override
  String backupShareText(Object size) {
    return '내 Travel Archive 백업 - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    return '크기: $size · 사진 $count장';
  }

  @override
  String get backupStarting => '백업을 시작하는 중...';

  @override
  String get backupSubject => 'Travel Archive 백업';

  @override
  String get backupTitle => '백업';

  @override
  String get backupUnknown => '알 수 없음';

  @override
  String get createMemoryFromPhotos => '사진으로 만들기';

  @override
  String get createMemoryFromPhotosSubtitle => '사진을 선택하고 촬영 위치를 확인하세요.';

  @override
  String get createMemoryManual => '추억 추가';

  @override
  String get createMemoryManualSubtitle => '장소를 선택한 뒤 추억을 기록해요.';

  @override
  String get createMemorySheetSubtitle => '사진에서 시작하거나 장소 기반 추억을 추가해요.';

  @override
  String get createMemorySheetTitle => '추억 만들기';

  @override
  String get commonCancel => '취소';

  @override
  String get commonDelete => '삭제';

  @override
  String get connectivityOfflineBanner =>
      '오프라인 상태예요. 저장된 데이터를 표시하고 있어요. 새로운 장소를 보려면 인터넷 연결이 필요해요.';

  @override
  String get commonEnable => '활성화';

  @override
  String get commonError => '오류';

  @override
  String get commonLoading => '불러오는 중...';

  @override
  String get commonOpen => '열기';

  @override
  String get photoAttributionDetails => '사진 정보';

  @override
  String get photoAttributionInlineAction => '이미지 정보';

  @override
  String get photoAttributionSource => '출처';

  @override
  String get photoAttributionFile => '파일';

  @override
  String get photoAttributionCreator => '제작자';

  @override
  String get photoAttributionCredit => '크레딧';

  @override
  String get photoAttributionLicense => '라이선스';

  @override
  String photoAttributionOpenSource(String source) {
    return '$source에서 보기';
  }

  @override
  String get photoAttributionOpenLicense => '라이선스 보기';

  @override
  String get commonRetry => '다시 시도';

  @override
  String get commonSettings => '설정';

  @override
  String get commonSomethingWentWrong => '문제가 생겼어요';

  @override
  String get commonTryAgainLater => '잠시 후 다시 시도해 주세요.';

  @override
  String get commonViewAll => '모두 보기';

  @override
  String get countryLoadingDestinationsSubtitle => '이 나라의 여행지를 불러오는 중이에요.';

  @override
  String get countryLoadingPlacesTitle => '도시를 불러오는 중...';

  @override
  String get countryMapCountryNotFound => '나라를 찾지 못했어요';

  @override
  String get countryMapLoadFailedTapRetry => '도시를 불러오지 못했어요. 탭해서 다시 시도하세요.';

  @override
  String get countryMapMarkedVisited => '방문한 곳으로 표시했어요';

  @override
  String countryMapDestinationsLoaded(int count) {
    return '여행지 $count곳을 불러왔어요';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return '전체 여행지 $total곳 중 $visible곳 표시 중';
  }

  @override
  String get countryMapUnmarked => '방문 표시를 해제했어요';

  @override
  String get countryNoDestinationsLoadedSubtitle => '이 나라의 여행지를 다시 불러와 보세요.';

  @override
  String get countryNoDestinationsLoadedTitle => '아직 이용할 수 있는 여행지가 없어요';

  @override
  String get countryNotVisitedState => '미방문';

  @override
  String get countryRefreshingPlaces => '도시를 새로고침하는 중...';

  @override
  String get countryUnknown => '국가 정보를 사용할 수 없어요';

  @override
  String get countryVisitedState => '방문함';

  @override
  String get drilldownEmptySubtitle => '추억이 더 쌓이면 이 화면도 자연스럽게 채워집니다.';

  @override
  String get drilldownEmptyTitle => '아직 결과가 없어요';

  @override
  String get drilldownMemoryDestinationsTitle => '추억이 있는 여행지';

  @override
  String get drilldownMemoryCountriesTitle => '추억이 있는 나라';

  @override
  String get drilldownMemoryDetailsTitle => '추억';

  @override
  String get drilldownPhotosTitle => '사진';

  @override
  String get drilldownPlannedCountriesTitle => '계획한 나라';

  @override
  String get drilldownPlannedPlacesTitle => '계획한 장소';

  @override
  String get drilldownStoryFallback => '이 추억에는 아직 메모가 없어요.';

  @override
  String get drilldownVisitedDestinationsTitle => '방문한 여행지';

  @override
  String get drilldownVisitedCountriesTitle => '방문한 나라';

  @override
  String get drilldownVisitedPlacesTitle => '방문한 장소';

  @override
  String get drilldownWishlistCountriesTitle => '위시리스트 나라';

  @override
  String get drilldownWishlistPlacesTitle => '위시리스트 장소';

  @override
  String get globe3dOpen => '열기';

  @override
  String get globe3dSelectedCountryHint => '여행지를 둘러보려면 열기';

  @override
  String get globeMarkCountryVisited => '이 나라를 방문으로 표시';

  @override
  String get globeMarkVisited => '방문으로 표시';

  @override
  String get globeSearchCountryHint => '국가 검색';

  @override
  String get homeAddMemory => '추억 저장';

  @override
  String get homeBackupTooltip => '백업';

  @override
  String get homeContinueDiscoverLabel => '이어서 보기';

  @override
  String get homeContinueDiscoverSubtitle => '근처 장소를 둘러보고 다음 추억도 남겨 보세요.';

  @override
  String get homeContinueDiscoverTitle => '지금 있는 곳 주변';

  @override
  String get homeContinueDraftLabel => '임시 저장';

  @override
  String get homeContinueDraftSubtitle => '아직 마무리하지 않은 추억이 남아 있어요.';

  @override
  String get homeContinueDraftTitle => '임시 저장 이어 쓰기';

  @override
  String get homeContinueLastCountryLabel => '최근 국가';

  @override
  String get homeContinueLastCountrySubtitle => '방금 보던 국가부터 다시 이어서 볼 수 있어요.';

  @override
  String get homeContinueLastCountryTitle => '계속 둘러보기';

  @override
  String get homeContinueLastVisitedLabel => '최근 장소';

  @override
  String get homeContinueLastVisitedSubtitle => '마지막으로 본 장소를 열어요.';

  @override
  String get homeContinueLastVisitedTitle => '계속 둘러보기';

  @override
  String get homeEmptySubtitle => '첫 추억을 남기거나 근처 장소부터 둘러보세요.';

  @override
  String get homeEmptyTitle => '여행 지도를 시작해 보세요';

  @override
  String get homeDraftCompactSubtitle => '작성 중인 추억을 이어서 편집하세요.';

  @override
  String get homeDraftCompactTitle => '초안 계속하기';

  @override
  String get homeEditorialGreeting => '안녕하세요';

  @override
  String get homeEditorialSubtitle => '추억과 장소, 여행을 한눈에 확인하세요.';

  @override
  String get homeExploreNearby => '주변 둘러보기';

  @override
  String get homeGreetingAfternoon => '안녕하세요';

  @override
  String get homeGreetingEvening => '좋은 저녁이에요';

  @override
  String get homeGreetingMorning => '좋은 아침이에요';

  @override
  String get homeImportTooltip => '불러오기';

  @override
  String get homeHeroEmptyCta => '사진으로 만들기';

  @override
  String get homeHeroEmptySubtitle => '사진을 선택하거나 장소를 추가해 시작하세요.';

  @override
  String get homeHeroEmptyTitle => '아직 추억이 없어요';

  @override
  String get homeHeroLatestBadge => '최근 추억';

  @override
  String get homeHeroViewMemory => '추억 보기';

  @override
  String get homeInsightActiveDays30 => '활동한 날\n(30일)';

  @override
  String get homeInsightDestinationsExplored => '방문한\n여행지';

  @override
  String get homeInsightCountriesVisited => '방문한\n국가';

  @override
  String get homeInsightMostActiveMonth => '가장 바빴던\n달';

  @override
  String get homeInsightMostVisited => '가장 자주 간\n장소';

  @override
  String get homeInsightSectionTitle => '나의 여행 지도';

  @override
  String get homeInsightTopContinent => '가장 많이 간\n대륙';

  @override
  String get continentEurope => '유럽';

  @override
  String get continentAsia => '아시아';

  @override
  String get continentAfrica => '아프리카';

  @override
  String get continentNorthAmerica => '북아메리카';

  @override
  String get continentSouthAmerica => '남아메리카';

  @override
  String get continentOceania => '오세아니아';

  @override
  String get homeInsightTotalMemories => '전체\n추억 수';

  @override
  String get homeInsightTripsPlanned => '계획 중인\n여행';

  @override
  String get homeNearbyCardTitle => '근처에서 발견할 장소';

  @override
  String homeNearbyCountSubtitle(int count) {
    return '근처에 $count곳';
  }

  @override
  String get homeNearbyCtaEnable => '활성화';

  @override
  String get homeNearbyCtaExplore => '열기';

  @override
  String get homeNearbyCtaSettings => '설정';

  @override
  String get homeNearbyDeniedForever => '주변 장소를 보려면 설정에서 위치 접근을 허용하세요.';

  @override
  String get homeNearbyDiscoverSubtitle => '지금 주변을 둘러보세요';

  @override
  String get homeNearbyEnableSubtitle => '위치를 켜면 가까운 장소를 볼 수 있어요';

  @override
  String get homeQuickActionAddMemory => '추억 추가';

  @override
  String get homeQuickActionImport => '불러오기';

  @override
  String get homeQuickActionNearby => '근처 보기';

  @override
  String get homeRecentMemoriesTitle => '최근 추억';

  @override
  String get homeRecentEmptySubtitle => '첫 추억을 추가하면 여기에 표시돼요.';

  @override
  String get homeRecentEmptyTitle => '아직 추억이 없어요';

  @override
  String get homeSearchTooltip => '찾다';

  @override
  String get homeSettingsTooltip => '설정';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '+$count 이번 달';
  }

  @override
  String get homeStatMemoriesTitle => '추억';

  @override
  String get homeStatMemoriesTotal => '총 추억';

  @override
  String homeStatDestinationsSubtitle(int count) {
    return '여행지 $count곳';
  }

  @override
  String get homeStatPlacesTitle => '방문한 장소';

  @override
  String get homeStatPlacesUnit => '국가';

  @override
  String get homeStatsInsightsAction => '통찰력';

  @override
  String get homeInsightCardThisMonthTitle => '이번 달';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '개의 추억',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => '보관 파일에 추가됨';

  @override
  String get homeInsightCardNoNewMemories => '이번 달에 추가한 추억이 없어요';

  @override
  String get homeInsightCardTopDestinationTitle => '추억이 가장 많은 여행지';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '추억 $count개',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => '세계 탐색 현황';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '$percent% 탐색함';
  }

  @override
  String get homeSuggestionDraftTitle => '추억 초안';

  @override
  String get homeSuggestionDraftHeadline => '추억 완성하기';

  @override
  String get homeSuggestionDraftSubtitle => '마지막으로 작성한 부분부터 이어가세요.';

  @override
  String get homeSuggestionOnThisDayTitle => '이날의 추억';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years년 전';
  }

  @override
  String get homeSuggestionTravelBookTitle => '여행 기록집';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    return '$count 추억이 책으로 준비되었습니다';
  }

  @override
  String get homeSuggestionImportTitle => '사진에서 만들기';

  @override
  String get homeSuggestionImportHeadline => '새 추억 만들기';

  @override
  String get homeSuggestionImportSubtitle => '사진 보관함에서 사진을 선택하고 촬영 위치를 확인하세요.';

  @override
  String get homeSuggestionFirstTitle => '첫 추억';

  @override
  String get homeSuggestionFirstHeadline => '사진으로 시작하기';

  @override
  String get homeSuggestionFirstSubtitle => '사진을 선택하고 촬영 위치를 확인하세요.';

  @override
  String get homeSuggestionCta => '열려 있는';

  @override
  String get homeAtlasTitle => '전 세계의 당신의 발자국';

  @override
  String get homeAtlasSubtitle => '방문한 장소를 탐색하고 새로운 경로를 계획하세요.';

  @override
  String get homeAtlasCta => '지도 보기';

  @override
  String get homeAtlasMetricCountries => '국가';

  @override
  String get homeAtlasMetricDestinations => '여행지';

  @override
  String get homeAtlasMetricPlaces => '장소';

  @override
  String get homeAtlasMetricExplored => '탐험됨';

  @override
  String get homeTravelBookCalloutCta => '오픈 여행';

  @override
  String get homeTravelBookCalloutSubtitle => '나만의 디지털북에 추억을 모아보세요.';

  @override
  String get homeTravelBookCalloutTitle => '여행 기록집';

  @override
  String get homeTravelBooksTitle => '여행 기록집';

  @override
  String get homeTravelBookOpen => '책 열기';

  @override
  String get homeTravelBooksAll => '모든 책';

  @override
  String get homeTravelBookEmptyTitle => '아직 여행 기록집이 없어요';

  @override
  String get homeTravelBookEmptySubtitle =>
      '여행을 언제든 다시 펼쳐볼 수 있는 한 권의 책으로 만들어 보세요.';

  @override
  String get homeTravelBookCreate => '책 만들기';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count페이지',
      zero: '페이지 없음',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle => '모든 여행을 한곳에 모아 보세요.';

  @override
  String get travelBooksLibraryEmptyTitle => '아직 여행 기록집이 없어요';

  @override
  String get travelBooksLibraryEmptySubtitle => '여행에서 책을 만들면 여기에 표시됩니다.';

  @override
  String get travelBooksSearchHint => '여행 기록집 검색';

  @override
  String get travelBooksSearchEmptyTitle => '일치하는 여행 기록집이 없어요';

  @override
  String get travelBooksSearchEmptySubtitle => '다른 제목을 입력하거나 검색을 지우세요.';

  @override
  String get homeTravelProgressDestinations => '여행지';

  @override
  String get homeTravelProgressCountriesVisited => '방문한 국가';

  @override
  String get homeTravelProgressMemories => '추억';

  @override
  String get homeTravelProgressPlanned => '계획';

  @override
  String get homeTravelProgressTitle => '여행의 흐름';

  @override
  String homeWishlistDestinations(int count) {
    return '가고 싶은 여행지 $count곳';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    return '+$count곳';
  }

  @override
  String get homeWishlistTitle => '가고 싶은 곳';

  @override
  String importAlbumSuffix(Object albumName) {
    return '$albumName 앨범에서';
  }

  @override
  String get importRecentAlbum => '최근 항목';

  @override
  String get importChooseLocationFirst => '추억을 만들기 전에 장소를 먼저 선택해 주세요.';

  @override
  String get importChooseManually => '직접 선택';

  @override
  String get importChoosePhotosSubtitle => '함께 추억을 이룰 사진을 선택하세요.';

  @override
  String get importChoosePhotosTitle => '사진 선택';

  @override
  String get importChoosePlace => '장소 확인';

  @override
  String get importClear => '지우기';

  @override
  String get searchClear => '검색 지우기';

  @override
  String get importContinueToAddMemory => '추억 계속 편집';

  @override
  String get importLocal => '로컬';

  @override
  String get importManagePhotoSelection => '사진 선택 관리';

  @override
  String get importLimitedPhotoAccessHint =>
      '허용한 사진만 표시됩니다. 여기에서 언제든지 선택 항목을 변경할 수 있습니다.';

  @override
  String get importManual => '수동';

  @override
  String get importManualPickerCountries => '국가';

  @override
  String get importManualPickerHint => '국가, 여행지 또는 장소 검색';

  @override
  String get importManualPickerNoResults => '일치하는 위치가 없어요.';

  @override
  String get importManualPickerOnlinePlaces => '온라인 장소';

  @override
  String get importManualPickerDestinations => '여행지';

  @override
  String get importManualPickerPois => '장소';

  @override
  String get importManualPickerSubtitle => '이 추억의 국가, 여행지 또는 장소를 선택하세요.';

  @override
  String get importManualPickerTitle => '장소 선택';

  @override
  String get importMatchErrorTitle => '주변 장소를 불러오지 못했어요';

  @override
  String get importMatched => '연결됨';

  @override
  String get importMatchingPlaces => '주변 장소를 찾는 중이에요…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return '이 사진에는 $count개의 위치가 있어요. 선택한 장소가 추억 전체에 적용돼요.';
  }

  @override
  String get importMetaDefaultDate => '기본 날짜';

  @override
  String get importMetaGpsPhotos => '위치가 있는 사진';

  @override
  String get importMetaPhotos => '사진';

  @override
  String get importMixedLocationsWarning =>
      '이 사진에는 여러 위치가 있어요. 첫 위치가 제안되며 다른 위치를 선택할 수도 있어요.';

  @override
  String get importNoGpsSubtitle => '이 사진에는 위치 정보가 없습니다. 계속하려면 추억의 장소를 선택하세요.';

  @override
  String get importNoGpsTitle => '위치를 찾지 못했습니다';

  @override
  String get importNoPhotosInAlbum => '이 앨범에는 사진이 없어요.';

  @override
  String get importNoPlacesInRadius =>
      '선택한 반경 안에서 장소를 찾지 못했어요. 반경을 바꾸거나 직접 장소를 골라 보세요.';

  @override
  String get importSomeSuggestionsUnavailable =>
      '일부 주변 장소를 불러오지 못했어요. 장소를 직접 선택할 수 있어요.';

  @override
  String get importPermissionSubtitle =>
      '가져올 사진은 직접 선택합니다. 위치와 날짜는 기기에서만 읽습니다.';

  @override
  String get importPermissionTitle => '사진 접근 권한';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    return '사진 $count장 선택됨$albumSuffix';
  }

  @override
  String get importPickManually => '직접 고르기';

  @override
  String get importPreparing => '가져오기를 준비하는 중...';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return '사진: $photos · 위치: $groups';
  }

  @override
  String get importReadError => '선택한 사진을 읽지 못했어요.';

  @override
  String get importSelectLocation => '장소 선택';

  @override
  String get importSelectedPhotos => '선택한 사진';

  @override
  String get importTitle => '추억 가져오기';

  @override
  String get importPromiseTitle => '소중한 사진을 추억으로';

  @override
  String get importPromiseBody =>
      '중요한 사진을 고르세요. Travel Archive이 먼저 확인하고 생성할 추억을 보여 드린 뒤, 승인한 항목만 추가합니다.';

  @override
  String get importTrustReview => '추가하기 전에 모든 추억을 확인할 수 있어요';

  @override
  String get importTrustDuplicates => 'Travel Archive에 이미 있는 사진은 건너뛰어요';

  @override
  String get importTrustExistingSafe => '기존 추억은 바꾸거나 덮어쓰지 않아요';

  @override
  String get importChooseSource => '사진 선택 방법';

  @override
  String get importSourceSystemTitle => '사진 선택';

  @override
  String get importSourceSystemSubtitle => '휴대전화의 비공개 사진 선택기를 사용해요';

  @override
  String get importSourceLibraryTitle => '앨범 둘러보기';

  @override
  String get importSourceLibrarySubtitle => '앨범, 날짜 범위 또는 여러 사진을 선택해요';

  @override
  String get importSourceFilesTitle => '이미지 파일 선택';

  @override
  String get importSourceFilesSubtitle => '파일이나 연결된 서비스에서 이미지를 열어요';

  @override
  String get importPrivateProcessingNote =>
      '날짜, 위치, 중복 여부는 이 기기에서 확인합니다. 원본 파일은 바뀌지 않습니다.';

  @override
  String get importHistoryAction => '가져오기 기록';

  @override
  String get importHistoryTitle => '가져오기 기록';

  @override
  String get importHistoryEmpty => '완료된 가져오기 결과와 안전하게 되돌리는 옵션이 여기에 표시됩니다.';

  @override
  String importHistorySummary(int memories, int photos) {
    return '추억 $memories개 · 사진 $photos장';
  }

  @override
  String get importHistoryUndone => '되돌림';

  @override
  String get importLibraryAccessTitle => '사진 보관함 둘러보기';

  @override
  String get importLibraryAccessBody =>
      '앨범을 둘러보는 동안에만 접근 권한을 사용합니다. 사진 몇 장만 고르려면 돌아가서 비공개 사진 선택기를 이용하세요.';

  @override
  String get importDateRangeAction => '날짜 범위';

  @override
  String get importSelectAlbumAction => '앨범 선택';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return '$position번 사진, 선택 상태: $selected';
  }

  @override
  String get importAnalysisTitle => '사진 확인 중';

  @override
  String get importAnalysisBody => '날짜와 위치를 읽고, 파일 안전성과 기존 사진을 확인하고 있어요.';

  @override
  String importAnalysisProgress(int completed, int total) {
    return '$total개 중 $completed개 확인';
  }

  @override
  String get importPreviewTitle => '가져올 내용을 확인하세요';

  @override
  String get importPreviewBody => '사진을 추억으로 묶는 방법과 여행을 정하고, 원하지 않는 항목은 빼세요.';

  @override
  String get importSummaryMemories => '생성할 추억';

  @override
  String get importSummaryNewPhotos => '새 사진';

  @override
  String get importSummaryDuplicates => '건너뛴 중복 사진';

  @override
  String get importSummaryStorage => '예상 저장 공간';

  @override
  String get importGroupingTitle => '사진 묶기';

  @override
  String get importGroupingHelp => '추천 그룹은 시간과 거리를 기준으로 만들어요';

  @override
  String get importGroupingEvents => '추천 일정';

  @override
  String get importGroupingDays => '하루에 추억 하나';

  @override
  String get importGroupingIndividual => '사진마다 추억 하나';

  @override
  String get importDestinationTitle => '여행에 추가';

  @override
  String get importNoTrip => '여행 없이 ‘추억’에 저장';

  @override
  String get importNeedsAttention => '확인할 내용';

  @override
  String importLowConfidenceDates(int count) {
    return '촬영일을 찾지 못한 사진 $count장은 파일 날짜를 사용합니다.';
  }

  @override
  String importMissingLocations(int count) {
    return '사진 $count장에 위치 정보가 없습니다. 그래도 가져올 수 있습니다.';
  }

  @override
  String importUnsupportedItems(int count) {
    return '파일 $count개를 안전하게 읽을 수 없어 제외됩니다.';
  }

  @override
  String get importPlannedMemories => '생성할 추억';

  @override
  String get importExistingSafeBody => '선택한 그룹만 추가합니다. 기존 추억은 바뀌지 않습니다.';

  @override
  String importGroupPhotoCount(int count) {
    return '새 사진 $count장';
  }

  @override
  String get importEditMemoryTitle => '추억 확인';

  @override
  String get importMemoryTitleLabel => '제목(선택 사항)';

  @override
  String get importMemoryDateLabel => '추억 날짜';

  @override
  String get importUseSuggestedPlace => '추천 장소 사용';

  @override
  String importActionCount(int memories, int photos) {
    return '추억 $memories개 · 사진 $photos장 가져오기';
  }

  @override
  String get importProgressTitle => '추억 추가 중';

  @override
  String importCommitProgress(int completed, int total) {
    return '$total개 중 $completed개 생성';
  }

  @override
  String get importCancelMeaning =>
      '현재 추억을 추가한 뒤 중단할 수 있습니다. 이미 추가된 추억은 유지되며 결과 화면에서 되돌릴 수 있습니다.';

  @override
  String get importCompleteTitle => '추억을 추가했어요';

  @override
  String get importPartialTitle => '가져오기를 안전하게 중단했어요';

  @override
  String importCompleteSummary(int memories, int photos) {
    return '추억 $memories개와 사진 $photos장을 추가했습니다.';
  }

  @override
  String importDuplicatesSkipped(int count) {
    return '이미 있는 사진 $count장을 건너뛰었습니다.';
  }

  @override
  String importFailedItems(int count) {
    return '사진 $count장을 추가할 수 없습니다. 기존 추억은 변경되지 않았습니다.';
  }

  @override
  String get importViewMemories => '가져온 추억 보기';

  @override
  String get importUndoAction => '이번 가져오기 되돌리기';

  @override
  String get importUndoing => '가져오기 되돌리는 중…';

  @override
  String get importUndoComplete => '가져온 추억을 휴지통으로 옮겼습니다.';

  @override
  String importUndoProtected(int undone, int protected) {
    return '추억 $undone개를 되돌렸습니다. 변경되었거나 사용할 수 없는 $protected개는 그대로 두었습니다.';
  }

  @override
  String get importMoreAction => '더 가져오기';

  @override
  String get importErrorTooMany => '한 번에 5,000장 미만의 사진을 선택해 주세요.';

  @override
  String get importErrorTotalTooLarge =>
      '선택 항목이 너무 커서 안전하게 준비할 수 없습니다. 더 작은 앨범이나 날짜 범위를 선택해 주세요.';

  @override
  String get importErrorBusy =>
      '다른 데이터 작업이 진행 중입니다. 작업이 끝난 후 다시 가져오기를 시도해 주세요.';

  @override
  String get importErrorGeneric => '이 사진들을 안전하게 준비할 수 없습니다. 추가된 항목은 없습니다.';

  @override
  String get importErrorStorageUnknown =>
      '사용 가능한 저장 공간을 확인할 수 없어 가져오기를 시작하지 않았습니다. 공간을 확보한 후 다시 시도해 주세요.';

  @override
  String get importErrorStorageInsufficient =>
      '가져오기에 필요한 저장 공간이 부족합니다. 사진을 더 적게 선택하거나 공간을 확보해 주세요.';

  @override
  String get importToday => '오늘';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사진 $count장으로 계속하기',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => '추억을 찾지 못했어요.';

  @override
  String get memoryDetailOpenPlace => '장소 열기';

  @override
  String get memoryFeedAll => '전체';

  @override
  String get memoryFeedApply => '적용';

  @override
  String get memoryFeedClearFilter => '필터 지우기';

  @override
  String get memoryFeedEmpty => '아직 추억이 없어요';

  @override
  String get memoryFeedEmptySubtitle => '탐색을 시작하고 첫 추억을 남겨 보세요.';

  @override
  String get memoryFeedEmptyTagged => '이 태그와 맞는 추억이 없어요';

  @override
  String get memoryFeedFilterByTag => '태그로 보기';

  @override
  String get memoryFeedHighestRated => '평점 높은 순';

  @override
  String get memoryFeedNewestFirst => '최신순';

  @override
  String get memoryFeedOldestFirst => '오래된 순';

  @override
  String get memoryFeedSortBy => '정렬 기준';

  @override
  String get memoryFeedTitle => '추억 타임라인';

  @override
  String get memoriesFeedActionTitle => '추억';

  @override
  String get memoriesFeedActionSubtitle => '저장한 모든 추억을 둘러보세요.';

  @override
  String get memoriesFutureNoteTitle => '나의 추억 보관함';

  @override
  String get memoriesFutureNoteSubtitle => '주요 추억, 앨범과 스토리가 여기에 표시돼요.';

  @override
  String get memoriesGalleryActionTitle => '사진 갤러리';

  @override
  String get memoriesGalleryActionSubtitle => '저장한 사진을 둘러보세요.';

  @override
  String get memoriesSearchTooltip => '추억 검색';

  @override
  String get memoriesSubtitle => '추억, 사진, 여행, 여행 기록집과 통계를 하나의 개인 아카이브에서 만나보세요.';

  @override
  String get memoriesTitle => '아카이브';

  @override
  String get navAtlas => '아틀라스';

  @override
  String get navGlobe => '탐색';

  @override
  String get navHome => '홈';

  @override
  String get navMemories => '아카이브';

  @override
  String get navNearby => '근처';

  @override
  String get navSearch => '검색';

  @override
  String get navStats => '인사이트';

  @override
  String get nearbyLoadingLocation => '현재 위치를 가져오는 중이에요…';

  @override
  String get nearbyOpenLocationSettings => '위치 설정 열기';

  @override
  String get nearbyRecenterTooltip => '내 위치로 이동하고 새로고침';

  @override
  String nearbyRefreshFailed(Object error) {
    return '새로고침에 실패했어요: $error';
  }

  @override
  String get nearbyPermissionUnavailable => '위치 접근이 꺼져 있어요';

  @override
  String get nearbyGpsTimeout =>
      '위치를 가져오는 데 예상보다 오래 걸리고 있어요. 창가로 이동한 뒤 다시 시도해 주세요.';

  @override
  String get nearbyRefreshLocationFailed => '현재 위치를 새로고침할 수 없어요.';

  @override
  String get nearbySheetAddMemory => '추억 추가';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name은(는) 이미 저장되어 있어요.';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return '이미 위시리스트에 있어요: $name';
  }

  @override
  String get nearbySheetCollapse => '접기';

  @override
  String get nearbySheetDirections => '길찾기';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      '도보 경로는 현재 위치와 목적지 좌표를 사용해 다른 지도 앱에서 열립니다.';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return '길찾기를 열지 못했어요: $error';
  }

  @override
  String get nearbySheetEmpty => '근처에서 장소를 찾지 못했어요';

  @override
  String get nearbySheetExpand => '펼치기';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '장소 $count곳을 찾았어요',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => '추억';

  @override
  String get nearbySheetNoMapsApp => '길찾기를 열 수 있는 지도 앱이 없어요.';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return '추억 작성 화면을 열지 못했어요: $error';
  }

  @override
  String get nearbySheetRefreshTooltip => '근처 장소 새로고침';

  @override
  String get nearbySheetRetry => '다시 시도';

  @override
  String get nearbySheetSave => '저장';

  @override
  String nearbySheetSaveFailed(Object error) {
    return '저장에 실패했어요: $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name을(를) 저장했어요.';
  }

  @override
  String get nearbySheetSavedAction => '저장됨';

  @override
  String get nearbySheetStatusMemory => '추억';

  @override
  String get nearbySheetStatusWishlist => '위시리스트';

  @override
  String get nearbySheetTitle => '근처 장소';

  @override
  String get nearbySheetWishlist => '위시리스트';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return '위시리스트에 담지 못했어요: $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return '위시리스트에 추가했어요: $name';
  }

  @override
  String get nearbySheetWishlistedAction => '위시리스트에 저장됨';

  @override
  String get nearbyTitle => '근처';

  @override
  String get nearbyAddPlace => '장소 추가';

  @override
  String get nearbyHeadingMode => '방향 추적 모드';

  @override
  String get nearbySearchThisArea => '이 지역 검색';

  @override
  String get onThisDayEmptySubtitle => '추억을 추가하면 앞으로 같은 날짜에 여기에서 다시 볼 수 있어요.';

  @override
  String get onThisDayEmptyTitle => '이날의 추억이 없어요';

  @override
  String get onThisDayExploreAdd => '둘러보고 추억 추가하기';

  @override
  String get onThisDayTitle => '이날의 추억';

  @override
  String get onboardingGetStarted => '시작하기';

  @override
  String get onboardingNext => '다음';

  @override
  String get onboardingPage1Subtitle => '다녀온 곳을 표시하고, 그곳에 얽힌 추억을 함께 남겨보세요.';

  @override
  String get onboardingPage1Title => '지도 위에 담는 당신의 순간들';

  @override
  String get onboardingPage2Subtitle =>
      '주변 장소를 찾고 저장하거나, 지금 이 순간을 몇 초 만에 추억으로 남길 수 있어요.';

  @override
  String get onboardingPage2Title => '내 주변을 발견해보세요';

  @override
  String get onboardingPage3Subtitle => '백업하거나 공유하지 않는 한 모든 내용은 이 기기에 보관돼요.';

  @override
  String get onboardingPage3Title => '추억은 내 기기에만';

  @override
  String get onboardingSkip => '건너뛰기';

  @override
  String get poiAddFirstMemory => '이 장소의 첫 추억을 추가해 보세요.';

  @override
  String get poiAddMemory => '추억 추가';

  @override
  String get poiAddedByYou => '직접 추가함';

  @override
  String get poiDeletePlace => '장소를 휴지통으로 옮길까요?';

  @override
  String poiDeletePlaceMessage(Object name) {
    return '정말 \"$name\"을(를) 삭제할까요? 모든 추억과 사진이 함께 삭제돼요.';
  }

  @override
  String get poiFromTouristDatabase => '관광 데이터베이스 제공';

  @override
  String get poiLoadingOnlineDetails => '온라인 상세 정보를 불러오는 중...';

  @override
  String get poiLoadingDetails => '세부 정보를 불러오는 중이에요…';

  @override
  String get poiMemories => '추억';

  @override
  String get poiNoCachedDescriptionTitle => '이 장소에 대한 캐시된 설명이 아직 없습니다.';

  @override
  String get poiNoCachedDescriptionBody => '온라인 정보를 더 불러오려면 인터넷에 연결하세요.';

  @override
  String get poiNoMemoriesYet => '아직 추억이 없어요';

  @override
  String poiPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사진 $count장',
    );
    return '$_temp0';
  }

  @override
  String get poiPlanned => '계획함';

  @override
  String get poiQuickAdd => '빠른 저장';

  @override
  String get poiReadMore => '더 보기';

  @override
  String get poiShowLess => '접기';

  @override
  String get poiVisitPlanTitle => '방문 계획';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name → $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return '$currentStatus에서 $targetStatus(으)로 변경할 수 없어요.';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeName에 추억이 있어 상태를 해제할 수 없어요.';
  }

  @override
  String get poiTouristSpot => '관광 명소';

  @override
  String get poiTypeFood => '음식';

  @override
  String get poiTypeGeneral => '일반';

  @override
  String get poiTypeLandmark => '랜드마크';

  @override
  String get poiTypeMarket => '시장';

  @override
  String get poiTypeMonument => '기념물';

  @override
  String get poiTypeMuseum => '박물관';

  @override
  String get poiTypeNature => '자연';

  @override
  String get poiTypeOther => '기타';

  @override
  String get poiTypePark => '공원';

  @override
  String get poiTypePlaceMemoryAnchor => '장소';

  @override
  String get poiTypeReligious => '종교';

  @override
  String get poiVisited => '방문함';

  @override
  String get poiWishlist => '위시리스트';

  @override
  String get quickAddAutoTitleHint => '장소 이름으로 자동 생성돼요.';

  @override
  String get quickAddAddDetails => '세부 정보 추가';

  @override
  String get quickAddAutoTitleLabel => '저장될 제목';

  @override
  String get quickAddChangePhoto => '변경';

  @override
  String get quickAddChooseFromGallery => '갤러리에서 선택';

  @override
  String get quickAddChoosePhoto => '사진 추가';

  @override
  String get quickAddDefaultTitle => '추억';

  @override
  String get quickAddNoteHelper => '짧은 메모면 충분해요.';

  @override
  String get quickAddNoteHint => '메모 쓰기(선택 사항)';

  @override
  String get quickAddNoteTitle => '어떤 순간이었나요?';

  @override
  String get quickAddPhotoHint => '사진 추가(선택 사항)';

  @override
  String get quickAddPhotoTitle => '사진';

  @override
  String get quickAddRating => '평점';

  @override
  String get quickAddRatingTitle => '간단 평점';

  @override
  String get quickAddRemovePhoto => '사진 삭제';

  @override
  String get quickAddSaveMemory => '추억 저장';

  @override
  String get quickAddSaved => '추억을 저장했어요.';

  @override
  String get quickAddSaving => '저장하는 중이에요…';

  @override
  String get quickAddSubtitle => '지금 추억을 저장하고 세부 내용은 나중에 추가하세요.';

  @override
  String get quickAddTags => '빠른 태그';

  @override
  String get quickAddTakePhoto => '사진 찍기';

  @override
  String get quickAddTitle => '빠른 저장';

  @override
  String get quickMemorySheetNoDestinations => '여행지를 찾지 못했어요';

  @override
  String get quickMemorySheetNoPois => '장소를 찾지 못했어요';

  @override
  String get quickMemorySheetSearchHint => '여행지 또는 장소 검색';

  @override
  String get quickMemorySheetSelectLocationFirst => '먼저 국가 또는 여행지를 선택하세요.';

  @override
  String get quickMemorySheetTitle => '추억 추가';

  @override
  String get memoryPlacePickerPlaceTitle => '장소 선택';

  @override
  String get memoryPlacePickerDestinationTitle => '여행지 선택';

  @override
  String get memoryPlacePickerCountryTitle => '국가 선택';

  @override
  String get memoryPlacePickerWorldSubtitle => '전 세계';

  @override
  String get quickMemorySheetWithoutPoi => '장소 없이 추가';

  @override
  String get quickMemorySheetWithoutPoiHint =>
      '장소를 선택하거나 새로 추가하거나, 장소 없이 계속하세요.';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return '장소를 열지 못했어요: $error';
  }

  @override
  String get searchCountriesLabel => '나라';

  @override
  String searchCountryNotFound(Object countryId) {
    return '나라 $countryId을(를) 찾지 못했어요';
  }

  @override
  String get searchDiscoveryTip => '보관함과 지도에서 검색하는 중이에요.';

  @override
  String get searchHint => '추억, 여행, 여행지 또는 장소 검색';

  @override
  String get searchLoad => '불러오기';

  @override
  String searchNoLocalResultsFor(Object query) {
    return '\"$query\"에 대한 로컬 결과가 없어요';
  }

  @override
  String searchNoResultsFor(Object query) {
    return '\"$query\"에 대한 결과가 없어요';
  }

  @override
  String get searchNoVisitedCountries => '아직 방문한 나라가 없어요';

  @override
  String get searchOpen => '열기';

  @override
  String searchPlaceAdded(Object name) {
    return '$name을(를) 추가했어요.';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    return '$name을(를) 추가했어요. 장소 $count곳을 불러왔어요.';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name은(는) 이미 있어요!';
  }

  @override
  String get searchDestinationsLabel => '여행지';

  @override
  String get searchPoisLabel => '장소';

  @override
  String searchPopulation(Object population) {
    return '인구 $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => '기념물';

  @override
  String get searchQuickChipMuseum => '박물관';

  @override
  String get searchQuickChipParis => 'Paris';

  @override
  String get searchQuickChipTurkey => '터키';

  @override
  String get searchQuickSearch => '빠른 검색';

  @override
  String get searchTitle => '검색';

  @override
  String get searchRecentSearches => '최근 검색';

  @override
  String get searchRemoveRecent => '최근 검색 삭제';

  @override
  String get searchStartExploring => '지도를 탐험해보세요!';

  @override
  String get searchVisitedCountries => '방문한 국가';

  @override
  String searchVisitedCountriesCount(int count) {
    return '방문한 국가 ($count)';
  }

  @override
  String get settingsBackup => '백업';

  @override
  String get settingsContentSubtitle => '장소 설명은 앱 언어를 우선 사용하고, 없으면 영어로 대체합니다.';

  @override
  String get settingsContentTitle => '콘텐츠 언어';

  @override
  String get settingsDebugDatabase => '디버그 데이터베이스';

  @override
  String get settingsGlobeDay => '낮';

  @override
  String get settingsGlobeNight => '밤';

  @override
  String get settingsGlobeSubtitle => '3D 지구본을 낮 모드로 열지 밤 모드로 열지 선택하세요.';

  @override
  String get settingsGlobeTitle => '지구본 모양';

  @override
  String get settingsImportMemories => '추억 가져오기';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageEnglish => '영어';

  @override
  String get settingsLanguageFrench => '프랑세즈';

  @override
  String get settingsLanguageGerman => '독일어';

  @override
  String get settingsLanguageJapanese => '일본어';

  @override
  String get settingsLanguageKorean => '한국어';

  @override
  String get settingsLanguagePortuguese => '포르투갈어';

  @override
  String get settingsLanguageSpanish => '스페인어';

  @override
  String get settingsLanguageSubtitle => '인터페이스에 사용할 시스템 언어 또는 지원 언어를 선택하세요.';

  @override
  String get settingsLanguageSystem => '시스템';

  @override
  String get settingsLanguageTitle => '앱 언어';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsTitle => '설정';

  @override
  String get settingsToolsTitle => '도구';

  @override
  String get statsActivityTitle => '활동';

  @override
  String get statsDestinationsCount => '여행지';

  @override
  String statsDestinationCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '여행지 $count곳',
    );
    return '$_temp0';
  }

  @override
  String get statsCountriesCount => '나라';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '나라 $total개 중 $visited개';
  }

  @override
  String get statsCoverageTitle => '범위';

  @override
  String get statsCurrentStreak => '현재 연속 기록';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => '디버그 데이터베이스';

  @override
  String get statsLongestStreak => '최장 연속 기록';

  @override
  String get statsMemoriesCount => '추억';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '추억 $count개',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => '월별 타임라인';

  @override
  String get statsMostActiveMonth => '가장 활발했던 달';

  @override
  String get statsMostPhotographedTitle => '가장 많이 찍은 곳';

  @override
  String get statsNoMemoriesSubtitle => '추억을 추가하면 활동과 여행 패턴을 볼 수 있어요.';

  @override
  String get statsNoMemoriesTitle => '여행 인사이트가 여기에 쌓여요';

  @override
  String get statsOverviewTitle => '개요';

  @override
  String statsPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사진 $count장',
    );
    return '$_temp0';
  }

  @override
  String get statsPhotosCount => '사진';

  @override
  String statsPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '장소 $count곳',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => '장소';

  @override
  String get statsPlanned => '계획함';

  @override
  String get statsRecentlyVisited => '최근에 둘러본 곳';

  @override
  String get statsSettingsTooltip => '설정 열기';

  @override
  String get statsStreaksTitle => '연속 기록';

  @override
  String get statsThisMonth => '이번 달';

  @override
  String get statsThisYear => '올해';

  @override
  String get statsTitle => '인사이트';

  @override
  String get statsTopCategoriesTitle => '인기 카테고리';

  @override
  String get statsTopDestinationsTab => '여행지';

  @override
  String get statsTopListEmpty => '더 많은 추억을 추가하면 순위를 볼 수 있어요.';

  @override
  String get statsTopPlacesTab => '장소';

  @override
  String get statsTopSpotsTitle => '인기 장소';

  @override
  String get statsVisited => '방문함';

  @override
  String get statsWishlist => '위시리스트';

  @override
  String get statsWorldCoverage => '세계 탐험 범위';

  @override
  String get travelMapDetails => '상세 정보';

  @override
  String get travelMapLoadingPois => '장소를 불러오는 중이에요…';

  @override
  String get travelMapPlaceNotFound => '장소를 찾지 못했어요';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '장소 $count곳',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    return '명소 $count곳을 불러왔어요!';
  }

  @override
  String get travelMapSearchHint => '장소 검색';

  @override
  String get travelPlaceFilterAll => '전체';

  @override
  String get destinationLoadingPlacesSubtitle => '이 여행지의 장소를 불러오는 중이에요.';

  @override
  String get travelPlaceLoadingPoisTitle => '장소를 불러오는 중...';

  @override
  String get travelPlaceNoPlacesFoundTitle => '장소를 찾지 못했어요';

  @override
  String get travelPlaceNoPoisSubtitle =>
      '아직 이용할 수 있는 장소가 없어요. 아래로 당겨 새로고침하세요.';

  @override
  String get travelPlaceRefreshingPois => 'POI를 새로고침하는 중...';

  @override
  String get travelPlaceSearchHint => '장소 검색';

  @override
  String get destinationTitleFallback => '여행지';

  @override
  String get commonCreate => '만들기';

  @override
  String get commonEdit => '수정';

  @override
  String get commonRemove => '제거';

  @override
  String get commonSave => '저장';

  @override
  String get tripLabel => '여행';

  @override
  String get tripsLabel => '여행';

  @override
  String get tripNewDialogTitle => '새 여행';

  @override
  String get tripEditDialogTitle => '여행 수정';

  @override
  String get tripTitleHint => '여행 제목';

  @override
  String get tripSelectTitle => '여행 선택';

  @override
  String get tripNew => '새 여행';

  @override
  String get tripBrowse => '여행 둘러보기';

  @override
  String get tripRecent => '최근 여행';

  @override
  String get tripsSearchHint => '여행 검색';

  @override
  String get tripsEmptyTitle => '아직 여행이 없습니다';

  @override
  String get tripsEmptySubtitle => '추억을 묶을 첫 여행을 만들어 보세요.';

  @override
  String get tripsSearchEmptyTitle => '일치하는 여행이 없어요';

  @override
  String get tripsSearchEmptySubtitle => '다른 제목을 입력하거나 검색을 지우세요.';

  @override
  String get tripNoMemories => '아직 추억이 없습니다';

  @override
  String get tripDeleteTitle => '여행을 휴지통으로 옮길까요?';

  @override
  String get tripDeleteBody => '여행은 휴지통에 30일 동안 보관돼요. 추억은 보관함에 그대로 남아요.';

  @override
  String get tripNotFound => '여행을 찾을 수 없습니다';

  @override
  String get tripMemoriesTitle => '추억';

  @override
  String get tripChangeCover => '커버 변경';

  @override
  String tripCreatedOn(Object date) {
    return '생성일 $date';
  }

  @override
  String get tripCreateBook => '여행 기록집 만들기';

  @override
  String get tripSummary => '여행 요약';

  @override
  String get tripDateRange => '여행 기간';

  @override
  String get tripDateStart => '시작일';

  @override
  String get tripDateEnd => '종료일';

  @override
  String get tripEditMemories => '추억 편집';

  @override
  String get tripMemoryRemoved => '여행에서 추억을 삭제했어요';

  @override
  String get tripAddExistingMemory => '추억 추가';

  @override
  String get tripChooseMemory => '추억 선택';

  @override
  String get tripChooseMemorySubtitle =>
      '기존 추억을 이 여행에 추가합니다. 다른 여행에 속한 추억은 이 여행으로 이동합니다.';

  @override
  String get tripMemoryAdded => '추억을 이 여행에 추가했습니다.';

  @override
  String get tripNoAvailableMemories => '추가할 추억이 없습니다';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      '보관함의 모든 추억이 이미 이 여행에 포함되어 있습니다.';

  @override
  String get tripNoPhotos => '아직 사진이 없어요';

  @override
  String get tripCoverPickerTitle => '표지 선택';

  @override
  String get tripCoverPickerSubtitle => '이 여행의 사진에서 선택하세요.';

  @override
  String get tripTravelBookSoon => '여행 기록집을 곧 여기에서 사용할 수 있습니다.';

  @override
  String get tripFilterEmpty => '이 여행 필터에는 아직 추억이 없습니다.';

  @override
  String get tripFilterClear => '여행 필터 지우기';

  @override
  String get tripAllMemories => '모든 추억';

  @override
  String get triplessMemories => '여행 없는 추억';

  @override
  String get statsTopTripsTitle => '주요 여행';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개의 추억',
    );
    return '$_temp0';
  }

  @override
  String tripPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count장의 사진',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개의 장소',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => '지도 공유';

  @override
  String get shareMapFormatSection => '형식';

  @override
  String get shareMapThemeSection => '테마';

  @override
  String get shareMapLayersSection => '레이어';

  @override
  String get shareMapStatsSection => '통계';

  @override
  String get shareMapTitleSection => '제목';

  @override
  String get shareMapFormatPost => '게시물';

  @override
  String get shareMapFormatStory => '스토리';

  @override
  String get shareMapThemeDark => '다크';

  @override
  String get shareMapThemeLight => '라이트';

  @override
  String get shareMapExplored => '탐험';

  @override
  String get shareMapDefaultTitle => '나의 여행 지도';

  @override
  String get shareMapSave => '저장';

  @override
  String get shareMapShare => '공유';

  @override
  String get shareMapSavedToGallery => '갤러리에 저장됨';

  @override
  String get shareMapExportFailed => '지도를 내보내지 못했어요. 다시 시도하세요.';

  @override
  String get shareMapCtaTitle => '여행 지도 공유하기';

  @override
  String get shareMapCtaSubtitle => '공유할 수 있는 지도 포스터 만들기';

  @override
  String get galleryTitle => '사진 갤러리';

  @override
  String get galleryAllPhotos => '모든 사진';

  @override
  String get galleryAll => '전체';

  @override
  String get galleryFilterCountry => '국가';

  @override
  String get galleryFilterDestination => '여행지';

  @override
  String get galleryFilterPlace => '장소';

  @override
  String get galleryFilterTrip => '여행';

  @override
  String get galleryFilterSearchHint => '필터 검색';

  @override
  String get galleryFilterNoResults => '일치하는 옵션이 없어요.';

  @override
  String get galleryEmptyTitle => '아직 사진이 없습니다';

  @override
  String get galleryEmptySubtitle => '추억에 사진을 추가하면 여기에 표시돼요.';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return '$name 사진이 없어요';
  }

  @override
  String get galleryFilteredEmptySubtitle => '다른 필터를 사용해 보세요.';

  @override
  String get galleryClearFilter => '필터 지우기';

  @override
  String get galleryLoadMoreFailed => '사진을 불러오지 못했어요.';

  @override
  String get galleryViewerNotFound => '이 사진은 더 이상 사용할 수 없어요.';

  @override
  String get galleryViewerInfo => '사진 정보';

  @override
  String get galleryViewerMemory => '추억';

  @override
  String get galleryViewerExternalMapsMessage =>
      '저장된 좌표를 Travel Archive 외부의 다른 지도 앱에서 엽니다.';

  @override
  String get galleryViewerShowOnMap => '지도에서 보기';

  @override
  String get galleryViewerMapAction => '지도에서 열기';

  @override
  String get galleryViewerMapFailed => '지도를 열 수 없습니다.';

  @override
  String get externalMapsDialogTitle => '외부 지도 앱을 열까요?';

  @override
  String get offlineMapNotice => '다운로드한 지도를 보고 있어요. 온라인 지도 업데이트는 표시되지 않아요.';

  @override
  String get travelBookPreviewTitle => '여행 기록집';

  @override
  String get travelBookEmptyTitle => '아직 책 페이지가 없습니다';

  @override
  String get travelBookEmptySubtitle => '이 여행을 책으로 만들려면 추억을 하나 이상 추가하세요.';

  @override
  String get travelBookSummaryTitle => '여행 요약';

  @override
  String get travelBookMemories => '추억';

  @override
  String get travelBookPhotos => '사진';

  @override
  String get travelBookPlaces => '장소';

  @override
  String get travelBookCountries => '국가';

  @override
  String get travelBookSavePdf => 'PDF 저장';

  @override
  String get travelBookSharePdf => 'PDF 공유';

  @override
  String get travelBookSavingPdf => 'PDF를 준비하는 중이에요…';

  @override
  String get travelBookPdfSaved => 'PDF가 저장되었습니다.';

  @override
  String get travelBookPdfFailed => 'PDF를 내보낼 수 없습니다.';

  @override
  String get travelBookLoading => '여행 기록집을 만드는 중이에요…';

  @override
  String get travelBookBackCover => 'Travel Archive으로 제작';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return '페이지 $current / $total';
  }

  @override
  String get travelBookCreateTitle => '여행 기록집 만들기';

  @override
  String get travelBookCreateFailed => '여행 기록집을 만들 수 없습니다.';

  @override
  String get travelBookJourneyMapTitle => '여행지도';

  @override
  String get travelBookUnavailableTitle => '여행 기록집을 사용할 수 없어요';

  @override
  String get travelBookUnavailableSubtitle => '도서 생성을 위해 이 여행을 로드할 수 없습니다.';

  @override
  String get travelBookNoTripMemoriesTitle => '아직 여행 추억이 없습니다';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      '여행 기록집을 만들기 전에 이 여행에 하나 이상의 추억을 추가하세요.';

  @override
  String get travelBookBackToTrip => '여행으로 돌아가기';

  @override
  String get travelBookWizardChooseMemoriesTitle => '추억 선택';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      '모든 추억을 사용하거나 기록집에 넣을 추억을 선택하세요.';

  @override
  String get travelBookWizardChooseThemeTitle => '테마 선택';

  @override
  String get travelBookWizardChooseThemeSubtitle => '생성된 책의 시각적 방향을 선택합니다.';

  @override
  String get travelBookWizardPickCoverTitle => '표지 선택';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      '표지 사진을 선택하거나 Travel Archive이 선택하게 하세요.';

  @override
  String get travelBookWizardAddSubtitleTitle => '자막 추가';

  @override
  String get travelBookWizardAddSubtitleSubtitle => '표지에 짧은 선택 자막을 추가하세요.';

  @override
  String get travelBookWizardMapPagesTitle => '지도 페이지';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      '책에 스마트 여행 지도 페이지를 삽입할지 여부를 결정하세요.';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return '$memories 추억이 선택됨 • $photos 사진 사용 가능';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle => '여행 추억 모두 활용';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      '책에 대한 특정 추억을 선별하려면 이 기능을 끄세요.';

  @override
  String get travelBookWizardAllIncludedTitle => '여행의 모든 내용이 포함돼요';

  @override
  String get travelBookWizardAllIncludedSubtitle =>
      '기록집을 만들기 전에 선택을 변경할 수 있어요.';

  @override
  String get travelBookWizardNoPhotosTitle => '선택한 항목에 사진이 없어요';

  @override
  String get travelBookWizardNoPhotosSubtitle =>
      '지금 기록집을 만들고 표지는 나중에 선택할 수 있어요.';

  @override
  String get travelBookWizardCoverSubtitleLabel => '표지 부제';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      '선택 과목. 짧은 분위기, 계절 또는 맥락에 사용하세요.';

  @override
  String get travelBookWizardCoverSubtitleHint => '예: 물가에서 보낸 조용한 한 주';

  @override
  String get travelBookWizardNoSubtitle => '자막 없음';

  @override
  String get travelBookWizardInsertMapPagesTitle => '스마트 지도 페이지 삽입';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      '여행 이동 거리가 충분하면 경로 지도를 추가하세요.';

  @override
  String get travelBookWizardGenerationSummaryTitle => '세대 요약';

  @override
  String get travelBookWizardCoverAutoNoPhoto => '자동(선택한 사진 없음)';

  @override
  String get travelBookWizardCoverAuto => '자동';

  @override
  String get travelBookWizardCoverCustomPhoto => '맞춤 사진';

  @override
  String get travelBookWizardMapsEnabled => '활성화됨';

  @override
  String get travelBookWizardMapsDisabled => '장애가 있는';

  @override
  String get travelBookDatesUnavailable => '이용할 수 없는 날짜';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return '$total의 $current 단계';
  }

  @override
  String get travelBookWizardBack => '뒤쪽에';

  @override
  String get travelBookWizardNext => '다음';

  @override
  String get travelBookWizardCreateBook => '기록집 만들기';

  @override
  String get travelBookThemeMinimalName => '최소';

  @override
  String get travelBookThemeMinimalDescription =>
      '깨끗하고 현대적이며 절제되어 있습니다. 선명한 사진이 포함된 책에 가장 적합합니다.';

  @override
  String get travelBookThemeVintageName => '빈티지';

  @override
  String get travelBookThemeVintageDescription =>
      '더 부드러운 프레임과 종이 느낌으로 더 따뜻하고 아카이브에 가깝습니다.';

  @override
  String get travelBookThemeModernMagazineName => '현대 잡지';

  @override
  String get travelBookThemeModernMagazineDescription =>
      '더 선명한 레이아웃을 위해 더 선명하고 편집적이며 대비가 더 높습니다.';

  @override
  String get travelBookAutomaticCoverTitle => '자동커버';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      '여행 표지를 사용하거나 Travel Archive이 사진을 선택하게 하세요.';

  @override
  String get travelBookSelectedMemoryPhoto => '선택한 추억 사진';

  @override
  String travelBookPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '사진 $count장',
    );
    return '$_temp0';
  }

  @override
  String travelBookMemoriesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '추억 $count개 선택됨',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => '여행 기록집 편집';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '경고 $count개와 함께 여행 기록집을 다시 생성했습니다.',
      zero: '여행 기록집을 다시 생성했습니다.',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed => '여행 기록집을 다시 생성할 수 없습니다.';

  @override
  String get travelBookReorderFailed => '페이지를 재정렬할 수 없습니다.';

  @override
  String get travelBookManualMemoryPageAdded => '수동 메모리 페이지가 추가되었습니다.';

  @override
  String get travelBookManualMapPageAdded => '수동 지도 페이지가 추가되었습니다.';

  @override
  String get travelBookManualQuotePageAdded => '텍스트 페이지가 추가되었습니다.';

  @override
  String get travelBookAddPageFailed => '페이지를 추가할 수 없습니다.';

  @override
  String get travelBookAddQuotePageDialogTitle => '텍스트 페이지 추가';

  @override
  String get travelBookAddQuotePageDialogHint => '텍스트를 입력하세요';

  @override
  String get travelBookAddQuotePlaceholder => '텍스트를 입력하세요.';

  @override
  String get travelBookProjectNotFoundTitle => '여행 기록집를 찾을 수 없습니다';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      '이 프로젝트는 제거되었거나 생성이 완료되지 않았을 수 있습니다.';

  @override
  String get travelBookBackToTrips => '여행으로 돌아가기';

  @override
  String get travelBookPagesTitle => '페이지';

  @override
  String get travelBookSavingOrder => '순서를 저장하는 중이에요…';

  @override
  String get travelBookNoPagesGenerated => '아직 페이지가 없어요.';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '페이지 $count개',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => '지도 사용';

  @override
  String get travelBookMapsOff => '지도 꺼짐';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '추억 $memories개 선택됨',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '사진 $photos장 준비됨',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories => '선택한 추억과 사진을 불러오는 중이에요…';

  @override
  String get travelBookSourceMemoriesLoadFailed => '선택한 추억을 불러오지 못했어요.';

  @override
  String get travelBookRegenerateAll => '모두 다시 만들기';

  @override
  String get travelBookAddPageTitle => '페이지 추가';

  @override
  String get travelBookAddPageButton => '추가하다';

  @override
  String get travelBookExportPdf => 'PDF로 내보내기';

  @override
  String get travelBookInspect => '검사';

  @override
  String get travelBookManualTag => '사용자 지정';

  @override
  String get travelBookAddMemoryPageTitle => '메모리 페이지';

  @override
  String get travelBookAddMemoryPageSubtitle => '선택한 추억 중 하나로 페이지를 만드세요.';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle => '선택한 추억에 페이지용 사진이 없어요.';

  @override
  String get travelBookAddMapPageTitle => '지도 페이지';

  @override
  String get travelBookAddMapPageSubtitle => '선택한 추억을 바탕으로 경로 요약을 추가하세요.';

  @override
  String get travelBookAddMapPageDisabledSubtitle => '지도 페이지에는 좌표 데이터가 없습니다.';

  @override
  String get travelBookAddQuotePageTitle => '텍스트 페이지';

  @override
  String get travelBookAddQuotePageSubtitle => '추억 챕터 사이에 자유 형식의 텍스트를 추가하세요.';

  @override
  String get travelBookChooseMemory => '추억 선택';

  @override
  String get travelBookChoosePhoto => '사진 선택';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return '사진 슬롯 $slot';
  }

  @override
  String get travelBookTapChoosePhoto => '사진을 선택하려면 탭하세요.';

  @override
  String get travelBookUserSelectedPhoto => '사용자가 선택한 사진';

  @override
  String get travelBookGeneratedPhoto => '생성된 사진';

  @override
  String get travelBookReset => '다시 놓기';

  @override
  String get travelBookPageInspectorTitle => '페이지 세부 정보';

  @override
  String get travelBookTemplateSectionTitle => '주형';

  @override
  String get travelBookPhotosSectionTitle => '사진';

  @override
  String get travelBookTextSectionTitle => '텍스트';

  @override
  String get travelBookRemovePage => '페이지 삭제';

  @override
  String get travelBookSaveChangesFailed => '페이지 변경사항을 저장할 수 없습니다.';

  @override
  String travelBookEditFieldTitle(Object field) {
    return '$field 편집';
  }

  @override
  String get travelBookRemovePageTitle => '페이지를 삭제하시겠습니까?';

  @override
  String get travelBookRemovePageSubtitle =>
      '이 페이지는 책에서 삭제됩니다. 나중에 새 항목을 추가할 수 있습니다.';

  @override
  String get travelBookTemplateCoverHero => '커버히어로';

  @override
  String get travelBookTemplateSummary => '요약';

  @override
  String get travelBookTemplateFullBleed => '풀 블리드';

  @override
  String get travelBookTemplateHeroCaption => '영웅 캡션';

  @override
  String get travelBookTemplateDuo => '2분할';

  @override
  String get travelBookTemplateQuad => '4분할';

  @override
  String get travelBookTemplateMap => '지도';

  @override
  String get travelBookTemplateQuote => '텍스트';

  @override
  String get travelBookTemplateBack => '뒤쪽에';

  @override
  String get travelBookFieldTitle => '제목';

  @override
  String get travelBookFieldSubtitle => '부제';

  @override
  String get travelBookFieldDate => '날짜';

  @override
  String get travelBookFieldNote => '메모';

  @override
  String get travelBookFieldQuote => '텍스트';

  @override
  String get travelBookFieldLocation => '위치';

  @override
  String get travelBookFieldBranding => '브랜딩';

  @override
  String get travelBookStatusDraft => '초안';

  @override
  String get travelBookStatusGenerating => '생성 중';

  @override
  String get travelBookStatusReady => '준비가 된';

  @override
  String get travelBookStatusExporting => '내보내기';

  @override
  String get travelBookStatusFailed => '실패한';

  @override
  String get travelBookPageKindCover => '씌우다';

  @override
  String get travelBookPageKindSummary => '요약';

  @override
  String get travelBookPageKindMemory => '메모리';

  @override
  String get travelBookPageKindMap => '지도';

  @override
  String get travelBookPageKindQuote => '텍스트';

  @override
  String get travelBookPageKindBack => '뒤쪽에';

  @override
  String get travelBookExportSaveSubtitle => '생성된 책을 로컬 PDF 파일로 저장합니다.';

  @override
  String get travelBookExportShareSubtitle => '임시 PDF를 만들고 시스템 공유 시트를 엽니다.';

  @override
  String get permissionLocationTitle => '위치 접근';

  @override
  String get permissionLocationWhy => '위치 정보가 필요한 이유:';

  @override
  String get permissionLocationNearby => '주변 장소 표시';

  @override
  String get permissionLocationAccurateMemories => '정확한 위치로 추억 저장';

  @override
  String get permissionLocationFasterMemories => '더 빠르게 추억을 만들 수 있도록 도움';

  @override
  String get permissionLocationPrivacy => '위치는 주변 장소를 표시하기 위해 이 기기에서 사용돼요.';

  @override
  String get permissionNotNow => '나중에';

  @override
  String get permissionPhotoTitle => '사진 접근';

  @override
  String get permissionPhotoWhy => '사진 접근이 필요한 이유:';

  @override
  String get permissionPhotoImportPast => '선택한 여행 사진 가져오기';

  @override
  String get permissionPhotoAddToMemories => '추억에 사진 추가';

  @override
  String get permissionPhotoBackupRestore => '백업과 복원에 사진 포함';

  @override
  String get permissionPhotoPrivacy => '백업하거나 공유하지 않는 한 사진은 이 기기에 보관돼요.';

  @override
  String get countrySurfaceRegions => '지역';

  @override
  String get countrySurfaceDestinations => '여행지';

  @override
  String get travelMapGettingLocation => '위치를 가져오는 중...';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      '이 여행지 범위 밖에 있어요. 지도를 길게 눌러 위치를 추가하세요.';

  @override
  String travelMapNewPlacesFound(int count) {
    return '새로 찾은 장소: $count';
  }

  @override
  String get travelMapPoiAlreadySaved => '이미 저장됨';

  @override
  String get commonUndo => '실행 취소';

  @override
  String get commonRedo => '다시 실행';

  @override
  String get commonClose => '닫기';

  @override
  String get a11yPreviousPhoto => '이전 사진';

  @override
  String get a11yNextPhoto => '다음 사진';

  @override
  String get a11yZoomIn => '확대';

  @override
  String get a11yZoomOut => '축소';

  @override
  String get a11yResetZoom => '확대/축소 재설정';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current / $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return '$percent% 확대';
  }

  @override
  String get a11yBrowseCountries => '국가 찾아보기';

  @override
  String get a11yBrowseList => '목록 찾아보기';

  @override
  String get a11yShowOnMap => '지도에서 보기';

  @override
  String get a11yOpenCountry => '국가 열기';

  @override
  String get a11yMapView => '지도 보기';

  @override
  String get a11yMapViewHint => '목록에서 장소를 찾아보세요.';

  @override
  String get a11yExpandList => '목록 펼치기';

  @override
  String get a11yCollapseList => '목록 접기';

  @override
  String get a11yMoveUp => '위로 이동';

  @override
  String get a11yMoveDown => '아래로 이동';

  @override
  String get a11ySelected => '선택됨';

  @override
  String get a11yCountryListTitle => '국가';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '국가 $count개',
      zero: '국가 없음',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => '세계를 탐험하세요';

  @override
  String get atlasTopSubtitle => '추억이 지도에서 살아납니다.';

  @override
  String get atlasSearchTooltip => '검색';

  @override
  String get atlasTuneTooltip => '보기 전환';

  @override
  String get atlasModeDay => '낮 모드';

  @override
  String get atlasModeNight => '밤 모드';

  @override
  String get atlasCountryCta => '탐색';

  @override
  String get geographicInfoCta => '가이드 보기';

  @override
  String get geographicInfoCountryTitle => '국가 가이드';

  @override
  String get geographicInfoGuideTitle => '가이드';

  @override
  String get geographicInfoDestinationTitle => '가이드';

  @override
  String get geographicInfoCountryLabel => '국가';

  @override
  String get geographicInfoDestinationLabel => '여행지';

  @override
  String geographicInfoNamedGuide(String name) {
    return '$name 가이드';
  }

  @override
  String get geographicInfoVisitedPlaces => '방문한 장소';

  @override
  String get geographicInfoVisitedDestinations => '방문한 여행지';

  @override
  String get geographicInfoExploreMap => '지도에서 탐색';

  @override
  String get atlasCountryLoading => '보관함을 불러오는 중...';

  @override
  String get atlasCountryCopyWithMemories => '추억이 담긴 여행지입니다.';

  @override
  String get atlasCountryCopyPlanned => '계획에 추가한 새로운 여행지입니다.';

  @override
  String get atlasCountryCopyWishlist => '언젠가 보고 싶은 장소 중 하나입니다.';

  @override
  String get atlasCountryCopyEmpty => '이 나라의 추억이 여기에 표시됩니다.';

  @override
  String get atlasCountryMetricMemories => '추억';

  @override
  String get atlasCountryMetricDestinations => '여행지';

  @override
  String get atlasCountryMetricPlaces => '장소';

  @override
  String get memoryDeleteWarning => '이 추억은 휴지통에 30일 동안 보관돼요. 그동안 복원할 수 있어요.';

  @override
  String get memoryMoveToTrashTitle => '이 추억을 휴지통으로 옮길까요?';

  @override
  String get memoryMovedToTrash => '추억을 휴지통으로 옮겼어요.';

  @override
  String get memoryRestoreFailed => '추억을 복원하지 못했어요.';

  @override
  String get memoryPhotoRemoved => '이 추억에서 사진이 삭제되었습니다.';

  @override
  String get memoryPhotoRestoreFailed => '사진을 복원할 수 없습니다.';

  @override
  String get memoryDestinationLinkRemoved => '장소 연결을 해제했어요. 여행지 연결은 유지돼요.';

  @override
  String get memoryPlaceLinkRestoreFailed => '장소 링크를 복원할 수 없습니다.';

  @override
  String get memoryRemovedFromTrip => '여행에서 추억을 삭제했어요.';

  @override
  String get memoryTripLinkRestoreFailed => '여행 링크를 복원할 수 없습니다.';

  @override
  String get memoryTripRequired => '이 추억을 옮기기 전에 다른 여행을 만드세요.';

  @override
  String get memoryMoveToTripTitle => '추억을 여행으로 이동';

  @override
  String get memoryMoveToTripSubtitle => '이전 여행 연결을 되돌릴 수 있어요.';

  @override
  String get memoryTripMoved => '추억을 여행으로 옮겼어요.';

  @override
  String get memoryTripAssignmentRestoreFailed => '여행 할당을 복원할 수 없습니다.';

  @override
  String get memoryDeleteFailed => '추억을 휴지통으로 옮길 수 없어요.';

  @override
  String get memoryPhotoRemoveFailed => '사진을 삭제할 수 없습니다.';

  @override
  String get memoryPlaceLinkRemoveFailed => '장소 링크를 삭제할 수 없습니다.';

  @override
  String get memoryTripLinkRemoveFailed => '여행 링크를 삭제할 수 없습니다.';

  @override
  String get memoryMoveToTripFailed => '추억을 옮기지 못했어요.';

  @override
  String get memoryRemoveFromTrip => '여행에서 삭제';

  @override
  String get memoryMoveToAnotherTrip => '다른 여행으로 이동';

  @override
  String get travelBookPageRemoved => '페이지가 삭제되었습니다.';

  @override
  String get travelBookMovedToTrash => '여행 기록집을 휴지통으로 옮겼어요.';

  @override
  String get travelBookRestoreFailed => '여행 기록집를 복원할 수 없습니다.';

  @override
  String get travelBookPreparingPdf => 'PDF 준비 중…';

  @override
  String exportPdfProgress(Object percent) {
    return 'PDF 내보내는 중… $percent%';
  }

  @override
  String get travelBookDeleteTitle => '여행 기록집을 휴지통으로 옮길까요?';

  @override
  String get travelBookDeleteWarning =>
      '여행 기록집, 페이지, 연결된 미디어는 30일 동안 복원할 수 있어요. 원본 여행과 추억은 바뀌지 않아요.';

  @override
  String get travelBookDeleteFailed => '여행 기록집을 휴지통으로 옮길 수 없어요.';

  @override
  String get backupMemories => '추억';

  @override
  String backupMemoryCount(int count) {
    return '추억 $count개';
  }

  @override
  String backupTravelBookCount(int count) {
    return '여행책 $count권';
  }

  @override
  String get backupInProgress => '백업 중…';

  @override
  String get backupPasswordTitle => '암호화된 백업';

  @override
  String get backupPasswordWarning => '비밀번호를 잊은 백업은 복원할 수 없습니다.';

  @override
  String get backupPasswordRestoreInstruction => '이 백업을 복원하려면 비밀번호를 입력하세요.';

  @override
  String get backupErrorPassword => '이 비밀번호는 백업과 일치하지 않습니다.';

  @override
  String get backupErrorUnsupported => '이 백업 버전은 지원되지 않습니다.';

  @override
  String get backupErrorMissing => '선택한 백업 파일을 찾을 수 없습니다.';

  @override
  String get backupErrorStorage => '이 작업을 완료할 만큼의 여유 저장 공간이 없습니다.';

  @override
  String get backupErrorCorrupted => '이 백업은 손상되었거나 불완전합니다.';

  @override
  String get backupErrorGeneric => '이 백업을 안전하게 열 수 없습니다. 다른 사본을 사용해 보세요.';

  @override
  String get backupErrorCreateGeneric => '백업을 만들 수 없습니다. 다시 시도해 주세요.';

  @override
  String get backupErrorBusy => '다른 데이터 작업이 진행 중입니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get backupErrorFileAccess =>
      '백업 파일을 읽거나 쓸 수 없습니다. 파일 접근 권한과 사용 가능한 저장 공간을 확인해 주세요.';

  @override
  String get backupPasswordLabel => '비밀번호';

  @override
  String get backupConfirmPasswordLabel => '비밀번호 확인';

  @override
  String get backupPasswordMismatch => '비밀번호가 일치하지 않습니다.';

  @override
  String get backupContinue => '계속';

  @override
  String get a11yRevealEntry => '비밀번호 표시';

  @override
  String get a11yConcealEntry => '비밀번호 숨기기';

  @override
  String get backupProgressPreparing => '백업 준비 중…';

  @override
  String get backupProgressAddingDatabase => '데이터베이스 추가 중…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return '$total 중 $current 사진을 추가하는 중…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return '$total 중 $current 미리보기 이미지 추가 중…';
  }

  @override
  String get backupProgressAddingMetadata => '메타데이터 추가 중…';

  @override
  String get backupProgressCreatingArchive => '백업 아카이브 생성 중…';

  @override
  String get backupProgressComplete => '백업이 완료되었습니다.';

  @override
  String get backupProgressDerivingKey => '암호화 키 생성 중…';

  @override
  String get backupProgressEncrypting => '백업 암호화 중…';

  @override
  String get backupProgressEncrypted => '암호화된 백업이 완료되었습니다.';

  @override
  String get backupProgressReading => '백업을 읽는 중…';

  @override
  String get backupProgressRestoringDatabase => '데이터베이스 복원 중…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return '$total 중 $current 사진을 복원하는 중…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return '$total의 $current 미리보기 이미지를 복원하는 중…';
  }

  @override
  String get backupProgressFinalizing => '복원을 마무리하는 중…';

  @override
  String get backupProgressRestoreComplete => '복원이 완료되었습니다.';

  @override
  String get backupProgressDecrypting => '백업 암호 해독 중…';

  @override
  String get backupProgressVerified => '암호화된 백업이 확인되었습니다.';

  @override
  String get travelMapSearchNewPlaces => '새로운 장소 검색';

  @override
  String get travelMapSwitchTo2d => '2D 보기로 전환';

  @override
  String get travelMapSwitchTo3d => '3D 보기로 전환';

  @override
  String get travelMapResetNorth => '북쪽으로 재설정';

  @override
  String get travelMapFocusMyLocation => '내 위치로 이동';

  @override
  String get travelMapPlacePinHint => '지도를 움직여 핀을 배치하세요.';

  @override
  String get travelMapChoosePlaceTitle => '이 곳인가요?';

  @override
  String get travelMapChoosePlaceBody =>
      '지도에 표시된 장소 중 하나를 선택하거나 자신만의 핀을 추가하세요.';

  @override
  String get commonSaved => '저장됨';

  @override
  String get travelMapAtlasDetail => '아틀라스 세부정보';

  @override
  String get backupCreateEncrypted => '비밀번호로 보호된 백업 생성';

  @override
  String get memoryRemovePhoto => '추억에서 사진 삭제';

  @override
  String get tripCoverChanged => '여행 표지를 변경했어요.';

  @override
  String get tripCoverChangeFailed => '여행 표지를 변경하지 못했어요.';

  @override
  String get tripCoverRemoved => '여행 표지를 제거했어요.';

  @override
  String get tripCoverRemoveFailed => '여행 표지를 제거하지 못했어요.';

  @override
  String get tripMovedToTrash => '여행을 휴지통으로 옮겼어요. 추억은 보관함에 남아요.';

  @override
  String get tripRestoreFailed => '여행을 복원하지 못했어요.';

  @override
  String get tripDeleteFailed => '여행을 휴지통으로 옮길 수 없어요.';

  @override
  String get tripRemoveCover => '여행 표지 제거';

  @override
  String poiTrashWarning(Object name) {
    return '$name은(는) 휴지통에 30일 동안 보관돼요. 추억과 여행지의 연결은 유지되며 사진은 삭제되지 않아요.';
  }

  @override
  String get poiMovedToTrash => '장소가 휴지통으로 이동되었습니다.';

  @override
  String get poiRestoreFailed => '장소를 복원하지 못했어요.';

  @override
  String get poiDeleteFailed => '장소를 휴지통으로 옮길 수 없어요.';

  @override
  String get poiVisitsTitle => '방문';

  @override
  String get poiVisitsSubtitle => '날짜를 수정하거나 수동 방문을 제거하세요.';

  @override
  String get poiVisitFromMemory => '추억에서 기록됨';

  @override
  String get poiVisitManual => '직접 기록한 방문';

  @override
  String get poiEditVisitDate => '방문 날짜 수정';

  @override
  String get poiRemoveVisit => '방문 삭제';

  @override
  String get poiVisitUpdated => '방문이 업데이트되었습니다.';

  @override
  String get poiVisitUpdateFailed => '방문을 업데이트할 수 없습니다.';

  @override
  String get poiPhotoUnavailable => '사진을 볼 수 없습니다';

  @override
  String get memoryRemoveSpecificPlace => '장소 삭제';

  @override
  String get restoreRecoveryBlockedMessage =>
      '복구 작업을 확인해야 해요. 데이터는 안전해요. 앱을 열기 전에 다시 시도해 주세요.';

  @override
  String get appearanceTitle => '모양';

  @override
  String get appearanceSubtitle => 'Travel Archive의 모양을 선택하세요.';

  @override
  String get themeSystemDefault => '시스템 기본값';

  @override
  String get themeLight => '라이트';

  @override
  String get themeDark => '다크';

  @override
  String get offlineDestinationDownload => '오프라인용으로 다운로드';

  @override
  String get offlineDestinationZoom => '최대 줌 13';

  @override
  String offlineDestinationTiles(int count) {
    return '지도 타일 $count개';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return '약 $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      '이전에 캐시된 지도 데이터를 재사용합니다. 실제 네트워크 사용량은 전체 지도 크기보다 적을 수 있습니다.';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return '$destination 오프라인 지도 다운로드';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return '$destination 오프라인 지도 다운로드';
  }

  @override
  String get offlineMapFixedZoom => '여행지와 주변 지역의 상세 정보를 포함해요';

  @override
  String offlineMapTileCount(int count) {
    return '지도 타일 $count개';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return '약 $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown => '사용 가능한 저장 공간을 읽을 수 없습니다';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return '사용 가능한 저장 공간: $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      '이 여행지는 넓은 지역을 포함해요. 다운로드하기 전에 확인하세요.';

  @override
  String get offlineMapCacheReuse =>
      '이전에 캐시된 지도 데이터가 재사용됩니다. 실제 네트워크 사용량은 전체 지도 크기보다 적을 수 있습니다.';

  @override
  String offlineMapNetworkState(String network) {
    return '네트워크: $network';
  }

  @override
  String get offlineMapAllowMobileData => '이 다운로드에 모바일 데이터 허용';

  @override
  String get offlineMapWifiDefault => '기본값은 Wi-Fi 전용입니다.';

  @override
  String get offlineMapNetworkWifi => 'Wi-Fi';

  @override
  String get offlineMapNetworkMobile => '모바일 데이터';

  @override
  String get offlineMapNetworkOffline => '연결 없음';

  @override
  String get offlineMapNetworkUnknown => '네트워크 상태를 사용할 수 없음';

  @override
  String offlineMapProgress(int completed, int required) {
    return '$required개 중 $completed개 다운로드됨';
  }

  @override
  String get offlineMapCancel => '다운로드 취소';

  @override
  String get offlineMapDownloadAction => '오프라인용으로 다운로드';

  @override
  String get offlineMapErrorInvalidBounds => '이 여행지는 오프라인으로 사용할 수 없어요.';

  @override
  String get offlineMapErrorRegionTooLarge => '이 여행지 전체를 오프라인으로 저장할 수 없어요.';

  @override
  String get offlineMapErrorTileLimit => '이 다운로드는 오프라인 타일 안전 한도를 초과합니다.';

  @override
  String get offlineMapErrorStorage => '이 다운로드에 사용할 저장 공간이 부족합니다.';

  @override
  String get offlineMapErrorWifi => 'Wi-Fi에 연결하거나 모바일 데이터를 허용하세요.';

  @override
  String get offlineMapErrorNetwork => '이 지도를 다운로드하려면 네트워크 연결이 필요합니다.';

  @override
  String get offlineMapErrorProviderDisabled =>
      '지도 다운로드를 일시적으로 사용할 수 없어요. 나중에 다시 시도하세요.';

  @override
  String get offlineMapErrorProviderUnavailable =>
      '지도 다운로드 서비스를 사용할 수 없어요. 나중에 다시 시도하세요.';

  @override
  String get offlineMapErrorRepair => '사용하기 전에 이 지도를 복구하세요.';

  @override
  String get offlineMapErrorPartial =>
      '한 지도 테마만 준비되었습니다. 다른 테마를 완료하려면 다운로드를 복구하세요.';

  @override
  String get offlineMapErrorDelete => '다운로드한 지도를 삭제하지 못했어요. 다시 시도하세요.';

  @override
  String get offlineMapErrorDownload => '지도를 다운로드하지 못했어요. 다시 시도하세요.';

  @override
  String get offlineMapSettingsTitle => '오프라인 지도';

  @override
  String get offlineMapSettingsEmpty => '아직 다운로드한 여행지가 없어요.';

  @override
  String get offlineMapPause => '일시 중지';

  @override
  String get offlineMapResume => '재개';

  @override
  String get offlineMapRepair => '복구';

  @override
  String get offlineMapStateDownloaded => '다운로드됨';

  @override
  String get offlineMapStateDownloading => '다운로드 중';

  @override
  String get offlineMapStatePaused => '일시 중지됨';

  @override
  String get offlineMapStateNeedsRepair => '복구 필요';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return '라이트: $light · 다크: $dark';
  }

  @override
  String get offlineMapThemeReady => '준비됨';

  @override
  String get offlineMapThemeMissing => '복구 필요';

  @override
  String offlineMapLastValidated(String date) {
    return '마지막 확인: $date';
  }

  @override
  String get offlineMapOutsideCoverage => '다운로드한 지도 영역 밖에 있습니다.';

  @override
  String get offlineMapReturnToCoverage => '다운로드한 영역으로 돌아가기';

  @override
  String get offlineMapChooseDestinationAction => '다운로드할 여행지 선택';

  @override
  String get offlineMapChooseDestinationTitle => '여행지 선택';

  @override
  String get offlineMapChooseDestinationSubtitle => '국가를 선택하거나 여행지를 검색하세요.';

  @override
  String get offlineMapSearchDestinationHint => '여행지 또는 국가 검색';

  @override
  String get offlineMapNoDestinationsFound => '여행지를 찾지 못했어요.';

  @override
  String get onThisDayRemindersTitle => '오늘의 추억 알림';

  @override
  String get onThisDayRemindersOff => '리마인더가 꺼져 있어요.';

  @override
  String get onThisDayRemindersActive => '이 기기에 리마인더가 예약되어 있어요.';

  @override
  String get notificationModeOff => '끔';

  @override
  String get notificationModeHighlights => '하이라이트';

  @override
  String get notificationModeEveryMatchingDay => '일치하는 매일';

  @override
  String get notificationShowDetails => '알림에 오늘의 추억 라벨 표시';

  @override
  String get notificationPrivacyDescription =>
      '추억, 장소, 메모, 사진 및 위치 정보는 잠금 화면에 표시되지 않습니다.';

  @override
  String get notificationReminderTime => '알림 시간';

  @override
  String get notificationPermissionDenied => '리마인더를 사용하려면 설정에서 알림을 켜세요.';

  @override
  String get notificationChannelName => 'Travel Archive 알림';

  @override
  String get notificationChannelDescription => '이 기기의 비공개 추억 알림';

  @override
  String get offlineMapThemeChoiceTitle => '다운로드할 지도 테마';

  @override
  String get offlineMapThemeChoiceLight => '라이트';

  @override
  String get offlineMapThemeChoiceDark => '다크';

  @override
  String get offlineMapThemeChoiceBoth => '라이트와 다크';

  @override
  String get offlineMapThemeNotSelected => '선택 안 함';

  @override
  String get offlineMapDownloadsTitle => '다운로드한 지도';

  @override
  String get offlineMapDownloadsSubtitle => '이 기기에 저장된 여행지 지도';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '여행지 $count곳 다운로드됨',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => '휴지통';

  @override
  String get trashEmptyBody => '삭제한 콘텐츠는 영구 삭제되기 전까지 30일 동안 여기에 보관됩니다.';

  @override
  String get trashRestore => '복원';

  @override
  String get trashDeletePermanently => '영구 삭제';

  @override
  String get trashEmpty => '휴지통 비우기';

  @override
  String get trashPermanentDeleteMessage => '이 작업은 되돌릴 수 없습니다.';

  @override
  String get trashRestored => '콘텐츠를 복원했습니다.';

  @override
  String get trashDeleted => '휴지통을 비웠습니다.';

  @override
  String get trashItemDeleted => '콘텐츠를 영구적으로 삭제했습니다.';

  @override
  String get trashDeleteBlocked => '콘텐츠를 안전하게 확인할 수 없어 아무것도 삭제하지 않았습니다.';

  @override
  String get trashDeleteRecovery => '콘텐츠를 아직 영구적으로 삭제할 수 없습니다.';

  @override
  String get trashEmptyPartial => '일부 콘텐츠를 영구적으로 삭제했습니다.';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 선택됨',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => '모두 선택 해제';

  @override
  String get trashSelectAll => '모두 선택';

  @override
  String get trashSelect => '선택';

  @override
  String get trashMoreOptions => '추가 옵션';

  @override
  String trashRestorePartial(int restored, int failed) {
    return '복원됨: $restored · 복원되지 않음: $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 항목을 복원했어요',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 항목을 완전히 삭제할까요?',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage => '이 항목은 기기에서 삭제되며 복구할 수 없습니다.';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '휴지통의 항목 $count개를 영구 삭제할까요?',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      '휴지통의 모든 항목이 이 기기에서 영구 삭제됩니다. 이 작업은 취소할 수 없습니다.';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count개 항목을 완전히 삭제했어요',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '$deleted개 삭제',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '휴지통에 $remaining개 남음',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '휴지통에 $count개 항목',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary => '항목은 30일 후 영구 삭제됩니다. 그전까지 복원할 수 있습니다.';

  @override
  String get trashEmptyTitle => '휴지통이 비어 있음';

  @override
  String get trashRecoveryRequired => '복구 필요';

  @override
  String get trashPendingPermanentDeletion => '영구 삭제 대기 중';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count일 남음',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => '추억';

  @override
  String get trashKindPhoto => '사진';

  @override
  String get trashKindTrip => '여행';

  @override
  String get trashKindPlace => '장소';

  @override
  String get trashKindTravelBook => '여행 기록집';

  @override
  String get trashKindTravelBookPage => '여행 기록집 페이지';

  @override
  String get trashKindUnknown => '알 수 없는 항목';

  @override
  String get trashUntitledMemory => '제목 없는 추억';

  @override
  String get trashUntitledPhoto => '제목 없는 사진';

  @override
  String get trashUntitledTrip => '제목 없는 여행';

  @override
  String get trashUntitledPlace => '제목 없는 장소';

  @override
  String get trashUntitledTravelBook => '제목 없는 여행 기록집';

  @override
  String get trashUntitledTravelBookPage => '제목 없는 여행 기록집 페이지';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return '$destination 지도를 삭제할까요?';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      '현재 다운로드가 중단되고 오프라인 지도 데이터가 이 기기에서 삭제됩니다.';

  @override
  String get offlineMapDeleteMessage =>
      '이 여행지의 오프라인 지도 데이터가 기기에서 삭제돼요. 나중에 다시 다운로드할 수 있어요.';

  @override
  String get offlineMapDeleteAction => '지도 삭제';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get offlineMapStoredOnDevice => '선택한 여행지 범위는 오프라인 사용을 위해 이 기기에만 저장돼요.';

  @override
  String get travelBookFieldStats => '여행 사실';

  @override
  String get travelBookFieldChapterTitle => '장소 제목';

  @override
  String get travelBookFieldChapterDate => '장소 날짜';

  @override
  String get travelBookFieldChapterStats => '장소 정보';

  @override
  String get travelBookFieldChapterSummary => '장소 이야기';

  @override
  String get travelBookFieldAttribution => '크레딧';

  @override
  String get travelBookFieldBrandName => '앱 이름';

  @override
  String get travelBookFieldBookType => '도서 라벨';

  @override
  String get travelBookStudioSource => '스토리';

  @override
  String get travelBookStudioPage => '페이지';

  @override
  String get travelBookStudioBook => '도서';

  @override
  String get travelBookStudioPreview => '미리보기';

  @override
  String get travelBookStudioStoryboard => '모든 페이지';

  @override
  String get travelBookStudioDuplicatePage => '페이지 복제';

  @override
  String get travelBookStudioDraftChanged =>
      '변경 사항이 저장되었습니다. · 미리보기에 업데이트가 필요합니다.';

  @override
  String get travelBookStudioPreviewReady => '변경 사항이 저장되었습니다. 미리보기가 준비되었습니다.';

  @override
  String get travelBookStudioEditPage => '페이지 편집';

  @override
  String get travelBookStudioPageActions => '페이지 작업';

  @override
  String get travelBookStudioNoMemories => '사용 가능한 원본 추억이 없습니다.';

  @override
  String get travelBookStudioIncluded => '포함됨';

  @override
  String get travelBookStudioExcluded => '제외됨';

  @override
  String get travelBookStudioBookStyle => '페이지 스타일';

  @override
  String get travelBookStudioBookStyleDescription =>
      '책 전체에 걸쳐 서체, 간격 및 사진 처리를 변경합니다.';

  @override
  String get travelBookStudioColorMoodDescription =>
      '페이지를 다시 정렬하지 않고 강조 및 표지 팔레트를 변경합니다.';

  @override
  String get travelBookStudioArrangeMemoryPages => '사진 선택 및 페이지 정렬';

  @override
  String get travelBookStudioPhotoSelectionHint => '사진을 탭하여 책에 포함하거나 제거하세요.';

  @override
  String get travelBookStudioPageDistribution => '페이지 구성';

  @override
  String get travelBookStudioPageDistributionHint =>
      '분할을 선택한 다음 사진을 탭하여 정확하게 이동하거나 재정렬하세요.';

  @override
  String get travelBookStudioApplyPagePlan => '적용 및 업데이트 페이지';

  @override
  String get travelBookStudioMovePhotoHere => '여기로 이동';

  @override
  String get travelBookStudioSelectedPhotoActions => '선택한 사진';

  @override
  String get travelBookStudioEarlier => '이전';

  @override
  String get travelBookStudioLater => '나중에';

  @override
  String get travelBookStudioPreviousPage => '이전 페이지';

  @override
  String get travelBookStudioNextPage => '다음 페이지';

  @override
  String get travelBookStudioMoveToNewPage => '새 페이지로 이동';

  @override
  String get travelBookStudioArrangePhotos => '사진 정리';

  @override
  String get travelBookStudioBookDetails => '도서 세부정보';

  @override
  String get travelBookStudioBookDetailsDescription =>
      '저자, 표지 색상, 스토리 텍스트 및 최종 페이지';

  @override
  String get travelBookStudioPageStructure => '책 구조';

  @override
  String get travelBookStudioDuplicateFailed => '페이지를 복제할 수 없습니다.';

  @override
  String get travelBookStudioExportCancelled => 'PDF 내보내기가 취소되었습니다.';

  @override
  String get travelBookEditorSaved => '저장됨';

  @override
  String get travelBookEditorUpdating => '도서 업데이트 중…';

  @override
  String get travelBookEditorUpdateFailed => '미리보기를 업데이트할 수 없습니다.';

  @override
  String get travelBookEditorLayout => '레이아웃';

  @override
  String get travelBookEditorContent => '내용';

  @override
  String get travelBookEditorAppearance => '외관';

  @override
  String get travelBookEditorPages => '페이지';

  @override
  String get travelBookEditorExport => '내보내기';

  @override
  String get travelBookEditorCompatibleLayouts => '이 페이지의 레이아웃';

  @override
  String get travelBookEditorNoAlternateLayouts => '이 사진에 가장 잘 맞는 레이아웃이에요.';

  @override
  String get travelBookEditorRecommended => '추천';

  @override
  String get travelBookEditorApplyLayout => '레이아웃 사용';

  @override
  String get travelBookEditorPageStyle => '페이지 스타일';

  @override
  String get travelBookEditorAccentColor => '액센트 컬러';

  @override
  String get travelBookEditorBackground => '배경';

  @override
  String get travelBookEditorCoverPhoto => '표지 사진';

  @override
  String get travelBookEditorBookOrganizerHint =>
      '추억 챕터는 함께, 다른 페이지는 개별적으로 이동하세요.';

  @override
  String get travelBookEditorMemoryChapters => '추억 챕터';

  @override
  String get travelBookEditorManualPages => '페이지 추가됨';

  @override
  String get travelBookEditorFixedPage => '고정도서 코너';

  @override
  String get travelBookEditorAddedPage => '도서 섹션 추가';

  @override
  String get travelBookEditorSelectPhoto => '사진 선택';

  @override
  String get travelBookEditorEditEnding => '엔딩 수정';

  @override
  String get travelBookEditorRemoveEnding => '종료 페이지 제거';

  @override
  String get travelBookEditorAddEnding => '엔딩페이지 추가';

  @override
  String get travelBookEditorEndingPageDescription => '언제든 수정할 수 있는 마무리 글이에요.';

  @override
  String get travelBookEditorMapPagesTitle => '여행 지도';

  @override
  String get travelBookEditorMapPagesSubtitle => '위치 정보가 있으면 개요 지도를 추가하세요.';

  @override
  String get travelBookEditorPhotoHero => '대표 사진으로 사용';

  @override
  String get travelBookEditorPhotoExclude => '책에서 삭제';

  @override
  String get travelBookEditorKeepOneMemory => '여행 기록집는 최소한 하나의 추억을 담고 있어야 합니다.';

  @override
  String get travelBookEditorMemoryRemoved => '책에서 추억을 제외했습니다.';

  @override
  String get travelBookEditorRemoveMemoryTitle => '이 추억을 제외할까요?';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      '관련 페이지는 책에서 빠지지만 추억과 사진은 보관함에 남아요.';

  @override
  String get travelBookEditorPageTools => '페이지 도구';

  @override
  String get travelBookEditTitle => '제목';

  @override
  String get travelBookEditDate => '날짜';

  @override
  String get travelBookEditLocation => '위치';

  @override
  String get travelBookEditStory => '스토리';

  @override
  String get travelBookEditCover => '표지 편집';

  @override
  String get travelBookCoverSubtitle => '자막';

  @override
  String get travelBookCoverYear => '연도';

  @override
  String get travelBookAddTextPageTitle => '텍스트 페이지';

  @override
  String get travelBookAddTextPageSubtitle => '추억 챕터 사이에 자유 형식의 텍스트를 추가하세요.';

  @override
  String get travelBookAddTextPageDialogTitle => '새 텍스트 페이지';

  @override
  String get travelBookAddTextPageDialogHint => '텍스트 쓰기';

  @override
  String get travelBookAddCoverPageSubtitle => '책 표지를 복원하세요.';

  @override
  String get travelBookAddSummaryPageSubtitle => '여행 통계 페이지를 복원하세요.';

  @override
  String get travelBookEditorBookUpdated => '도서 업데이트됨';

  @override
  String get travelBookPreviewZoomIn => '확대';

  @override
  String get travelBookPreviewZoomOut => '축소';

  @override
  String get travelBookMoveEarlier => '왼쪽으로 이동';

  @override
  String get travelBookMoveLater => '오른쪽으로 이동';

  @override
  String get travelBookMoveToPreviousPage => '이전 페이지';

  @override
  String get travelBookMoveToNextPage => '다음 페이지';

  @override
  String get travelBookMoveToNewPage => '새 페이지';

  @override
  String get travelBookLibraryContinue => '계속';

  @override
  String get travelBookLibraryDuplicate => '책 복제';

  @override
  String get travelBookLibraryLastEdited => '마지막 편집';

  @override
  String get travelBookExportPreflightReady => 'PDF로 내보낼 준비가 되었습니다.';

  @override
  String get travelBookExportPreflightStale => '내보내기 전에 미리보기가 업데이트됩니다.';

  @override
  String get travelBookStudioCoverColorSand => '샌드';

  @override
  String get travelBookStudioCoverColorWarmWhite => '웜 화이트';

  @override
  String get travelBookStudioCoverColorMist => '미스트';

  @override
  String get travelBookStudioCoverColorSage => '세이지';

  @override
  String get travelBookStudioCoverColorStone => '스톤';

  @override
  String get travelBookStudioCoverColorMidnight => '미드나이트';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return '$title 사본';
  }

  @override
  String get poiCategoryHistoricSite => '역사 유적';

  @override
  String get poiCategoryArchaeologicalSite => '고고학 유적';

  @override
  String get poiCategoryMonument => '기념물 및 추모지';

  @override
  String get poiCategoryCastle => '성과 궁전';

  @override
  String get poiCategoryHeritageSite => '문화유산';

  @override
  String get poiCategoryMuseum => '박물관';

  @override
  String get poiCategoryArtsCulture => '예술 및 문화';

  @override
  String get poiCategoryTheatre => '극장 및 공연 예술';

  @override
  String get poiCategoryReligious => '종교 시설';

  @override
  String get poiCategoryNaturalSite => '자연';

  @override
  String get poiCategoryPark => '공원 및 정원';

  @override
  String get poiCategoryViewpoint => '전망대';

  @override
  String get poiCategoryPublicSquare => '광장 및 공공 공간';

  @override
  String get poiCategoryLandmark => '랜드마크';

  @override
  String get poiCategoryMarket => '시장';

  @override
  String get poiCategoryFood => '음식 및 음료';

  @override
  String get poiCategoryActivity => '활동 및 명소';

  @override
  String get poiCategoryOther => '기타';

  @override
  String get countryDestinationAndPlaceSearchHint => '여행지 또는 장소 검색';

  @override
  String get poiVisitStatusTitle => '방문 상태';

  @override
  String get commonContinue => '계속';

  @override
  String get commonSearch => '검색';

  @override
  String get commonNoResults => '결과 없음';

  @override
  String get commonClear => '지우기';

  @override
  String get commonSelectAll => '모두 선택';

  @override
  String get memoriesFutureNoteBody =>
      '추억, 사진, 여행, 여행 기록집과 통계를 하나의 비공개 아카이브에 보관합니다.';

  @override
  String get travelBookSourcePickerTitle => '여행 기록집 만들기';

  @override
  String get travelBookSourcePickerHeadline => '어떤 이야기를 책으로 만들까요?';

  @override
  String get travelBookSourcePickerSubtitle =>
      '여행, 기간, 국가, 여행지 또는 직접 선택한 추억을 사용하세요.';

  @override
  String get travelBookSourceTripTitle => '여행에서';

  @override
  String get travelBookSourceTripSubtitle => '한 여행에 이미 묶인 추억을 사용합니다.';

  @override
  String get travelBookSourceDateRangeTitle => '날짜 범위에서';

  @override
  String get travelBookSourceDateRangeSubtitle => '두 날짜 사이에 기록한 모든 추억을 모읍니다.';

  @override
  String get travelBookSourceDestinationTitle => '국가 또는 여행지에서';

  @override
  String get travelBookSourceDestinationSubtitle =>
      '같은 국가 또는 여행지에 연결된 추억으로 여행책을 만들어요.';

  @override
  String get travelBookSourceMemoriesTitle => '선택한 추억에서';

  @override
  String get travelBookSourceMemoriesSubtitle =>
      '서로 다른 여행, 날짜와 장소의 추억을 직접 고릅니다.';

  @override
  String get travelBookSourceChooseTrip => '여행 선택';

  @override
  String get travelBookSourceChooseDestination => '국가 또는 여행지 선택';

  @override
  String get travelBookSourceChooseMemories => '추억 선택';

  @override
  String get travelBookSourceNoTripsTitle => '아직 여행이 없습니다';

  @override
  String get travelBookSourceNoTripsMessage =>
      '여행을 먼저 만들거나 날짜 범위, 장소 또는 선택한 추억을 사용하세요.';

  @override
  String get travelBookSourceNoMemoriesTitle => '사용 가능한 추억이 없습니다';

  @override
  String get travelBookSourceNoMemoriesMessage =>
      '여행 기록집을 만들기 전에 추억을 하나 이상 추가하세요.';

  @override
  String get travelBookSourceNoDestinationsTitle => '아직 여행지가 없어요';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      '추억을 국가 또는 여행지에 연결하면 장소별 여행책을 만들 수 있어요.';

  @override
  String get travelBookEditorPrimaryToolsTitle => '책 편집';

  @override
  String get travelBookEditorPrimaryToolsSubtitle => '자주 쓰는 작업부터 시작하세요.';

  @override
  String get travelBookEditorEditContent => '내용 편집';

  @override
  String get travelBookEditorThemeTool => '테마 선택';

  @override
  String get shareMapCustomize => '맞춤 설정';

  @override
  String get shareMapPresetSection => '프리셋';

  @override
  String get shareMapPresetBalanced => '균형';

  @override
  String get shareMapPresetClean => '깔끔함';

  @override
  String get shareMapPresetStory => '스토리';

  @override
  String get backupCloudTitle => '클라우드 또는 파일에 저장';

  @override
  String get backupCloudBody =>
      'Travel Archive이 암호화된 .mmbak 파일을 만듭니다. 시스템 선택기에서 Drive, iCloud, OneDrive, 기기 폴더 등을 직접 선택합니다.';

  @override
  String get backupCloudCreateEncrypted => '암호화 백업 만들기';

  @override
  String get backupCreateNewEncrypted => '새 암호화 백업 만들기';

  @override
  String get backupCloudSaveAction => '클라우드 또는 파일에 저장';

  @override
  String get backupPlainZipTitle => '암호화되지 않은 ZIP 만들기';

  @override
  String get backupPlainZipSubtitle =>
      '이전 가져오기 형식과의 호환성이 필요할 때만 사용하세요. 파일을 가진 사람은 내용을 읽을 수 있습니다.';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '이날의 추억 $count개',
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
      other: '선택한 추억 $count개',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '추억 $memories개',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '사진 $photos장',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String travelBookSourceMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '추억 $count개',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '$count개 선택됨';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '추억 사진 $photoCount장',
    );
    return '$poiName, $_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => '추억 열기';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return '$entityName 가이드';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return '$entityName의 여행지';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return '$entityName의 장소';
  }

  @override
  String get commonMoveToTrash => '휴지통으로 이동';

  @override
  String get countryDestinationsLoadingSubtitle => '여행지를 불러오는 중이에요.';

  @override
  String get drilldownEmptyMemorySubtitle => '추억을 추가하면 여기에 표시돼요.';

  @override
  String get drilldownEmptyVisitedSubtitle => '여행지를 방문한 곳으로 표시하면 여기에 나타나요.';

  @override
  String get drilldownEmptyPlannedSubtitle => '여행지를 계획에 추가하면 여기에 나타나요.';

  @override
  String get drilldownEmptyWishlistSubtitle => '여행지를 위시리스트에 저장하면 여기에 나타나요.';

  @override
  String get memoryDetailUnavailableSubtitle => '삭제되었거나 더 이상 사용할 수 없을 수 있어요.';

  @override
  String get galleryLoadingSubtitle => '사진을 준비하는 중이에요.';

  @override
  String get homeSuggestionImportCta => '사진 선택';

  @override
  String get homeSuggestionDraftCta => '계속하기';

  @override
  String get homeSuggestionLastPlaceCta => '장소 열기';

  @override
  String get homeSuggestionTravelBookCta => '기록집 열기';

  @override
  String get searchMemoriesLabel => '추억';

  @override
  String poiStatusWishlistAdded(String name) {
    return '$name을(를) 위시리스트에 추가했습니다.';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return '$name을(를) 위시리스트에서 삭제했습니다.';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return '$name을(를) 계획에 추가했습니다.';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return '$name을(를) 계획에서 삭제했습니다.';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 개의 추억',
    );
    return '$_temp0';
  }

  @override
  String archivePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 장의 사진',
    );
    return '$_temp0';
  }

  @override
  String archiveTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 개의 여행',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 권의 책',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => '검색 반경';

  @override
  String get welcomeExplore => '먼저 둘러보기';

  @override
  String get welcomeRestore => '백업 복원';

  @override
  String get firstMemoryTitle => '첫 번째 추억';

  @override
  String get firstMemorySubtitle => '하나의 순간. 그 순간을 기억할 장소.';

  @override
  String get firstMemoryWhere => '어디에서 있었던 일인가요?';

  @override
  String get firstMemorySaved => '첫 번째 추억을 저장했어요';

  @override
  String get tourDiscover => '발견하기';

  @override
  String get tourCollect => '간직하기';

  @override
  String get tourRelive => '돌아보기';

  @override
  String get tourDiscoverTitle => '알아갈수록\n멋진 세상.';

  @override
  String get tourDiscoverBody =>
      '아틀라스에서 나라, 도시, 장소를 둘러보세요. 가까운 곳부터 지구 반대편까지 새로운 목적지를 찾아보세요.';

  @override
  String get tourCollectTitle => '나의 장소.\n나의 이야기.';

  @override
  String get tourCollectBody =>
      '다녀온 곳과 가고 싶은 곳을 표시하세요. 사진과 메모를 나만의 지도와 보관함에 모아두세요.';

  @override
  String get tourReliveTitle => '여행의 순간을\n한 권의 책으로.';

  @override
  String get tourReliveBody =>
      '추억을 여행 책으로 엮어보세요. 페이지를 꾸미고 PDF로 내보내 간직하거나 공유하세요.';

  @override
  String get tourNext => '계속';

  @override
  String get tourStart => '둘러보기 시작';

  @override
  String get tourSample => '미리보기 예시';

  @override
  String get tourSampleTitle => '카파도키아의 아침';

  @override
  String get tourSampleNote => '해가 뜨자 열기구가 떠올랐다. 한동안 그저 바라보았다.';

  @override
  String get tourBookLabel => '여행 책';

  @override
  String get tourReplay => 'Travel Archive 알아보기';

  @override
  String get aboutPoweredByFlutter => 'Flutter로 개발';

  @override
  String get importPhotoAccessSettings => '사진 접근 설정';

  @override
  String get importPhotoAccessDenied =>
      '사진 접근이 꺼져 있습니다. 설정에서 변경하거나 앱으로 돌아가 사진 없이 추억을 만들 수 있습니다.';

  @override
  String get importPhotoAccessRestricted =>
      '이 기기에서는 사진 접근이 제한되어 있습니다. 앱으로 돌아가 사진 없이 추억을 만들 수 있습니다.';

  @override
  String get importPhotoAccessUnavailable =>
      '사진 접근 상태를 확인할 수 없습니다. 다시 시도해 주세요.';
}

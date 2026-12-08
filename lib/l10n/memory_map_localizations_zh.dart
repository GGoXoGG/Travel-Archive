// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class MemoryMapLocalizationsZh extends MemoryMapLocalizations {
  MemoryMapLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get backupFileNameLabel => '我的备份';

  @override
  String get travelBookPageBackgroundTitle => '背景颜色';

  @override
  String get travelBookPageBackgroundHelp => '设置书中所有页面的背景颜色。';

  @override
  String get travelBookTextColorTitle => '文字颜色';

  @override
  String get travelBookTextColorHelp => '保存低对比度的颜色组合前会显示警告。';

  @override
  String get travelBookCustomColorLabel => '自定义颜色';

  @override
  String get travelBookTextContrastBlocked => '此文字与背景的组合难以阅读。请选择对比度更高的组合。';

  @override
  String get travelBookTextContrastUseAnyway => '仍然选择';

  @override
  String get travelBookTextContrastWarningTitle => '文字对比度低';

  @override
  String get travelBookTextContrastWarningBody =>
      '此颜色在预览、PDF 和打印中可能难以阅读。如果继续，将使用您选择的原始颜色。';

  @override
  String get travelBookEditorShowStepTextTitle => '仅显示照片';

  @override
  String get travelBookEditorShowStepTextSubtitle => '在回忆页面中仅显示照片。';

  @override
  String get travelBookEditorShowWeatherTitle => '显示天气';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '个国家',
    );
    return '$_temp0';
  }

  @override
  String atlasCountDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '个目的地',
    );
    return '$_temp0';
  }

  @override
  String atlasCountPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '个地点',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing => '请允许访问照片位置信息，以自动推荐地点。';

  @override
  String get aboutTitle => '关于 Travel Archive';

  @override
  String get aboutEyebrow => '私密、本地、属于你';

  @override
  String get aboutHeroTitle => '走过的地方，你的故事。';

  @override
  String get aboutHeroBody =>
      'Travel Archive 将你探索的地方与照片和回忆汇集在一起。创建自己的地图，重温旅程，把回忆制作成专属旅行书。';

  @override
  String get aboutPromiseBody => '获取新地图和在线地点信息需要连接互联网。';

  @override
  String get aboutTrustSectionTitle => '回忆由你掌控';

  @override
  String get aboutNoAccountTitle => '无需账户';

  @override
  String get aboutNoAccountBody => '无需创建账户或提供电子邮箱即可使用。';

  @override
  String get aboutNoTrackingTitle => '无广告';

  @override
  String get aboutNoTrackingBody => '我们不展示广告，也不为广告目的建立行为画像。';

  @override
  String get aboutOfflineFirstTitle => '离线也能陪伴你';

  @override
  String get aboutOfflineFirstBody => '无需联网即可查看已保存的回忆、旅程和书籍。下载的地图也可离线使用。';

  @override
  String get aboutDataStorageTitle => '回忆保存在设备上';

  @override
  String get aboutDataStorageBody => '回忆和添加的照片保存在你的设备上。我们不会将你的档案保存在我们的服务器上。';

  @override
  String get aboutBackupTitle => '备份由你决定';

  @override
  String get aboutBackupBody => '加密备份在你的设备上生成，保存到哪里完全由你决定。';

  @override
  String get aboutRecoveryNoteTitle => '请保留备份';

  @override
  String get aboutRecoveryNoteBody => '由于没有账号，我们无法从服务器恢复你的档案。更换设备或删除应用前，请先备份。';

  @override
  String get aboutInformationSectionTitle => '信息与支持';

  @override
  String get aboutWebsite => '网站';

  @override
  String get aboutPrivacyRequests => '隐私请求';

  @override
  String get aboutPrivacyPolicy => '隐私政策';

  @override
  String get aboutTerms => '使用条款';

  @override
  String get aboutOpenSourceLicenses => '许可证';

  @override
  String get aboutSupport => '应用支持';

  @override
  String get aboutLegalNotConfigured => '将在公开版本发布时提供';

  @override
  String get aboutLegalUnavailableBadge => '尚未发布';

  @override
  String get aboutSupportUnavailableTitle => '支持信息已复制';

  @override
  String get aboutSupportUnavailableMessage => '请将应用版本粘贴到支持请求中。';

  @override
  String aboutVersionBuild(String version, String build) {
    return '版本 $version · 构建 $build';
  }

  @override
  String get addMemoryAddTagHint => '添加标签...';

  @override
  String get addMemoryCamera => '相机';

  @override
  String get addMemoryChangeDate => '更改';

  @override
  String get addMemoryDetailsSection => '详情';

  @override
  String get addMemoryContentRequired => '添加备注或照片即可保存这段回忆。';

  @override
  String addMemoryError(Object error) {
    return '出错了：$error';
  }

  @override
  String get addMemoryGallery => '相册';

  @override
  String get addMemoryNoteHint => '写下你的回忆、感受或备注...';

  @override
  String get addMemoryPhotoHelper => '添加一张或多张照片，让这条记录更完整。';

  @override
  String get addMemoryPhotoWillBeRemoved => '保存后，此照片将被移除。';

  @override
  String get addMemoryPhotos => '照片';

  @override
  String get addMemoryRating => '评分';

  @override
  String get memoryDetailNotesSection => '备注';

  @override
  String get memoryDetailRating => '评分';

  @override
  String get addMemorySave => '保存';

  @override
  String get addMemorySaved => '回忆已保存';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已跳过 $count 张重复照片。',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => '保留这份回忆草稿吗？';

  @override
  String get addMemoryUnsavedBody => '你有尚未保存的更改。';

  @override
  String get addMemoryKeepDraft => '保留草稿';

  @override
  String get addMemoryDiscardChanges => '放弃更改';

  @override
  String get addMemorySelectedLocation => '已选地点';

  @override
  String get addMemoryStorySection => '故事';

  @override
  String get addMemorySubtitle => '补充细节，把这段回忆留在地图上。';

  @override
  String get addMemorySuggestedTags => '推荐标签';

  @override
  String get addMemoryTagsSection => '标签';

  @override
  String get addMemoryTitle => '保存回忆';

  @override
  String get addMemoryTitleHint => '标题';

  @override
  String get addPoiAdded => '地点已添加';

  @override
  String get addPoiCategory => '分类';

  @override
  String get addPoiCategorySelect => '选择类别';

  @override
  String get addPoiCoordinatesHint => '请输入有效的纬度和经度。';

  @override
  String get addPoiCoordinatesOutsideDestinationArea => '坐标必须位于所选目的地范围内。';

  @override
  String get addPoiCoordinatesSuggestion => '建议：你可以直接从 Google 地图复制坐标。';

  @override
  String get addPoiCoordinatesTitle => '坐标';

  @override
  String get addPoiLatitude => '纬度';

  @override
  String get addPoiLongitude => '经度';

  @override
  String get addPoiNameHint => '例如：我最喜欢的咖啡馆';

  @override
  String get addPoiNameLabel => '地点名称 *';

  @override
  String get addPoiNameRequired => '请先输入地点名称。';

  @override
  String get addPoiTitle => '添加新地点';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => '备份内容';

  @override
  String get backupContentsSummary => '包含你的所有回忆、照片、旅程和旅行纪念册。';

  @override
  String get backupCreate => '创建备份';

  @override
  String get backupCreateNew => '创建新的备份';

  @override
  String get backupCreated => '备份已创建';

  @override
  String get backupDatabase => '数据库';

  @override
  String get backupDatabaseValue => '所有回忆与地点';

  @override
  String get backupEstimatedSize => '预计大小';

  @override
  String get backupFailed => '备份失败';

  @override
  String get backupSave => '保存到文件';

  @override
  String get backupSaved => '备份已保存';

  @override
  String get backupSaveFailed => '无法保存备份。';

  @override
  String backupFiles(int count) {
    return '$count 张照片';
  }

  @override
  String get backupInfo => '为你的回忆、照片和旅行地图创建本地备份。你可以保存到设备上，或分享至安全的位置。';

  @override
  String get backupHeroTitle => '随身带着你的回忆';

  @override
  String get backupHeroBody => '备份会在此设备上准备好。在你选择分享前，任何内容都不会发送到别处。';

  @override
  String get backupLocalOnly => '备份会一直保留在此设备上，直到你选择分享。';

  @override
  String get backupSecurityTitle => '使用密码保护';

  @override
  String get backupSecuritySubtitle => '使用只有你知道的密码加密此备份。';

  @override
  String get backupRestoreSectionTitle => '迁移你的回忆';

  @override
  String get backupRestoreSectionSubtitle =>
      '从另一台设备中选择 .zip 或受密码保护的 .mmbak 文件。';

  @override
  String get backupCancelledTitle => '备份已取消';

  @override
  String get backupCancelledBody => '尚未创建备份。准备好后可以随时再试。';

  @override
  String get backupEstimateUnavailable => '目前无法估算备份大小。';

  @override
  String backupInvalid(Object error) {
    return '备份无效：$error';
  }

  @override
  String get backupNotesBody =>
      '• 备份包含回忆、照片和旅行数据\n• 如果你想保留第二份副本，可以把 ZIP 存到云端\n• 导入或恢复会替换现有数据\n• 在你主动分享之前，备份始终保留在本地';

  @override
  String get backupNotesTitle => '说明';

  @override
  String get backupPhotos => '照片';

  @override
  String get backupRestoreButton => '恢复备份';

  @override
  String get backupEncryptedSummary => '只有知道密码的人才能读取此备份。忘记密码后将无法打开。';

  @override
  String get backupRestoreComplete => '恢复完成';

  @override
  String get backupRestoreConfirmTitle => '要恢复这个备份吗？';

  @override
  String get backupRestoreDone => '备份已成功合并，现有数据已保留。';

  @override
  String backupRestoreExported(Object date) {
    return '导出时间：$date';
  }

  @override
  String get backupRestoreFailed => '恢复失败';

  @override
  String backupRestorePhotos(int count) {
    return '照片：$count';
  }

  @override
  String backupRestoreSize(Object size) {
    return '大小：$size';
  }

  @override
  String get backupRestoreStarting => '正在开始恢复...';

  @override
  String backupRestoreSummary(int count) {
    return '已导入 $count 张新照片。现有数据已保留，重复内容已跳过。';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return '已添加 $memories 条回忆、$places 个地点和 $photos 张照片，并安全合并了 $duplicates 个重复项。';
  }

  @override
  String get backupRestoreWarning => '现有数据会保留。新的回忆、地点、访问记录和媒体将合并，重复内容只保留一份。';

  @override
  String get backupRestoring => '正在恢复...';

  @override
  String get backupShare => '分享';

  @override
  String backupShareText(Object size) {
    return '我的 Travel Archive 备份 - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    return '大小：$size · $count 张照片';
  }

  @override
  String get backupStarting => '正在开始备份...';

  @override
  String get backupSubject => 'Travel Archive 备份';

  @override
  String get backupTitle => '备份';

  @override
  String get backupUnknown => '未知';

  @override
  String get createMemoryFromPhotos => '从照片创建';

  @override
  String get createMemoryFromPhotosSubtitle => '选择照片并检查拍摄地点。';

  @override
  String get createMemoryManual => '添加回忆';

  @override
  String get createMemoryManualSubtitle => '选择地点，然后添加回忆详情。';

  @override
  String get createMemorySheetSubtitle => '从照片开始，或添加一个地点回忆。';

  @override
  String get createMemorySheetTitle => '创建回忆';

  @override
  String get commonCancel => '取消';

  @override
  String get commonDelete => '删除';

  @override
  String get connectivityOfflineBanner => '当前处于离线状态，正在显示已保存的数据。查看新地点需要联网。';

  @override
  String get commonEnable => '开启';

  @override
  String get commonError => '错误';

  @override
  String get commonLoading => '加载中...';

  @override
  String get commonOpen => '打开';

  @override
  String get photoAttributionDetails => '照片信息';

  @override
  String get photoAttributionInlineAction => '图片信息';

  @override
  String get photoAttributionSource => '来源';

  @override
  String get photoAttributionFile => '文件';

  @override
  String get photoAttributionCreator => '作者';

  @override
  String get photoAttributionCredit => '鸣谢';

  @override
  String get photoAttributionLicense => '许可协议';

  @override
  String photoAttributionOpenSource(String source) {
    return '在$source中查看';
  }

  @override
  String get photoAttributionOpenLicense => '查看许可协议';

  @override
  String get commonRetry => '重试';

  @override
  String get commonSettings => '设置';

  @override
  String get commonSomethingWentWrong => '出了点问题';

  @override
  String get commonTryAgainLater => '请稍后再试。';

  @override
  String get commonViewAll => '查看全部';

  @override
  String get countryLoadingDestinationsSubtitle => '正在加载这个国家/地区的目的地。';

  @override
  String get countryLoadingPlacesTitle => '正在加载地点...';

  @override
  String get countryMapCountryNotFound => '找不到这个国家';

  @override
  String get countryMapLoadFailedTapRetry => '无法加载地点。点按重试。';

  @override
  String get countryMapMarkedVisited => '已标记为去过';

  @override
  String countryMapDestinationsLoaded(int count) {
    return '已加载 $count 个目的地';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return '正在显示 $total 个目的地中的 $visible 个';
  }

  @override
  String get countryMapUnmarked => '已取消去过标记';

  @override
  String get countryNoDestinationsLoadedSubtitle => '请重试以加载这个国家/地区的目的地。';

  @override
  String get countryNoDestinationsLoadedTitle => '暂无可用目的地';

  @override
  String get countryNotVisitedState => '还没去过';

  @override
  String get countryRefreshingPlaces => '正在刷新地点...';

  @override
  String get countryUnknown => '国家信息不可用';

  @override
  String get countryVisitedState => '已去过';

  @override
  String get drilldownEmptySubtitle => '当你记录更多回忆后，这里会慢慢丰富起来。';

  @override
  String get drilldownEmptyTitle => '还没有结果';

  @override
  String get drilldownMemoryDestinationsTitle => '有回忆的目的地';

  @override
  String get drilldownMemoryCountriesTitle => '有回忆的国家';

  @override
  String get drilldownMemoryDetailsTitle => '回忆';

  @override
  String get drilldownPhotosTitle => '照片';

  @override
  String get drilldownPlannedCountriesTitle => '计划中的国家';

  @override
  String get drilldownPlannedPlacesTitle => '计划中的地点';

  @override
  String get drilldownStoryFallback => '这条回忆暂时还没有保存备注。';

  @override
  String get drilldownVisitedDestinationsTitle => '去过的目的地';

  @override
  String get drilldownVisitedCountriesTitle => '已去过的国家';

  @override
  String get drilldownVisitedPlacesTitle => '已去过的地点';

  @override
  String get drilldownWishlistCountriesTitle => '愿望清单国家';

  @override
  String get drilldownWishlistPlacesTitle => '愿望清单地点';

  @override
  String get globe3dOpen => '打开';

  @override
  String get globe3dSelectedCountryHint => '打开以探索目的地';

  @override
  String get globeMarkCountryVisited => '标记国家为去过';

  @override
  String get globeMarkVisited => '标记为去过';

  @override
  String get globeSearchCountryHint => '搜索国家';

  @override
  String get homeAddMemory => '保存回忆';

  @override
  String get homeBackupTooltip => '备份';

  @override
  String get homeContinueDiscoverLabel => '继续探索';

  @override
  String get homeContinueDiscoverSubtitle => '看看附近有什么，把下一处也留在地图上。';

  @override
  String get homeContinueDiscoverTitle => '你身边的地点';

  @override
  String get homeContinueDraftLabel => '草稿';

  @override
  String get homeContinueDraftSubtitle => '你还有一条未完成的回忆在等你。';

  @override
  String get homeContinueDraftTitle => '完成你的草稿';

  @override
  String get homeContinueLastCountryLabel => '上次国家';

  @override
  String get homeContinueLastCountrySubtitle => '回到你刚刚浏览过的国家。';

  @override
  String get homeContinueLastCountryTitle => '继续探索';

  @override
  String get homeContinueLastVisitedLabel => '上次地点';

  @override
  String get homeContinueLastVisitedSubtitle => '打开上次查看的地点。';

  @override
  String get homeContinueLastVisitedTitle => '继续探索';

  @override
  String get homeEmptySubtitle => '添加你的第一条回忆，或先去看看附近有什么。';

  @override
  String get homeEmptyTitle => '开始你的旅行地图';

  @override
  String get homeDraftCompactSubtitle => '继续编辑尚未完成的回忆。';

  @override
  String get homeDraftCompactTitle => '继续草稿';

  @override
  String get homeEditorialGreeting => '你好';

  @override
  String get homeEditorialSubtitle => '集中查看回忆、地点和旅程。';

  @override
  String get homeExploreNearby => '探索附近';

  @override
  String get homeGreetingAfternoon => '下午好';

  @override
  String get homeGreetingEvening => '晚上好';

  @override
  String get homeGreetingMorning => '早上好';

  @override
  String get homeImportTooltip => '导入';

  @override
  String get homeHeroEmptyCta => '从照片创建';

  @override
  String get homeHeroEmptySubtitle => '选择照片或添加地点即可开始。';

  @override
  String get homeHeroEmptyTitle => '还没有回忆';

  @override
  String get homeHeroLatestBadge => '最新回忆';

  @override
  String get homeHeroViewMemory => '查看回忆';

  @override
  String get homeInsightActiveDays30 => '活跃天数\n（30天）';

  @override
  String get homeInsightDestinationsExplored => '去过的\n目的地';

  @override
  String get homeInsightCountriesVisited => '去过的\n国家';

  @override
  String get homeInsightMostActiveMonth => '最活跃的\n月份';

  @override
  String get homeInsightMostVisited => '最常去的\n地点';

  @override
  String get homeInsightSectionTitle => '你的旅行地图';

  @override
  String get homeInsightTopContinent => '最常去的\n大洲';

  @override
  String get continentEurope => '欧洲';

  @override
  String get continentAsia => '亚洲';

  @override
  String get continentAfrica => '非洲';

  @override
  String get continentNorthAmerica => '北美洲';

  @override
  String get continentSouthAmerica => '南美洲';

  @override
  String get continentOceania => '大洋洲';

  @override
  String get homeInsightTotalMemories => '回忆\n总数';

  @override
  String get homeInsightTripsPlanned => '计划中的\n旅程';

  @override
  String get homeNearbyCardTitle => '附近值得探索的地方';

  @override
  String homeNearbyCountSubtitle(int count) {
    return '附近有 $count 个地点';
  }

  @override
  String get homeNearbyCtaEnable => '开启';

  @override
  String get homeNearbyCtaExplore => '打开';

  @override
  String get homeNearbyCtaSettings => '设置';

  @override
  String get homeNearbyDeniedForever => '请在设置中允许访问位置，以查看附近地点。';

  @override
  String get homeNearbyDiscoverSubtitle => '看看你周围有什么';

  @override
  String get homeNearbyEnableSubtitle => '开启定位后即可查看附近地点';

  @override
  String get homeQuickActionAddMemory => '保存回忆';

  @override
  String get homeQuickActionImport => '导入';

  @override
  String get homeQuickActionNearby => '附近';

  @override
  String get homeRecentMemoriesTitle => '最近的回忆';

  @override
  String get homeRecentEmptySubtitle => '添加第一段回忆后，它会显示在这里。';

  @override
  String get homeRecentEmptyTitle => '还没有回忆';

  @override
  String get homeSearchTooltip => '搜索';

  @override
  String get homeSettingsTooltip => '设置';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '本月 +$count';
  }

  @override
  String get homeStatMemoriesTitle => '回忆';

  @override
  String get homeStatMemoriesTotal => '总回忆';

  @override
  String homeStatDestinationsSubtitle(int count) {
    return '$count 个目的地';
  }

  @override
  String get homeStatPlacesTitle => '去过的地方';

  @override
  String get homeStatPlacesUnit => '国家';

  @override
  String get homeStatsInsightsAction => '见解';

  @override
  String get homeInsightCardThisMonthTitle => '本月';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '条回忆',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => '添加到您的存档中';

  @override
  String get homeInsightCardNoNewMemories => '本月尚未添加回忆';

  @override
  String get homeInsightCardTopDestinationTitle => '回忆最多的目的地';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条回忆',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => '世界探索进度';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '已探索 $percent%';
  }

  @override
  String get homeSuggestionDraftTitle => '回忆草稿';

  @override
  String get homeSuggestionDraftHeadline => '完成这段回忆';

  @override
  String get homeSuggestionDraftSubtitle => '从上次停下的位置继续。';

  @override
  String get homeSuggestionOnThisDayTitle => '往年今日';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years 年前';
  }

  @override
  String get homeSuggestionTravelBookTitle => '旅行纪念册';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    return '$count 记忆已准备好写入一本书';
  }

  @override
  String get homeSuggestionImportTitle => '从你的照片开始';

  @override
  String get homeSuggestionImportHeadline => '创建新的回忆';

  @override
  String get homeSuggestionImportSubtitle => '从照片库中选择照片并检查拍摄地点。';

  @override
  String get homeSuggestionFirstTitle => '第一段回忆';

  @override
  String get homeSuggestionFirstHeadline => '从照片开始';

  @override
  String get homeSuggestionFirstSubtitle => '选择照片并检查拍摄地点。';

  @override
  String get homeSuggestionCta => '打开';

  @override
  String get homeAtlasTitle => '你的足迹遍布世界各地';

  @override
  String get homeAtlasSubtitle => '探索您去过的地方并规划新路线。';

  @override
  String get homeAtlasCta => '查看地图';

  @override
  String get homeAtlasMetricCountries => '国家';

  @override
  String get homeAtlasMetricDestinations => '目的地';

  @override
  String get homeAtlasMetricPlaces => '地点';

  @override
  String get homeAtlasMetricExplored => '探索';

  @override
  String get homeTravelBookCalloutCta => '开放行程';

  @override
  String get homeTravelBookCalloutSubtitle => '将您的记忆收集到个人数字书中。';

  @override
  String get homeTravelBookCalloutTitle => '旅行纪念册';

  @override
  String get homeTravelBooksTitle => '旅行纪念册';

  @override
  String get homeTravelBookOpen => '打开书籍';

  @override
  String get homeTravelBooksAll => '所有书籍';

  @override
  String get homeTravelBookEmptyTitle => '还没有旅行纪念册';

  @override
  String get homeTravelBookEmptySubtitle => '将一次旅行变成一本可以随时重温的书。';

  @override
  String get homeTravelBookCreate => '创建书籍';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 页',
      zero: '暂无页面',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle => '所有旅程，汇集在一处。';

  @override
  String get travelBooksLibraryEmptyTitle => '尚无旅行纪念册';

  @override
  String get travelBooksLibraryEmptySubtitle => '从一次旅行创建书籍，它会出现在这里。';

  @override
  String get travelBooksSearchHint => '搜索旅行纪念册';

  @override
  String get travelBooksSearchEmptyTitle => '没有匹配的旅行纪念册';

  @override
  String get travelBooksSearchEmptySubtitle => '请尝试其他标题或清除搜索。';

  @override
  String get homeTravelProgressDestinations => '目的地';

  @override
  String get homeTravelProgressCountriesVisited => '去过的国家';

  @override
  String get homeTravelProgressMemories => '回忆';

  @override
  String get homeTravelProgressPlanned => '计划';

  @override
  String get homeTravelProgressTitle => '你的旅行轨迹';

  @override
  String homeWishlistDestinations(int count) {
    return '$count 个目的地';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    return '+$count 个目的地';
  }

  @override
  String get homeWishlistTitle => '想去清单';

  @override
  String importAlbumSuffix(Object albumName) {
    return '来自$albumName';
  }

  @override
  String get importRecentAlbum => '最近项目';

  @override
  String get importChooseLocationFirst => '先选择地点，再创建回忆。';

  @override
  String get importChooseManually => '手动选择';

  @override
  String get importChoosePhotosSubtitle => '选择将共同组成回忆的照片。';

  @override
  String get importChoosePhotosTitle => '选择照片';

  @override
  String get importChoosePlace => '确认地点';

  @override
  String get importClear => '清除';

  @override
  String get searchClear => '清除搜索';

  @override
  String get importContinueToAddMemory => '继续编辑回忆';

  @override
  String get importLocal => '本地';

  @override
  String get importManagePhotoSelection => '管理所选照片';

  @override
  String get importLimitedPhotoAccessHint => '仅显示你已允许访问的照片。你可以随时在此更改所选照片。';

  @override
  String get importManual => '手动';

  @override
  String get importManualPickerCountries => '国家';

  @override
  String get importManualPickerHint => '搜索国家/地区、目的地或地点';

  @override
  String get importManualPickerNoResults => '没有匹配的地点。';

  @override
  String get importManualPickerOnlinePlaces => '在线地点';

  @override
  String get importManualPickerDestinations => '目的地';

  @override
  String get importManualPickerPois => '地点';

  @override
  String get importManualPickerSubtitle => '为这条回忆选择国家/地区、目的地或地点。';

  @override
  String get importManualPickerTitle => '选择地点';

  @override
  String get importMatchErrorTitle => '无法加载附近地点';

  @override
  String get importMatched => '已匹配';

  @override
  String get importMatchingPlaces => '正在查找附近地点…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return '这些照片包含 $count 个地点。所选地点将应用于整段回忆。';
  }

  @override
  String get importMetaDefaultDate => '默认日期';

  @override
  String get importMetaGpsPhotos => '包含地点的照片';

  @override
  String get importMetaPhotos => '照片';

  @override
  String get importMixedLocationsWarning => '这些照片包含多个位置。系统会建议第一个位置，你也可以选择其他位置。';

  @override
  String get importNoGpsSubtitle => '这些照片没有地点信息。请选择回忆的地点以继续。';

  @override
  String get importNoGpsTitle => '未找到地点';

  @override
  String get importNoPhotosInAlbum => '这个相册里没有照片。';

  @override
  String get importNoPlacesInRadius => '在所选范围内没有找到地点。可以试试其他范围，或手动选地点。';

  @override
  String get importSomeSuggestionsUnavailable => '部分附近地点无法加载。你仍可手动选择地点。';

  @override
  String get importPermissionSubtitle => '导入哪些照片由你决定。地点和日期只会在你的设备上读取。';

  @override
  String get importPermissionTitle => '照片访问权限';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    return '已选择 $count 张照片$albumSuffix';
  }

  @override
  String get importPickManually => '手动选择';

  @override
  String get importPreparing => '正在准备导入...';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return '照片：$photos · 地点：$groups';
  }

  @override
  String get importReadError => '无法读取所选照片。';

  @override
  String get importSelectLocation => '选择地点';

  @override
  String get importSelectedPhotos => '已选照片';

  @override
  String get importTitle => '导入回忆';

  @override
  String get importPromiseTitle => '把珍贵照片带进回忆';

  @override
  String get importPromiseBody =>
      '选择重要的照片。Travel Archive 会先检查并展示计划内容，得到你的确认后才会添加。';

  @override
  String get importTrustReview => '添加前可逐一检查计划中的回忆';

  @override
  String get importTrustDuplicates => 'Travel Archive 中已有的照片会自动跳过';

  @override
  String get importTrustExistingSafe => '现有回忆不会被替换或修改';

  @override
  String get importChooseSource => '选择开始方式';

  @override
  String get importSourceSystemTitle => '选择照片';

  @override
  String get importSourceSystemSubtitle => '使用手机的私密照片选择器';

  @override
  String get importSourceLibraryTitle => '浏览相册';

  @override
  String get importSourceLibrarySubtitle => '选择相册、日期范围或一组照片';

  @override
  String get importSourceFilesTitle => '选择图片文件';

  @override
  String get importSourceFilesSubtitle => '从文件或已连接的服务中打开图片';

  @override
  String get importPrivateProcessingNote => '日期、位置和重复项都在此设备上检查。原文件不会被修改。';

  @override
  String get importHistoryAction => '导入记录';

  @override
  String get importHistoryTitle => '导入记录';

  @override
  String get importHistoryEmpty => '已完成的导入会显示在这里，并提供结果和安全撤销选项。';

  @override
  String importHistorySummary(int memories, int photos) {
    return '$memories 条回忆 · $photos 张照片';
  }

  @override
  String get importHistoryUndone => '已撤销';

  @override
  String get importLibraryAccessTitle => '浏览照片库';

  @override
  String get importLibraryAccessBody => '此权限仅在浏览相册时使用。如只需选择少量照片，可返回并使用私密照片选择器。';

  @override
  String get importDateRangeAction => '日期范围';

  @override
  String get importSelectAlbumAction => '选择相册';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return '第 $position 张照片，选中状态：$selected';
  }

  @override
  String get importAnalysisTitle => '正在检查照片';

  @override
  String get importAnalysisBody => '正在读取日期和位置、检查文件安全性，并查找已有照片。';

  @override
  String importAnalysisProgress(int completed, int total) {
    return '已检查 $completed/$total';
  }

  @override
  String get importPreviewTitle => '导入内容已可检查';

  @override
  String get importPreviewBody => '调整照片生成回忆的方式，可选择加入旅程，并移除不需要的内容。';

  @override
  String get importSummaryMemories => '将创建的回忆';

  @override
  String get importSummaryNewPhotos => '新照片';

  @override
  String get importSummaryDuplicates => '已跳过重复项';

  @override
  String get importSummaryStorage => '预计占用空间';

  @override
  String get importGroupingTitle => '照片整理方式';

  @override
  String get importGroupingHelp => '推荐分组依据时间和距离生成';

  @override
  String get importGroupingEvents => '推荐事件';

  @override
  String get importGroupingDays => '每天一条回忆';

  @override
  String get importGroupingIndividual => '每张照片一条回忆';

  @override
  String get importDestinationTitle => '加入旅程';

  @override
  String get importNoTrip => '不加入旅程，保存在“回忆”中';

  @override
  String get importNeedsAttention => '需要留意';

  @override
  String importLowConfidenceDates(int count) {
    return '有 $count 张照片未找到拍摄日期，将使用文件日期。';
  }

  @override
  String importMissingLocations(int count) {
    return '$count 张照片没有位置信息，但仍可导入。';
  }

  @override
  String importUnsupportedItems(int count) {
    return '有 $count 个文件无法安全读取，将被排除。';
  }

  @override
  String get importPlannedMemories => '计划创建的回忆';

  @override
  String get importExistingSafeBody => '只会添加已勾选的分组。现有回忆不会改变。';

  @override
  String importGroupPhotoCount(int count) {
    return '$count 张新照片';
  }

  @override
  String get importEditMemoryTitle => '检查回忆';

  @override
  String get importMemoryTitleLabel => '标题（可选）';

  @override
  String get importMemoryDateLabel => '回忆日期';

  @override
  String get importUseSuggestedPlace => '使用推荐地点';

  @override
  String importActionCount(int memories, int photos) {
    return '导入 $memories 条回忆 · $photos 张照片';
  }

  @override
  String get importProgressTitle => '正在添加回忆';

  @override
  String importCommitProgress(int completed, int total) {
    return '已创建 $completed/$total 条回忆';
  }

  @override
  String get importCancelMeaning => '可在当前回忆完成后停止。已添加的回忆会保留，并可在结果页撤销。';

  @override
  String get importCompleteTitle => '回忆已添加';

  @override
  String get importPartialTitle => '已安全停止导入';

  @override
  String importCompleteSummary(int memories, int photos) {
    return '已添加 $memories 条回忆和 $photos 张照片。';
  }

  @override
  String importDuplicatesSkipped(int count) {
    return '已跳过 $count 张已有照片。';
  }

  @override
  String importFailedItems(int count) {
    return '有 $count 张照片无法添加。现有回忆均未更改。';
  }

  @override
  String get importViewMemories => '查看导入的回忆';

  @override
  String get importUndoAction => '撤销本次导入';

  @override
  String get importUndoing => '正在撤销导入…';

  @override
  String get importUndoComplete => '导入的回忆已移至废纸篓。';

  @override
  String importUndoProtected(int undone, int protected) {
    return '已撤销 $undone 条回忆；$protected 条已修改或不可用的回忆已保留。';
  }

  @override
  String get importMoreAction => '继续导入';

  @override
  String get importErrorTooMany => '每次请选择少于 5,000 张照片。';

  @override
  String get importErrorTotalTooLarge => '所选内容过多，无法安全准备。请选择较小的相册或日期范围。';

  @override
  String get importErrorBusy => '另一个数据操作正在进行中。请在操作完成后再次尝试导入。';

  @override
  String get importErrorGeneric => '无法安全准备这些照片。未添加任何内容。';

  @override
  String get importErrorStorageUnknown => '无法确认可用存储空间，因此导入未开始。请释放一些空间后重试。';

  @override
  String get importErrorStorageInsufficient =>
      '没有足够的可用存储空间完成此次导入。请选择较少的照片或释放一些空间。';

  @override
  String get importToday => '今天';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '继续使用 $count 张照片',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => '找不到这条回忆。';

  @override
  String get memoryDetailOpenPlace => '打开地点';

  @override
  String get memoryFeedAll => '全部';

  @override
  String get memoryFeedApply => '应用';

  @override
  String get memoryFeedClearFilter => '清除筛选';

  @override
  String get memoryFeedEmpty => '还没有回忆';

  @override
  String get memoryFeedEmptySubtitle => '开始探索，并保存你的第一条回忆吧。';

  @override
  String get memoryFeedEmptyTagged => '没有回忆符合这个标签';

  @override
  String get memoryFeedFilterByTag => '按标签筛选';

  @override
  String get memoryFeedHighestRated => '评分最高';

  @override
  String get memoryFeedNewestFirst => '最新优先';

  @override
  String get memoryFeedOldestFirst => '最早优先';

  @override
  String get memoryFeedSortBy => '排序方式';

  @override
  String get memoryFeedTitle => '回忆时间线';

  @override
  String get memoriesFeedActionTitle => '回忆';

  @override
  String get memoriesFeedActionSubtitle => '浏览所有已保存的回忆。';

  @override
  String get memoriesFutureNoteTitle => '你的回忆档案';

  @override
  String get memoriesFutureNoteSubtitle => '精选回忆、相册和故事会显示在这里。';

  @override
  String get memoriesGalleryActionTitle => '照片图库';

  @override
  String get memoriesGalleryActionSubtitle => '浏览已保存的照片。';

  @override
  String get memoriesSearchTooltip => '搜索回忆';

  @override
  String get memoriesSubtitle => '将回忆、照片、旅程、旅行纪念册和统计汇集在你的个人档案中。';

  @override
  String get memoriesTitle => '档案';

  @override
  String get navAtlas => '阿特拉斯';

  @override
  String get navGlobe => '探索';

  @override
  String get navHome => '首页';

  @override
  String get navMemories => '档案';

  @override
  String get navNearby => '附近';

  @override
  String get navSearch => '搜索';

  @override
  String get navStats => '概览';

  @override
  String get nearbyLoadingLocation => '正在获取你的位置…';

  @override
  String get nearbyOpenLocationSettings => '打开定位设置';

  @override
  String get nearbyRecenterTooltip => '回到当前位置并刷新';

  @override
  String nearbyRefreshFailed(Object error) {
    return '刷新失败：$error';
  }

  @override
  String get nearbyPermissionUnavailable => '位置访问权限已关闭';

  @override
  String get nearbyGpsTimeout => '获取位置的时间比预期更长。请移到窗边后重试。';

  @override
  String get nearbyRefreshLocationFailed => '无法刷新你的位置。';

  @override
  String get nearbySheetAddMemory => '添加回忆';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name 已保存。';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return '已在愿望清单中：$name';
  }

  @override
  String get nearbySheetCollapse => '收起';

  @override
  String get nearbySheetDirections => '路线';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      '步行路线将使用你当前位置和目的地坐标在其他地图应用中打开。';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return '路线打开失败：$error';
  }

  @override
  String get nearbySheetEmpty => '附近没有找到地点';

  @override
  String get nearbySheetExpand => '展开';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '找到 $count 个地点',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => '回忆';

  @override
  String get nearbySheetNoMapsApp => '没有可用于导航的地图应用。';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return '无法打开回忆表单：$error';
  }

  @override
  String get nearbySheetRefreshTooltip => '刷新附近地点';

  @override
  String get nearbySheetRetry => '重试';

  @override
  String get nearbySheetSave => '保存';

  @override
  String nearbySheetSaveFailed(Object error) {
    return '保存失败：$error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name 已保存。';
  }

  @override
  String get nearbySheetSavedAction => '已保存';

  @override
  String get nearbySheetStatusMemory => '回忆';

  @override
  String get nearbySheetStatusWishlist => '愿望清单';

  @override
  String get nearbySheetTitle => '附近地点';

  @override
  String get nearbySheetWishlist => '愿望清单';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return '加入愿望清单失败：$error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return '已加入愿望清单：$name';
  }

  @override
  String get nearbySheetWishlistedAction => '已加入';

  @override
  String get nearbyTitle => '附近';

  @override
  String get nearbyAddPlace => '添加地点';

  @override
  String get nearbyHeadingMode => '朝向模式';

  @override
  String get nearbySearchThisArea => '搜索此区域';

  @override
  String get onThisDayEmptySubtitle => '等你记录更多回忆后，未来的这一天它们就会出现在这里。';

  @override
  String get onThisDayEmptyTitle => '这一天还没有回忆';

  @override
  String get onThisDayExploreAdd => '去探索并添加回忆';

  @override
  String get onThisDayTitle => '这一天';

  @override
  String get onboardingGetStarted => '开始使用';

  @override
  String get onboardingNext => '下一步';

  @override
  String get onboardingPage1Subtitle => '把你去过的地方标在地图上，并把回忆和它们连在一起。';

  @override
  String get onboardingPage1Title => '把生活留在地图上';

  @override
  String get onboardingPage2Subtitle => '发现附近地点，保存它们，或在几秒内把当下变成一条回忆。';

  @override
  String get onboardingPage2Title => '看看你周围有什么';

  @override
  String get onboardingPage3Subtitle => '除非你选择备份或分享，否则所有内容都会保留在此设备上。';

  @override
  String get onboardingPage3Title => '你的回忆由你掌控';

  @override
  String get onboardingSkip => '跳过';

  @override
  String get poiAddFirstMemory => '为这个地点添加第一段回忆。';

  @override
  String get poiAddMemory => '添加回忆';

  @override
  String get poiAddedByYou => '由你添加';

  @override
  String get poiDeletePlace => '将地点移到回收站？';

  @override
  String poiDeletePlaceMessage(Object name) {
    return '确定要删除“$name”吗？相关的所有回忆和照片都会丢失。';
  }

  @override
  String get poiFromTouristDatabase => '来自旅游数据库';

  @override
  String get poiLoadingOnlineDetails => '正在加载在线详情...';

  @override
  String get poiLoadingDetails => '正在加载详情…';

  @override
  String get poiMemories => '回忆';

  @override
  String get poiNoCachedDescriptionTitle => '该地点暂无缓存说明。';

  @override
  String get poiNoCachedDescriptionBody => '连接网络以从在线来源加载更多详情。';

  @override
  String get poiNoMemoriesYet => '还没有回忆';

  @override
  String poiPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张照片',
    );
    return '$_temp0';
  }

  @override
  String get poiPlanned => '计划中';

  @override
  String get poiQuickAdd => '快速保存';

  @override
  String get poiReadMore => '阅读更多';

  @override
  String get poiShowLess => '收起';

  @override
  String get poiVisitPlanTitle => '游览计划';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name → $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return '无法将 $currentStatus 更改为 $targetStatus。';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeName 含有回忆，无法清除其状态。';
  }

  @override
  String get poiTouristSpot => '景点';

  @override
  String get poiTypeFood => '美食';

  @override
  String get poiTypeGeneral => '综合';

  @override
  String get poiTypeLandmark => '地标';

  @override
  String get poiTypeMarket => '市集';

  @override
  String get poiTypeMonument => '纪念地';

  @override
  String get poiTypeMuseum => '博物馆';

  @override
  String get poiTypeNature => '自然';

  @override
  String get poiTypeOther => '其他';

  @override
  String get poiTypePark => '公园';

  @override
  String get poiTypePlaceMemoryAnchor => '地点';

  @override
  String get poiTypeReligious => '宗教场所';

  @override
  String get poiVisited => '已去过';

  @override
  String get poiWishlist => '愿望清单';

  @override
  String get quickAddAutoTitleHint => '根据地点名称自动创建。';

  @override
  String get quickAddAddDetails => '添加详细信息';

  @override
  String get quickAddAutoTitleLabel => '将保存为';

  @override
  String get quickAddChangePhoto => '更换';

  @override
  String get quickAddChooseFromGallery => '从相册选择';

  @override
  String get quickAddChoosePhoto => '添加照片';

  @override
  String get quickAddDefaultTitle => '回忆';

  @override
  String get quickAddNoteHelper => '简单写一句就好。';

  @override
  String get quickAddNoteHint => '写下备注（可选）';

  @override
  String get quickAddNoteTitle => '发生了什么？';

  @override
  String get quickAddPhotoHint => '添加照片（可选）';

  @override
  String get quickAddPhotoTitle => '照片';

  @override
  String get quickAddRating => '评分';

  @override
  String get quickAddRatingTitle => '快速评分';

  @override
  String get quickAddRemovePhoto => '移除照片';

  @override
  String get quickAddSaveMemory => '保存回忆';

  @override
  String get quickAddSaved => '回忆已保存。';

  @override
  String get quickAddSaving => '正在保存…';

  @override
  String get quickAddSubtitle => '先保存这一刻，稍后再补充详情。';

  @override
  String get quickAddTags => '快捷标签';

  @override
  String get quickAddTakePhoto => '拍照';

  @override
  String get quickAddTitle => '快速保存';

  @override
  String get quickMemorySheetNoDestinations => '未找到目的地';

  @override
  String get quickMemorySheetNoPois => '未找到地点';

  @override
  String get quickMemorySheetSearchHint => '搜索目的地或地点';

  @override
  String get quickMemorySheetSelectLocationFirst => '请先选择国家/地区或目的地。';

  @override
  String get quickMemorySheetTitle => '添加回忆';

  @override
  String get memoryPlacePickerPlaceTitle => '选择地点';

  @override
  String get memoryPlacePickerDestinationTitle => '选择目的地';

  @override
  String get memoryPlacePickerCountryTitle => '选择国家';

  @override
  String get memoryPlacePickerWorldSubtitle => '全球';

  @override
  String get quickMemorySheetWithoutPoi => '不选择地点';

  @override
  String get quickMemorySheetWithoutPoiHint => '选择地点、添加新地点，或不选择地点继续。';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return '无法打开地点：$error';
  }

  @override
  String get searchCountriesLabel => '国家';

  @override
  String searchCountryNotFound(Object countryId) {
    return '找不到国家 $countryId';
  }

  @override
  String get searchDiscoveryTip => '正在搜索你的资料库和地图。';

  @override
  String get searchHint => '搜索回忆、旅程、目的地或地点';

  @override
  String get searchLoad => '加载';

  @override
  String searchNoLocalResultsFor(Object query) {
    return '本地没有“$query”的结果';
  }

  @override
  String searchNoResultsFor(Object query) {
    return '没有找到“$query”的结果';
  }

  @override
  String get searchNoVisitedCountries => '还没有已去过的国家';

  @override
  String get searchOpen => '打开';

  @override
  String searchPlaceAdded(Object name) {
    return '已添加 $name。';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    return '已添加 $name。同时加载了 $count 个地点。';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name 已经存在！';
  }

  @override
  String get searchDestinationsLabel => '目的地';

  @override
  String get searchPoisLabel => '地点';

  @override
  String searchPopulation(Object population) {
    return '人口：$population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => '纪念地';

  @override
  String get searchQuickChipMuseum => '博物馆';

  @override
  String get searchQuickChipParis => 'Paris';

  @override
  String get searchQuickChipTurkey => '土耳其';

  @override
  String get searchQuickSearch => '快速搜索';

  @override
  String get searchTitle => '搜索';

  @override
  String get searchRecentSearches => '最近搜索';

  @override
  String get searchRemoveRecent => '移除最近搜索';

  @override
  String get searchStartExploring => '开始探索你的地图吧！';

  @override
  String get searchVisitedCountries => '已去国家';

  @override
  String searchVisitedCountriesCount(int count) {
    return '已访问国家（$count）';
  }

  @override
  String get settingsBackup => '备份';

  @override
  String get settingsContentSubtitle => '地点描述优先使用应用语言，其次回退到英语。';

  @override
  String get settingsContentTitle => '内容语言';

  @override
  String get settingsDebugDatabase => '调试数据库';

  @override
  String get settingsGlobeDay => '白天';

  @override
  String get settingsGlobeNight => '夜晚';

  @override
  String get settingsGlobeSubtitle => '选择 3D 地球默认以白天或夜晚模式打开。';

  @override
  String get settingsGlobeTitle => '地球外观';

  @override
  String get settingsImportMemories => '导入回忆';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageEnglish => '英语';

  @override
  String get settingsLanguageFrench => '法国人';

  @override
  String get settingsLanguageGerman => '德语';

  @override
  String get settingsLanguageJapanese => '日本语';

  @override
  String get settingsLanguageKorean => '한국어';

  @override
  String get settingsLanguagePortuguese => '葡萄牙语';

  @override
  String get settingsLanguageSpanish => '西班牙语';

  @override
  String get settingsLanguageSubtitle => '为界面选择系统语言或支持的语言。';

  @override
  String get settingsLanguageSystem => '系统';

  @override
  String get settingsLanguageTitle => '应用语言';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsToolsTitle => '工具';

  @override
  String get statsActivityTitle => '活动';

  @override
  String get statsDestinationsCount => '目的地';

  @override
  String statsDestinationCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个目的地',
    );
    return '$_temp0';
  }

  @override
  String get statsCountriesCount => '国家';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '$total 个国家中已去过 $visited 个';
  }

  @override
  String get statsCoverageTitle => '覆盖范围';

  @override
  String get statsCurrentStreak => '当前连续记录';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 天',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => '调试数据库';

  @override
  String get statsLongestStreak => '最长连续记录';

  @override
  String get statsMemoriesCount => '回忆';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 段回忆',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => '每月时间线';

  @override
  String get statsMostActiveMonth => '最活跃月份';

  @override
  String get statsMostPhotographedTitle => '拍得最多';

  @override
  String get statsNoMemoriesSubtitle => '添加回忆后即可查看活动和旅行习惯。';

  @override
  String get statsNoMemoriesTitle => '你的旅行概览会出现在这里';

  @override
  String get statsOverviewTitle => '总览';

  @override
  String statsPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 张照片',
    );
    return '$_temp0';
  }

  @override
  String get statsPhotosCount => '照片';

  @override
  String statsPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个地点',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => '地点';

  @override
  String get statsPlanned => '计划中';

  @override
  String get statsRecentlyVisited => '最近去过';

  @override
  String get statsSettingsTooltip => '打开设置';

  @override
  String get statsStreaksTitle => '连续记录';

  @override
  String get statsThisMonth => '本月';

  @override
  String get statsThisYear => '今年';

  @override
  String get statsTitle => '概览';

  @override
  String get statsTopCategoriesTitle => '热门类别';

  @override
  String get statsTopDestinationsTab => '目的地';

  @override
  String get statsTopListEmpty => '再添加一些回忆，这里就会开始出现排行。';

  @override
  String get statsTopPlacesTab => '地点';

  @override
  String get statsTopSpotsTitle => '热门地点';

  @override
  String get statsVisited => '已去过';

  @override
  String get statsWishlist => '愿望清单';

  @override
  String get statsWorldCoverage => '世界足迹';

  @override
  String get travelMapDetails => '详情';

  @override
  String get travelMapLoadingPois => '正在加载地点…';

  @override
  String get travelMapPlaceNotFound => '未找到地点';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 个地点',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    return '已加载 $count 个景点！';
  }

  @override
  String get travelMapSearchHint => '搜索地点';

  @override
  String get travelPlaceFilterAll => '全部';

  @override
  String get destinationLoadingPlacesSubtitle => '正在加载此目的地的地点。';

  @override
  String get travelPlaceLoadingPoisTitle => '正在加载地点...';

  @override
  String get travelPlaceNoPlacesFoundTitle => '没有找到地点';

  @override
  String get travelPlaceNoPoisSubtitle => '暂时没有可用地点。下拉即可刷新。';

  @override
  String get travelPlaceRefreshingPois => '正在刷新 POI...';

  @override
  String get travelPlaceSearchHint => '搜索地点';

  @override
  String get destinationTitleFallback => '目的地';

  @override
  String get commonCreate => '创建';

  @override
  String get commonEdit => '编辑';

  @override
  String get commonRemove => '移除';

  @override
  String get commonSave => '保存';

  @override
  String get tripLabel => '旅程';

  @override
  String get tripsLabel => '旅程';

  @override
  String get tripNewDialogTitle => '新建旅程';

  @override
  String get tripEditDialogTitle => '编辑旅程';

  @override
  String get tripTitleHint => '旅程标题';

  @override
  String get tripSelectTitle => '选择旅行';

  @override
  String get tripNew => '新建旅行';

  @override
  String get tripBrowse => '浏览旅程';

  @override
  String get tripRecent => '最近的旅行';

  @override
  String get tripsSearchHint => '搜索旅程';

  @override
  String get tripsEmptyTitle => '还没有旅程';

  @override
  String get tripsEmptySubtitle => '创建你的第一个旅程来归类回忆。';

  @override
  String get tripsSearchEmptyTitle => '没有匹配的旅程';

  @override
  String get tripsSearchEmptySubtitle => '请尝试其他标题或清除搜索。';

  @override
  String get tripNoMemories => '还没有回忆';

  @override
  String get tripDeleteTitle => '将旅程移到回收站？';

  @override
  String get tripDeleteBody => '旅程会在回收站中保留 30 天，其中的回忆仍会保留在资料库中。';

  @override
  String get tripNotFound => '未找到旅程';

  @override
  String get tripMemoriesTitle => '回忆';

  @override
  String get tripChangeCover => '更换封面';

  @override
  String tripCreatedOn(Object date) {
    return '创建于 $date';
  }

  @override
  String get tripCreateBook => '创建旅行书';

  @override
  String get tripSummary => '旅程摘要';

  @override
  String get tripDateRange => '日期范围';

  @override
  String get tripDateStart => '开始日期';

  @override
  String get tripDateEnd => '结束日期';

  @override
  String get tripEditMemories => '编辑回忆';

  @override
  String get tripMemoryRemoved => '已从旅程中移除回忆';

  @override
  String get tripAddExistingMemory => '添加回忆';

  @override
  String get tripChooseMemory => '选择回忆';

  @override
  String get tripChooseMemorySubtitle => '将已有回忆添加到此行程。若该回忆属于其他行程，它将移动到这里。';

  @override
  String get tripMemoryAdded => '回忆已添加到此行程。';

  @override
  String get tripNoAvailableMemories => '没有可添加的回忆';

  @override
  String get tripNoAvailableMemoriesSubtitle => '资料库中的所有回忆都已包含在此行程中。';

  @override
  String get tripNoPhotos => '暂无照片';

  @override
  String get tripCoverPickerTitle => '选择封面';

  @override
  String get tripCoverPickerSubtitle => '从本次旅程的照片中选择。';

  @override
  String get tripTravelBookSoon => '旅行纪念册 很快就会在这里上线。';

  @override
  String get tripFilterEmpty => '这个旅程筛选下还没有回忆。';

  @override
  String get tripFilterClear => '清除旅程筛选';

  @override
  String get tripAllMemories => '所有回忆';

  @override
  String get triplessMemories => '未归入旅程的回忆';

  @override
  String get statsTopTripsTitle => '热门旅行';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count条回忆',
    );
    return '$_temp0';
  }

  @override
  String tripPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count张照片',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count个地点',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => '分享地图';

  @override
  String get shareMapFormatSection => '格式';

  @override
  String get shareMapThemeSection => '主题';

  @override
  String get shareMapLayersSection => '图层';

  @override
  String get shareMapStatsSection => '统计';

  @override
  String get shareMapTitleSection => '标题';

  @override
  String get shareMapFormatPost => '帖子';

  @override
  String get shareMapFormatStory => '快拍';

  @override
  String get shareMapThemeDark => '深色';

  @override
  String get shareMapThemeLight => '浅色';

  @override
  String get shareMapExplored => '已探索';

  @override
  String get shareMapDefaultTitle => '我的旅行地图';

  @override
  String get shareMapSave => '保存';

  @override
  String get shareMapShare => '分享';

  @override
  String get shareMapSavedToGallery => '已保存到相册';

  @override
  String get shareMapExportFailed => '无法导出地图。请重试。';

  @override
  String get shareMapCtaTitle => '分享你的旅行地图';

  @override
  String get shareMapCtaSubtitle => '创建一张可分享的地图海报';

  @override
  String get galleryTitle => '照片图库';

  @override
  String get galleryAllPhotos => '所有照片';

  @override
  String get galleryAll => '全部';

  @override
  String get galleryFilterCountry => '国家';

  @override
  String get galleryFilterDestination => '目的地';

  @override
  String get galleryFilterPlace => '地点';

  @override
  String get galleryFilterTrip => '旅程';

  @override
  String get galleryFilterSearchHint => '搜索筛选条件';

  @override
  String get galleryFilterNoResults => '没有匹配的选项。';

  @override
  String get galleryEmptyTitle => '还没有照片';

  @override
  String get galleryEmptySubtitle => '为回忆添加照片后即可在这里查看。';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return '没有与 $name 相关的照片';
  }

  @override
  String get galleryFilteredEmptySubtitle => '请尝试其他筛选条件。';

  @override
  String get galleryClearFilter => '清除筛选';

  @override
  String get galleryLoadMoreFailed => '无法加载照片。';

  @override
  String get galleryViewerNotFound => '这张照片已不可用。';

  @override
  String get galleryViewerInfo => '照片信息';

  @override
  String get galleryViewerMemory => '回忆';

  @override
  String get galleryViewerExternalMapsMessage =>
      '这会在 Travel Archive 之外的其他地图应用中打开已保存的坐标。';

  @override
  String get galleryViewerShowOnMap => '在地图中查看';

  @override
  String get galleryViewerMapAction => '在地图中打开';

  @override
  String get galleryViewerMapFailed => '无法打开地图。';

  @override
  String get externalMapsDialogTitle => '要打开外部地图应用吗？';

  @override
  String get offlineMapNotice => '你正在查看已下载的地图，不会显示在线地图更新。';

  @override
  String get travelBookPreviewTitle => '旅行书';

  @override
  String get travelBookEmptyTitle => '还没有书籍页面';

  @override
  String get travelBookEmptySubtitle => '至少添加一段回忆，才能把这次旅程变成一本书。';

  @override
  String get travelBookSummaryTitle => '旅行摘要';

  @override
  String get travelBookMemories => '回忆';

  @override
  String get travelBookPhotos => '照片';

  @override
  String get travelBookPlaces => '地点';

  @override
  String get travelBookCountries => '国家';

  @override
  String get travelBookSavePdf => '保存 PDF';

  @override
  String get travelBookSharePdf => '分享 PDF';

  @override
  String get travelBookSavingPdf => '正在准备 PDF…';

  @override
  String get travelBookPdfSaved => 'PDF 已保存。';

  @override
  String get travelBookPdfFailed => '无法导出 PDF。';

  @override
  String get travelBookLoading => '正在创建旅行书…';

  @override
  String get travelBookBackCover => '由 Travel Archive 制作';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return '第 $current / $total 页';
  }

  @override
  String get travelBookCreateTitle => '创建旅行书';

  @override
  String get travelBookCreateFailed => '无法创建旅行纪念册。';

  @override
  String get travelBookJourneyMapTitle => '旅程地图';

  @override
  String get travelBookUnavailableTitle => '旅行书不可用';

  @override
  String get travelBookUnavailableSubtitle => '无法加载此行程以进行图书生成。';

  @override
  String get travelBookNoTripMemoriesTitle => '还没有旅行记忆';

  @override
  String get travelBookNoTripMemoriesSubtitle => '在创建一本旅行纪念册之前，至少为这次旅行添加一个记忆。';

  @override
  String get travelBookBackToTrip => '返回行程';

  @override
  String get travelBookWizardChooseMemoriesTitle => '选择回忆';

  @override
  String get travelBookWizardChooseMemoriesSubtitle => '使用全部回忆，或选择要加入旅行书的内容。';

  @override
  String get travelBookWizardChooseThemeTitle => '选择主题';

  @override
  String get travelBookWizardChooseThemeSubtitle => '选择生成的书籍的视觉方向。';

  @override
  String get travelBookWizardPickCoverTitle => '选择封面';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      '选择封面照片，或让 Travel Archive 自动选择。';

  @override
  String get travelBookWizardAddSubtitleTitle => '添加字幕';

  @override
  String get travelBookWizardAddSubtitleSubtitle => '为封面添加一个简短的可选副标题。';

  @override
  String get travelBookWizardMapPagesTitle => '地图页';

  @override
  String get travelBookWizardMapPagesSubtitle => '决定书籍是否应插入智能旅程地图页面。';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return '已选择 $memories 记忆 • 可用 $photos 照片';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle => '使用所有旅行记忆';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle => '关闭此功能可以为这本书策划特定的记忆。';

  @override
  String get travelBookWizardAllIncludedTitle => '旅行中的所有内容都会加入';

  @override
  String get travelBookWizardAllIncludedSubtitle => '创建旅行书前仍可更改选择。';

  @override
  String get travelBookWizardNoPhotosTitle => '所选内容中没有照片';

  @override
  String get travelBookWizardNoPhotosSubtitle => '你可以先创建旅行书，稍后再选择封面。';

  @override
  String get travelBookWizardCoverSubtitleLabel => '封面字幕';

  @override
  String get travelBookWizardCoverSubtitleHelp => '选修的。使用它来表达简短的情绪、季节或背景。';

  @override
  String get travelBookWizardCoverSubtitleHint => '示例：在水边度过安静的一周';

  @override
  String get travelBookWizardNoSubtitle => '无字幕';

  @override
  String get travelBookWizardInsertMapPagesTitle => '插入智能地图页面';

  @override
  String get travelBookWizardInsertMapPagesSubtitle => '当旅行距离足够长时添加路线地图。';

  @override
  String get travelBookWizardGenerationSummaryTitle => '世代总结';

  @override
  String get travelBookWizardCoverAutoNoPhoto => '自动（未选择照片）';

  @override
  String get travelBookWizardCoverAuto => '自动';

  @override
  String get travelBookWizardCoverCustomPhoto => '定制照片';

  @override
  String get travelBookWizardMapsEnabled => '启用';

  @override
  String get travelBookWizardMapsDisabled => '残疾人';

  @override
  String get travelBookDatesUnavailable => '日期不可用';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return '$total 的步骤 $current';
  }

  @override
  String get travelBookWizardBack => '后退';

  @override
  String get travelBookWizardNext => '下一个';

  @override
  String get travelBookWizardCreateBook => '创建旅行书';

  @override
  String get travelBookThemeMinimalName => '最小';

  @override
  String get travelBookThemeMinimalDescription => '干净、现代、内敛。最适合以照片为主导的清晰书籍。';

  @override
  String get travelBookThemeVintageName => '复古';

  @override
  String get travelBookThemeVintageDescription => '更温暖、更具档案感，具有更柔和的框架和纸质感觉。';

  @override
  String get travelBookThemeModernMagazineName => '现代杂志';

  @override
  String get travelBookThemeModernMagazineDescription =>
      '更清晰、更具编辑性和更高对比度，实现更大胆的布局。';

  @override
  String get travelBookAutomaticCoverTitle => '自动盖';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      '使用旅行封面，或让 Travel Archive 选择照片。';

  @override
  String get travelBookSelectedMemoryPhoto => '选定的记忆照片';

  @override
  String travelBookPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count张照片',
    );
    return '$_temp0';
  }

  @override
  String travelBookMemoriesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选择 $count 段回忆',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => '编辑旅行书';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '旅行纪念册已重新生成，包含$count条警告。',
      zero: '旅行纪念册已重新生成。',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed => '无法重新生成旅行纪念册。';

  @override
  String get travelBookReorderFailed => '无法重新排序页面。';

  @override
  String get travelBookManualMemoryPageAdded => '添加了手动内存页。';

  @override
  String get travelBookManualMapPageAdded => '添加了手动地图页面。';

  @override
  String get travelBookManualQuotePageAdded => '已添加文本页。';

  @override
  String get travelBookAddPageFailed => '无法添加页面。';

  @override
  String get travelBookAddQuotePageDialogTitle => '添加文本页';

  @override
  String get travelBookAddQuotePageDialogHint => '输入文本';

  @override
  String get travelBookAddQuotePlaceholder => '输入文本。';

  @override
  String get travelBookProjectNotFoundTitle => '找不到旅行纪念册';

  @override
  String get travelBookProjectNotFoundSubtitle => '该项目可能已被删除或从未完成生成。';

  @override
  String get travelBookBackToTrips => '回到旅行';

  @override
  String get travelBookPagesTitle => '页数';

  @override
  String get travelBookSavingOrder => '正在保存顺序…';

  @override
  String get travelBookNoPagesGenerated => '还没有页面。';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count页',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => '地图上';

  @override
  String get travelBookMapsOff => '地图已关闭';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '已选择 $memories 段回忆',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '已准备 $photos 张照片',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories => '正在加载所选回忆和照片…';

  @override
  String get travelBookSourceMemoriesLoadFailed => '无法加载所选回忆。';

  @override
  String get travelBookRegenerateAll => '全部重新生成';

  @override
  String get travelBookAddPageTitle => '添加页面';

  @override
  String get travelBookAddPageButton => '添加';

  @override
  String get travelBookExportPdf => '导出 PDF';

  @override
  String get travelBookInspect => '检查';

  @override
  String get travelBookManualTag => '自定义';

  @override
  String get travelBookAddMemoryPageTitle => '内存页';

  @override
  String get travelBookAddMemoryPageSubtitle => '从所选回忆中创建一个页面。';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle => '所选回忆没有可用于回忆页面的照片。';

  @override
  String get travelBookAddMapPageTitle => '地图页面';

  @override
  String get travelBookAddMapPageSubtitle => '根据所选回忆添加路线概览。';

  @override
  String get travelBookAddMapPageDisabledSubtitle => '地图页没有可用的坐标数据。';

  @override
  String get travelBookAddQuotePageTitle => '文本页';

  @override
  String get travelBookAddQuotePageSubtitle => '在回忆章节之间添加自由文本。';

  @override
  String get travelBookChooseMemory => '选择回忆';

  @override
  String get travelBookChoosePhoto => '选择照片';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return '照片槽 $slot';
  }

  @override
  String get travelBookTapChoosePhoto => '点按以选择照片';

  @override
  String get travelBookUserSelectedPhoto => '用户选择的照片';

  @override
  String get travelBookGeneratedPhoto => '生成的照片';

  @override
  String get travelBookReset => '重置';

  @override
  String get travelBookPageInspectorTitle => '页面详情';

  @override
  String get travelBookTemplateSectionTitle => '模板';

  @override
  String get travelBookPhotosSectionTitle => '照片';

  @override
  String get travelBookTextSectionTitle => '文本';

  @override
  String get travelBookRemovePage => '移除页面';

  @override
  String get travelBookSaveChangesFailed => '无法保存页面更改。';

  @override
  String travelBookEditFieldTitle(Object field) {
    return '编辑 $field';
  }

  @override
  String get travelBookRemovePageTitle => '删除页面？';

  @override
  String get travelBookRemovePageSubtitle => '此页将从书中删除。您可以稍后添加新的。';

  @override
  String get travelBookTemplateCoverHero => '封面英雄';

  @override
  String get travelBookTemplateSummary => '概括';

  @override
  String get travelBookTemplateFullBleed => '全出血';

  @override
  String get travelBookTemplateHeroCaption => '英雄标题';

  @override
  String get travelBookTemplateDuo => '双图';

  @override
  String get travelBookTemplateQuad => '四宫格';

  @override
  String get travelBookTemplateMap => '地图';

  @override
  String get travelBookTemplateQuote => '文本';

  @override
  String get travelBookTemplateBack => '后退';

  @override
  String get travelBookFieldTitle => '标题';

  @override
  String get travelBookFieldSubtitle => '字幕';

  @override
  String get travelBookFieldDate => '日期';

  @override
  String get travelBookFieldNote => '笔记';

  @override
  String get travelBookFieldQuote => '文本';

  @override
  String get travelBookFieldLocation => '地点';

  @override
  String get travelBookFieldBranding => '品牌推广';

  @override
  String get travelBookStatusDraft => '草稿';

  @override
  String get travelBookStatusGenerating => '生成';

  @override
  String get travelBookStatusReady => '准备好';

  @override
  String get travelBookStatusExporting => '出口';

  @override
  String get travelBookStatusFailed => '失败的';

  @override
  String get travelBookPageKindCover => '覆盖';

  @override
  String get travelBookPageKindSummary => '概括';

  @override
  String get travelBookPageKindMemory => '记忆';

  @override
  String get travelBookPageKindMap => '地图';

  @override
  String get travelBookPageKindQuote => '文本';

  @override
  String get travelBookPageKindBack => '后退';

  @override
  String get travelBookExportSaveSubtitle => '将生成的书籍另存为本地 PDF 文件。';

  @override
  String get travelBookExportShareSubtitle => '创建临时 PDF 并打开系统共享表。';

  @override
  String get permissionLocationTitle => '位置访问权限';

  @override
  String get permissionLocationWhy => '我们为什么需要你的位置：';

  @override
  String get permissionLocationNearby => '显示附近地点';

  @override
  String get permissionLocationAccurateMemories => '使用准确位置保存回忆';

  @override
  String get permissionLocationFasterMemories => '帮助你更快创建回忆';

  @override
  String get permissionLocationPrivacy => '位置信息仅在此设备上用于显示附近地点。';

  @override
  String get permissionNotNow => '暂不';

  @override
  String get permissionPhotoTitle => '照片访问权限';

  @override
  String get permissionPhotoWhy => '我们为什么需要照片访问权限：';

  @override
  String get permissionPhotoImportPast => '导入你选择的旅行照片';

  @override
  String get permissionPhotoAddToMemories => '为回忆添加照片';

  @override
  String get permissionPhotoBackupRestore => '备份或恢复时包含照片';

  @override
  String get permissionPhotoPrivacy => '除非你选择备份或分享，否则照片会保留在此设备上。';

  @override
  String get countrySurfaceRegions => '区域';

  @override
  String get countrySurfaceDestinations => '目的地';

  @override
  String get travelMapGettingLocation => '正在获取你的位置...';

  @override
  String get travelMapOutsideDestinationAreaMessage => '你位于此目的地范围之外。长按地图可添加位置。';

  @override
  String travelMapNewPlacesFound(int count) {
    return '新发现的地点：$count';
  }

  @override
  String get travelMapPoiAlreadySaved => '已保存';

  @override
  String get commonUndo => '撤销';

  @override
  String get commonRedo => '重做';

  @override
  String get commonClose => '关闭';

  @override
  String get a11yPreviousPhoto => '上一张照片';

  @override
  String get a11yNextPhoto => '下一张照片';

  @override
  String get a11yZoomIn => '放大';

  @override
  String get a11yZoomOut => '缩小';

  @override
  String get a11yResetZoom => '重置缩放';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current / $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return '$percent% 缩放';
  }

  @override
  String get a11yBrowseCountries => '浏览国家';

  @override
  String get a11yBrowseList => '浏览列表';

  @override
  String get a11yShowOnMap => '在地图上显示';

  @override
  String get a11yOpenCountry => '打开国家';

  @override
  String get a11yMapView => '地图视图';

  @override
  String get a11yMapViewHint => '以列表方式浏览地点。';

  @override
  String get a11yExpandList => '展开列表';

  @override
  String get a11yCollapseList => '收起列表';

  @override
  String get a11yMoveUp => '上移';

  @override
  String get a11yMoveDown => '下移';

  @override
  String get a11ySelected => '已选择';

  @override
  String get a11yCountryListTitle => '国家';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count个国家',
      zero: '没有国家',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => '探索你的世界';

  @override
  String get atlasTopSubtitle => '你的回忆在地图上焕发生机。';

  @override
  String get atlasSearchTooltip => '搜索';

  @override
  String get atlasTuneTooltip => '切换视图';

  @override
  String get atlasModeDay => '日间模式';

  @override
  String get atlasModeNight => '夜间模式';

  @override
  String get atlasCountryCta => '探索';

  @override
  String get geographicInfoCta => '查看指南';

  @override
  String get geographicInfoCountryTitle => '国家指南';

  @override
  String get geographicInfoGuideTitle => '指南';

  @override
  String get geographicInfoDestinationTitle => '指南';

  @override
  String get geographicInfoCountryLabel => '国家';

  @override
  String get geographicInfoDestinationLabel => '目的地';

  @override
  String geographicInfoNamedGuide(String name) {
    return '$name指南';
  }

  @override
  String get geographicInfoVisitedPlaces => '去过的地点';

  @override
  String get geographicInfoVisitedDestinations => '去过的目的地';

  @override
  String get geographicInfoExploreMap => '在地图上探索';

  @override
  String get atlasCountryLoading => '正在加载你的存档...';

  @override
  String get atlasCountryCopyWithMemories => '一个承载你回忆的目的地。';

  @override
  String get atlasCountryCopyPlanned => '计划中的新目的地。';

  @override
  String get atlasCountryCopyWishlist => '你想有一天去看的地方之一。';

  @override
  String get atlasCountryCopyEmpty => '你在这个国家的回忆将显示在这里。';

  @override
  String get atlasCountryMetricMemories => '回忆';

  @override
  String get atlasCountryMetricDestinations => '目的地';

  @override
  String get atlasCountryMetricPlaces => '地点';

  @override
  String get memoryDeleteWarning => '这段回忆会在回收站中保留 30 天，在此期间可以恢复。';

  @override
  String get memoryMoveToTrashTitle => '将这段回忆移到回收站？';

  @override
  String get memoryMovedToTrash => '回忆已移到回收站。';

  @override
  String get memoryRestoreFailed => '无法恢复这段回忆。';

  @override
  String get memoryPhotoRemoved => '已从这条回忆中移除照片。';

  @override
  String get memoryPhotoRestoreFailed => '照片无法恢复。';

  @override
  String get memoryDestinationLinkRemoved => '地点关联已移除，目的地关联仍会保留。';

  @override
  String get memoryPlaceLinkRestoreFailed => '无法恢复地点链接。';

  @override
  String get memoryRemovedFromTrip => '已从旅程中移除这条回忆。';

  @override
  String get memoryTripLinkRestoreFailed => '无法恢复行程链接。';

  @override
  String get memoryTripRequired => '请先创建另一趟旅程，再移动这条回忆。';

  @override
  String get memoryMoveToTripTitle => '将回忆移至旅程';

  @override
  String get memoryMoveToTripSubtitle => '可以撤销对回忆所属旅程的更改。';

  @override
  String get memoryTripMoved => '已将回忆移至旅程。';

  @override
  String get memoryTripAssignmentRestoreFailed => '无法恢复行程分配。';

  @override
  String get memoryDeleteFailed => '无法将这段回忆移到回收站。';

  @override
  String get memoryPhotoRemoveFailed => '该照片无法删除。';

  @override
  String get memoryPlaceLinkRemoveFailed => '无法删除地点链接。';

  @override
  String get memoryTripLinkRemoveFailed => '无法删除行程链接。';

  @override
  String get memoryMoveToTripFailed => '无法移动这条回忆。';

  @override
  String get memoryRemoveFromTrip => '从行程中删除';

  @override
  String get memoryMoveToAnotherTrip => '移至另一趟旅程';

  @override
  String get travelBookPageRemoved => '页面已删除。';

  @override
  String get travelBookMovedToTrash => '旅行书已移到回收站。';

  @override
  String get travelBookRestoreFailed => '无法恢复旅行纪念册。';

  @override
  String get travelBookPreparingPdf => '正在准备 PDF...';

  @override
  String exportPdfProgress(Object percent) {
    return '正在导出 PDF… $percent%';
  }

  @override
  String get travelBookDeleteTitle => '将旅行纪念册移到回收站？';

  @override
  String get travelBookDeleteWarning => '旅行纪念册、页面和关联媒体可在 30 天内恢复。原旅程和回忆不会改变。';

  @override
  String get travelBookDeleteFailed => '无法将旅行纪念册移到回收站。';

  @override
  String get backupMemories => '回忆';

  @override
  String backupMemoryCount(int count) {
    return '$count 条回忆';
  }

  @override
  String backupTravelBookCount(int count) {
    return '$count 本旅行纪念册';
  }

  @override
  String get backupInProgress => '正在备份…';

  @override
  String get backupPasswordTitle => '加密备份';

  @override
  String get backupPasswordWarning => '忘记密码的备份无法恢复。';

  @override
  String get backupPasswordRestoreInstruction => '请输入密码以恢复此备份。';

  @override
  String get backupErrorPassword => '此密码与备份不匹配。';

  @override
  String get backupErrorUnsupported => '不支持此备份版本。';

  @override
  String get backupErrorMissing => '找不到所选的备份文件。';

  @override
  String get backupErrorStorage => '没有足够的可用空间来完成此操作。';

  @override
  String get backupErrorCorrupted => '此备份已损坏或不完整。';

  @override
  String get backupErrorGeneric => '无法安全打开此备份。请尝试另一份副本。';

  @override
  String get backupErrorCreateGeneric => '无法创建备份。请重试。';

  @override
  String get backupErrorBusy => '另一个数据操作正在进行中。请稍后重试。';

  @override
  String get backupErrorFileAccess => '无法读取或写入备份文件。请检查文件访问权限和可用存储空间。';

  @override
  String get backupPasswordLabel => '密码';

  @override
  String get backupConfirmPasswordLabel => '确认密码';

  @override
  String get backupPasswordMismatch => '密码不匹配。';

  @override
  String get backupContinue => '继续';

  @override
  String get a11yRevealEntry => '显示密码';

  @override
  String get a11yConcealEntry => '隐藏密码';

  @override
  String get backupProgressPreparing => '正在准备备份...';

  @override
  String get backupProgressAddingDatabase => '添加数据库...';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return '添加 $total 的照片 $current...';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return '添加 $total 的缩略图 $current...';
  }

  @override
  String get backupProgressAddingMetadata => '添加元数据...';

  @override
  String get backupProgressCreatingArchive => '正在创建备份存档...';

  @override
  String get backupProgressComplete => '备份完成。';

  @override
  String get backupProgressDerivingKey => '创建加密密钥...';

  @override
  String get backupProgressEncrypting => '加密备份...';

  @override
  String get backupProgressEncrypted => '加密备份完成。';

  @override
  String get backupProgressReading => '正在读取备份...';

  @override
  String get backupProgressRestoringDatabase => '正在恢复数据库...';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return '正在恢复 $total 的照片 $current...';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return '正在恢复 $total 的缩略图 $current...';
  }

  @override
  String get backupProgressFinalizing => '正在完成恢复...';

  @override
  String get backupProgressRestoreComplete => '恢复完成。';

  @override
  String get backupProgressDecrypting => '正在解密备份...';

  @override
  String get backupProgressVerified => '加密备份已验证。';

  @override
  String get travelMapSearchNewPlaces => '寻找新地点';

  @override
  String get travelMapSwitchTo2d => '切换到 2D 视图';

  @override
  String get travelMapSwitchTo3d => '切换到 3D 视图';

  @override
  String get travelMapResetNorth => '重置为北';

  @override
  String get travelMapFocusMyLocation => '前往我的位置';

  @override
  String get travelMapPlacePinHint => '移动地图以放置图钉。';

  @override
  String get travelMapChoosePlaceTitle => '是这个地方吗？';

  @override
  String get travelMapChoosePlaceBody => '选择地图上显示的地点之一或添加您自己的图钉。';

  @override
  String get commonSaved => '已保存';

  @override
  String get travelMapAtlasDetail => '图集详情';

  @override
  String get backupCreateEncrypted => '创建受密码保护的备份';

  @override
  String get memoryRemovePhoto => '从回忆中移除照片';

  @override
  String get tripCoverChanged => '已更换旅程封面。';

  @override
  String get tripCoverChangeFailed => '无法更改旅行封面。';

  @override
  String get tripCoverRemoved => '已移除旅程封面。';

  @override
  String get tripCoverRemoveFailed => '无法移除旅程封面。';

  @override
  String get tripMovedToTrash => '旅行已移到回收站，回忆仍保留在归档中。';

  @override
  String get tripRestoreFailed => '无法恢复旅行。';

  @override
  String get tripDeleteFailed => '无法将旅程移到回收站。';

  @override
  String get tripRemoveCover => '移除旅程封面';

  @override
  String poiTrashWarning(Object name) {
    return '$name 将在废纸篓中保留 30 天。回忆会保留与目的地的关联，且不会删除任何照片。';
  }

  @override
  String get poiMovedToTrash => '该位置已移至垃圾箱。';

  @override
  String get poiRestoreFailed => '无法恢复这个地点。';

  @override
  String get poiDeleteFailed => '无法将地点移到回收站。';

  @override
  String get poiVisitsTitle => '到访记录';

  @override
  String get poiVisitsSubtitle => '可以修改日期或移除手动记录的到访。';

  @override
  String get poiVisitFromMemory => '来自回忆';

  @override
  String get poiVisitManual => '手动记录的到访';

  @override
  String get poiEditVisitDate => '修改到访日期';

  @override
  String get poiRemoveVisit => '移除到访记录';

  @override
  String get poiVisitUpdated => '已更新到访记录。';

  @override
  String get poiVisitUpdateFailed => '无法更新到访记录。';

  @override
  String get poiPhotoUnavailable => '照片不可用';

  @override
  String get memoryRemoveSpecificPlace => '移除地点';

  @override
  String get restoreRecoveryBlockedMessage => '恢复操作需要处理。你的数据是安全的。请在打开应用前重试。';

  @override
  String get appearanceTitle => '外观';

  @override
  String get appearanceSubtitle => '选择 Travel Archive 的外观。';

  @override
  String get themeSystemDefault => '系统默认';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get offlineDestinationDownload => '下载供离线使用';

  @override
  String get offlineDestinationZoom => '最高缩放至 13 级';

  @override
  String offlineDestinationTiles(int count) {
    return '$count 个地图图块';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return '约 $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse => '将重复使用之前缓存的地图数据。实际网络使用量可能低于地图总大小。';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return '下载 $destination 的离线地图';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return '下载 $destination 供离线使用';
  }

  @override
  String get offlineMapFixedZoom => '包含目的地及周边详情';

  @override
  String offlineMapTileCount(int count) {
    return '$count 个地图瓦片';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return '约 $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown => '无法读取可用存储空间';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return '可用存储空间：$bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning => '此目的地范围较大，请确认后再下载。';

  @override
  String get offlineMapCacheReuse => '将重复使用以前缓存的地图数据。实际网络用量可能低于地图总大小。';

  @override
  String offlineMapNetworkState(String network) {
    return '网络：$network';
  }

  @override
  String get offlineMapAllowMobileData => '允许此下载使用移动数据';

  @override
  String get offlineMapWifiDefault => '默认仅使用 Wi-Fi。';

  @override
  String get offlineMapNetworkWifi => 'Wi-Fi';

  @override
  String get offlineMapNetworkMobile => '移动数据';

  @override
  String get offlineMapNetworkOffline => '无连接';

  @override
  String get offlineMapNetworkUnknown => '网络状态不可用';

  @override
  String offlineMapProgress(int completed, int required) {
    return '已下载 $completed/$required';
  }

  @override
  String get offlineMapCancel => '取消下载';

  @override
  String get offlineMapDownloadAction => '下载以供离线使用';

  @override
  String get offlineMapErrorInvalidBounds => '此目的地不支持离线使用。';

  @override
  String get offlineMapErrorRegionTooLarge => '无法完整保存此目的地供离线使用。';

  @override
  String get offlineMapErrorTileLimit => '此下载超过了离线瓦片安全限制。';

  @override
  String get offlineMapErrorStorage => '没有足够的可用存储空间来完成此下载。';

  @override
  String get offlineMapErrorWifi => '请连接 Wi-Fi 或允许使用移动数据。';

  @override
  String get offlineMapErrorNetwork => '下载此地图需要网络连接。';

  @override
  String get offlineMapErrorProviderDisabled => '地图下载暂时不可用，请稍后重试。';

  @override
  String get offlineMapErrorProviderUnavailable => '地图下载服务暂时不可用，请稍后重试。';

  @override
  String get offlineMapErrorRepair => '请先修复此地图再使用。';

  @override
  String get offlineMapErrorPartial => '只有一个地图主题已准备好。请修复下载以完成另一个主题。';

  @override
  String get offlineMapErrorDelete => '无法删除已下载的地图。请重试。';

  @override
  String get offlineMapErrorDownload => '无法下载地图。请重试。';

  @override
  String get offlineMapSettingsTitle => '离线地图';

  @override
  String get offlineMapSettingsEmpty => '尚未下载任何目的地。';

  @override
  String get offlineMapPause => '暂停';

  @override
  String get offlineMapResume => '继续';

  @override
  String get offlineMapRepair => '修复';

  @override
  String get offlineMapStateDownloaded => '已下载';

  @override
  String get offlineMapStateDownloading => '正在下载';

  @override
  String get offlineMapStatePaused => '已暂停';

  @override
  String get offlineMapStateNeedsRepair => '需要修复';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return '浅色：$light · 深色：$dark';
  }

  @override
  String get offlineMapThemeReady => '已就绪';

  @override
  String get offlineMapThemeMissing => '需要修复';

  @override
  String offlineMapLastValidated(String date) {
    return '上次检查：$date';
  }

  @override
  String get offlineMapOutsideCoverage => '您位于已下载地图区域之外。';

  @override
  String get offlineMapReturnToCoverage => '返回已下载区域';

  @override
  String get offlineMapChooseDestinationAction => '选择要下载的目的地';

  @override
  String get offlineMapChooseDestinationTitle => '选择目的地';

  @override
  String get offlineMapChooseDestinationSubtitle => '选择国家/地区或搜索目的地。';

  @override
  String get offlineMapSearchDestinationHint => '搜索目的地或国家/地区';

  @override
  String get offlineMapNoDestinationsFound => '未找到目的地。';

  @override
  String get onThisDayRemindersTitle => '这一天提醒';

  @override
  String get onThisDayRemindersOff => '提醒已关闭。';

  @override
  String get onThisDayRemindersActive => '提醒已在此设备上安排。';

  @override
  String get notificationModeOff => '关闭';

  @override
  String get notificationModeHighlights => '精选';

  @override
  String get notificationModeEveryMatchingDay => '每个匹配日期';

  @override
  String get notificationShowDetails => '在通知中显示“这一天”标签';

  @override
  String get notificationPrivacyDescription => '记忆、地点、笔记、照片和位置详情永远不会显示在锁屏上。';

  @override
  String get notificationReminderTime => '提醒时间';

  @override
  String get notificationPermissionDenied => '请在“设置”中开启通知，以使用提醒功能。';

  @override
  String get notificationChannelName => 'Travel Archive 提醒';

  @override
  String get notificationChannelDescription => '此设备上的私密回忆提醒';

  @override
  String get offlineMapThemeChoiceTitle => '要下载的地图主题';

  @override
  String get offlineMapThemeChoiceLight => '浅色';

  @override
  String get offlineMapThemeChoiceDark => '深色';

  @override
  String get offlineMapThemeChoiceBoth => '浅色和深色';

  @override
  String get offlineMapThemeNotSelected => '未选择';

  @override
  String get offlineMapDownloadsTitle => '已下载的地图';

  @override
  String get offlineMapDownloadsSubtitle => '已保存在此设备上的目的地地图';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已下载 $count 个目的地',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => '回收站';

  @override
  String get trashEmptyBody => '已删除的内容会在此保留30天，之后将被永久删除。';

  @override
  String get trashRestore => '恢复';

  @override
  String get trashDeletePermanently => '永久删除';

  @override
  String get trashEmpty => '清空回收站';

  @override
  String get trashPermanentDeleteMessage => '此操作无法撤销。';

  @override
  String get trashRestored => '内容已恢复。';

  @override
  String get trashDeleted => '回收站已清空。';

  @override
  String get trashItemDeleted => '内容已永久删除。';

  @override
  String get trashDeleteBlocked => '由于无法安全验证此内容，未删除任何内容。';

  @override
  String get trashDeleteRecovery => '暂时无法永久删除内容。';

  @override
  String get trashEmptyPartial => '部分内容已永久删除。';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选择 $count 项',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => '取消全选';

  @override
  String get trashSelectAll => '全选';

  @override
  String get trashSelect => '选择';

  @override
  String get trashMoreOptions => '更多选项';

  @override
  String trashRestorePartial(int restored, int failed) {
    return '已恢复：$restored · 未恢复：$failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已恢复 $count 项',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '永久删除 $count 项？',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage => '这些项目将从设备中移除且无法恢复。';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '永久删除回收站中的 $count 个项目？',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage => '废纸篓中的所有内容将从此设备永久移除。此操作无法撤销。';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已永久删除 $count 项',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '已删除 $deleted 项',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '回收站仍有 $remaining 项',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '回收站中有 $count 项',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary => '项目会在 30 天后永久删除。在此之前可随时恢复。';

  @override
  String get trashEmptyTitle => '废纸篓为空';

  @override
  String get trashRecoveryRequired => '需要恢复';

  @override
  String get trashPendingPermanentDeletion => '等待永久删除';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '还剩 $count 天',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => '回忆';

  @override
  String get trashKindPhoto => '照片';

  @override
  String get trashKindTrip => '旅程';

  @override
  String get trashKindPlace => '地点';

  @override
  String get trashKindTravelBook => '旅行纪念册';

  @override
  String get trashKindTravelBookPage => '旅行纪念册页面';

  @override
  String get trashKindUnknown => '未知项目';

  @override
  String get trashUntitledMemory => '未命名回忆';

  @override
  String get trashUntitledPhoto => '未命名照片';

  @override
  String get trashUntitledTrip => '未命名旅程';

  @override
  String get trashUntitledPlace => '未命名地点';

  @override
  String get trashUntitledTravelBook => '未命名旅行纪念册';

  @override
  String get trashUntitledTravelBookPage => '未命名旅行纪念册页面';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return '删除 $destination 的地图？';
  }

  @override
  String get offlineMapDeleteActiveMessage => '当前下载将停止，离线地图数据也会从此设备移除。';

  @override
  String get offlineMapDeleteMessage => '此目的地的离线地图数据将从设备中移除。你以后可以重新下载。';

  @override
  String get offlineMapDeleteAction => '删除地图';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get offlineMapStoredOnDevice => '所选目的地范围仅保存在此设备上，供离线使用。';

  @override
  String get travelBookFieldStats => '旅程事实';

  @override
  String get travelBookFieldChapterTitle => '地点标题';

  @override
  String get travelBookFieldChapterDate => '地点日期';

  @override
  String get travelBookFieldChapterStats => '地点信息';

  @override
  String get travelBookFieldChapterSummary => '地点故事';

  @override
  String get travelBookFieldAttribution => '来源';

  @override
  String get travelBookFieldBrandName => '应用程序名称';

  @override
  String get travelBookFieldBookType => '书标';

  @override
  String get travelBookStudioSource => '故事';

  @override
  String get travelBookStudioPage => '页';

  @override
  String get travelBookStudioBook => '书';

  @override
  String get travelBookStudioPreview => '预览';

  @override
  String get travelBookStudioStoryboard => '所有页面';

  @override
  String get travelBookStudioDuplicatePage => '复制页面';

  @override
  String get travelBookStudioDraftChanged => '更改已保存·预览需要更新';

  @override
  String get travelBookStudioPreviewReady => '更改已保存 · 预览已准备就绪';

  @override
  String get travelBookStudioEditPage => '编辑页面';

  @override
  String get travelBookStudioPageActions => '页面操作';

  @override
  String get travelBookStudioNoMemories => '没有可用的原始回忆。';

  @override
  String get travelBookStudioIncluded => '包含';

  @override
  String get travelBookStudioExcluded => '排除';

  @override
  String get travelBookStudioBookStyle => '页面风格';

  @override
  String get travelBookStudioBookStyleDescription => '更改了整本书的版式、间距和照片处理。';

  @override
  String get travelBookStudioColorMoodDescription => '无需重新排列页面即可更改强调色和封面调色板。';

  @override
  String get travelBookStudioArrangeMemoryPages => '选择照片并排列页面';

  @override
  String get travelBookStudioPhotoSelectionHint => '点击照片可将其添加到书中或将其从书中删除。';

  @override
  String get travelBookStudioPageDistribution => '页面分配';

  @override
  String get travelBookStudioPageDistributionHint =>
      '选择分割，然后点击照片以对其进行精确移动或重新排序。';

  @override
  String get travelBookStudioApplyPagePlan => '应用和更新页面';

  @override
  String get travelBookStudioMovePhotoHere => '移至此处';

  @override
  String get travelBookStudioSelectedPhotoActions => '所选照片';

  @override
  String get travelBookStudioEarlier => '早些时候';

  @override
  String get travelBookStudioLater => '稍后';

  @override
  String get travelBookStudioPreviousPage => '上一页';

  @override
  String get travelBookStudioNextPage => '下一页';

  @override
  String get travelBookStudioMoveToNewPage => '移至新页面';

  @override
  String get travelBookStudioArrangePhotos => '整理照片';

  @override
  String get travelBookStudioBookDetails => '书籍详细信息';

  @override
  String get travelBookStudioBookDetailsDescription => '作者、封面颜色、故事正文和最后一页';

  @override
  String get travelBookStudioPageStructure => '书籍结构';

  @override
  String get travelBookStudioDuplicateFailed => '无法复制该页面。';

  @override
  String get travelBookStudioExportCancelled => 'PDF 导出已取消';

  @override
  String get travelBookEditorSaved => '已保存';

  @override
  String get travelBookEditorUpdating => '正在更新书籍...';

  @override
  String get travelBookEditorUpdateFailed => '无法更新预览';

  @override
  String get travelBookEditorLayout => '布局';

  @override
  String get travelBookEditorContent => '内容';

  @override
  String get travelBookEditorAppearance => '外观';

  @override
  String get travelBookEditorPages => '页数';

  @override
  String get travelBookEditorExport => '导出';

  @override
  String get travelBookEditorCompatibleLayouts => '此页面的布局';

  @override
  String get travelBookEditorNoAlternateLayouts => '这是最适合这些照片的版式。';

  @override
  String get travelBookEditorRecommended => '推荐';

  @override
  String get travelBookEditorApplyLayout => '使用布局';

  @override
  String get travelBookEditorPageStyle => '页面样式';

  @override
  String get travelBookEditorAccentColor => '强调色';

  @override
  String get travelBookEditorBackground => '背景';

  @override
  String get travelBookEditorCoverPhoto => '封面照片';

  @override
  String get travelBookEditorBookOrganizerHint => '整章移动回忆，其他页面可单独移动。';

  @override
  String get travelBookEditorMemoryChapters => '回忆章节';

  @override
  String get travelBookEditorManualPages => '已添加页面';

  @override
  String get travelBookEditorFixedPage => '固定书籍章节';

  @override
  String get travelBookEditorAddedPage => '新增书籍章节';

  @override
  String get travelBookEditorSelectPhoto => '选择照片';

  @override
  String get travelBookEditorEditEnding => '编辑结局';

  @override
  String get travelBookEditorRemoveEnding => '删除结束页';

  @override
  String get travelBookEditorAddEnding => '添加结束页';

  @override
  String get travelBookEditorEndingPageDescription => '可随时编辑的结尾感想。';

  @override
  String get travelBookEditorMapPagesTitle => '旅程地图';

  @override
  String get travelBookEditorMapPagesSubtitle => '有位置数据时添加概览地图。';

  @override
  String get travelBookEditorPhotoHero => '设为主图';

  @override
  String get travelBookEditorPhotoExclude => '从书中删除';

  @override
  String get travelBookEditorKeepOneMemory => '一本游记，至少要有一个记忆';

  @override
  String get travelBookEditorMemoryRemoved => '回忆已从书中移除';

  @override
  String get travelBookEditorRemoveMemoryTitle => '移除这段回忆？';

  @override
  String get travelBookEditorRemoveMemorySubtitle => '相关页面将移出本书，回忆和照片仍保留在归档中。';

  @override
  String get travelBookEditorPageTools => '页面工具';

  @override
  String get travelBookEditTitle => '标题';

  @override
  String get travelBookEditDate => '日期';

  @override
  String get travelBookEditLocation => '地点';

  @override
  String get travelBookEditStory => '故事';

  @override
  String get travelBookEditCover => '编辑封面';

  @override
  String get travelBookCoverSubtitle => '副标题';

  @override
  String get travelBookCoverYear => '年份';

  @override
  String get travelBookAddTextPageTitle => '正文页';

  @override
  String get travelBookAddTextPageSubtitle => '在回忆章节之间添加自由文本。';

  @override
  String get travelBookAddTextPageDialogTitle => '新文本页';

  @override
  String get travelBookAddTextPageDialogHint => '写下您的文字';

  @override
  String get travelBookAddCoverPageSubtitle => '恢复书籍封面。';

  @override
  String get travelBookAddSummaryPageSubtitle => '恢复旅行统计页面。';

  @override
  String get travelBookEditorBookUpdated => '书籍已更新';

  @override
  String get travelBookPreviewZoomIn => '放大';

  @override
  String get travelBookPreviewZoomOut => '缩小';

  @override
  String get travelBookMoveEarlier => '向左移动';

  @override
  String get travelBookMoveLater => '向右移动';

  @override
  String get travelBookMoveToPreviousPage => '上一页';

  @override
  String get travelBookMoveToNextPage => '下一页';

  @override
  String get travelBookMoveToNewPage => '新页面';

  @override
  String get travelBookLibraryContinue => '继续';

  @override
  String get travelBookLibraryDuplicate => '复制书籍';

  @override
  String get travelBookLibraryLastEdited => '最后编辑';

  @override
  String get travelBookExportPreflightReady => '准备导出为 PDF';

  @override
  String get travelBookExportPreflightStale => '预览将在导出前更新';

  @override
  String get travelBookStudioCoverColorSand => '沙色';

  @override
  String get travelBookStudioCoverColorWarmWhite => '暖白';

  @override
  String get travelBookStudioCoverColorMist => '雾色';

  @override
  String get travelBookStudioCoverColorSage => '鼠尾草绿';

  @override
  String get travelBookStudioCoverColorStone => '石色';

  @override
  String get travelBookStudioCoverColorMidnight => '午夜蓝';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return '$title 副本';
  }

  @override
  String get poiCategoryHistoricSite => '历史遗址';

  @override
  String get poiCategoryArchaeologicalSite => '考古遗址';

  @override
  String get poiCategoryMonument => '纪念碑与纪念地';

  @override
  String get poiCategoryCastle => '城堡与宫殿';

  @override
  String get poiCategoryHeritageSite => '文化遗产地';

  @override
  String get poiCategoryMuseum => '博物馆';

  @override
  String get poiCategoryArtsCulture => '艺术与文化';

  @override
  String get poiCategoryTheatre => '剧院与表演艺术';

  @override
  String get poiCategoryReligious => '宗教场所';

  @override
  String get poiCategoryNaturalSite => '自然';

  @override
  String get poiCategoryPark => '公园与花园';

  @override
  String get poiCategoryViewpoint => '观景点';

  @override
  String get poiCategoryPublicSquare => '广场与公共空间';

  @override
  String get poiCategoryLandmark => '地标';

  @override
  String get poiCategoryMarket => '市集';

  @override
  String get poiCategoryFood => '餐饮';

  @override
  String get poiCategoryActivity => '活动与景点';

  @override
  String get poiCategoryOther => '其他';

  @override
  String get countryDestinationAndPlaceSearchHint => '搜索目的地或地点';

  @override
  String get poiVisitStatusTitle => '游览状态';

  @override
  String get commonContinue => '继续';

  @override
  String get commonSearch => '搜索';

  @override
  String get commonNoResults => '没有结果';

  @override
  String get commonClear => '清除';

  @override
  String get commonSelectAll => '全选';

  @override
  String get memoriesFutureNoteBody => '你的回忆、照片、旅程、旅行纪念册和统计会汇集在一个私密档案中。';

  @override
  String get travelBookSourcePickerTitle => '创建旅行书';

  @override
  String get travelBookSourcePickerHeadline => '这本书要讲述什么？';

  @override
  String get travelBookSourcePickerSubtitle => '按旅程、日期范围、国家/地区、目的地或自定义选择回忆。';

  @override
  String get travelBookSourceTripTitle => '来自一次旅程';

  @override
  String get travelBookSourceTripSubtitle => '使用已归入同一旅程的回忆。';

  @override
  String get travelBookSourceDateRangeTitle => '来自日期范围';

  @override
  String get travelBookSourceDateRangeSubtitle => '汇集两个日期之间记录的所有回忆。';

  @override
  String get travelBookSourceDestinationTitle => '来自国家/地区或目的地';

  @override
  String get travelBookSourceDestinationSubtitle => '使用关联到同一国家/地区或目的地的回忆创建旅行书。';

  @override
  String get travelBookSourceMemoriesTitle => '来自所选回忆';

  @override
  String get travelBookSourceMemoriesSubtitle => '从不同旅程、日期和地点中手动选择回忆。';

  @override
  String get travelBookSourceChooseTrip => '选择旅程';

  @override
  String get travelBookSourceChooseDestination => '选择国家/地区或目的地';

  @override
  String get travelBookSourceChooseMemories => '选择回忆';

  @override
  String get travelBookSourceNoTripsTitle => '还没有旅程';

  @override
  String get travelBookSourceNoTripsMessage => '请先创建旅程，或使用日期范围、地点或所选回忆。';

  @override
  String get travelBookSourceNoMemoriesTitle => '没有可用回忆';

  @override
  String get travelBookSourceNoMemoriesMessage => '创建旅行纪念册前请至少添加一条回忆。';

  @override
  String get travelBookSourceNoDestinationsTitle => '暂无目的地';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      '当回忆关联到国家/地区或目的地后，即可按地点创建旅行书。';

  @override
  String get travelBookEditorPrimaryToolsTitle => '编辑旅行纪念册';

  @override
  String get travelBookEditorPrimaryToolsSubtitle => '从最常用的操作开始。';

  @override
  String get travelBookEditorEditContent => '编辑内容';

  @override
  String get travelBookEditorThemeTool => '选择主题';

  @override
  String get shareMapCustomize => '自定义';

  @override
  String get shareMapPresetSection => '预设';

  @override
  String get shareMapPresetBalanced => '均衡';

  @override
  String get shareMapPresetClean => '简洁';

  @override
  String get shareMapPresetStory => '故事';

  @override
  String get backupCloudTitle => '保存到云端或文件';

  @override
  String get backupCloudBody =>
      'Travel Archive 会创建加密的 .mmbak 文件，你可在系统选择器中选择 Drive、iCloud、OneDrive、设备文件夹或其他提供方。';

  @override
  String get backupCloudCreateEncrypted => '创建加密备份';

  @override
  String get backupCreateNewEncrypted => '创建新的加密备份';

  @override
  String get backupCloudSaveAction => '保存到云端或文件';

  @override
  String get backupPlainZipTitle => '创建未加密 ZIP';

  @override
  String get backupPlainZipSubtitle => '仅在需要兼容旧导入格式时使用，获得该文件的人都能读取其中内容。';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '这一天的 $count 条回忆',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceDateRangeName(String end, String start) {
    return '$start 至 $end';
  }

  @override
  String travelBookSourceSelectedMemoriesName(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '已选择 $count 条回忆',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories 段回忆',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos 张照片',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String travelBookSourceMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 条回忆',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '已选择 $count 条';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '$photoCount 张回忆照片',
    );
    return '$poiName，$_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => '打开回忆';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return '$entityName指南';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return '$entityName的目的地';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return '$entityName的地点';
  }

  @override
  String get commonMoveToTrash => '移到回收站';

  @override
  String get countryDestinationsLoadingSubtitle => '正在加载目的地。';

  @override
  String get drilldownEmptyMemorySubtitle => '添加回忆后即可在这里查看。';

  @override
  String get drilldownEmptyVisitedSubtitle => '将目的地标记为去过后即可在这里查看。';

  @override
  String get drilldownEmptyPlannedSubtitle => '将目的地加入计划后即可在这里查看。';

  @override
  String get drilldownEmptyWishlistSubtitle => '将目的地存入愿望清单后即可在这里查看。';

  @override
  String get memoryDetailUnavailableSubtitle => '它可能已被移除或不再可用。';

  @override
  String get galleryLoadingSubtitle => '正在准备你的照片。';

  @override
  String get homeSuggestionImportCta => '选择照片';

  @override
  String get homeSuggestionDraftCta => '继续';

  @override
  String get homeSuggestionLastPlaceCta => '打开地点';

  @override
  String get homeSuggestionTravelBookCta => '打开纪念册';

  @override
  String get searchMemoriesLabel => '回忆';

  @override
  String poiStatusWishlistAdded(String name) {
    return '已将$name添加到愿望清单。';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return '已将$name从愿望清单中移除。';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return '已将$name添加到计划。';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return '已将$name从计划中移除。';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count条回忆',
    );
    return '$_temp0';
  }

  @override
  String archivePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count张照片',
    );
    return '$_temp0';
  }

  @override
  String archiveTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count次旅行',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count本书',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => '搜索范围';

  @override
  String get welcomeExplore => '先逛一逛';

  @override
  String get welcomeRestore => '恢复备份';

  @override
  String get firstMemoryTitle => '你的第一段回忆';

  @override
  String get firstMemorySubtitle => '一个瞬间，一个铭记它的地方。';

  @override
  String get firstMemoryWhere => '发生在哪里？';

  @override
  String get firstMemorySaved => '第一段回忆已保存';

  @override
  String get tourDiscover => '探索';

  @override
  String get tourCollect => '珍藏';

  @override
  String get tourRelive => '重温';

  @override
  String get tourDiscoverTitle => '值得探索的\n大千世界。';

  @override
  String get tourDiscoverBody => '在地图集中探索国家、城市与地点。无论近在身边还是远在天边，都能发现新的目的地。';

  @override
  String get tourCollectTitle => '你的足迹。\n你的故事。';

  @override
  String get tourCollectBody => '标记去过和想去的地方。将照片和笔记保存在你的个人地图与档案中。';

  @override
  String get tourReliveTitle => '把一段旅程\n变成一本纪念。';

  @override
  String get tourReliveBody => '将回忆汇成旅行书。设计页面，导出为 PDF，珍藏或分享。';

  @override
  String get tourNext => '继续';

  @override
  String get tourStart => '开始探索';

  @override
  String get tourSample => '示例预览';

  @override
  String get tourSampleTitle => '卡帕多奇亚的清晨';

  @override
  String get tourSampleNote => '热气球随着朝阳升起。我们静静地看了许久。';

  @override
  String get tourBookLabel => '旅行书';

  @override
  String get tourReplay => '了解 Travel Archive';

  @override
  String get aboutPoweredByFlutter => '使用 Flutter 开发';

  @override
  String get importPhotoAccessSettings => '照片访问设置';

  @override
  String get importPhotoAccessDenied => '照片访问已关闭。你可以在设置中更改，也可以返回应用创建不含照片的回忆。';

  @override
  String get importPhotoAccessRestricted => '此设备限制了照片访问。你可以返回应用创建不含照片的回忆。';

  @override
  String get importPhotoAccessUnavailable => '无法检查照片访问状态。请重试。';
}

// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class MemoryMapLocalizationsJa extends MemoryMapLocalizations {
  MemoryMapLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get backupFileNameLabel => '自分のバックアップ';

  @override
  String get travelBookPageBackgroundTitle => '背景色';

  @override
  String get travelBookPageBackgroundHelp => 'ブックのすべてのページの背景色を設定します。';

  @override
  String get travelBookTextColorTitle => '文字色';

  @override
  String get travelBookTextColorHelp => 'コントラストが低い組み合わせでは、保存前に警告が表示されます。';

  @override
  String get travelBookCustomColorLabel => 'カスタムカラー';

  @override
  String get travelBookTextContrastBlocked =>
      'この文字色と背景色の組み合わせは読みにくいため、コントラストを高くしてください。';

  @override
  String get travelBookTextContrastUseAnyway => 'このまま選択';

  @override
  String get travelBookTextContrastWarningTitle => '文字のコントラストが低い';

  @override
  String get travelBookTextContrastWarningBody =>
      'この色はプレビュー、PDF、印刷で読みにくい場合があります。続行すると、選択した色がそのまま使用されます。';

  @override
  String get travelBookEditorShowStepTextTitle => '写真のみ表示';

  @override
  String get travelBookEditorShowStepTextSubtitle => '思い出のページに写真のみを表示します。';

  @override
  String get travelBookEditorShowWeatherTitle => '天気を表示';

  @override
  String atlasCountCountries(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'か国',
    );
    return '$_temp0';
  }

  @override
  String atlasCountDestinations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'か所の旅行先',
    );
    return '$_temp0';
  }

  @override
  String atlasCountPlaces(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'か所のスポット',
    );
    return '$_temp0';
  }

  @override
  String get importPhotoLocationPermissionMissing =>
      '場所の自動提案には、写真の位置情報へのアクセス許可が必要です。';

  @override
  String get aboutTitle => 'Travel Archive について';

  @override
  String get aboutEyebrow => 'プライベート、ローカル、あなたのもの';

  @override
  String get aboutHeroTitle => '訪れた場所が、あなたの物語に。';

  @override
  String get aboutHeroBody =>
      'Travel Archiveは、発見した場所と写真や思い出をひとつにまとめます。自分だけの地図を作り、旅を振り返り、思い出をあなただけの旅の本にしましょう。';

  @override
  String get aboutPromiseBody => '新しい地図やオンラインの場所情報の取得にはインターネット接続が必要です。';

  @override
  String get aboutTrustSectionTitle => '思い出の管理はあなたの手に';

  @override
  String get aboutNoAccountTitle => 'アカウント不要';

  @override
  String get aboutNoAccountBody => 'アカウントの作成やメールアドレスの登録なしで使えます。';

  @override
  String get aboutNoTrackingTitle => '広告なし';

  @override
  String get aboutNoTrackingBody => '広告を表示せず、広告目的の行動プロファイルも作成しません。';

  @override
  String get aboutOfflineFirstTitle => 'オフラインでも一緒に';

  @override
  String get aboutOfflineFirstBody =>
      '保存した思い出、旅行、本はインターネットなしで開けます。ダウンロードした地図もオフラインで使えます。';

  @override
  String get aboutDataStorageTitle => '思い出は端末に保存';

  @override
  String get aboutDataStorageBody =>
      '思い出や追加した写真はお使いの端末に保存されます。私たちのサーバーにアーカイブを保管することはありません。';

  @override
  String get aboutBackupTitle => 'バックアップ先も自分で選択';

  @override
  String get aboutBackupBody => '暗号化バックアップは端末上で作成されます。保存先を決めるのはあなただけです。';

  @override
  String get aboutRecoveryNoteTitle => 'バックアップを保管してください';

  @override
  String get aboutRecoveryNoteBody =>
      'アカウントがないため、サーバーからアーカイブを復元することはできません。機種変更やアプリ削除の前にバックアップしてください。';

  @override
  String get aboutInformationSectionTitle => '情報とサポート';

  @override
  String get aboutWebsite => 'ウェブサイト';

  @override
  String get aboutPrivacyRequests => 'プライバシーに関するお問い合わせ';

  @override
  String get aboutPrivacyPolicy => 'プライバシーポリシー';

  @override
  String get aboutTerms => '利用規約';

  @override
  String get aboutOpenSourceLicenses => 'ライセンス';

  @override
  String get aboutSupport => 'アプリのサポート';

  @override
  String get aboutLegalNotConfigured => '一般公開版と同時に提供予定';

  @override
  String get aboutLegalUnavailableBadge => '未公開';

  @override
  String get aboutSupportUnavailableTitle => 'サポート情報をコピーしました';

  @override
  String get aboutSupportUnavailableMessage => 'アプリのバージョンをお問い合わせ内容に貼り付けてください。';

  @override
  String aboutVersionBuild(String version, String build) {
    return 'バージョン $version · ビルド $build';
  }

  @override
  String get addMemoryAddTagHint => 'タグを追加...';

  @override
  String get addMemoryCamera => 'カメラ';

  @override
  String get addMemoryChangeDate => '変更';

  @override
  String get addMemoryDetailsSection => '詳細';

  @override
  String get addMemoryContentRequired => 'この思い出を保存するには、メモまたは写真を追加してください。';

  @override
  String addMemoryError(Object error) {
    return 'エラー: $error';
  }

  @override
  String get addMemoryGallery => 'フォトライブラリ';

  @override
  String get addMemoryNoteHint => '思い出やメモ、気持ちを書いてみましょう...';

  @override
  String get addMemoryPhotoHelper => '写真を1枚以上追加すると、この記録がより充実します。';

  @override
  String get addMemoryPhotoWillBeRemoved => '保存すると、この写真は削除されます。';

  @override
  String get addMemoryPhotos => '写真';

  @override
  String get addMemoryRating => '評価';

  @override
  String get memoryDetailNotesSection => 'メモ';

  @override
  String get memoryDetailRating => '評価';

  @override
  String get addMemorySave => '保存';

  @override
  String get addMemorySaved => '思い出を保存しました！';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '重複した写真を$count枚スキップしました。',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => 'この下書きを残しますか？';

  @override
  String get addMemoryUnsavedBody => 'まだ保存されていない変更があります。';

  @override
  String get addMemoryKeepDraft => '下書きを残す';

  @override
  String get addMemoryDiscardChanges => '変更を破棄';

  @override
  String get addMemorySelectedLocation => '選択した場所';

  @override
  String get addMemoryStorySection => 'ストーリー';

  @override
  String get addMemorySubtitle => '詳細を整えて、この思い出を地図に残しましょう。';

  @override
  String get addMemorySuggestedTags => 'おすすめタグ';

  @override
  String get addMemoryTagsSection => 'タグ';

  @override
  String get addMemoryTitle => '思い出を保存';

  @override
  String get addMemoryTitleHint => 'タイトル';

  @override
  String get addPoiAdded => '場所を追加しました！';

  @override
  String get addPoiCategory => 'カテゴリ';

  @override
  String get addPoiCategorySelect => 'カテゴリーを選択';

  @override
  String get addPoiCoordinatesHint => '有効な緯度と経度を入力してください。';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      '座標は選択した旅行先の範囲内にある必要があります。';

  @override
  String get addPoiCoordinatesSuggestion => 'おすすめ: Google マップから座標をコピーできます。';

  @override
  String get addPoiCoordinatesTitle => '座標';

  @override
  String get addPoiLatitude => '緯度';

  @override
  String get addPoiLongitude => '経度';

  @override
  String get addPoiNameHint => '例: お気に入りのカフェ';

  @override
  String get addPoiNameLabel => '場所の名前 *';

  @override
  String get addPoiNameRequired => '先に場所の名前を入力してください。';

  @override
  String get addPoiTitle => '新しい場所を追加';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => 'バックアップ内容';

  @override
  String get backupContentsSummary => 'すべての思い出、写真、旅、旅行記が含まれます。';

  @override
  String get backupCreate => 'バックアップを作成';

  @override
  String get backupCreateNew => '新しいバックアップを作成';

  @override
  String get backupCreated => 'バックアップを作成しました';

  @override
  String get backupDatabase => 'データベース';

  @override
  String get backupDatabaseValue => 'すべての思い出と場所';

  @override
  String get backupEstimatedSize => '推定サイズ';

  @override
  String get backupFailed => 'バックアップに失敗しました';

  @override
  String get backupSave => 'ファイルに保存';

  @override
  String get backupSaved => 'バックアップを保存しました';

  @override
  String get backupSaveFailed => 'バックアップを保存できませんでした。';

  @override
  String backupFiles(int count) {
    return '写真 $count 枚';
  }

  @override
  String get backupInfo => '思い出や写真のローカルバックアップを作成します。端末に保存するか、安全な場所へ共有してください。';

  @override
  String get backupHeroTitle => '思い出をそばに';

  @override
  String get backupHeroBody => 'バックアップはこの端末で作成されます。共有を選ぶまで、どこにも送信されません。';

  @override
  String get backupLocalOnly => 'バックアップは、共有するまでこの端末に保存されます。';

  @override
  String get backupSecurityTitle => 'パスワードで保護';

  @override
  String get backupSecuritySubtitle => '自分だけが知るパスワードでこのバックアップを暗号化します。';

  @override
  String get backupRestoreSectionTitle => '思い出を移す';

  @override
  String get backupRestoreSectionSubtitle =>
      '別の端末から .zip またはパスワード保護された .mmbak ファイルを選択します。';

  @override
  String get backupCancelledTitle => 'バックアップを中止しました';

  @override
  String get backupCancelledBody => 'バックアップは作成されませんでした。準備ができたら、もう一度試せます。';

  @override
  String get backupEstimateUnavailable => '現在、バックアップのサイズを見積もれません。';

  @override
  String backupInvalid(Object error) {
    return '無効なバックアップです: $error';
  }

  @override
  String get backupNotesBody =>
      '• バックアップには思い出、写真、旅のデータが含まれます\n• 2つ目の保管用として、ZIP をクラウドにも保存しておくと安心です\n• 読み込みや復元を行うと、現在のデータは置き換えられます\n• 共有するまではバックアップは端末内にだけ保存されます';

  @override
  String get backupNotesTitle => 'メモ';

  @override
  String get backupPhotos => '写真';

  @override
  String get backupRestoreButton => 'バックアップを復元';

  @override
  String get backupEncryptedSummary => 'このバックアップを開くにはパスワードが必要です。忘れると復元できません。';

  @override
  String get backupRestoreComplete => '復元が完了しました';

  @override
  String get backupRestoreConfirmTitle => 'バックアップを復元しますか？';

  @override
  String get backupRestoreDone => 'バックアップを正常に統合しました。現在のデータは保持されています。';

  @override
  String backupRestoreExported(Object date) {
    return '書き出し日時: $date';
  }

  @override
  String get backupRestoreFailed => '復元に失敗しました';

  @override
  String backupRestorePhotos(int count) {
    return '写真: $count';
  }

  @override
  String backupRestoreSize(Object size) {
    return 'サイズ: $size';
  }

  @override
  String get backupRestoreStarting => '復元を開始しています...';

  @override
  String backupRestoreSummary(int count) {
    return '新しい写真を$count枚取り込みました。現在のデータは保持され、重複はスキップされました。';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return '$memories件の思い出、$placesか所、$photos枚の写真を追加しました。$duplicates件の重複を安全に統合しました。';
  }

  @override
  String get backupRestoreWarning =>
      '現在のデータは保持されます。新しい思い出、場所、訪問、メディアを統合し、重複は1件だけ残します。';

  @override
  String get backupRestoring => '復元中...';

  @override
  String get backupShare => '共有';

  @override
  String backupShareText(Object size) {
    return 'My Travel Archive バックアップ - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    return 'サイズ: $size · 写真 $count 枚';
  }

  @override
  String get backupStarting => 'バックアップを開始しています...';

  @override
  String get backupSubject => 'Travel Archive バックアップ';

  @override
  String get backupTitle => 'バックアップ';

  @override
  String get backupUnknown => '不明';

  @override
  String get createMemoryFromPhotos => '写真から作成';

  @override
  String get createMemoryFromPhotosSubtitle => '写真を選び、撮影場所を確認します。';

  @override
  String get createMemoryManual => '思い出を追加';

  @override
  String get createMemoryManualSubtitle => '場所を選んで、思い出の詳細を追加します。';

  @override
  String get createMemorySheetSubtitle => '写真から始めるか、場所に紐づく思い出を追加します。';

  @override
  String get createMemorySheetTitle => '思い出を作成';

  @override
  String get commonCancel => 'キャンセル';

  @override
  String get commonDelete => '削除';

  @override
  String get connectivityOfflineBanner =>
      'オフラインです。保存済みのデータを表示しています。新しい場所を表示するにはインターネット接続が必要です。';

  @override
  String get commonEnable => '有効にする';

  @override
  String get commonError => 'エラー';

  @override
  String get commonLoading => '読み込み中...';

  @override
  String get commonOpen => '開く';

  @override
  String get photoAttributionDetails => '写真の情報';

  @override
  String get photoAttributionInlineAction => '画像情報';

  @override
  String get photoAttributionSource => '出典';

  @override
  String get photoAttributionFile => 'ファイル';

  @override
  String get photoAttributionCreator => '作者';

  @override
  String get photoAttributionCredit => 'クレジット';

  @override
  String get photoAttributionLicense => 'ライセンス';

  @override
  String photoAttributionOpenSource(String source) {
    return '$sourceで見る';
  }

  @override
  String get photoAttributionOpenLicense => 'ライセンスを表示';

  @override
  String get commonRetry => '再試行';

  @override
  String get commonSettings => '設定';

  @override
  String get commonSomethingWentWrong => '問題が発生しました';

  @override
  String get commonTryAgainLater => '少し待ってからもう一度お試しください。';

  @override
  String get commonViewAll => 'すべて見る';

  @override
  String get countryLoadingDestinationsSubtitle => 'この国の旅行先を読み込んでいます。';

  @override
  String get countryLoadingPlacesTitle => '場所を読み込み中...';

  @override
  String get countryMapCountryNotFound => '国が見つかりません';

  @override
  String get countryMapLoadFailedTapRetry => '場所を読み込めませんでした。タップして再試行してください。';

  @override
  String get countryMapMarkedVisited => '訪問済みにしました';

  @override
  String countryMapDestinationsLoaded(int count) {
    return '旅行先 $count 件を読み込みました';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return '$total 件の旅行先のうち $visible 件を表示中';
  }

  @override
  String get countryMapUnmarked => '訪問済みを解除しました';

  @override
  String get countryNoDestinationsLoadedSubtitle => 'この国の旅行先をもう一度読み込んでください。';

  @override
  String get countryNoDestinationsLoadedTitle => '利用できる旅行先はまだありません';

  @override
  String get countryNotVisitedState => '未訪問';

  @override
  String get countryRefreshingPlaces => '場所を更新中...';

  @override
  String get countryUnknown => '国の情報を利用できません';

  @override
  String get countryVisitedState => '訪問済み';

  @override
  String get drilldownEmptySubtitle => '思い出が増えると、この画面も少しずつ埋まっていきます。';

  @override
  String get drilldownEmptyTitle => 'まだ結果がありません';

  @override
  String get drilldownMemoryDestinationsTitle => '思い出のある旅行先';

  @override
  String get drilldownMemoryCountriesTitle => '思い出のある国';

  @override
  String get drilldownMemoryDetailsTitle => '思い出';

  @override
  String get drilldownPhotosTitle => '写真';

  @override
  String get drilldownPlannedCountriesTitle => '行きたい国';

  @override
  String get drilldownPlannedPlacesTitle => '行きたい場所';

  @override
  String get drilldownStoryFallback => 'この思い出にはまだメモがありません。';

  @override
  String get drilldownVisitedDestinationsTitle => '訪れた旅行先';

  @override
  String get drilldownVisitedCountriesTitle => '訪れた国';

  @override
  String get drilldownVisitedPlacesTitle => '訪れた場所';

  @override
  String get drilldownWishlistCountriesTitle => '行きたい国リスト';

  @override
  String get drilldownWishlistPlacesTitle => '行きたい場所リスト';

  @override
  String get globe3dOpen => '開く';

  @override
  String get globe3dSelectedCountryHint => '開いて旅行先を探す';

  @override
  String get globeMarkCountryVisited => '国を訪問済みにする';

  @override
  String get globeMarkVisited => '訪問済みにする';

  @override
  String get globeSearchCountryHint => '国を検索';

  @override
  String get homeAddMemory => '思い出を保存';

  @override
  String get homeBackupTooltip => 'バックアップ';

  @override
  String get homeContinueDiscoverLabel => 'つづきを見る';

  @override
  String get homeContinueDiscoverSubtitle => '近くのスポットを見つけて、次の思い出を残しましょう。';

  @override
  String get homeContinueDiscoverTitle => '今いる場所の近く';

  @override
  String get homeContinueDraftLabel => '下書き';

  @override
  String get homeContinueDraftSubtitle => '途中までの思い出が残っています。';

  @override
  String get homeContinueDraftTitle => '下書きを仕上げる';

  @override
  String get homeContinueLastCountryLabel => '前回の国';

  @override
  String get homeContinueLastCountrySubtitle => '前に見ていた国の続きから始めましょう。';

  @override
  String get homeContinueLastCountryTitle => '旅の続きを開く';

  @override
  String get homeContinueLastVisitedLabel => '前回の場所';

  @override
  String get homeContinueLastVisitedSubtitle => '最後に見た場所を開きます。';

  @override
  String get homeContinueLastVisitedTitle => '探索を続ける';

  @override
  String get homeEmptySubtitle => '最初の思い出を残すか、近くの場所を探してみましょう。';

  @override
  String get homeEmptyTitle => '旅の地図を始めよう';

  @override
  String get homeDraftCompactSubtitle => '未完成の思い出の編集を続けます。';

  @override
  String get homeDraftCompactTitle => 'ドラフトを続ける';

  @override
  String get homeEditorialGreeting => 'こんにちは';

  @override
  String get homeEditorialSubtitle => '思い出、場所、旅行をまとめて確認できます。';

  @override
  String get homeExploreNearby => '近くを探す';

  @override
  String get homeGreetingAfternoon => 'こんにちは';

  @override
  String get homeGreetingEvening => 'こんばんは';

  @override
  String get homeGreetingMorning => 'おはようございます';

  @override
  String get homeImportTooltip => '読み込む';

  @override
  String get homeHeroEmptyCta => '写真から作成する';

  @override
  String get homeHeroEmptySubtitle => '写真を選ぶか、場所を追加して始めましょう。';

  @override
  String get homeHeroEmptyTitle => 'まだ思い出がありません';

  @override
  String get homeHeroLatestBadge => '最新の思い出';

  @override
  String get homeHeroViewMemory => '思い出を見る';

  @override
  String get homeInsightActiveDays30 => 'アクティブ日数\n（30日）';

  @override
  String get homeInsightDestinationsExplored => '訪れた\n旅行先';

  @override
  String get homeInsightCountriesVisited => '訪れた\n国';

  @override
  String get homeInsightMostActiveMonth => 'いちばん動いた\n月';

  @override
  String get homeInsightMostVisited => 'よく行く\n場所';

  @override
  String get homeInsightSectionTitle => 'あなたの旅マップ';

  @override
  String get homeInsightTopContinent => 'よく行く\n大陸';

  @override
  String get continentEurope => 'ヨーロッパ';

  @override
  String get continentAsia => 'アジア';

  @override
  String get continentAfrica => 'アフリカ';

  @override
  String get continentNorthAmerica => '北アメリカ';

  @override
  String get continentSouthAmerica => '南アメリカ';

  @override
  String get continentOceania => 'オセアニア';

  @override
  String get homeInsightTotalMemories => '思い出の\n総数';

  @override
  String get homeInsightTripsPlanned => '計画中の\n旅';

  @override
  String get homeNearbyCardTitle => '近くで見つけたい場所';

  @override
  String homeNearbyCountSubtitle(int count) {
    return '近くに $count 件の場所';
  }

  @override
  String get homeNearbyCtaEnable => '有効にする';

  @override
  String get homeNearbyCtaExplore => '開く';

  @override
  String get homeNearbyCtaSettings => '設定';

  @override
  String get homeNearbyDeniedForever => '近くの場所を表示するには、設定で位置情報へのアクセスを許可してください。';

  @override
  String get homeNearbyDiscoverSubtitle => '今いる周辺を見てみましょう';

  @override
  String get homeNearbyEnableSubtitle => '位置情報を有効にすると近くの場所が見つかります';

  @override
  String get homeQuickActionAddMemory => '思い出を追加';

  @override
  String get homeQuickActionImport => '読み込む';

  @override
  String get homeQuickActionNearby => '近くを見る';

  @override
  String get homeRecentMemoriesTitle => '最近の思い出';

  @override
  String get homeRecentEmptySubtitle => '最初の思い出を追加すると、ここに表示されます。';

  @override
  String get homeRecentEmptyTitle => 'まだ思い出がありません';

  @override
  String get homeSearchTooltip => '検索';

  @override
  String get homeSettingsTooltip => '設定';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '今月 +$count';
  }

  @override
  String get homeStatMemoriesTitle => '思い出';

  @override
  String get homeStatMemoriesTotal => '総思い出';

  @override
  String homeStatDestinationsSubtitle(int count) {
    return '旅行先 $count 件';
  }

  @override
  String get homeStatPlacesTitle => '訪れた場所';

  @override
  String get homeStatPlacesUnit => '国';

  @override
  String get homeStatsInsightsAction => '洞察';

  @override
  String get homeInsightCardThisMonthTitle => '今月';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '件の思い出',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => 'アーカイブに追加されました';

  @override
  String get homeInsightCardNoNewMemories => '今月追加した思い出はありません';

  @override
  String get homeInsightCardTopDestinationTitle => '思い出が最も多い旅行先';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '思い出 $count 件',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => '世界の探索状況';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '$percent% 探索済み';
  }

  @override
  String get homeSuggestionDraftTitle => '思い出の下書き';

  @override
  String get homeSuggestionDraftHeadline => '思い出を完成させる';

  @override
  String get homeSuggestionDraftSubtitle => '前回の続きから編集できます。';

  @override
  String get homeSuggestionOnThisDayTitle => 'この日の思い出';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years年前';
  }

  @override
  String get homeSuggestionTravelBookTitle => '旅行記';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    return '$count の思い出が本になる準備ができました';
  }

  @override
  String get homeSuggestionImportTitle => '写真から作成';

  @override
  String get homeSuggestionImportHeadline => '新しい思い出を作る';

  @override
  String get homeSuggestionImportSubtitle => 'ライブラリから写真を選び、撮影場所を確認します。';

  @override
  String get homeSuggestionFirstTitle => '最初の思い出';

  @override
  String get homeSuggestionFirstHeadline => '写真から始める';

  @override
  String get homeSuggestionFirstSubtitle => '写真を選び、撮影場所を確認します。';

  @override
  String get homeSuggestionCta => '開ける';

  @override
  String get homeAtlasTitle => '世界中に広がるあなたの足跡';

  @override
  String get homeAtlasSubtitle => '訪れた場所を探索し、新しいルートを計画します。';

  @override
  String get homeAtlasCta => '地図を見る';

  @override
  String get homeAtlasMetricCountries => '国';

  @override
  String get homeAtlasMetricDestinations => '旅行先';

  @override
  String get homeAtlasMetricPlaces => '場所';

  @override
  String get homeAtlasMetricExplored => '探検した';

  @override
  String get homeTravelBookCalloutCta => 'オープンな旅行';

  @override
  String get homeTravelBookCalloutSubtitle => 'あなたの思い出を個人的なデジタルブックに集めましょう。';

  @override
  String get homeTravelBookCalloutTitle => '旅行記';

  @override
  String get homeTravelBooksTitle => '旅行記';

  @override
  String get homeTravelBookOpen => '本を開く';

  @override
  String get homeTravelBooksAll => 'すべての本';

  @override
  String get homeTravelBookEmptyTitle => '旅行記はまだありません';

  @override
  String get homeTravelBookEmptySubtitle => '旅を、いつでも読み返せる一冊にしましょう。';

  @override
  String get homeTravelBookCreate => '本を作成';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ページ',
      zero: 'ページはありません',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle => 'すべての旅を、一つの場所に。';

  @override
  String get travelBooksLibraryEmptyTitle => '旅行記はまだありません';

  @override
  String get travelBooksLibraryEmptySubtitle => '旅から本を作成すると、ここに表示されます。';

  @override
  String get travelBooksSearchHint => '旅行記を検索';

  @override
  String get travelBooksSearchEmptyTitle => '一致する旅行記はありません';

  @override
  String get travelBooksSearchEmptySubtitle => '別のタイトルを試すか、検索をクリアしてください。';

  @override
  String get homeTravelProgressDestinations => '旅行先';

  @override
  String get homeTravelProgressCountriesVisited => '訪れた国';

  @override
  String get homeTravelProgressMemories => '思い出';

  @override
  String get homeTravelProgressPlanned => '計画中';

  @override
  String get homeTravelProgressTitle => '旅の進み具合';

  @override
  String homeWishlistDestinations(int count) {
    return '行きたい旅行先 $count 件';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    return '+$count 件';
  }

  @override
  String get homeWishlistTitle => '行きたい場所';

  @override
  String importAlbumSuffix(Object albumName) {
    return '$albumNameから';
  }

  @override
  String get importRecentAlbum => '最近の項目';

  @override
  String get importChooseLocationFirst => '思い出を作成する前に場所を選んでください。';

  @override
  String get importChooseManually => '手動で選ぶ';

  @override
  String get importChoosePhotosSubtitle => '一緒に思い出を形づくる写真を選んでください。';

  @override
  String get importChoosePhotosTitle => '写真を選ぶ';

  @override
  String get importChoosePlace => '場所を確認';

  @override
  String get importClear => 'クリア';

  @override
  String get searchClear => '検索をクリア';

  @override
  String get importContinueToAddMemory => '思い出の編集を続ける';

  @override
  String get importLocal => 'ローカル';

  @override
  String get importManagePhotoSelection => '写真の選択を管理';

  @override
  String get importLimitedPhotoAccessHint =>
      '許可した写真のみが表示されます。選択内容はここからいつでも変更できます。';

  @override
  String get importManual => '手動';

  @override
  String get importManualPickerCountries => '国';

  @override
  String get importManualPickerHint => '国、旅行先、スポットを検索';

  @override
  String get importManualPickerNoResults => '一致する場所はありません。';

  @override
  String get importManualPickerOnlinePlaces => 'オンラインの場所';

  @override
  String get importManualPickerDestinations => '旅行先';

  @override
  String get importManualPickerPois => '場所';

  @override
  String get importManualPickerSubtitle => 'この思い出の国、旅行先、またはスポットを選択します。';

  @override
  String get importManualPickerTitle => '場所を選ぶ';

  @override
  String get importMatchErrorTitle => '近くの場所を読み込めませんでした';

  @override
  String get importMatched => '一致しました';

  @override
  String get importMatchingPlaces => '近くの場所を検索しています…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return 'これらの写真には $count 件の場所があります。選んだ場所は思い出全体に適用されます。';
  }

  @override
  String get importMetaDefaultDate => '既定の日付';

  @override
  String get importMetaGpsPhotos => '場所付きの写真';

  @override
  String get importMetaPhotos => '写真';

  @override
  String get importMixedLocationsWarning =>
      'これらの写真には複数の場所があります。最初の場所が候補になりますが、別の場所も選べます。';

  @override
  String get importNoGpsSubtitle => 'この写真には場所の情報がありません。続けるには思い出の場所を選んでください。';

  @override
  String get importNoGpsTitle => '場所が見つかりません';

  @override
  String get importNoPhotosInAlbum => 'このアルバムには写真がありません。';

  @override
  String get importNoPlacesInRadius =>
      '選択した範囲では場所が見つかりませんでした。範囲を変えるか、手動で場所を選んでください。';

  @override
  String get importSomeSuggestionsUnavailable =>
      '一部の近くの場所を読み込めませんでした。場所は手動で選べます。';

  @override
  String get importPermissionSubtitle => '読み込む写真は自分で選べます。場所と日付は端末内でのみ読み取られます。';

  @override
  String get importPermissionTitle => '写真へのアクセス';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    return '$count枚の写真を選択$albumSuffix';
  }

  @override
  String get importPickManually => '手動で選ぶ';

  @override
  String get importPreparing => '読み込みを準備中...';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return '写真：$photos · 場所：$groups';
  }

  @override
  String get importReadError => '選択した写真を読み取れませんでした。';

  @override
  String get importSelectLocation => '場所を選ぶ';

  @override
  String get importSelectedPhotos => '選択した写真';

  @override
  String get importTitle => '思い出を読み込む';

  @override
  String get importPromiseTitle => '大切な写真を思い出に';

  @override
  String get importPromiseBody =>
      '写真を選ぶと、Travel Archive が内容を確認して作成予定を表示します。承認するまで追加されません。';

  @override
  String get importTrustReview => '追加前にすべての思い出を確認できます';

  @override
  String get importTrustDuplicates => 'すでにある写真は自動で除外されます';

  @override
  String get importTrustExistingSafe => '既存の思い出は変更されません';

  @override
  String get importChooseSource => '写真の選び方';

  @override
  String get importSourceSystemTitle => '写真を選択';

  @override
  String get importSourceSystemSubtitle => '端末のプライベート写真選択を使います';

  @override
  String get importSourceLibraryTitle => 'アルバムを見る';

  @override
  String get importSourceLibrarySubtitle => 'アルバム、期間、またはまとまった写真を選べます';

  @override
  String get importSourceFilesTitle => '画像ファイルを選択';

  @override
  String get importSourceFilesSubtitle => 'ファイルや接続サービスから画像を開きます';

  @override
  String get importPrivateProcessingNote =>
      '日付、場所、重複はこの端末で確認されます。元のファイルは変更されません。';

  @override
  String get importHistoryAction => '履歴';

  @override
  String get importHistoryTitle => '読み込み履歴';

  @override
  String get importHistoryEmpty => '完了した読み込みと、その結果や取り消し操作がここに表示されます。';

  @override
  String importHistorySummary(int memories, int photos) {
    return '思い出 $memories件 · 写真 $photos枚';
  }

  @override
  String get importHistoryUndone => '取り消し済み';

  @override
  String get importLibraryAccessTitle => '写真ライブラリを見る';

  @override
  String get importLibraryAccessBody =>
      'アクセスはアルバムを見ている間だけ使われます。数枚だけ選ぶ場合は、戻って写真選択を使えます。';

  @override
  String get importDateRangeAction => '期間';

  @override
  String get importSelectAlbumAction => 'アルバムを選択';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return '写真 $position、選択状態: $selected';
  }

  @override
  String get importAnalysisTitle => '写真を確認中';

  @override
  String get importAnalysisBody => '日付と場所を読み取り、ファイルの安全性と重複を確認しています。';

  @override
  String importAnalysisProgress(int completed, int total) {
    return '$total件中$completed件を確認';
  }

  @override
  String get importPreviewTitle => '読み込み内容を確認できます';

  @override
  String get importPreviewBody => '写真のまとめ方や追加先の旅を調整し、不要な項目を外してください。';

  @override
  String get importSummaryMemories => '作成する思い出';

  @override
  String get importSummaryNewPhotos => '新しい写真';

  @override
  String get importSummaryDuplicates => '除外した重複';

  @override
  String get importSummaryStorage => '推定容量';

  @override
  String get importGroupingTitle => '写真のまとめ方';

  @override
  String get importGroupingHelp => 'おすすめは時間と距離をもとに作られます';

  @override
  String get importGroupingEvents => 'おすすめの出来事';

  @override
  String get importGroupingDays => '1日ごとに1件';

  @override
  String get importGroupingIndividual => '写真1枚ごとに1件';

  @override
  String get importDestinationTitle => '旅に追加';

  @override
  String get importNoTrip => '旅に追加せず「思い出」に保存';

  @override
  String get importNeedsAttention => '確認事項';

  @override
  String importLowConfidenceDates(int count) {
    return '撮影日がないため、$count枚はファイルの日付を使います。';
  }

  @override
  String importMissingLocations(int count) {
    return '$count 枚の写真には位置情報がありません。それでも読み込めます。';
  }

  @override
  String importUnsupportedItems(int count) {
    return '$count 件のファイルは安全に読み取れないため、除外されます。';
  }

  @override
  String get importPlannedMemories => '作成予定の思い出';

  @override
  String get importExistingSafeBody => 'チェックしたグループだけが追加されます。既存の思い出は変更されません。';

  @override
  String importGroupPhotoCount(int count) {
    return '新しい写真 $count枚';
  }

  @override
  String get importEditMemoryTitle => '思い出を確認';

  @override
  String get importMemoryTitleLabel => 'タイトル（任意）';

  @override
  String get importMemoryDateLabel => '思い出の日付';

  @override
  String get importUseSuggestedPlace => '候補の場所を使う';

  @override
  String importActionCount(int memories, int photos) {
    return '思い出 $memories件 · 写真 $photos枚を読み込む';
  }

  @override
  String get importProgressTitle => '思い出を追加中';

  @override
  String importCommitProgress(int completed, int total) {
    return '$total件中$completed件を作成';
  }

  @override
  String get importCancelMeaning => '現在の思い出を追加した後で停止できます。追加済みの項目は結果画面から取り消せます。';

  @override
  String get importCompleteTitle => '思い出を追加しました';

  @override
  String get importPartialTitle => '読み込みを安全に停止しました';

  @override
  String importCompleteSummary(int memories, int photos) {
    return '思い出 $memories件と写真 $photos枚を追加しました。';
  }

  @override
  String importDuplicatesSkipped(int count) {
    return 'すでにある写真 $count枚を除外しました。';
  }

  @override
  String importFailedItems(int count) {
    return '$count 枚の写真を追加できませんでした。既存の思い出は変更されていません。';
  }

  @override
  String get importViewMemories => '読み込んだ思い出を見る';

  @override
  String get importUndoAction => 'この読み込みを取り消す';

  @override
  String get importUndoing => '読み込みを取り消しています…';

  @override
  String get importUndoComplete => '読み込んだ思い出をゴミ箱に移動しました。';

  @override
  String importUndoProtected(int undone, int protected) {
    return '$undone件を取り消しました。変更済みまたは利用できない$protected件は保持されました。';
  }

  @override
  String get importMoreAction => 'さらに読み込む';

  @override
  String get importErrorTooMany => '一度に選択する写真は5,000枚未満にしてください。';

  @override
  String get importErrorTotalTooLarge =>
      '選択した項目が多すぎるため、安全に準備できません。より小さいアルバムまたは日付範囲を選択してください。';

  @override
  String get importErrorBusy => '別のデータ処理が進行中です。完了してから、もう一度読み込みをお試しください。';

  @override
  String get importErrorGeneric => 'これらの写真を安全に準備できませんでした。何も追加されていません。';

  @override
  String get importErrorStorageUnknown =>
      '空き容量を確認できなかったため、読み込みを開始しませんでした。空き容量を増やしてから、もう一度お試しください。';

  @override
  String get importErrorStorageInsufficient =>
      'この読み込みに必要な空き容量がありません。写真の数を減らすか、空き容量を増やしてください。';

  @override
  String get importToday => '今日';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count 枚の写真で続ける',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => '思い出が見つかりませんでした。';

  @override
  String get memoryDetailOpenPlace => '場所を開く';

  @override
  String get memoryFeedAll => 'すべて';

  @override
  String get memoryFeedApply => '適用';

  @override
  String get memoryFeedClearFilter => 'フィルターを解除';

  @override
  String get memoryFeedEmpty => 'まだ思い出がありません';

  @override
  String get memoryFeedEmptySubtitle => '探索を始めて、最初の思い出を残しましょう。';

  @override
  String get memoryFeedEmptyTagged => 'このタグに合う思い出はありません';

  @override
  String get memoryFeedFilterByTag => 'タグで絞り込む';

  @override
  String get memoryFeedHighestRated => '評価が高い順';

  @override
  String get memoryFeedNewestFirst => '新しい順';

  @override
  String get memoryFeedOldestFirst => '古い順';

  @override
  String get memoryFeedSortBy => '並び替え';

  @override
  String get memoryFeedTitle => '思い出のタイムライン';

  @override
  String get memoriesFeedActionTitle => '思い出';

  @override
  String get memoriesFeedActionSubtitle => '保存した思い出をすべて表示します。';

  @override
  String get memoriesFutureNoteTitle => '思い出アーカイブ';

  @override
  String get memoriesFutureNoteSubtitle => '注目の思い出、アルバム、ストーリーがここに表示されます。';

  @override
  String get memoriesGalleryActionTitle => '写真ギャラリー';

  @override
  String get memoriesGalleryActionSubtitle => '保存した写真を表示します。';

  @override
  String get memoriesSearchTooltip => '思い出を検索';

  @override
  String get memoriesSubtitle => '思い出、写真、旅、旅行記、統計をひとつの個人アーカイブに。';

  @override
  String get memoriesTitle => 'アーカイブ';

  @override
  String get navAtlas => 'アトラス';

  @override
  String get navGlobe => '探索';

  @override
  String get navHome => 'ホーム';

  @override
  String get navMemories => 'アーカイブ';

  @override
  String get navNearby => '近く';

  @override
  String get navSearch => '検索';

  @override
  String get navStats => 'インサイト';

  @override
  String get nearbyLoadingLocation => '現在地を取得しています…';

  @override
  String get nearbyOpenLocationSettings => '位置情報の設定を開く';

  @override
  String get nearbyRecenterTooltip => '現在地へ戻って更新';

  @override
  String nearbyRefreshFailed(Object error) {
    return '更新に失敗しました: $error';
  }

  @override
  String get nearbyPermissionUnavailable => '位置情報へのアクセスがオフです';

  @override
  String get nearbyGpsTimeout => '現在地の取得に時間がかかっています。窓の近くへ移動して、もう一度お試しください。';

  @override
  String get nearbyRefreshLocationFailed => '現在地を更新できませんでした。';

  @override
  String get nearbySheetAddMemory => '思い出を追加';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name はすでに保存されています。';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return '行きたい場所に追加済み：$name';
  }

  @override
  String get nearbySheetCollapse => 'たたむ';

  @override
  String get nearbySheetDirections => '経路';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      '徒歩経路は、現在地と目的地の座標を使って別の地図アプリで開きます。';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return '経路を開けませんでした: $error';
  }

  @override
  String get nearbySheetEmpty => '近くに場所が見つかりません';

  @override
  String get nearbySheetExpand => '広げる';

  @override
  String nearbySheetFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件見つかりました',
    );
    return '$_temp0';
  }

  @override
  String get nearbySheetMemory => '思い出';

  @override
  String get nearbySheetNoMapsApp => '経路案内に使える地図アプリがありません。';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return '思い出フォームを開けませんでした: $error';
  }

  @override
  String get nearbySheetRefreshTooltip => '近くの場所を更新';

  @override
  String get nearbySheetRetry => '再試行';

  @override
  String get nearbySheetSave => '保存';

  @override
  String nearbySheetSaveFailed(Object error) {
    return '保存に失敗しました: $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name を保存しました。';
  }

  @override
  String get nearbySheetSavedAction => '保存済み';

  @override
  String get nearbySheetStatusMemory => '思い出';

  @override
  String get nearbySheetStatusWishlist => '行きたい場所';

  @override
  String get nearbySheetTitle => '近くの場所';

  @override
  String get nearbySheetWishlist => '行きたい場所';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return '行きたい場所に追加できませんでした: $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return '行きたい場所に追加しました：$name';
  }

  @override
  String get nearbySheetWishlistedAction => '追加済み';

  @override
  String get nearbyTitle => '近く';

  @override
  String get nearbyAddPlace => '場所を追加';

  @override
  String get nearbyHeadingMode => '進行方向モード';

  @override
  String get nearbySearchThisArea => 'このエリアを検索';

  @override
  String get onThisDayEmptySubtitle => '思い出を増やしていくと、これから先の同じ日にここへ並びます。';

  @override
  String get onThisDayEmptyTitle => 'この日の思い出はまだありません';

  @override
  String get onThisDayExploreAdd => '探して思い出を追加';

  @override
  String get onThisDayTitle => 'この日の思い出';

  @override
  String get onboardingGetStarted => '始める';

  @override
  String get onboardingNext => '次へ';

  @override
  String get onboardingPage1Subtitle => '訪れた場所を地図に残して、思い出と結びつけましょう。';

  @override
  String get onboardingPage1Title => '地図に残る、あなたの時間';

  @override
  String get onboardingPage2Subtitle => '近くの場所を見つけて保存したり、その瞬間をすぐに思い出として残せます。';

  @override
  String get onboardingPage2Title => '今いる場所から広がる発見';

  @override
  String get onboardingPage3Subtitle => 'バックアップまたは共有を選ばない限り、すべてこのデバイスに保存されます。';

  @override
  String get onboardingPage3Title => '思い出はあなたのもの';

  @override
  String get onboardingSkip => 'スキップ';

  @override
  String get poiAddFirstMemory => 'この場所での最初の思い出を追加しましょう。';

  @override
  String get poiAddMemory => '思い出を追加';

  @override
  String get poiAddedByYou => 'あなたが追加';

  @override
  String get poiDeletePlace => '場所をゴミ箱に移動しますか？';

  @override
  String poiDeletePlaceMessage(Object name) {
    return '「$name」を削除しますか？関連する思い出や写真もすべて失われます。';
  }

  @override
  String get poiFromTouristDatabase => '観光データベース由来';

  @override
  String get poiLoadingOnlineDetails => 'オンラインの詳細を読み込み中...';

  @override
  String get poiLoadingDetails => '詳細を読み込んでいます…';

  @override
  String get poiMemories => '思い出';

  @override
  String get poiNoCachedDescriptionTitle => 'この場所のキャッシュ済み説明はまだありません。';

  @override
  String get poiNoCachedDescriptionBody => 'オンライン情報を読み込むには、インターネットに接続してください。';

  @override
  String get poiNoMemoriesYet => 'まだ思い出がありません';

  @override
  String poiPhotosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '写真$count枚',
    );
    return '$_temp0';
  }

  @override
  String get poiPlanned => '計画中';

  @override
  String get poiQuickAdd => 'クイック保存';

  @override
  String get poiReadMore => '続きを読む';

  @override
  String get poiShowLess => '閉じる';

  @override
  String get poiVisitPlanTitle => '訪問プラン';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name → $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return '$currentStatusから$targetStatusには変更できません。';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeNameには思い出があるため、ステータスを解除できません。';
  }

  @override
  String get poiTouristSpot => '観光スポット';

  @override
  String get poiTypeFood => 'グルメ';

  @override
  String get poiTypeGeneral => '一般';

  @override
  String get poiTypeLandmark => 'ランドマーク';

  @override
  String get poiTypeMarket => 'マーケット';

  @override
  String get poiTypeMonument => '記念スポット';

  @override
  String get poiTypeMuseum => '博物館';

  @override
  String get poiTypeNature => '自然';

  @override
  String get poiTypeOther => 'その他';

  @override
  String get poiTypePark => '公園';

  @override
  String get poiTypePlaceMemoryAnchor => '場所';

  @override
  String get poiTypeReligious => '宗教施設';

  @override
  String get poiVisited => '訪問済み';

  @override
  String get poiWishlist => '行きたい場所';

  @override
  String get quickAddAutoTitleHint => '場所の名前から自動で作成されます。';

  @override
  String get quickAddAddDetails => '詳細を追加';

  @override
  String get quickAddAutoTitleLabel => 'この名前で保存';

  @override
  String get quickAddChangePhoto => '変更';

  @override
  String get quickAddChooseFromGallery => 'ライブラリから選ぶ';

  @override
  String get quickAddChoosePhoto => '写真を追加';

  @override
  String get quickAddDefaultTitle => '思い出';

  @override
  String get quickAddNoteHelper => '短いメモだけでも十分です。';

  @override
  String get quickAddNoteHint => 'メモを書く（任意）';

  @override
  String get quickAddNoteTitle => '何がありましたか？';

  @override
  String get quickAddPhotoHint => '写真を追加（任意）';

  @override
  String get quickAddPhotoTitle => '写真';

  @override
  String get quickAddRating => '評価';

  @override
  String get quickAddRatingTitle => 'かんたん評価';

  @override
  String get quickAddRemovePhoto => '写真を削除';

  @override
  String get quickAddSaveMemory => '思い出を保存';

  @override
  String get quickAddSaved => '思い出を保存しました。';

  @override
  String get quickAddSaving => '保存しています…';

  @override
  String get quickAddSubtitle => '今すぐ思い出を残して、詳細は後から追加できます。';

  @override
  String get quickAddTags => 'かんたんタグ';

  @override
  String get quickAddTakePhoto => '写真を撮る';

  @override
  String get quickAddTitle => 'クイック保存';

  @override
  String get quickMemorySheetNoDestinations => '旅行先が見つかりません';

  @override
  String get quickMemorySheetNoPois => '場所が見つかりません';

  @override
  String get quickMemorySheetSearchHint => '旅行先またはスポットを検索';

  @override
  String get quickMemorySheetSelectLocationFirst => '先に国または旅行先を選択してください。';

  @override
  String get quickMemorySheetTitle => '思い出を追加';

  @override
  String get memoryPlacePickerPlaceTitle => '場所を選択';

  @override
  String get memoryPlacePickerDestinationTitle => '旅行先を選択';

  @override
  String get memoryPlacePickerCountryTitle => '国を選択';

  @override
  String get memoryPlacePickerWorldSubtitle => '世界中';

  @override
  String get quickMemorySheetWithoutPoi => '場所なしで追加';

  @override
  String get quickMemorySheetWithoutPoiHint => '場所を選択、新しく追加、または場所なしで続けます。';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return '場所を開けませんでした: $error';
  }

  @override
  String get searchCountriesLabel => '国';

  @override
  String searchCountryNotFound(Object countryId) {
    return '国 $countryId が見つかりません';
  }

  @override
  String get searchDiscoveryTip => 'アーカイブと地図を検索しています。';

  @override
  String get searchHint => '思い出、旅行、旅行先、スポットを検索';

  @override
  String get searchLoad => '読み込む';

  @override
  String searchNoLocalResultsFor(Object query) {
    return '「$query」に一致するローカル結果はありません';
  }

  @override
  String searchNoResultsFor(Object query) {
    return '「$query」の結果が見つかりません';
  }

  @override
  String get searchNoVisitedCountries => 'まだ訪れた国がありません';

  @override
  String get searchOpen => '開く';

  @override
  String searchPlaceAdded(Object name) {
    return '$name を追加しました。';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    return '$name を追加しました。$count 件の場所を読み込みました。';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name はすでに存在します！';
  }

  @override
  String get searchDestinationsLabel => '旅行先';

  @override
  String get searchPoisLabel => '場所';

  @override
  String searchPopulation(Object population) {
    return '人口: $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => '記念スポット';

  @override
  String get searchQuickChipMuseum => '博物館';

  @override
  String get searchQuickChipParis => 'Paris';

  @override
  String get searchQuickChipTurkey => 'トルコ';

  @override
  String get searchQuickSearch => 'クイック検索';

  @override
  String get searchTitle => '検索';

  @override
  String get searchRecentSearches => '最近の検索';

  @override
  String get searchRemoveRecent => '最近の検索を削除';

  @override
  String get searchStartExploring => '地図の探索を始めましょう！';

  @override
  String get searchVisitedCountries => '訪れた国';

  @override
  String searchVisitedCountriesCount(int count) {
    return '訪れた国（$count）';
  }

  @override
  String get settingsBackup => 'バックアップ';

  @override
  String get settingsContentSubtitle => 'スポット説明はアプリ言語を優先し、次に英語へフォールバックします。';

  @override
  String get settingsContentTitle => 'コンテンツの言語';

  @override
  String get settingsDebugDatabase => 'デバッグ用データベース';

  @override
  String get settingsGlobeDay => '昼';

  @override
  String get settingsGlobeNight => '夜';

  @override
  String get settingsGlobeSubtitle => '3D地球を昼モードか夜モードで開くか選びます。';

  @override
  String get settingsGlobeTitle => '地球表示';

  @override
  String get settingsImportMemories => '思い出を読み込む';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageEnglish => '英語';

  @override
  String get settingsLanguageFrench => 'フランセ';

  @override
  String get settingsLanguageGerman => 'ドイツ語';

  @override
  String get settingsLanguageJapanese => '日本語';

  @override
  String get settingsLanguageKorean => '한국어';

  @override
  String get settingsLanguagePortuguese => 'ポルトガル語';

  @override
  String get settingsLanguageSpanish => 'スペイン語';

  @override
  String get settingsLanguageSubtitle => '表示言語をシステム設定または対応言語から選べます。';

  @override
  String get settingsLanguageSystem => 'システム';

  @override
  String get settingsLanguageTitle => 'アプリの言語';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsTitle => '設定';

  @override
  String get settingsToolsTitle => 'ツール';

  @override
  String get statsActivityTitle => 'アクティビティ';

  @override
  String get statsDestinationsCount => '旅行先';

  @override
  String statsDestinationCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '旅行先 $count 件',
    );
    return '$_temp0';
  }

  @override
  String get statsCountriesCount => '国';

  @override
  String statsCoverageSummary(Object visited, Object total) {
    return '$total か国中 $visited か国を訪問';
  }

  @override
  String get statsCoverageTitle => 'カバー範囲';

  @override
  String get statsCurrentStreak => '現在の連続記録';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count日',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => 'デバッグ用データベース';

  @override
  String get statsLongestStreak => '最長の連続記録';

  @override
  String get statsMemoriesCount => '思い出';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '思い出$count件',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => '月ごとのタイムライン';

  @override
  String get statsMostActiveMonth => 'いちばん動いた月';

  @override
  String get statsMostPhotographedTitle => 'よく撮った場所';

  @override
  String get statsNoMemoriesSubtitle => '思い出を追加すると、活動や旅の傾向を確認できます。';

  @override
  String get statsNoMemoriesTitle => 'ここに旅のヒントが並びます';

  @override
  String get statsOverviewTitle => '概要';

  @override
  String statsPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '写真$count枚',
    );
    return '$_temp0';
  }

  @override
  String get statsPhotosCount => '写真';

  @override
  String statsPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countか所',
    );
    return '$_temp0';
  }

  @override
  String get statsPlacesCount => '場所';

  @override
  String get statsPlanned => '計画中';

  @override
  String get statsRecentlyVisited => '最近訪れた場所';

  @override
  String get statsSettingsTooltip => '設定を開く';

  @override
  String get statsStreaksTitle => '継続記録';

  @override
  String get statsThisMonth => '今月';

  @override
  String get statsThisYear => '今年';

  @override
  String get statsTitle => 'インサイト';

  @override
  String get statsTopCategoriesTitle => '上位カテゴリー';

  @override
  String get statsTopDestinationsTab => '旅行先';

  @override
  String get statsTopListEmpty => '思い出を増やすとランキングが表示されます。';

  @override
  String get statsTopPlacesTab => '場所';

  @override
  String get statsTopSpotsTitle => '人気スポット';

  @override
  String get statsVisited => '訪問済み';

  @override
  String get statsWishlist => '行きたい場所';

  @override
  String get statsWorldCoverage => '世界の訪問範囲';

  @override
  String get travelMapDetails => '詳細';

  @override
  String get travelMapLoadingPois => '場所を読み込んでいます…';

  @override
  String get travelMapPlaceNotFound => '場所が見つかりません';

  @override
  String travelMapPlacesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countか所',
    );
    return '$_temp0';
  }

  @override
  String travelMapPoisLoaded(int count) {
    return '$count 件のスポットを読み込みました！';
  }

  @override
  String get travelMapSearchHint => '場所を検索';

  @override
  String get travelPlaceFilterAll => 'すべて';

  @override
  String get destinationLoadingPlacesSubtitle => 'この旅行先のスポットを読み込んでいます。';

  @override
  String get travelPlaceLoadingPoisTitle => '場所を読み込み中...';

  @override
  String get travelPlaceNoPlacesFoundTitle => '場所が見つかりません';

  @override
  String get travelPlaceNoPoisSubtitle => '利用できる場所はまだありません。下に引いて更新してください。';

  @override
  String get travelPlaceRefreshingPois => 'POI を更新中...';

  @override
  String get travelPlaceSearchHint => '場所を検索';

  @override
  String get destinationTitleFallback => '旅行先';

  @override
  String get commonCreate => '作成';

  @override
  String get commonEdit => '編集';

  @override
  String get commonRemove => '解除';

  @override
  String get commonSave => '保存';

  @override
  String get tripLabel => '旅行';

  @override
  String get tripsLabel => '旅行';

  @override
  String get tripNewDialogTitle => '新しい旅行';

  @override
  String get tripEditDialogTitle => '旅行を編集';

  @override
  String get tripTitleHint => '旅行タイトル';

  @override
  String get tripSelectTitle => '旅を選択';

  @override
  String get tripNew => '新しい旅';

  @override
  String get tripBrowse => '旅行を一覧表示';

  @override
  String get tripRecent => '最近の旅';

  @override
  String get tripsSearchHint => '旅行を検索';

  @override
  String get tripsEmptyTitle => 'まだ旅行がありません';

  @override
  String get tripsEmptySubtitle => '思い出をまとめる最初の旅行を作成しましょう。';

  @override
  String get tripsSearchEmptyTitle => '一致する旅行はありません';

  @override
  String get tripsSearchEmptySubtitle => '別のタイトルを試すか、検索をクリアしてください。';

  @override
  String get tripNoMemories => 'まだ思い出がありません';

  @override
  String get tripDeleteTitle => '旅行をゴミ箱に移動しますか？';

  @override
  String get tripDeleteBody => '旅行は30日間ゴミ箱に保管されます。思い出はライブラリに残ります。';

  @override
  String get tripNotFound => '旅行が見つかりません';

  @override
  String get tripMemoriesTitle => '思い出';

  @override
  String get tripChangeCover => 'カバーを変更';

  @override
  String tripCreatedOn(Object date) {
    return '作成日 $date';
  }

  @override
  String get tripCreateBook => '旅行ブックを作成';

  @override
  String get tripSummary => '旅行の概要';

  @override
  String get tripDateRange => '期間';

  @override
  String get tripDateStart => '開始日';

  @override
  String get tripDateEnd => '終了日';

  @override
  String get tripEditMemories => '思い出を編集';

  @override
  String get tripMemoryRemoved => '旅から思い出を外しました';

  @override
  String get tripAddExistingMemory => '思い出を追加';

  @override
  String get tripChooseMemory => '思い出を選択';

  @override
  String get tripChooseMemorySubtitle =>
      '既存の思い出をこの旅行に追加します。別の旅行にある思い出は、こちらへ移動します。';

  @override
  String get tripMemoryAdded => '思い出をこの旅行に追加しました。';

  @override
  String get tripNoAvailableMemories => '追加できる思い出がありません';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      'ライブラリ内のすべての思い出が、すでにこの旅行に含まれています。';

  @override
  String get tripNoPhotos => '写真はまだありません';

  @override
  String get tripCoverPickerTitle => '表紙を選択';

  @override
  String get tripCoverPickerSubtitle => 'この旅の写真から選んでください。';

  @override
  String get tripTravelBookSoon => '旅行記 はまもなくここで使えるようになります。';

  @override
  String get tripFilterEmpty => 'この旅行フィルターにはまだ思い出がありません。';

  @override
  String get tripFilterClear => '旅行フィルターを解除';

  @override
  String get tripAllMemories => 'すべての思い出';

  @override
  String get triplessMemories => '旅行なしの思い出';

  @override
  String get statsTopTripsTitle => '上位の旅';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件の思い出',
    );
    return '$_temp0';
  }

  @override
  String tripPhotoCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count枚の写真',
    );
    return '$_temp0';
  }

  @override
  String tripPlaceCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件の場所',
    );
    return '$_temp0';
  }

  @override
  String get shareMapTitle => '地図を共有';

  @override
  String get shareMapFormatSection => '形式';

  @override
  String get shareMapThemeSection => 'テーマ';

  @override
  String get shareMapLayersSection => 'レイヤー';

  @override
  String get shareMapStatsSection => '統計';

  @override
  String get shareMapTitleSection => 'タイトル';

  @override
  String get shareMapFormatPost => '投稿';

  @override
  String get shareMapFormatStory => 'ストーリー';

  @override
  String get shareMapThemeDark => 'ダーク';

  @override
  String get shareMapThemeLight => 'ライト';

  @override
  String get shareMapExplored => '探索済み';

  @override
  String get shareMapDefaultTitle => '私のトラベルマップ';

  @override
  String get shareMapSave => '保存';

  @override
  String get shareMapShare => '共有';

  @override
  String get shareMapSavedToGallery => 'ギャラリーに保存しました';

  @override
  String get shareMapExportFailed => '地図を書き出せませんでした。もう一度お試しください。';

  @override
  String get shareMapCtaTitle => 'トラベルマップを共有';

  @override
  String get shareMapCtaSubtitle => 'シェアできる地図ポスターを作成';

  @override
  String get galleryTitle => '写真ギャラリー';

  @override
  String get galleryAllPhotos => 'すべての写真';

  @override
  String get galleryAll => 'すべて';

  @override
  String get galleryFilterCountry => '国';

  @override
  String get galleryFilterDestination => '旅行先';

  @override
  String get galleryFilterPlace => '場所';

  @override
  String get galleryFilterTrip => '旅行';

  @override
  String get galleryFilterSearchHint => 'フィルターを検索';

  @override
  String get galleryFilterNoResults => '一致する項目はありません。';

  @override
  String get galleryEmptyTitle => 'まだ写真がありません';

  @override
  String get galleryEmptySubtitle => '思い出に写真を追加すると、ここに表示されます。';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return '$name の写真はありません';
  }

  @override
  String get galleryFilteredEmptySubtitle => '別のフィルターをお試しください。';

  @override
  String get galleryClearFilter => 'フィルターをクリア';

  @override
  String get galleryLoadMoreFailed => '写真を読み込めませんでした。';

  @override
  String get galleryViewerNotFound => 'この写真は利用できなくなりました。';

  @override
  String get galleryViewerInfo => '写真情報';

  @override
  String get galleryViewerMemory => '思い出';

  @override
  String get galleryViewerExternalMapsMessage =>
      '保存された座標を Travel Archive の外部にある別の地図アプリで開きます。';

  @override
  String get galleryViewerShowOnMap => '地図で見る';

  @override
  String get galleryViewerMapAction => 'マップで開く';

  @override
  String get galleryViewerMapFailed => 'マップを開けませんでした。';

  @override
  String get externalMapsDialogTitle => '外部の地図アプリを開きますか？';

  @override
  String get offlineMapNotice => 'ダウンロード済みの地図を表示しています。オンラインの更新は反映されません。';

  @override
  String get travelBookPreviewTitle => '旅行ブック';

  @override
  String get travelBookEmptyTitle => 'まだ本のページがありません';

  @override
  String get travelBookEmptySubtitle => 'この旅を本にするには、少なくとも1つの思い出を追加してください。';

  @override
  String get travelBookSummaryTitle => '旅の概要';

  @override
  String get travelBookMemories => '思い出';

  @override
  String get travelBookPhotos => '写真';

  @override
  String get travelBookPlaces => '場所';

  @override
  String get travelBookCountries => '国';

  @override
  String get travelBookSavePdf => 'PDFを保存';

  @override
  String get travelBookSharePdf => 'PDFを共有';

  @override
  String get travelBookSavingPdf => 'PDFを準備しています…';

  @override
  String get travelBookPdfSaved => 'PDFを保存しました。';

  @override
  String get travelBookPdfFailed => 'PDFを書き出せませんでした。';

  @override
  String get travelBookLoading => '旅行ブックを作成しています…';

  @override
  String get travelBookBackCover => 'Travel Archiveで作成';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return 'ページ $current / $total';
  }

  @override
  String get travelBookCreateTitle => '旅行ブックを作成';

  @override
  String get travelBookCreateFailed => '旅行記を作成できませんでした。';

  @override
  String get travelBookJourneyMapTitle => 'ジャーニーマップ';

  @override
  String get travelBookUnavailableTitle => '旅行ブックを利用できません';

  @override
  String get travelBookUnavailableSubtitle => 'この旅行はブック生成のためにロードできませんでした。';

  @override
  String get travelBookNoTripMemoriesTitle => '旅の思い出はまだない';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      'トラベル ブックを作成する前に、この旅行に少なくとも 1 つの思い出を追加してください。';

  @override
  String get travelBookBackToTrip => '旅行に戻る';

  @override
  String get travelBookWizardChooseMemoriesTitle => '思い出を選択';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      'すべての思い出を使うか、ブックに入れるものを選びます。';

  @override
  String get travelBookWizardChooseThemeTitle => 'テーマの選択';

  @override
  String get travelBookWizardChooseThemeSubtitle => '生成される本の視覚的な方向を選択します。';

  @override
  String get travelBookWizardPickCoverTitle => '表紙を選択';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      '表紙の写真を選ぶか、Travel Archive に選ばせます。';

  @override
  String get travelBookWizardAddSubtitleTitle => '字幕を追加する';

  @override
  String get travelBookWizardAddSubtitleSubtitle => '表紙に短いオプションのサブタイトルを追加します。';

  @override
  String get travelBookWizardMapPagesTitle => 'マップページ';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      '本にスマート ジャーニー マップ ページを挿入するかどうかを決定します。';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return '$memories の思い出が選択されました • $photos の写真が利用可能です';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle => '旅の思い出をすべて使い切る';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      '本の特定の思い出を厳選するには、これをオフにします。';

  @override
  String get travelBookWizardAllIncludedTitle => '旅のすべてが含まれます';

  @override
  String get travelBookWizardAllIncludedSubtitle => 'ブックを作成する前に選択を変更できます。';

  @override
  String get travelBookWizardNoPhotosTitle => '選択した項目に写真がありません';

  @override
  String get travelBookWizardNoPhotosSubtitle => '今すぐブックを作成し、表紙は後から選べます。';

  @override
  String get travelBookWizardCoverSubtitleLabel => '表紙のサブタイトル';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      'オプション。短い気分、季節、または文脈のラインにこれ​​を使用します。';

  @override
  String get travelBookWizardCoverSubtitleHint => '例: 水辺で過ごす静かな一週間';

  @override
  String get travelBookWizardNoSubtitle => '字幕なし';

  @override
  String get travelBookWizardInsertMapPagesTitle => 'スマート マップ ページを挿入する';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      '旅の移動距離が十分な場合はルート地図を追加します。';

  @override
  String get travelBookWizardGenerationSummaryTitle => '生成の概要';

  @override
  String get travelBookWizardCoverAutoNoPhoto => '自動 (写真が選択されていない)';

  @override
  String get travelBookWizardCoverAuto => '自動';

  @override
  String get travelBookWizardCoverCustomPhoto => 'カスタム写真';

  @override
  String get travelBookWizardMapsEnabled => '有効';

  @override
  String get travelBookWizardMapsDisabled => '無効';

  @override
  String get travelBookDatesUnavailable => '利用できない日付';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return '$total のステップ $current';
  }

  @override
  String get travelBookWizardBack => '戻る';

  @override
  String get travelBookWizardNext => '次';

  @override
  String get travelBookWizardCreateBook => 'ブックを作成';

  @override
  String get travelBookThemeMinimalName => '最小限';

  @override
  String get travelBookThemeMinimalDescription =>
      'クリーンでモダン、そして控えめ。鮮明な写真付きの本に最適です。';

  @override
  String get travelBookThemeVintageName => 'ビンテージ';

  @override
  String get travelBookThemeVintageDescription =>
      'より温かみがあり、よりアーカイブ的で、柔らかいフレームと紙の感触が特徴です。';

  @override
  String get travelBookThemeModernMagazineName => 'モダンマガジン';

  @override
  String get travelBookThemeModernMagazineDescription =>
      'よりシャープで編集性が高く、コントラストが高く、大胆なレイアウトを実現します。';

  @override
  String get travelBookAutomaticCoverTitle => 'オートカバー';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      '旅の表紙を使うか、Travel Archive に写真を選ばせます。';

  @override
  String get travelBookSelectedMemoryPhoto => '選んだ思い出の写真';

  @override
  String travelBookPhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count枚の写真',
    );
    return '$_temp0';
  }

  @override
  String travelBookMemoriesSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '思い出を$count件選択',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => '旅行ブックを編集';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '旅行記を$count件の警告付きで再生成しました。',
      zero: '旅行記を再生成しました。',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed => '旅行記を再生成できませんでした。';

  @override
  String get travelBookReorderFailed => 'ページを並べ替えることができませんでした。';

  @override
  String get travelBookManualMemoryPageAdded => 'マニュアルメモリーページを追加しました。';

  @override
  String get travelBookManualMapPageAdded => 'マニュアルマップのページを追加しました。';

  @override
  String get travelBookManualQuotePageAdded => 'テキストページを追加しました。';

  @override
  String get travelBookAddPageFailed => 'ページを追加できませんでした。';

  @override
  String get travelBookAddQuotePageDialogTitle => 'テキストページを追加';

  @override
  String get travelBookAddQuotePageDialogHint => 'テキストを入力';

  @override
  String get travelBookAddQuotePlaceholder => 'テキストを入力してください。';

  @override
  String get travelBookProjectNotFoundTitle => '旅行記が見つかりません';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      'このプロジェクトは削除されたか、生成が完了していない可能性があります。';

  @override
  String get travelBookBackToTrips => '旅行に戻る';

  @override
  String get travelBookPagesTitle => 'ページ';

  @override
  String get travelBookSavingOrder => '順序を保存しています…';

  @override
  String get travelBookNoPagesGenerated => 'ページはまだありません。';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countページ',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => 'の地図';

  @override
  String get travelBookMapsOff => '地図をオフにする';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '思い出を$memories件選択',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '写真$photos枚を準備済み',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories => '選択した思い出と写真を読み込んでいます…';

  @override
  String get travelBookSourceMemoriesLoadFailed => '選択した思い出を読み込めませんでした。';

  @override
  String get travelBookRegenerateAll => 'すべて再生成';

  @override
  String get travelBookAddPageTitle => 'ページを追加';

  @override
  String get travelBookAddPageButton => '追加';

  @override
  String get travelBookExportPdf => 'PDFとして書き出す';

  @override
  String get travelBookInspect => '検査する';

  @override
  String get travelBookManualTag => 'カスタム';

  @override
  String get travelBookAddMemoryPageTitle => 'メモリーページ';

  @override
  String get travelBookAddMemoryPageSubtitle => '選択した思い出からページを作成します。';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle =>
      '選択した思い出には、ページに使える写真がありません。';

  @override
  String get travelBookAddMapPageTitle => 'マップページ';

  @override
  String get travelBookAddMapPageSubtitle => '選択した思い出をもとにルートの概要を追加します。';

  @override
  String get travelBookAddMapPageDisabledSubtitle =>
      'マップ ページに使用できる座標データはありません。';

  @override
  String get travelBookAddQuotePageTitle => 'テキストページ';

  @override
  String get travelBookAddQuotePageSubtitle => '思い出の章の間に自由なテキストを追加します。';

  @override
  String get travelBookChooseMemory => '思い出を選択';

  @override
  String get travelBookChoosePhoto => '写真を選択';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return 'フォトスロット $slot';
  }

  @override
  String get travelBookTapChoosePhoto => 'タップして写真を選択します';

  @override
  String get travelBookUserSelectedPhoto => 'ユーザーが選択した写真';

  @override
  String get travelBookGeneratedPhoto => '生成された写真';

  @override
  String get travelBookReset => 'リセット';

  @override
  String get travelBookPageInspectorTitle => 'ページの詳細';

  @override
  String get travelBookTemplateSectionTitle => 'テンプレート';

  @override
  String get travelBookPhotosSectionTitle => '写真';

  @override
  String get travelBookTextSectionTitle => '文章';

  @override
  String get travelBookRemovePage => 'ページを削除';

  @override
  String get travelBookSaveChangesFailed => 'ページの変更を保存できませんでした。';

  @override
  String travelBookEditFieldTitle(Object field) {
    return '$fieldを編集する';
  }

  @override
  String get travelBookRemovePageTitle => 'ページを削除しますか?';

  @override
  String get travelBookRemovePageSubtitle => 'このページは書籍から削除されます。後で新しいものを追加できます。';

  @override
  String get travelBookTemplateCoverHero => 'カバーヒーロー';

  @override
  String get travelBookTemplateSummary => 'まとめ';

  @override
  String get travelBookTemplateFullBleed => 'フルブリード';

  @override
  String get travelBookTemplateHeroCaption => 'ヒーローキャプション';

  @override
  String get travelBookTemplateDuo => '2分割';

  @override
  String get travelBookTemplateQuad => '4分割';

  @override
  String get travelBookTemplateMap => '地図';

  @override
  String get travelBookTemplateQuote => 'テキスト';

  @override
  String get travelBookTemplateBack => '戻る';

  @override
  String get travelBookFieldTitle => 'タイトル';

  @override
  String get travelBookFieldSubtitle => '字幕';

  @override
  String get travelBookFieldDate => '日付';

  @override
  String get travelBookFieldNote => '注記';

  @override
  String get travelBookFieldQuote => 'テキスト';

  @override
  String get travelBookFieldLocation => '位置';

  @override
  String get travelBookFieldBranding => 'ブランディング';

  @override
  String get travelBookStatusDraft => '下書き';

  @override
  String get travelBookStatusGenerating => '生成中';

  @override
  String get travelBookStatusReady => '準備ができて';

  @override
  String get travelBookStatusExporting => '輸出中';

  @override
  String get travelBookStatusFailed => '失敗した';

  @override
  String get travelBookPageKindCover => 'カバー';

  @override
  String get travelBookPageKindSummary => 'まとめ';

  @override
  String get travelBookPageKindMemory => 'メモリ';

  @override
  String get travelBookPageKindMap => '地図';

  @override
  String get travelBookPageKindQuote => 'テキスト';

  @override
  String get travelBookPageKindBack => '戻る';

  @override
  String get travelBookExportSaveSubtitle => '生成されたブックをローカル PDF ファイルとして保存します。';

  @override
  String get travelBookExportShareSubtitle => '一時的な PDF を作成し、システム共有シートを開きます。';

  @override
  String get permissionLocationTitle => '位置情報へのアクセス';

  @override
  String get permissionLocationWhy => '位置情報が必要な理由:';

  @override
  String get permissionLocationNearby => '近くの場所を表示';

  @override
  String get permissionLocationAccurateMemories => '正確な場所で思い出を保存';

  @override
  String get permissionLocationFasterMemories => '思い出をより早く作成できるようにする';

  @override
  String get permissionLocationPrivacy => '現在地は、近くの場所を表示するためにこのデバイス上で使用されます。';

  @override
  String get permissionNotNow => '今はしない';

  @override
  String get permissionPhotoTitle => '写真へのアクセス';

  @override
  String get permissionPhotoWhy => '写真へのアクセスが必要な理由:';

  @override
  String get permissionPhotoImportPast => '選択した旅行写真を読み込む';

  @override
  String get permissionPhotoAddToMemories => '思い出に写真を追加';

  @override
  String get permissionPhotoBackupRestore => 'バックアップと復元に写真を含める';

  @override
  String get permissionPhotoPrivacy => 'バックアップまたは共有を選ばない限り、写真はこのデバイスに保存されます。';

  @override
  String get countrySurfaceRegions => '地域';

  @override
  String get countrySurfaceDestinations => '旅行先';

  @override
  String get travelMapGettingLocation => '位置情報を取得しています...';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      'この旅行先の範囲外です。地図を長押しして場所を追加できます。';

  @override
  String travelMapNewPlacesFound(int count) {
    return '新しく見つかった場所: $count';
  }

  @override
  String get travelMapPoiAlreadySaved => 'すでに保存済み';

  @override
  String get commonUndo => '元に戻す';

  @override
  String get commonRedo => 'やり直す';

  @override
  String get commonClose => '閉じる';

  @override
  String get a11yPreviousPhoto => '前の写真';

  @override
  String get a11yNextPhoto => '次の写真';

  @override
  String get a11yZoomIn => '拡大';

  @override
  String get a11yZoomOut => '縮小';

  @override
  String get a11yResetZoom => 'ズームをリセット';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current / $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return '$percent%拡大';
  }

  @override
  String get a11yBrowseCountries => '国を一覧で見る';

  @override
  String get a11yBrowseList => 'リストを閲覧';

  @override
  String get a11yShowOnMap => '地図で表示';

  @override
  String get a11yOpenCountry => '国を開く';

  @override
  String get a11yMapView => '地図表示';

  @override
  String get a11yMapViewHint => '場所をリストとして閲覧します。';

  @override
  String get a11yExpandList => 'リストを展開';

  @override
  String get a11yCollapseList => 'リストを折りたたむ';

  @override
  String get a11yMoveUp => '上へ移動';

  @override
  String get a11yMoveDown => '下へ移動';

  @override
  String get a11ySelected => '選択中';

  @override
  String get a11yCountryListTitle => '国';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$countか国',
      zero: '国はありません',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => '世界を探索';

  @override
  String get atlasTopSubtitle => '思い出が地図上でよみがえります。';

  @override
  String get atlasSearchTooltip => '検索';

  @override
  String get atlasTuneTooltip => '表示を切り替え';

  @override
  String get atlasModeDay => '昼間モード';

  @override
  String get atlasModeNight => '夜間モード';

  @override
  String get atlasCountryCta => '探索';

  @override
  String get geographicInfoCta => 'ガイドを見る';

  @override
  String get geographicInfoCountryTitle => '国ガイド';

  @override
  String get geographicInfoGuideTitle => 'ガイド';

  @override
  String get geographicInfoDestinationTitle => 'ガイド';

  @override
  String get geographicInfoCountryLabel => '国';

  @override
  String get geographicInfoDestinationLabel => '旅行先';

  @override
  String geographicInfoNamedGuide(String name) {
    return '$nameガイド';
  }

  @override
  String get geographicInfoVisitedPlaces => '訪れた場所';

  @override
  String get geographicInfoVisitedDestinations => '訪れた旅行先';

  @override
  String get geographicInfoExploreMap => '地図で探索';

  @override
  String get atlasCountryLoading => 'アーカイブを読み込んでいます...';

  @override
  String get atlasCountryCopyWithMemories => '思い出が詰まった旅行先です。';

  @override
  String get atlasCountryCopyPlanned => '計画に追加した新しい旅行先です。';

  @override
  String get atlasCountryCopyWishlist => 'いつか訪れたい場所の一つです。';

  @override
  String get atlasCountryCopyEmpty => 'この国の思い出がここに表示されます。';

  @override
  String get atlasCountryMetricMemories => '思い出';

  @override
  String get atlasCountryMetricDestinations => '旅行先';

  @override
  String get atlasCountryMetricPlaces => '場所';

  @override
  String get memoryDeleteWarning => 'この思い出は30日間ゴミ箱に保管され、その間は復元できます。';

  @override
  String get memoryMoveToTrashTitle => 'この思い出をゴミ箱に移動しますか？';

  @override
  String get memoryMovedToTrash => '思い出をゴミ箱に移動しました。';

  @override
  String get memoryRestoreFailed => '思い出を復元できませんでした。';

  @override
  String get memoryPhotoRemoved => 'この思い出から写真を削除しました。';

  @override
  String get memoryPhotoRestoreFailed => '写真を復元できませんでした。';

  @override
  String get memoryDestinationLinkRemoved =>
      'スポットとの関連付けを解除しました。旅行先との関連付けは保持されます。';

  @override
  String get memoryPlaceLinkRestoreFailed => '場所のリンクを復元できませんでした。';

  @override
  String get memoryRemovedFromTrip => '思い出を旅行から外しました。';

  @override
  String get memoryTripLinkRestoreFailed => 'トリップリンクを復元できませんでした。';

  @override
  String get memoryTripRequired => 'この思い出を移動するには、先に別の旅行を作成してください。';

  @override
  String get memoryMoveToTripTitle => '思い出を旅行に移動';

  @override
  String get memoryMoveToTripSubtitle => '旅行への割り当ては元に戻せます。';

  @override
  String get memoryTripMoved => '思い出を旅行に移動しました。';

  @override
  String get memoryTripAssignmentRestoreFailed => '旅行の割り当てを復元できませんでした。';

  @override
  String get memoryDeleteFailed => '思い出をゴミ箱に移動できませんでした。';

  @override
  String get memoryPhotoRemoveFailed => '写真は削除できませんでした。';

  @override
  String get memoryPlaceLinkRemoveFailed => '場所のリンクを削除できませんでした。';

  @override
  String get memoryTripLinkRemoveFailed => 'トリップリンクを削除できませんでした。';

  @override
  String get memoryMoveToTripFailed => '思い出を移動できませんでした。';

  @override
  String get memoryRemoveFromTrip => '旅行から削除';

  @override
  String get memoryMoveToAnotherTrip => '別の旅行に移動する';

  @override
  String get travelBookPageRemoved => 'ページが削除されました。';

  @override
  String get travelBookMovedToTrash => '旅行ブックをゴミ箱に移動しました。';

  @override
  String get travelBookRestoreFailed => '旅行記を復元できませんでした。';

  @override
  String get travelBookPreparingPdf => 'PDFを準備中…';

  @override
  String exportPdfProgress(Object percent) {
    return 'PDFを書き出しています… $percent%';
  }

  @override
  String get travelBookDeleteTitle => '旅行記をゴミ箱に移動しますか？';

  @override
  String get travelBookDeleteWarning =>
      '旅行記、ページ、関連メディアは30日間復元できます。元の旅行と思い出は変更されません。';

  @override
  String get travelBookDeleteFailed => '旅行記をゴミ箱に移動できませんでした。';

  @override
  String get backupMemories => '思い出';

  @override
  String backupMemoryCount(int count) {
    return '$count 件の思い出';
  }

  @override
  String backupTravelBookCount(int count) {
    return '旅行記 $count 冊';
  }

  @override
  String get backupInProgress => 'バックアップ中…';

  @override
  String get backupPasswordTitle => '暗号化バックアップ';

  @override
  String get backupPasswordWarning => 'パスワードを忘れたバックアップは復元できません。';

  @override
  String get backupPasswordRestoreInstruction =>
      'このバックアップを復元するにはパスワードを入力してください。';

  @override
  String get backupErrorPassword => 'このパスワードはバックアップと一致しません。';

  @override
  String get backupErrorUnsupported => 'このバックアップのバージョンはサポートされていません。';

  @override
  String get backupErrorMissing => '選択したバックアップファイルが見つかりません。';

  @override
  String get backupErrorStorage => 'この操作を完了するための空き容量が不足しています。';

  @override
  String get backupErrorCorrupted => 'このバックアップは破損しているか不完全です。';

  @override
  String get backupErrorGeneric => 'このバックアップを安全に開けませんでした。別のコピーを試してください。';

  @override
  String get backupErrorCreateGeneric => 'バックアップを作成できませんでした。もう一度お試しください。';

  @override
  String get backupErrorBusy => '別のデータ処理が進行中です。しばらくしてからもう一度お試しください。';

  @override
  String get backupErrorFileAccess =>
      'バックアップファイルを読み書きできませんでした。ファイルへのアクセス権と空き容量を確認してください。';

  @override
  String get backupPasswordLabel => 'パスワード';

  @override
  String get backupConfirmPasswordLabel => 'パスワードを再入力';

  @override
  String get backupPasswordMismatch => 'パスワードが一致しません。';

  @override
  String get backupContinue => '続ける';

  @override
  String get a11yRevealEntry => 'パスワードを表示';

  @override
  String get a11yConcealEntry => 'パスワードを隠す';

  @override
  String get backupProgressPreparing => 'バックアップを準備しています…';

  @override
  String get backupProgressAddingDatabase => 'データベースを追加しています…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return '$total の $current の写真を追加しています…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return '$total のサムネイル $current を追加しています…';
  }

  @override
  String get backupProgressAddingMetadata => 'メタデータを追加しています…';

  @override
  String get backupProgressCreatingArchive => 'バックアップ アーカイブを作成しています…';

  @override
  String get backupProgressComplete => 'バックアップが完了しました。';

  @override
  String get backupProgressDerivingKey => '暗号化キーを作成しています…';

  @override
  String get backupProgressEncrypting => 'バックアップを暗号化しています…';

  @override
  String get backupProgressEncrypted => '暗号化バックアップが完了しました。';

  @override
  String get backupProgressReading => 'バックアップを読み取り中…';

  @override
  String get backupProgressRestoringDatabase => 'データベースを復元中…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return '$total の写真 $current を復元しています…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return '$total のサムネイル $current を復元しています…';
  }

  @override
  String get backupProgressFinalizing => '復元を終了しています…';

  @override
  String get backupProgressRestoreComplete => '復元が完了しました。';

  @override
  String get backupProgressDecrypting => 'バックアップを復号化しています…';

  @override
  String get backupProgressVerified => '暗号化されたバックアップが確認されました。';

  @override
  String get travelMapSearchNewPlaces => '新しい場所を探す';

  @override
  String get travelMapSwitchTo2d => '2D ビューに切り替える';

  @override
  String get travelMapSwitchTo3d => '3D ビューに切り替える';

  @override
  String get travelMapResetNorth => '北にリセット';

  @override
  String get travelMapFocusMyLocation => '私の場所に行く';

  @override
  String get travelMapPlacePinHint => '地図を移動してピンを配置します。';

  @override
  String get travelMapChoosePlaceTitle => 'ここがその場所ですか？';

  @override
  String get travelMapChoosePlaceBody => '地図に表示されている場所の 1 つを選択するか、独自のピンを追加します。';

  @override
  String get commonSaved => '保存されました';

  @override
  String get travelMapAtlasDetail => 'アトラスの詳細';

  @override
  String get backupCreateEncrypted => 'パスワードで保護されたバックアップを作成する';

  @override
  String get memoryRemovePhoto => '思い出から写真を削除';

  @override
  String get tripCoverChanged => '旅行のカバー写真を変更しました。';

  @override
  String get tripCoverChangeFailed => '旅の表紙を変更できませんでした。';

  @override
  String get tripCoverRemoved => '旅行のカバー写真を削除しました。';

  @override
  String get tripCoverRemoveFailed => '旅行のカバー写真を削除できませんでした。';

  @override
  String get tripMovedToTrash => '旅をゴミ箱に移動しました。思い出はアーカイブに残ります。';

  @override
  String get tripRestoreFailed => '旅を復元できませんでした。';

  @override
  String get tripDeleteFailed => '旅行をゴミ箱に移動できませんでした。';

  @override
  String get tripRemoveCover => '旅行のカバー写真を削除';

  @override
  String poiTrashWarning(Object name) {
    return '$name はゴミ箱に30日間保持されます。思い出と旅行先の関連付けは保持され、写真は削除されません。';
  }

  @override
  String get poiMovedToTrash => '場所はゴミ箱に移動されました。';

  @override
  String get poiRestoreFailed => '場所を復元できませんでした。';

  @override
  String get poiDeleteFailed => '場所をゴミ箱に移動できませんでした。';

  @override
  String get poiVisitsTitle => '訪問';

  @override
  String get poiVisitsSubtitle => '日付を修正するか、手動による訪問を削除してください。';

  @override
  String get poiVisitFromMemory => '思い出から記録';

  @override
  String get poiVisitManual => '手動で記録した訪問';

  @override
  String get poiEditVisitDate => '訪問日を編集する';

  @override
  String get poiRemoveVisit => '訪問を削除する';

  @override
  String get poiVisitUpdated => '訪問を更新しました。';

  @override
  String get poiVisitUpdateFailed => '訪問を更新できませんでした。';

  @override
  String get poiPhotoUnavailable => '写真が利用できません';

  @override
  String get memoryRemoveSpecificPlace => '場所を削除';

  @override
  String get restoreRecoveryBlockedMessage =>
      '復元を完了できませんでした。データは保護されています。アプリを開く前にもう一度お試しください。';

  @override
  String get appearanceTitle => '外観';

  @override
  String get appearanceSubtitle => 'Travel Archive の外観を選択します。';

  @override
  String get themeSystemDefault => 'システムの設定';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get offlineDestinationDownload => 'オフライン用にダウンロード';

  @override
  String get offlineDestinationZoom => 'ズーム 13 まで';

  @override
  String offlineDestinationTiles(int count) {
    return '$count 個の地図タイル';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return '約 $min～$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      '以前にキャッシュされた地図データを再利用します。実際のネットワーク使用量は地図全体のサイズより少なくなる場合があります。';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return '$destination のオフラインマップをダウンロード';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return '$destination をオフライン用にダウンロード';
  }

  @override
  String get offlineMapFixedZoom => '旅行先と周辺の詳細を含みます';

  @override
  String offlineMapTileCount(int count) {
    return '地図タイル $count 個';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return '約 $minimum～$maximum';
  }

  @override
  String get offlineMapStorageUnknown => '利用可能なストレージを読み取れませんでした';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return '利用可能なストレージ: $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      'この旅行先は広い範囲を含みます。ダウンロード前に確認してください。';

  @override
  String get offlineMapCacheReuse =>
      '以前にキャッシュされた地図データが再利用されます。実際のネットワーク使用量は地図全体のサイズより少ない場合があります。';

  @override
  String offlineMapNetworkState(String network) {
    return 'ネットワーク: $network';
  }

  @override
  String get offlineMapAllowMobileData => 'このダウンロードでモバイルデータを許可';

  @override
  String get offlineMapWifiDefault => '既定では Wi-Fi のみ有効です。';

  @override
  String get offlineMapNetworkWifi => 'Wi-Fi';

  @override
  String get offlineMapNetworkMobile => 'モバイルデータ';

  @override
  String get offlineMapNetworkOffline => '接続なし';

  @override
  String get offlineMapNetworkUnknown => 'ネットワーク状態を取得できません';

  @override
  String offlineMapProgress(int completed, int required) {
    return '$required 件中 $completed 件をダウンロード済み';
  }

  @override
  String get offlineMapCancel => 'ダウンロードをキャンセル';

  @override
  String get offlineMapDownloadAction => 'オフライン用にダウンロード';

  @override
  String get offlineMapErrorInvalidBounds => 'この旅行先はオフラインでは利用できません。';

  @override
  String get offlineMapErrorRegionTooLarge => 'この旅行先全体をオフライン用に保存できません。';

  @override
  String get offlineMapErrorTileLimit => 'このダウンロードはオフラインタイルの安全上限を超えています。';

  @override
  String get offlineMapErrorStorage => 'このダウンロードには利用可能なストレージが不足しています。';

  @override
  String get offlineMapErrorWifi => 'Wi-Fi に接続するか、モバイルデータを許可してください。';

  @override
  String get offlineMapErrorNetwork => 'この地図をダウンロードするにはネットワーク接続が必要です。';

  @override
  String get offlineMapErrorProviderDisabled =>
      '地図のダウンロードは一時的に利用できません。しばらくしてからもう一度お試しください。';

  @override
  String get offlineMapErrorProviderUnavailable =>
      '地図のダウンロードサービスを利用できません。しばらくしてからもう一度お試しください。';

  @override
  String get offlineMapErrorRepair => '使用する前にこの地図を修復してください。';

  @override
  String get offlineMapErrorPartial =>
      '一方の地図テーマのみ準備できています。もう一方を完了するにはダウンロードを修復してください。';

  @override
  String get offlineMapErrorDelete => 'ダウンロードした地図を削除できませんでした。もう一度お試しください。';

  @override
  String get offlineMapErrorDownload => '地図をダウンロードできませんでした。もう一度お試しください。';

  @override
  String get offlineMapSettingsTitle => 'オフライン地図';

  @override
  String get offlineMapSettingsEmpty => 'ダウンロードした旅行先はまだありません。';

  @override
  String get offlineMapPause => '一時停止';

  @override
  String get offlineMapResume => '再開';

  @override
  String get offlineMapRepair => '修復';

  @override
  String get offlineMapStateDownloaded => 'ダウンロード済み';

  @override
  String get offlineMapStateDownloading => 'ダウンロード中';

  @override
  String get offlineMapStatePaused => '一時停止中';

  @override
  String get offlineMapStateNeedsRepair => '修復が必要';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return 'ライト: $light · ダーク: $dark';
  }

  @override
  String get offlineMapThemeReady => '利用可能';

  @override
  String get offlineMapThemeMissing => '修復が必要';

  @override
  String offlineMapLastValidated(String date) {
    return '最終確認: $date';
  }

  @override
  String get offlineMapOutsideCoverage => 'ダウンロード済みの地図範囲外です。';

  @override
  String get offlineMapReturnToCoverage => 'ダウンロード済みの範囲に戻る';

  @override
  String get offlineMapChooseDestinationAction => 'ダウンロードする旅行先を選択';

  @override
  String get offlineMapChooseDestinationTitle => '旅行先を選択';

  @override
  String get offlineMapChooseDestinationSubtitle => '国を選択するか、旅行先を検索します。';

  @override
  String get offlineMapSearchDestinationHint => '旅行先または国を検索';

  @override
  String get offlineMapNoDestinationsFound => '旅行先が見つかりません。';

  @override
  String get onThisDayRemindersTitle => 'この日のリマインダー';

  @override
  String get onThisDayRemindersOff => 'リマインダーはオフです。';

  @override
  String get onThisDayRemindersActive => 'リマインダーはこのデバイスで設定されています。';

  @override
  String get notificationModeOff => 'オフ';

  @override
  String get notificationModeHighlights => 'ハイライト';

  @override
  String get notificationModeEveryMatchingDay => '一致する毎日';

  @override
  String get notificationShowDetails => '通知に「この日」のラベルを表示';

  @override
  String get notificationPrivacyDescription =>
      '思い出、場所、メモ、写真、位置情報の詳細はロック画面に表示されません。';

  @override
  String get notificationReminderTime => '通知時刻';

  @override
  String get notificationPermissionDenied => 'リマインダーを使うには、「設定」で通知をオンにしてください。';

  @override
  String get notificationChannelName => 'Travel Archive のリマインダー';

  @override
  String get notificationChannelDescription => 'このデバイス上の非公開の思い出リマインダー';

  @override
  String get offlineMapThemeChoiceTitle => 'ダウンロードする地図テーマ';

  @override
  String get offlineMapThemeChoiceLight => 'ライト';

  @override
  String get offlineMapThemeChoiceDark => 'ダーク';

  @override
  String get offlineMapThemeChoiceBoth => 'ライトとダーク';

  @override
  String get offlineMapThemeNotSelected => '未選択';

  @override
  String get offlineMapDownloadsTitle => 'ダウンロード済みの地図';

  @override
  String get offlineMapDownloadsSubtitle => 'このデバイスに保存した旅行先の地図';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '旅行先 $count 件をダウンロード済み',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => 'ゴミ箱';

  @override
  String get trashEmptyBody => '削除したコンテンツは完全に削除されるまで30日間ここに保存されます。';

  @override
  String get trashRestore => '復元';

  @override
  String get trashDeletePermanently => '完全に削除';

  @override
  String get trashEmpty => 'ゴミ箱を空にする';

  @override
  String get trashPermanentDeleteMessage => 'この操作は元に戻せません。';

  @override
  String get trashRestored => 'コンテンツを復元しました。';

  @override
  String get trashDeleted => 'ゴミ箱を空にしました。';

  @override
  String get trashItemDeleted => 'コンテンツを完全に削除しました。';

  @override
  String get trashDeleteBlocked => '安全性を確認できなかったため、コンテンツは削除されませんでした。';

  @override
  String get trashDeleteRecovery => 'コンテンツをまだ完全に削除できません。';

  @override
  String get trashEmptyPartial => '一部のコンテンツを完全に削除しました。';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件を選択中',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => 'すべて選択解除';

  @override
  String get trashSelectAll => 'すべて選択';

  @override
  String get trashSelect => '選択';

  @override
  String get trashMoreOptions => 'その他のオプション';

  @override
  String trashRestorePartial(int restored, int failed) {
    return '復元済み: $restored · 未復元: $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件を復元しました',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件を完全に削除しますか？',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage => 'これらの項目はデバイスから削除され、復元できなくなります。';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ゴミ箱の$count件を完全に削除しますか？',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      'ゴミ箱内のすべての項目がこのデバイスから完全に削除されます。この操作は取り消せません。';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件を完全に削除しました',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '$deleted件を削除',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining件がゴミ箱に残っています',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ゴミ箱に$count件',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary => '項目は30日後に完全に削除されます。それまでは復元できます。';

  @override
  String get trashEmptyTitle => 'ゴミ箱は空です';

  @override
  String get trashRecoveryRequired => '復旧が必要です';

  @override
  String get trashPendingPermanentDeletion => '完全削除を保留中';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '残り$count日',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => '思い出';

  @override
  String get trashKindPhoto => '写真';

  @override
  String get trashKindTrip => '旅行';

  @override
  String get trashKindPlace => '場所';

  @override
  String get trashKindTravelBook => '旅行記';

  @override
  String get trashKindTravelBookPage => '旅行記のページ';

  @override
  String get trashKindUnknown => '不明な項目';

  @override
  String get trashUntitledMemory => '名称未設定の思い出';

  @override
  String get trashUntitledPhoto => '名称未設定の写真';

  @override
  String get trashUntitledTrip => '名称未設定の旅行';

  @override
  String get trashUntitledPlace => '名称未設定の場所';

  @override
  String get trashUntitledTravelBook => '名称未設定の旅行記';

  @override
  String get trashUntitledTravelBookPage => '名称未設定のページ';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return '$destination の地図を削除しますか？';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      '現在のダウンロードを停止し、オフライン地図データをこのデバイスから削除します。';

  @override
  String get offlineMapDeleteMessage =>
      'この旅行先のオフライン地図データをデバイスから削除します。後でもう一度ダウンロードできます。';

  @override
  String get offlineMapDeleteAction => '地図を削除';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get offlineMapStoredOnDevice =>
      '選択した旅行先の範囲は、オフライン利用のためこのデバイスだけに保存されます。';

  @override
  String get travelBookFieldStats => '旅の豆知識';

  @override
  String get travelBookFieldChapterTitle => '場所のタイトル';

  @override
  String get travelBookFieldChapterDate => '場所の日付';

  @override
  String get travelBookFieldChapterStats => '場所の情報';

  @override
  String get travelBookFieldChapterSummary => '場所の物語';

  @override
  String get travelBookFieldAttribution => 'クレジット';

  @override
  String get travelBookFieldBrandName => 'アプリ名';

  @override
  String get travelBookFieldBookType => 'ブックレーベル';

  @override
  String get travelBookStudioSource => 'ストーリー';

  @override
  String get travelBookStudioPage => 'ページ';

  @override
  String get travelBookStudioBook => '本';

  @override
  String get travelBookStudioPreview => 'プレビュー';

  @override
  String get travelBookStudioStoryboard => '全ページ';

  @override
  String get travelBookStudioDuplicatePage => 'ページを複製';

  @override
  String get travelBookStudioDraftChanged => '変更が保存されました。プレビューには更新が必要です';

  @override
  String get travelBookStudioPreviewReady => '変更が保存されました · プレビューの準備ができました';

  @override
  String get travelBookStudioEditPage => '編集ページ';

  @override
  String get travelBookStudioPageActions => 'ページのアクション';

  @override
  String get travelBookStudioNoMemories => '利用できる元の思い出がありません。';

  @override
  String get travelBookStudioIncluded => '同梱';

  @override
  String get travelBookStudioExcluded => '除外';

  @override
  String get travelBookStudioBookStyle => 'ページスタイル';

  @override
  String get travelBookStudioBookStyleDescription =>
      '本全体のタイポグラフィ、間隔、写真の処理を変更します。';

  @override
  String get travelBookStudioColorMoodDescription =>
      'ページを再配置せずに、アクセントと表紙のパレットを変更します。';

  @override
  String get travelBookStudioArrangeMemoryPages => '写真を選んでページを配置する';

  @override
  String get travelBookStudioPhotoSelectionHint =>
      '写真をタップして、ブックに含めたり、ブックから削除したりできます。';

  @override
  String get travelBookStudioPageDistribution => 'ページ分け';

  @override
  String get travelBookStudioPageDistributionHint =>
      '分割を選択し、写真をタップして正確に移動または並べ替えます。';

  @override
  String get travelBookStudioApplyPagePlan => '申請・更新ページ';

  @override
  String get travelBookStudioMovePhotoHere => 'ここに移動';

  @override
  String get travelBookStudioSelectedPhotoActions => '選択した写真';

  @override
  String get travelBookStudioEarlier => '前';

  @override
  String get travelBookStudioLater => '後で';

  @override
  String get travelBookStudioPreviousPage => '前のページへ';

  @override
  String get travelBookStudioNextPage => '次のページ';

  @override
  String get travelBookStudioMoveToNewPage => '新しいページへ移動';

  @override
  String get travelBookStudioArrangePhotos => '写真を整理する';

  @override
  String get travelBookStudioBookDetails => '書籍詳細';

  @override
  String get travelBookStudioBookDetailsDescription => '著者、表紙カラー、本文、最終ページ';

  @override
  String get travelBookStudioPageStructure => '本の構成';

  @override
  String get travelBookStudioDuplicateFailed => 'ページを複製できませんでした。';

  @override
  String get travelBookStudioExportCancelled => 'PDF エクスポートがキャンセルされました';

  @override
  String get travelBookEditorSaved => '保存しました';

  @override
  String get travelBookEditorUpdating => 'ブックを更新中…';

  @override
  String get travelBookEditorUpdateFailed => 'プレビューを更新できませんでした';

  @override
  String get travelBookEditorLayout => 'レイアウト';

  @override
  String get travelBookEditorContent => '内容';

  @override
  String get travelBookEditorAppearance => '外観';

  @override
  String get travelBookEditorPages => 'ページ';

  @override
  String get travelBookEditorExport => 'エクスポート';

  @override
  String get travelBookEditorCompatibleLayouts => 'このページのレイアウト';

  @override
  String get travelBookEditorNoAlternateLayouts => 'この写真に最適なレイアウトです。';

  @override
  String get travelBookEditorRecommended => '推奨';

  @override
  String get travelBookEditorApplyLayout => 'レイアウトを使用する';

  @override
  String get travelBookEditorPageStyle => 'ページスタイル';

  @override
  String get travelBookEditorAccentColor => 'アクセントカラー';

  @override
  String get travelBookEditorBackground => '背景';

  @override
  String get travelBookEditorCoverPhoto => 'カバー写真';

  @override
  String get travelBookEditorBookOrganizerHint =>
      '思い出の章はまとめて、その他のページは個別に移動できます。';

  @override
  String get travelBookEditorMemoryChapters => '思い出の章';

  @override
  String get travelBookEditorManualPages => 'ページ追加';

  @override
  String get travelBookEditorFixedPage => '固定ブックセクション';

  @override
  String get travelBookEditorAddedPage => '書籍セクションを追加しました';

  @override
  String get travelBookEditorSelectPhoto => '写真を選択してください';

  @override
  String get travelBookEditorEditEnding => '編集終了';

  @override
  String get travelBookEditorRemoveEnding => '終了ページを削除';

  @override
  String get travelBookEditorAddEnding => 'エンディングページを追加';

  @override
  String get travelBookEditorEndingPageDescription => 'いつでも編集できる締めくくりの言葉です。';

  @override
  String get travelBookEditorMapPagesTitle => 'ジャーニーマップ';

  @override
  String get travelBookEditorMapPagesSubtitle => '位置情報がある場合は概要地図を追加します。';

  @override
  String get travelBookEditorPhotoHero => 'メイン写真にする';

  @override
  String get travelBookEditorPhotoExclude => '本から削除';

  @override
  String get travelBookEditorKeepOneMemory =>
      '旅行記には少なくとも 1 つの思い出が残されていなければなりません';

  @override
  String get travelBookEditorMemoryRemoved => '思い出をブックから外しました';

  @override
  String get travelBookEditorRemoveMemoryTitle => 'この思い出を外しますか？';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      'ページはこのブックから削除されます。思い出と写真はアーカイブに残ります。';

  @override
  String get travelBookEditorPageTools => 'ページツール';

  @override
  String get travelBookEditTitle => 'タイトル';

  @override
  String get travelBookEditDate => '日付';

  @override
  String get travelBookEditLocation => '場所';

  @override
  String get travelBookEditStory => 'ストーリー';

  @override
  String get travelBookEditCover => '表紙の編集';

  @override
  String get travelBookCoverSubtitle => 'サブタイトル';

  @override
  String get travelBookCoverYear => '年';

  @override
  String get travelBookAddTextPageTitle => 'テキストページ';

  @override
  String get travelBookAddTextPageSubtitle => '思い出の章の間に自由なテキストを追加します。';

  @override
  String get travelBookAddTextPageDialogTitle => '新しいテキスト ページ';

  @override
  String get travelBookAddTextPageDialogHint => 'テキストを入力します';

  @override
  String get travelBookAddCoverPageSubtitle => 'ブックカバーを元に戻します。';

  @override
  String get travelBookAddSummaryPageSubtitle => '旅の統計ページを復元します。';

  @override
  String get travelBookEditorBookUpdated => '本を更新しました';

  @override
  String get travelBookPreviewZoomIn => '拡大';

  @override
  String get travelBookPreviewZoomOut => 'ズームアウト';

  @override
  String get travelBookMoveEarlier => '左に移動';

  @override
  String get travelBookMoveLater => '右に移動';

  @override
  String get travelBookMoveToPreviousPage => '前のページへ';

  @override
  String get travelBookMoveToNextPage => '次のページ';

  @override
  String get travelBookMoveToNewPage => '新しいページ';

  @override
  String get travelBookLibraryContinue => '続きを読む';

  @override
  String get travelBookLibraryDuplicate => 'ブックを複製';

  @override
  String get travelBookLibraryLastEdited => '最終編集日';

  @override
  String get travelBookExportPreflightReady => 'PDF としてエクスポートする準備ができました';

  @override
  String get travelBookExportPreflightStale => 'エクスポート前にプレビューが更新されます';

  @override
  String get travelBookStudioCoverColorSand => 'サンド';

  @override
  String get travelBookStudioCoverColorWarmWhite => 'ウォームホワイト';

  @override
  String get travelBookStudioCoverColorMist => 'ミスト';

  @override
  String get travelBookStudioCoverColorSage => 'セージ';

  @override
  String get travelBookStudioCoverColorStone => 'ストーン';

  @override
  String get travelBookStudioCoverColorMidnight => 'ミッドナイト';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return '$title のコピー';
  }

  @override
  String get poiCategoryHistoricSite => '歴史的名所';

  @override
  String get poiCategoryArchaeologicalSite => '考古遺跡';

  @override
  String get poiCategoryMonument => '記念碑・記念施設';

  @override
  String get poiCategoryCastle => '城・宮殿';

  @override
  String get poiCategoryHeritageSite => '文化遺産';

  @override
  String get poiCategoryMuseum => '博物館';

  @override
  String get poiCategoryArtsCulture => '芸術・文化';

  @override
  String get poiCategoryTheatre => '劇場・舞台芸術';

  @override
  String get poiCategoryReligious => '宗教施設';

  @override
  String get poiCategoryNaturalSite => '自然';

  @override
  String get poiCategoryPark => '公園・庭園';

  @override
  String get poiCategoryViewpoint => '展望スポット';

  @override
  String get poiCategoryPublicSquare => '広場・公共空間';

  @override
  String get poiCategoryLandmark => 'ランドマーク';

  @override
  String get poiCategoryMarket => '市場';

  @override
  String get poiCategoryFood => '飲食';

  @override
  String get poiCategoryActivity => 'アクティビティ・観光施設';

  @override
  String get poiCategoryOther => 'その他';

  @override
  String get countryDestinationAndPlaceSearchHint => '旅行先またはスポットを検索';

  @override
  String get poiVisitStatusTitle => '訪問状況';

  @override
  String get commonContinue => '続ける';

  @override
  String get commonSearch => '検索';

  @override
  String get commonNoResults => '結果がありません';

  @override
  String get commonClear => 'クリア';

  @override
  String get commonSelectAll => 'すべて選択';

  @override
  String get memoriesFutureNoteBody =>
      '思い出、写真、旅、旅行記、統計をひとつのプライベートなアーカイブにまとめます。';

  @override
  String get travelBookSourcePickerTitle => '旅行ブックを作成';

  @override
  String get travelBookSourcePickerHeadline => 'どんな旅を本にしますか？';

  @override
  String get travelBookSourcePickerSubtitle =>
      '旅行、期間、国、旅行先、または自分で選んだ思い出を使用します。';

  @override
  String get travelBookSourceTripTitle => '旅から';

  @override
  String get travelBookSourceTripSubtitle => 'ひとつの旅にまとめられた思い出を使います。';

  @override
  String get travelBookSourceDateRangeTitle => '期間から';

  @override
  String get travelBookSourceDateRangeSubtitle => '2つの日付の間に記録した思い出をまとめます。';

  @override
  String get travelBookSourceDestinationTitle => '国または旅行先から';

  @override
  String get travelBookSourceDestinationSubtitle =>
      '同じ国または旅行先に関連付けられた思い出から旅行記を作成します。';

  @override
  String get travelBookSourceMemoriesTitle => '選んだ思い出から';

  @override
  String get travelBookSourceMemoriesSubtitle => '異なる旅、日付、場所の思い出を自由に選びます。';

  @override
  String get travelBookSourceChooseTrip => '旅を選択';

  @override
  String get travelBookSourceChooseDestination => '国または旅行先を選択';

  @override
  String get travelBookSourceChooseMemories => '思い出を選択';

  @override
  String get travelBookSourceNoTripsTitle => '旅がまだありません';

  @override
  String get travelBookSourceNoTripsMessage => '旅を作成するか、期間、場所、選んだ思い出を使ってください。';

  @override
  String get travelBookSourceNoMemoriesTitle => '利用できる思い出がありません';

  @override
  String get travelBookSourceNoMemoriesMessage => '旅行記を作る前に思い出を1件以上追加してください。';

  @override
  String get travelBookSourceNoDestinationsTitle => '旅行先はまだありません';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      '思い出を国または旅行先に関連付けると、場所別の旅行記を作成できます。';

  @override
  String get travelBookEditorPrimaryToolsTitle => 'ブックを編集';

  @override
  String get travelBookEditorPrimaryToolsSubtitle => 'よく使う操作から始めましょう。';

  @override
  String get travelBookEditorEditContent => '内容を編集';

  @override
  String get travelBookEditorThemeTool => 'テーマを選択';

  @override
  String get shareMapCustomize => 'カスタマイズ';

  @override
  String get shareMapPresetSection => 'プリセット';

  @override
  String get shareMapPresetBalanced => 'バランス';

  @override
  String get shareMapPresetClean => 'シンプル';

  @override
  String get shareMapPresetStory => 'ストーリー';

  @override
  String get backupCloudTitle => 'クラウドまたはファイルに保存';

  @override
  String get backupCloudBody =>
      'Travel Archive は暗号化された .mmbak ファイルを作成します。システムの選択画面で Drive、iCloud、OneDrive、端末フォルダなどを選びます。';

  @override
  String get backupCloudCreateEncrypted => '暗号化バックアップを作成';

  @override
  String get backupCreateNewEncrypted => '新しい暗号化バックアップを作成';

  @override
  String get backupCloudSaveAction => 'クラウドまたはファイルに保存';

  @override
  String get backupPlainZipTitle => '暗号化されていない ZIP を作成';

  @override
  String get backupPlainZipSubtitle =>
      '旧形式との互換性が必要な場合だけ使ってください。ファイルを持つ人は内容を読めます。';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'この日の思い出 $count 件',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceDateRangeName(String end, String start) {
    return '$start〜$end';
  }

  @override
  String travelBookSourceSelectedMemoriesName(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '選択した思い出 $count 件',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '思い出$memories件',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '写真$photos枚',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String travelBookSourceMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '思い出 $count 件',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '$count 件選択';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '思い出の写真$photoCount枚',
    );
    return '$poiName、$_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => '思い出を開く';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return '$entityNameガイド';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return '$entityNameの旅行先';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return '$entityNameの場所';
  }

  @override
  String get commonMoveToTrash => 'ゴミ箱に移動';

  @override
  String get countryDestinationsLoadingSubtitle => '旅行先を読み込んでいます。';

  @override
  String get drilldownEmptyMemorySubtitle => '思い出を追加すると、ここに表示されます。';

  @override
  String get drilldownEmptyVisitedSubtitle => '旅行先を訪問済みにすると、ここに表示されます。';

  @override
  String get drilldownEmptyPlannedSubtitle => '旅行先を予定に追加すると、ここに表示されます。';

  @override
  String get drilldownEmptyWishlistSubtitle => '旅行先を行きたい場所に保存すると、ここに表示されます。';

  @override
  String get memoryDetailUnavailableSubtitle => '削除されたか、利用できなくなった可能性があります。';

  @override
  String get galleryLoadingSubtitle => '写真を準備しています。';

  @override
  String get homeSuggestionImportCta => '写真を選ぶ';

  @override
  String get homeSuggestionDraftCta => '続ける';

  @override
  String get homeSuggestionLastPlaceCta => '場所を開く';

  @override
  String get homeSuggestionTravelBookCta => '旅行記を開く';

  @override
  String get searchMemoriesLabel => '思い出';

  @override
  String poiStatusWishlistAdded(String name) {
    return '$nameをウィッシュリストに追加しました。';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return '$nameをウィッシュリストから削除しました。';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return '$nameを予定に追加しました。';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return '$nameを予定から削除しました。';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件の思い出',
    );
    return '$_temp0';
  }

  @override
  String archivePhotoCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count枚の写真',
    );
    return '$_temp0';
  }

  @override
  String archiveTripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count件の旅行',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count冊の本',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => '検索範囲';

  @override
  String get welcomeExplore => 'まずは見てみる';

  @override
  String get welcomeRestore => 'バックアップを復元';

  @override
  String get firstMemoryTitle => '最初の思い出';

  @override
  String get firstMemorySubtitle => 'ひとつの瞬間。思い出せる場所。';

  @override
  String get firstMemoryWhere => 'どこでの思い出ですか？';

  @override
  String get firstMemorySaved => '最初の思い出を保存しました';

  @override
  String get tourDiscover => '見つける';

  @override
  String get tourCollect => '残す';

  @override
  String get tourRelive => '振り返る';

  @override
  String get tourDiscoverTitle => 'まだ知らない\n世界へ。';

  @override
  String get tourDiscoverBody => 'アトラスで国や都市、スポットを探索。近くにも遠くにも、新しい行き先が見つかります。';

  @override
  String get tourCollectTitle => 'あなたの場所。\nあなたの物語。';

  @override
  String get tourCollectBody => '訪れた場所や行きたい場所をマーク。写真やメモを自分だけの地図とアーカイブにまとめましょう。';

  @override
  String get tourReliveTitle => '旅の時間を\n一冊に。';

  @override
  String get tourReliveBody =>
      '思い出をトラベルブックにまとめましょう。ページをデザインし、PDFで保存したり共有したりできます。';

  @override
  String get tourNext => '次へ';

  @override
  String get tourStart => '探索を始める';

  @override
  String get tourSample => 'サンプルプレビュー';

  @override
  String get tourSampleTitle => 'カッパドキアの朝';

  @override
  String get tourSampleNote => '日の出とともに気球が空へ。しばらく、ただ眺めていた。';

  @override
  String get tourBookLabel => 'トラベルブック';

  @override
  String get tourReplay => 'Travel Archiveの使い方';

  @override
  String get aboutPoweredByFlutter => 'Flutter で開発';

  @override
  String get importPhotoAccessSettings => '写真へのアクセス設定';

  @override
  String get importPhotoAccessDenied =>
      '写真へのアクセスはオフになっています。設定で変更するか、アプリに戻って写真なしで思い出を作成できます。';

  @override
  String get importPhotoAccessRestricted =>
      'このデバイスでは写真へのアクセスが制限されています。アプリに戻って写真なしで思い出を作成できます。';

  @override
  String get importPhotoAccessUnavailable => '写真へのアクセスを確認できませんでした。もう一度お試しください。';
}

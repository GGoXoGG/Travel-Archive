// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'memory_map_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class MemoryMapLocalizationsPt extends MemoryMapLocalizations {
  MemoryMapLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get backupFileNameLabel => 'minha_cópia_de_segurança';

  @override
  String get travelBookPageBackgroundTitle => 'Cor de fundo';

  @override
  String get travelBookPageBackgroundHelp =>
      'Define a cor de fundo de todas as páginas do livro.';

  @override
  String get travelBookTextColorTitle => 'Cor do texto';

  @override
  String get travelBookTextColorHelp =>
      'Combinações de baixo contraste mostram um aviso antes de serem salvas.';

  @override
  String get travelBookCustomColorLabel => 'Cor personalizada';

  @override
  String get travelBookTextContrastBlocked =>
      'Esta combinação de texto e fundo não é legível o suficiente. Escolha mais contraste.';

  @override
  String get travelBookTextContrastUseAnyway => 'Escolher mesmo assim';

  @override
  String get travelBookTextContrastWarningTitle => 'Baixo contraste de texto';

  @override
  String get travelBookTextContrastWarningBody =>
      'Esta cor pode ser difícil de ler na prévia, no PDF e na impressão. Se continuar, a cor escolhida será usada exatamente.';

  @override
  String get travelBookEditorShowStepTextTitle => 'Mostrar apenas fotos';

  @override
  String get travelBookEditorShowStepTextSubtitle =>
      'Mostra apenas fotos nas páginas de memórias.';

  @override
  String get travelBookEditorShowWeatherTitle => 'Mostrar clima';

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
      'Permita o acesso à localização das fotos para receber sugestões de lugares.';

  @override
  String get aboutTitle => 'Sobre o Travel Archive';

  @override
  String get aboutEyebrow => 'PRIVADO, LOCAL, SEU';

  @override
  String get aboutHeroTitle => 'Seus lugares, sua história.';

  @override
  String get aboutHeroBody =>
      'O Travel Archive reúne os lugares que você descobre com suas fotos e lembranças. Crie seu próprio mapa, reviva suas viagens e transforme suas lembranças em livros de viagem pessoais.';

  @override
  String get aboutPromiseBody =>
      'Novos mapas e informações de lugares online precisam de conexão com a internet.';

  @override
  String get aboutTrustSectionTitle => 'Suas lembranças sob seu controle';

  @override
  String get aboutNoAccountTitle => 'Não precisa de conta';

  @override
  String get aboutNoAccountBody =>
      'Use o Travel Archive sem criar uma conta nem fornecer um endereço de e-mail.';

  @override
  String get aboutNoTrackingTitle => 'Sem anúncios';

  @override
  String get aboutNoTrackingBody =>
      'Não exibimos anúncios nem criamos perfis de comportamento para publicidade.';

  @override
  String get aboutOfflineFirstTitle => 'Com você mesmo offline';

  @override
  String get aboutOfflineFirstBody =>
      'Acesse suas lembranças, viagens e livros salvos sem internet. Use seus mapas baixados offline.';

  @override
  String get aboutDataStorageTitle => 'Lembranças no seu dispositivo';

  @override
  String get aboutDataStorageBody =>
      'Suas lembranças e as fotos adicionadas ficam no seu dispositivo. Não armazenamos seu arquivo nos nossos servidores.';

  @override
  String get aboutBackupTitle => 'Seu backup, sua escolha';

  @override
  String get aboutBackupBody =>
      'O backup criptografado é preparado no seu dispositivo. Só você decide onde salvá-lo.';

  @override
  String get aboutRecoveryNoteTitle => 'Guarde um backup';

  @override
  String get aboutRecoveryNoteBody =>
      'Sem uma conta, não podemos restaurar seu arquivo de um servidor. Faça backup antes de trocar de aparelho ou excluir o app.';

  @override
  String get aboutInformationSectionTitle => 'Informações e suporte';

  @override
  String get aboutWebsite => 'Site';

  @override
  String get aboutPrivacyRequests => 'Solicitações de privacidade';

  @override
  String get aboutPrivacyPolicy => 'Política de privacidade';

  @override
  String get aboutTerms => 'Termos de uso';

  @override
  String get aboutOpenSourceLicenses => 'Licenças';

  @override
  String get aboutSupport => 'Suporte do aplicativo';

  @override
  String get aboutLegalNotConfigured => 'Disponível com o lançamento público';

  @override
  String get aboutLegalUnavailableBadge => 'Ainda não publicado';

  @override
  String get aboutSupportUnavailableTitle => 'Informações de suporte copiadas';

  @override
  String get aboutSupportUnavailableMessage =>
      'Cole a versão do app na sua solicitação de suporte.';

  @override
  String aboutVersionBuild(String version, String build) {
    return 'Versão $version · Build $build';
  }

  @override
  String get addMemoryAddTagHint => 'Adicionar tag...';

  @override
  String get addMemoryCamera => 'Câmera';

  @override
  String get addMemoryChangeDate => 'Alterar';

  @override
  String get addMemoryDetailsSection => 'Detalhes';

  @override
  String get addMemoryContentRequired =>
      'Adicione uma nota ou uma foto para guardar esta memória.';

  @override
  String addMemoryError(Object error) {
    return 'Erro: $error';
  }

  @override
  String get addMemoryGallery => 'Galeria';

  @override
  String get addMemoryNoteHint => 'Escreva sua memória, notas, pensamentos...';

  @override
  String get addMemoryPhotoHelper =>
      'Adicione uma ou mais fotos para transformar isso em um registro completo.';

  @override
  String get addMemoryPhotoWillBeRemoved =>
      'Esta foto será removida ao guardar.';

  @override
  String get addMemoryPhotos => 'Fotos';

  @override
  String get addMemoryRating => 'Nota';

  @override
  String get memoryDetailNotesSection => 'Notas';

  @override
  String get memoryDetailRating => 'Classificação';

  @override
  String get addMemorySave => 'Salvar';

  @override
  String get addMemorySaved => 'Memória salva!';

  @override
  String addMemoryDuplicatePhotosSkipped(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count fotos duplicadas foram ignoradas.',
      one: '1 foto duplicada foi ignorada.',
    );
    return '$_temp0';
  }

  @override
  String get addMemoryUnsavedTitle => 'Manter este rascunho?';

  @override
  String get addMemoryUnsavedBody =>
      'Há alterações que ainda não foram salvas.';

  @override
  String get addMemoryKeepDraft => 'Manter rascunho';

  @override
  String get addMemoryDiscardChanges => 'Descartar alterações';

  @override
  String get addMemorySelectedLocation => 'Local escolhido';

  @override
  String get addMemoryStorySection => 'História';

  @override
  String get addMemorySubtitle =>
      'Complete os detalhes e prenda essa memória ao seu mapa.';

  @override
  String get addMemorySuggestedTags => 'Tags sugeridas';

  @override
  String get addMemoryTagsSection => 'Etiquetas';

  @override
  String get addMemoryTitle => 'Salvar memória';

  @override
  String get addMemoryTitleHint => 'Título';

  @override
  String get addPoiAdded => 'Lugar adicionado!';

  @override
  String get addPoiCategory => 'Categoria';

  @override
  String get addPoiCategorySelect => 'Escolher categoria';

  @override
  String get addPoiCoordinatesHint =>
      'Informe uma latitude e longitude válidas.';

  @override
  String get addPoiCoordinatesOutsideDestinationArea =>
      'As coordenadas têm de estar dentro do destino selecionado.';

  @override
  String get addPoiCoordinatesSuggestion =>
      'Sugestão: você pode copiar as coordenadas do Google Maps.';

  @override
  String get addPoiCoordinatesTitle => 'Coordenadas';

  @override
  String get addPoiLatitude => 'Latitude';

  @override
  String get addPoiLongitude => 'Longitude';

  @override
  String get addPoiNameHint => 'Exemplo: meu café favorito';

  @override
  String get addPoiNameLabel => 'Nome do lugar *';

  @override
  String get addPoiNameRequired => 'Informe primeiro o nome do lugar.';

  @override
  String get addPoiTitle => 'Adicionar novo lugar';

  @override
  String get appTitle => 'Travel Archive';

  @override
  String get backupContents => 'Conteúdo do backup';

  @override
  String get backupContentsSummary =>
      'Inclui todas as suas memórias, fotos, viagens e livros de viagem.';

  @override
  String get backupCreate => 'Criar backup';

  @override
  String get backupCreateNew => 'Criar um novo backup';

  @override
  String get backupCreated => 'Backup criado';

  @override
  String get backupDatabase => 'Banco de dados';

  @override
  String get backupDatabaseValue => 'Todas as memórias e lugares';

  @override
  String get backupEstimatedSize => 'Tamanho estimado';

  @override
  String get backupFailed => 'Falha ao criar backup';

  @override
  String get backupSave => 'Salvar em Arquivos';

  @override
  String get backupSaved => 'Backup salvo';

  @override
  String get backupSaveFailed => 'Não foi possível salvar o backup.';

  @override
  String backupFiles(int count) {
    return '$count fotos';
  }

  @override
  String get backupInfo =>
      'Crie um backup local das suas memórias e fotos. Guarde-o no aparelho ou compartilhe em um lugar seguro.';

  @override
  String get backupHeroTitle => 'Leve suas memórias com você';

  @override
  String get backupHeroBody =>
      'O backup é preparado neste dispositivo. Nada é enviado até você decidir compartilhá-lo.';

  @override
  String get backupLocalOnly =>
      'Os backups permanecem neste dispositivo até você decidir compartilhá-los.';

  @override
  String get backupSecurityTitle => 'Proteger com senha';

  @override
  String get backupSecuritySubtitle =>
      'Criptografe este backup com uma senha que só você conhece.';

  @override
  String get backupRestoreSectionTitle => 'Transfira suas memórias';

  @override
  String get backupRestoreSectionSubtitle =>
      'Escolha um arquivo .zip ou .mmbak protegido por senha de outro dispositivo.';

  @override
  String get backupCancelledTitle => 'Backup cancelado';

  @override
  String get backupCancelledBody =>
      'Nenhum backup foi criado. Você pode tentar novamente quando quiser.';

  @override
  String get backupEstimateUnavailable =>
      'Não foi possível estimar o tamanho do backup agora.';

  @override
  String backupInvalid(Object error) {
    return 'Backup inválido: $error';
  }

  @override
  String get backupNotesBody =>
      '• O backup inclui memórias, fotos e dados de viagem\n• Guarde o ZIP na nuvem se quiser uma segunda cópia\n• Importar ou restaurar substitui os dados atuais\n• Os backups continuam locais até você decidir compartilhar';

  @override
  String get backupNotesTitle => 'Observações';

  @override
  String get backupPhotos => 'Fotos';

  @override
  String get backupRestoreButton => 'Restaurar backup';

  @override
  String get backupEncryptedSummary =>
      'Só quem souber a senha pode ler este backup. Se você esquecê-la, ele não poderá ser aberto.';

  @override
  String get backupRestoreComplete => 'Restauração concluída';

  @override
  String get backupRestoreConfirmTitle => 'Restaurar backup?';

  @override
  String get backupRestoreDone =>
      'O backup foi mesclado com sucesso. Os dados existentes foram preservados.';

  @override
  String backupRestoreExported(Object date) {
    return 'Exportado em: $date';
  }

  @override
  String get backupRestoreFailed => 'Falha na restauração';

  @override
  String backupRestorePhotos(int count) {
    return 'Fotos: $count';
  }

  @override
  String backupRestoreSize(Object size) {
    return 'Tamanho: $size';
  }

  @override
  String get backupRestoreStarting => 'Iniciando restauração...';

  @override
  String backupRestoreSummary(int count) {
    return '$count novas fotos importadas. Os dados existentes foram preservados e os duplicados ignorados.';
  }

  @override
  String backupRestoreMergeSummary(
    Object memories,
    Object places,
    Object photos,
    Object duplicates,
  ) {
    return 'Foram adicionadas $memories memórias, $places lugares e $photos fotos. $duplicates duplicados foram mesclados com segurança.';
  }

  @override
  String get backupRestoreWarning =>
      'Os dados existentes serão mantidos. Novas memórias, lugares, visitas e mídias serão mesclados; duplicados serão mantidos apenas uma vez.';

  @override
  String get backupRestoring => 'Restaurando...';

  @override
  String get backupShare => 'Compartilhar';

  @override
  String backupShareText(Object size) {
    return 'Meu backup do Travel Archive - $size';
  }

  @override
  String backupSizeAndPhotos(Object size, int count) {
    return 'Tamanho: $size - $count fotos';
  }

  @override
  String get backupStarting => 'Iniciando backup...';

  @override
  String get backupSubject => 'Backup do Travel Archive';

  @override
  String get backupTitle => 'Cópia de segurança';

  @override
  String get backupUnknown => 'Desconhecido';

  @override
  String get createMemoryFromPhotos => 'Criar a partir de fotos';

  @override
  String get createMemoryFromPhotosSubtitle =>
      'Escolha fotos e reveja as respetivas localizações.';

  @override
  String get createMemoryManual => 'Adicionar memória';

  @override
  String get createMemoryManualSubtitle =>
      'Escolha um lugar e adicione os detalhes.';

  @override
  String get createMemorySheetSubtitle =>
      'Comece com fotos ou com uma memória ligada a um lugar.';

  @override
  String get createMemorySheetTitle => 'Criar memória';

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonDelete => 'Excluir';

  @override
  String get connectivityOfflineBanner =>
      'Sem ligação: os dados guardados continuam disponíveis. É preciso internet para ver novos locais.';

  @override
  String get commonEnable => 'Ativar';

  @override
  String get commonError => 'Erro';

  @override
  String get commonLoading => 'Carregando...';

  @override
  String get commonOpen => 'Abrir';

  @override
  String get photoAttributionDetails => 'Informações da foto';

  @override
  String get photoAttributionInlineAction => 'Informações da imagem';

  @override
  String get photoAttributionSource => 'Fonte';

  @override
  String get photoAttributionFile => 'Arquivo';

  @override
  String get photoAttributionCreator => 'Autor';

  @override
  String get photoAttributionCredit => 'Créditos';

  @override
  String get photoAttributionLicense => 'Licença';

  @override
  String photoAttributionOpenSource(String source) {
    return 'Ver em $source';
  }

  @override
  String get photoAttributionOpenLicense => 'Ver licença';

  @override
  String get commonRetry => 'Tentar de novo';

  @override
  String get commonSettings => 'Ajustes';

  @override
  String get commonSomethingWentWrong => 'Algo deu errado';

  @override
  String get commonTryAgainLater => 'Tente novamente em instantes.';

  @override
  String get commonViewAll => 'Ver tudo';

  @override
  String get countryLoadingDestinationsSubtitle =>
      'A carregar destinos deste país.';

  @override
  String get countryLoadingPlacesTitle => 'Carregando lugares...';

  @override
  String get countryMapCountryNotFound => 'País não encontrado';

  @override
  String get countryMapLoadFailedTapRetry =>
      'Não foi possível carregar os lugares. Toque para tentar de novo.';

  @override
  String get countryMapMarkedVisited => 'Marcado como visitado';

  @override
  String countryMapDestinationsLoaded(int count) {
    return '$count destinos carregados';
  }

  @override
  String countryMapDestinationsVisible(Object visible, Object total) {
    return 'A mostrar $visible de $total destinos';
  }

  @override
  String get countryMapUnmarked => 'Marca de visitado removida';

  @override
  String get countryNoDestinationsLoadedSubtitle =>
      'Tente carregar novamente os destinos deste país.';

  @override
  String get countryNoDestinationsLoadedTitle =>
      'Ainda não há destinos disponíveis';

  @override
  String get countryNotVisitedState => 'Não visitado';

  @override
  String get countryRefreshingPlaces => 'Atualizando lugares...';

  @override
  String get countryUnknown => 'País indisponível';

  @override
  String get countryVisitedState => 'Visitado';

  @override
  String get drilldownEmptySubtitle =>
      'Quando você adicionar mais memórias, esta área vai começar a ganhar vida.';

  @override
  String get drilldownEmptyTitle => 'Ainda não há resultados';

  @override
  String get drilldownMemoryDestinationsTitle => 'Destinos com memórias';

  @override
  String get drilldownMemoryCountriesTitle => 'Países com memórias';

  @override
  String get drilldownMemoryDetailsTitle => 'Memória';

  @override
  String get drilldownPhotosTitle => 'Fotos';

  @override
  String get drilldownPlannedCountriesTitle => 'Países planejados';

  @override
  String get drilldownPlannedPlacesTitle => 'Lugares planejados';

  @override
  String get drilldownStoryFallback =>
      'Ainda não há notas salvas para esta memória.';

  @override
  String get drilldownVisitedDestinationsTitle => 'Destinos visitados';

  @override
  String get drilldownVisitedCountriesTitle => 'Países visitados';

  @override
  String get drilldownVisitedPlacesTitle => 'Lugares visitados';

  @override
  String get drilldownWishlistCountriesTitle => 'Países na lista de desejos';

  @override
  String get drilldownWishlistPlacesTitle => 'Lugares na lista de desejos';

  @override
  String get globe3dOpen => 'Abrir';

  @override
  String get globe3dSelectedCountryHint => 'Abrir para descobrir destinos';

  @override
  String get globeMarkCountryVisited => 'Marcar país como visitado';

  @override
  String get globeMarkVisited => 'Marcar como visitado';

  @override
  String get globeSearchCountryHint => 'Pesquisar países';

  @override
  String get homeAddMemory => 'Salvar memória';

  @override
  String get homeBackupTooltip => 'Cópia';

  @override
  String get homeContinueDiscoverLabel => 'POR PERTO';

  @override
  String get homeContinueDiscoverSubtitle =>
      'Veja o que existe ao seu redor e guarde o próximo lugar.';

  @override
  String get homeContinueDiscoverTitle => 'Descobertas perto de você';

  @override
  String get homeContinueDraftLabel => 'RASCUNHO';

  @override
  String get homeContinueDraftSubtitle =>
      'Você tem uma memória em andamento esperando por você.';

  @override
  String get homeContinueDraftTitle => 'Terminar rascunho';

  @override
  String get homeContinueLastCountryLabel => 'ÚLTIMO PAÍS';

  @override
  String get homeContinueLastCountrySubtitle =>
      'Abra o país que você estava explorando.';

  @override
  String get homeContinueLastCountryTitle => 'Continuar a explorar';

  @override
  String get homeContinueLastVisitedLabel => 'Último local';

  @override
  String get homeContinueLastVisitedSubtitle =>
      'Abra o último local que consultou.';

  @override
  String get homeContinueLastVisitedTitle => 'Continuar a explorar';

  @override
  String get homeEmptySubtitle =>
      'Adicione sua primeira memória ou explore o que existe por perto.';

  @override
  String get homeEmptyTitle => 'Comece seu mapa de viagens';

  @override
  String get homeDraftCompactSubtitle =>
      'Continue a editar a memória incompleta.';

  @override
  String get homeDraftCompactTitle => 'Continuar rascunho';

  @override
  String get homeEditorialGreeting => 'Olá';

  @override
  String get homeEditorialSubtitle =>
      'Memórias, locais e viagens num só lugar.';

  @override
  String get homeExploreNearby => 'Explorar por perto';

  @override
  String get homeGreetingAfternoon => 'Boa tarde';

  @override
  String get homeGreetingEvening => 'Boa noite';

  @override
  String get homeGreetingMorning => 'Bom dia';

  @override
  String get homeImportTooltip => 'Importar';

  @override
  String get homeHeroEmptyCta => 'Criar a partir de fotos';

  @override
  String get homeHeroEmptySubtitle =>
      'Escolha fotos ou adicione um local para começar.';

  @override
  String get homeHeroEmptyTitle => 'Ainda não há memórias';

  @override
  String get homeHeroLatestBadge => 'Memória mais recente';

  @override
  String get homeHeroViewMemory => 'Ver memória';

  @override
  String get homeInsightActiveDays30 => 'Dias ativos\n(30d)';

  @override
  String get homeInsightDestinationsExplored => 'Destinos\nvisitados';

  @override
  String get homeInsightCountriesVisited => 'Países\nvisitados';

  @override
  String get homeInsightMostActiveMonth => 'Mês mais\nmovimentado';

  @override
  String get homeInsightMostVisited => 'Mais\nvisitado';

  @override
  String get homeInsightSectionTitle => 'Seu mapa de viagem';

  @override
  String get homeInsightTopContinent => 'Continente\nprincipal';

  @override
  String get continentEurope => 'Europa';

  @override
  String get continentAsia => 'Ásia';

  @override
  String get continentAfrica => 'África';

  @override
  String get continentNorthAmerica => 'América do Norte';

  @override
  String get continentSouthAmerica => 'América do Sul';

  @override
  String get continentOceania => 'Oceânia';

  @override
  String get homeInsightTotalMemories => 'Total de\nmemórias';

  @override
  String get homeInsightTripsPlanned => 'Viagens\nplanejadas';

  @override
  String get homeNearbyCardTitle => 'Lugares para descobrir por perto';

  @override
  String homeNearbyCountSubtitle(int count) {
    return '$count lugares por perto';
  }

  @override
  String get homeNearbyCtaEnable => 'Ativar';

  @override
  String get homeNearbyCtaExplore => 'Abrir';

  @override
  String get homeNearbyCtaSettings => 'Ajustes';

  @override
  String get homeNearbyDeniedForever =>
      'Permita o acesso à localização nos ajustes para ver locais próximos.';

  @override
  String get homeNearbyDiscoverSubtitle => 'Veja o que está ao seu redor';

  @override
  String get homeNearbyEnableSubtitle =>
      'Ative a localização para ver lugares por perto';

  @override
  String get homeQuickActionAddMemory => 'Adicionar memória';

  @override
  String get homeQuickActionImport => 'Importar';

  @override
  String get homeQuickActionNearby => 'Perto';

  @override
  String get homeRecentMemoriesTitle => 'Memórias recentes';

  @override
  String get homeRecentEmptySubtitle =>
      'Adicione a sua primeira memória para a ver aqui.';

  @override
  String get homeRecentEmptyTitle => 'Ainda não há memórias';

  @override
  String get homeSearchTooltip => 'Procurar';

  @override
  String get homeSettingsTooltip => 'Ajustes';

  @override
  String homeStatMemoriesThisMonth(int count) {
    return '+$count este mês';
  }

  @override
  String get homeStatMemoriesTitle => 'Memórias';

  @override
  String get homeStatMemoriesTotal => 'Memórias totais';

  @override
  String homeStatDestinationsSubtitle(int count) {
    return '$count destinos';
  }

  @override
  String get homeStatPlacesTitle => 'Locais visitados';

  @override
  String get homeStatPlacesUnit => 'países';

  @override
  String get homeStatsInsightsAction => 'Percepções';

  @override
  String get homeInsightCardThisMonthTitle => 'Este mês';

  @override
  String homeInsightCardMemoryUnit(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'memórias',
      one: 'memória',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardThisMonthSubtitle => 'Adicionado ao seu arquivo';

  @override
  String get homeInsightCardNoNewMemories =>
      'Nenhuma memória adicionada este mês';

  @override
  String get homeInsightCardTopDestinationTitle => 'Destino com mais memórias';

  @override
  String homeInsightCardTopDestinationSubtitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memórias',
      one: '1 memória',
    );
    return '$_temp0';
  }

  @override
  String get homeInsightCardWorldProgressTitle => 'Mundo explorado';

  @override
  String homeInsightCardWorldProgressSubtitle(Object percent) {
    return '$percent% explorado';
  }

  @override
  String get homeSuggestionDraftTitle => 'Rascunho de memória';

  @override
  String get homeSuggestionDraftHeadline => 'Termine a sua memória';

  @override
  String get homeSuggestionDraftSubtitle => 'Continue de onde parou.';

  @override
  String get homeSuggestionOnThisDayTitle => 'Neste dia';

  @override
  String homeSuggestionOnThisDayHeadline(Object years) {
    return '$years anos atrás';
  }

  @override
  String get homeSuggestionTravelBookTitle => 'Livro de viagem';

  @override
  String homeSuggestionTravelBookSubtitle(int count) {
    return '$count memórias estão prontas para um livro';
  }

  @override
  String get homeSuggestionImportTitle => 'A partir das suas fotos';

  @override
  String get homeSuggestionImportHeadline => 'Crie outra memória';

  @override
  String get homeSuggestionImportSubtitle =>
      'Escolha fotos da fototeca e reveja as respetivas localizações.';

  @override
  String get homeSuggestionFirstTitle => 'Primeira memória';

  @override
  String get homeSuggestionFirstHeadline => 'Comece pelas fotos';

  @override
  String get homeSuggestionFirstSubtitle =>
      'Escolha fotos e reveja as respetivas localizações.';

  @override
  String get homeSuggestionCta => 'Abrir';

  @override
  String get homeAtlasTitle => 'Suas pegadas ao redor do mundo';

  @override
  String get homeAtlasSubtitle =>
      'Explore os lugares que você visitou e planeje novos roteiros.';

  @override
  String get homeAtlasCta => 'Ver mapa';

  @override
  String get homeAtlasMetricCountries => 'Países';

  @override
  String get homeAtlasMetricDestinations => 'Destinos';

  @override
  String get homeAtlasMetricPlaces => 'Lugares';

  @override
  String get homeAtlasMetricExplored => 'Explorado';

  @override
  String get homeTravelBookCalloutCta => 'Viagens abertas';

  @override
  String get homeTravelBookCalloutSubtitle =>
      'Reúna suas memórias em um livro digital pessoal.';

  @override
  String get homeTravelBookCalloutTitle => 'Livro de viagens';

  @override
  String get homeTravelBooksTitle => 'Livros de viagem';

  @override
  String get homeTravelBookOpen => 'Abrir livro';

  @override
  String get homeTravelBooksAll => 'Todos os livros';

  @override
  String get homeTravelBookEmptyTitle => 'Ainda não há livros de viagem';

  @override
  String get homeTravelBookEmptySubtitle =>
      'Transforme uma viagem em um livro ao qual você sempre poderá voltar.';

  @override
  String get homeTravelBookCreate => 'Criar livro';

  @override
  String homeTravelBookPageCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
      zero: 'Sem páginas',
    );
    return '$_temp0';
  }

  @override
  String get travelBooksLibrarySubtitle =>
      'Todas as suas viagens reunidas em um só lugar.';

  @override
  String get travelBooksLibraryEmptyTitle =>
      'Você ainda não tem livros de viagem';

  @override
  String get travelBooksLibraryEmptySubtitle =>
      'Crie um livro a partir de uma viagem para vê-lo aqui.';

  @override
  String get travelBooksSearchHint => 'Pesquisar livros de viagem';

  @override
  String get travelBooksSearchEmptyTitle =>
      'Nenhum livro de viagem correspondente';

  @override
  String get travelBooksSearchEmptySubtitle =>
      'Experimente outro título ou limpe a pesquisa.';

  @override
  String get homeTravelProgressDestinations => 'Destinos';

  @override
  String get homeTravelProgressCountriesVisited => 'Países visitados';

  @override
  String get homeTravelProgressMemories => 'Memórias';

  @override
  String get homeTravelProgressPlanned => 'Planejados';

  @override
  String get homeTravelProgressTitle => 'Seu caminho de viagem';

  @override
  String homeWishlistDestinations(int count) {
    return '$count destinos';
  }

  @override
  String homeWishlistMoreDestinations(int count) {
    return '+$count destinos';
  }

  @override
  String get homeWishlistTitle => 'Lista de desejos';

  @override
  String importAlbumSuffix(Object albumName) {
    return 'de $albumName';
  }

  @override
  String get importRecentAlbum => 'Recentes';

  @override
  String get importChooseLocationFirst =>
      'Escolha um lugar antes de criar a memória.';

  @override
  String get importChooseManually => 'Escolher manualmente';

  @override
  String get importChoosePhotosSubtitle =>
      'Selecione as fotos que juntas formarão uma memória.';

  @override
  String get importChoosePhotosTitle => 'Escolha suas fotos';

  @override
  String get importChoosePlace => 'Confirmar o lugar';

  @override
  String get importClear => 'Limpar';

  @override
  String get searchClear => 'Limpar pesquisa';

  @override
  String get importContinueToAddMemory => 'Continuar editando a memória';

  @override
  String get importLocal => 'Neste dispositivo';

  @override
  String get importManagePhotoSelection => 'Gerir seleção de fotos';

  @override
  String get importLimitedPhotoAccessHint =>
      'Apenas são mostradas as fotos que autorizaste. Podes alterar a seleção aqui a qualquer momento.';

  @override
  String get importManual => 'Escolha manual';

  @override
  String get importManualPickerCountries => 'Países';

  @override
  String get importManualPickerHint => 'Pesquisar países, destinos ou locais';

  @override
  String get importManualPickerNoResults => 'Nenhum local correspondente.';

  @override
  String get importManualPickerOnlinePlaces => 'Lugares online';

  @override
  String get importManualPickerDestinations => 'Destinos';

  @override
  String get importManualPickerPois => 'Locais';

  @override
  String get importManualPickerSubtitle =>
      'Escolha o país, destino ou local desta memória.';

  @override
  String get importManualPickerTitle => 'Escolha um lugar';

  @override
  String get importMatchErrorTitle =>
      'Não foi possível carregar os locais próximos';

  @override
  String get importMatched => 'Correspondência';

  @override
  String get importMatchingPlaces => 'A procurar locais próximos…';

  @override
  String importMultipleGpsSuggestions(int count) {
    return 'Estas fotos contêm $count locais. O local escolhido será aplicado a toda a memória.';
  }

  @override
  String get importMetaDefaultDate => 'Data sugerida';

  @override
  String get importMetaGpsPhotos => 'Fotos com localização';

  @override
  String get importMetaPhotos => 'Fotos';

  @override
  String get importMixedLocationsWarning =>
      'Estas fotos contêm mais de um local. O primeiro é sugerido, mas você pode escolher outro.';

  @override
  String get importNoGpsSubtitle =>
      'Estas fotos não têm localização. Escolha o lugar da memória para continuar.';

  @override
  String get importNoGpsTitle => 'Localização não encontrada';

  @override
  String get importNoPhotosInAlbum => 'Nenhuma foto encontrada neste álbum.';

  @override
  String get importNoPlacesInRadius =>
      'Nenhum lugar encontrado dentro deste raio. Tente outro raio ou escolha o local manualmente.';

  @override
  String get importSomeSuggestionsUnavailable =>
      'Não foi possível carregar alguns locais próximos. Pode escolher um local manualmente.';

  @override
  String get importPermissionSubtitle =>
      'Você escolhe quais fotos importar. Local e data são lidos somente no seu aparelho.';

  @override
  String get importPermissionTitle => 'Acesso às fotos';

  @override
  String importPhotosSelectedLabel(int count, Object albumSuffix) {
    return '$count fotos selecionadas$albumSuffix';
  }

  @override
  String get importPickManually => 'Escolher manualmente';

  @override
  String get importPreparing => 'Preparando importação...';

  @override
  String importCandidateSourcePhotos(int photos, int groups) {
    return 'Fotos: $photos · Locais: $groups';
  }

  @override
  String get importReadError => 'Não foi possível ler as fotos selecionadas.';

  @override
  String get importSelectLocation => 'Escolher lugar';

  @override
  String get importSelectedPhotos => 'Fotos selecionadas';

  @override
  String get importTitle => 'Importar memórias';

  @override
  String get importPromiseTitle => 'Leve suas memórias com você';

  @override
  String get importPromiseBody =>
      'Escolha as fotos importantes. O Travel Archive confere tudo, mostra as memórias planejadas e só adiciona após sua aprovação.';

  @override
  String get importTrustReview => 'Revise cada memória antes de adicioná-la';

  @override
  String get importTrustDuplicates =>
      'Fotos que já estão no Travel Archive são ignoradas';

  @override
  String get importTrustExistingSafe =>
      'Memórias existentes nunca são substituídas nem editadas';

  @override
  String get importChooseSource => 'Escolha por onde começar';

  @override
  String get importSourceSystemTitle => 'Escolher fotos';

  @override
  String get importSourceSystemSubtitle =>
      'Use o seletor privado de fotos do celular';

  @override
  String get importSourceLibraryTitle => 'Explorar álbuns';

  @override
  String get importSourceLibrarySubtitle =>
      'Escolha um álbum, período ou grupo grande';

  @override
  String get importSourceFilesTitle => 'Escolher imagens';

  @override
  String get importSourceFilesSubtitle =>
      'Abra imagens em Arquivos ou em um serviço conectado';

  @override
  String get importPrivateProcessingNote =>
      'Datas, locais e duplicatas são verificados neste aparelho. Os arquivos originais não são alterados.';

  @override
  String get importHistoryAction => 'Histórico';

  @override
  String get importHistoryTitle => 'Histórico de importações';

  @override
  String get importHistoryEmpty =>
      'As importações concluídas aparecerão aqui com o resultado e uma opção segura para desfazer.';

  @override
  String importHistorySummary(int memories, int photos) {
    return '$memories memórias · $photos fotos';
  }

  @override
  String get importHistoryUndone => 'Desfeita';

  @override
  String get importLibraryAccessTitle => 'Explorar sua galeria';

  @override
  String get importLibraryAccessBody =>
      'O acesso só é usado enquanto você explora os álbuns aqui. Volte para escolher poucas fotos sem liberar a galeria.';

  @override
  String get importDateRangeAction => 'Período';

  @override
  String get importSelectAlbumAction => 'Escolher álbum';

  @override
  String importPhotoSelectionSemantic(int position, bool selected) {
    return 'Foto $position, selecionada: $selected';
  }

  @override
  String get importAnalysisTitle => 'Verificando suas fotos';

  @override
  String get importAnalysisBody =>
      'Lendo datas e locais, verificando os arquivos e encontrando fotos que já estão no Travel Archive.';

  @override
  String importAnalysisProgress(int completed, int total) {
    return '$completed de $total verificadas';
  }

  @override
  String get importPreviewTitle => 'Sua importação está pronta';

  @override
  String get importPreviewBody =>
      'Ajuste como as fotos viram memórias, escolha uma viagem se quiser e remova o que não deseja.';

  @override
  String get importSummaryMemories => 'Memórias a criar';

  @override
  String get importSummaryNewPhotos => 'Fotos novas';

  @override
  String get importSummaryDuplicates => 'Duplicatas ignoradas';

  @override
  String get importSummaryStorage => 'Espaço estimado';

  @override
  String get importGroupingTitle => 'Transformar fotos em';

  @override
  String get importGroupingHelp =>
      'Os grupos sugeridos usam horário e distância';

  @override
  String get importGroupingEvents => 'Eventos sugeridos';

  @override
  String get importGroupingDays => 'Uma memória por dia';

  @override
  String get importGroupingIndividual => 'Uma memória por foto';

  @override
  String get importDestinationTitle => 'Adicionar à viagem';

  @override
  String get importNoTrip => 'Sem viagem — guardar em Memórias';

  @override
  String get importNeedsAttention => 'Bom saber';

  @override
  String importLowConfidenceDates(int count) {
    return '$count fotos usam a data do arquivo porque não foi encontrada a data da captura.';
  }

  @override
  String importMissingLocations(int count) {
    return '$count fotos não têm localização. Mesmo assim, elas podem ser importadas.';
  }

  @override
  String importUnsupportedItems(int count) {
    return '$count arquivos não podem ser lidos com segurança e serão ignorados.';
  }

  @override
  String get importPlannedMemories => 'Memórias planejadas';

  @override
  String get importExistingSafeBody =>
      'Somente os grupos marcados serão adicionados. Suas memórias atuais não serão alteradas.';

  @override
  String importGroupPhotoCount(int count) {
    return '$count fotos novas';
  }

  @override
  String get importEditMemoryTitle => 'Revisar memória';

  @override
  String get importMemoryTitleLabel => 'Título (opcional)';

  @override
  String get importMemoryDateLabel => 'Data da memória';

  @override
  String get importUseSuggestedPlace => 'Usar local sugerido';

  @override
  String importActionCount(int memories, int photos) {
    return 'Importar $memories memórias · $photos fotos';
  }

  @override
  String get importProgressTitle => 'Adicionando suas memórias';

  @override
  String importCommitProgress(int completed, int total) {
    return '$completed de $total memórias criadas';
  }

  @override
  String get importCancelMeaning =>
      'Você pode parar após a memória atual. As que já foram adicionadas continuarão disponíveis e poderão ser desfeitas no resultado.';

  @override
  String get importCompleteTitle => 'Suas memórias chegaram';

  @override
  String get importPartialTitle => 'Importação interrompida com segurança';

  @override
  String importCompleteSummary(int memories, int photos) {
    return 'Foram adicionadas $memories memórias com $photos fotos.';
  }

  @override
  String importDuplicatesSkipped(int count) {
    return '$count fotos que já existiam foram ignoradas.';
  }

  @override
  String importFailedItems(int count) {
    return 'Não foi possível adicionar $count fotos. Nenhuma memória existente foi alterada.';
  }

  @override
  String get importViewMemories => 'Ver memórias importadas';

  @override
  String get importUndoAction => 'Desfazer esta importação';

  @override
  String get importUndoing => 'Desfazendo importação…';

  @override
  String get importUndoComplete =>
      'As memórias importadas foram movidas para a Lixeira.';

  @override
  String importUndoProtected(int undone, int protected) {
    return '$undone memórias foram desfeitas. $protected memórias alteradas ou indisponíveis foram preservadas.';
  }

  @override
  String get importMoreAction => 'Importar mais';

  @override
  String get importErrorTooMany => 'Selecione menos de 5.000 fotos por vez.';

  @override
  String get importErrorTotalTooLarge =>
      'Esta seleção é grande demais para ser preparada com segurança. Escolha um álbum ou intervalo de datas menor.';

  @override
  String get importErrorBusy =>
      'Outra operação de dados está em andamento. Tente importar novamente quando ela terminar.';

  @override
  String get importErrorGeneric =>
      'Não foi possível preparar estas fotos com segurança. Nada foi adicionado.';

  @override
  String get importErrorStorageUnknown =>
      'Não foi possível verificar o espaço disponível, por isso a importação não começou. Libere espaço e tente novamente.';

  @override
  String get importErrorStorageInsufficient =>
      'Não há espaço livre suficiente para esta importação. Selecione menos fotos ou libere espaço.';

  @override
  String get importToday => 'Hoje';

  @override
  String importUsePhotos(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Continuar com $count fotos',
      one: 'Continuar com 1 foto',
    );
    return '$_temp0';
  }

  @override
  String get memoryDetailNotFound => 'Não foi possível encontrar esta memória.';

  @override
  String get memoryDetailOpenPlace => 'Abrir lugar';

  @override
  String get memoryFeedAll => 'Todas';

  @override
  String get memoryFeedApply => 'Aplicar';

  @override
  String get memoryFeedClearFilter => 'Limpar filtro';

  @override
  String get memoryFeedEmpty => 'Ainda não há memórias';

  @override
  String get memoryFeedEmptySubtitle =>
      'Comece a explorar e salve sua primeira memória.';

  @override
  String get memoryFeedEmptyTagged => 'Nenhuma memória combina com esta tag';

  @override
  String get memoryFeedFilterByTag => 'Filtrar por tag';

  @override
  String get memoryFeedHighestRated => 'Mais bem avaliadas';

  @override
  String get memoryFeedNewestFirst => 'Mais recentes primeiro';

  @override
  String get memoryFeedOldestFirst => 'Mais antigas primeiro';

  @override
  String get memoryFeedSortBy => 'Ordenar por';

  @override
  String get memoryFeedTitle => 'Linha do tempo de memórias';

  @override
  String get memoriesFeedActionTitle => 'Memórias';

  @override
  String get memoriesFeedActionSubtitle => 'Veja todas as memórias guardadas.';

  @override
  String get memoriesFutureNoteTitle => 'Seu arquivo de memórias';

  @override
  String get memoriesFutureNoteSubtitle =>
      'Memórias em destaque, álbuns e histórias aparecem aqui.';

  @override
  String get memoriesGalleryActionTitle => 'Galeria de fotos';

  @override
  String get memoriesGalleryActionSubtitle => 'Veja as fotos guardadas.';

  @override
  String get memoriesSearchTooltip => 'Buscar memórias';

  @override
  String get memoriesSubtitle =>
      'Memórias, fotos, viagens, livros de viagem e estatísticas em um único arquivo pessoal.';

  @override
  String get memoriesTitle => 'Arquivo';

  @override
  String get navAtlas => 'Atlas';

  @override
  String get navGlobe => 'Explorar';

  @override
  String get navHome => 'Início';

  @override
  String get navMemories => 'Arquivo';

  @override
  String get navNearby => 'Perto';

  @override
  String get navSearch => 'Buscar';

  @override
  String get navStats => 'Resumo';

  @override
  String get nearbyLoadingLocation => 'Obtendo sua localização…';

  @override
  String get nearbyOpenLocationSettings => 'Abrir ajustes de localização';

  @override
  String get nearbyRecenterTooltip => 'Recentrar e atualizar';

  @override
  String nearbyRefreshFailed(Object error) {
    return 'Atualização falhou: $error';
  }

  @override
  String get nearbyPermissionUnavailable =>
      'O acesso à localização está desativado';

  @override
  String get nearbyGpsTimeout =>
      'Sua localização está demorando mais que o esperado. Aproxime-se de uma janela e tente novamente.';

  @override
  String get nearbyRefreshLocationFailed =>
      'Não foi possível atualizar sua localização.';

  @override
  String get nearbySheetAddMemory => 'Adicionar memória';

  @override
  String nearbySheetAlreadySaved(Object name) {
    return '$name já está salvo.';
  }

  @override
  String nearbySheetAlreadyWishlisted(Object name) {
    return 'Já está na sua lista: $name';
  }

  @override
  String get nearbySheetCollapse => 'Recolher';

  @override
  String get nearbySheetDirections => 'Como chegar';

  @override
  String get nearbySheetDirectionsExternalMessage =>
      'As direções a pé serão abertas em outro app de mapas com sua localização atual e as coordenadas do destino.';

  @override
  String nearbySheetDirectionsFailed(Object error) {
    return 'Não foi possível abrir a rota: $error';
  }

  @override
  String get nearbySheetEmpty => 'Nenhum lugar encontrado por perto';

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
  String get nearbySheetMemory => 'Memória';

  @override
  String get nearbySheetNoMapsApp =>
      'Nenhum app de mapas disponível para abrir a rota.';

  @override
  String nearbySheetOpenMemoryFailed(Object error) {
    return 'Não foi possível abrir o formulário da memória: $error';
  }

  @override
  String get nearbySheetRefreshTooltip => 'Atualizar lugares por perto';

  @override
  String get nearbySheetRetry => 'Tentar de novo';

  @override
  String get nearbySheetSave => 'Salvar';

  @override
  String nearbySheetSaveFailed(Object error) {
    return 'Falha ao salvar: $error';
  }

  @override
  String nearbySheetSaved(Object name) {
    return '$name salvo.';
  }

  @override
  String get nearbySheetSavedAction => 'Salvo';

  @override
  String get nearbySheetStatusMemory => 'Com memória';

  @override
  String get nearbySheetStatusWishlist => 'Na lista';

  @override
  String get nearbySheetTitle => 'Lugares por perto';

  @override
  String get nearbySheetWishlist => 'Lista';

  @override
  String nearbySheetWishlistFailed(Object error) {
    return 'Não foi possível adicionar à lista: $error';
  }

  @override
  String nearbySheetWishlisted(Object name) {
    return 'Adicionado à sua lista: $name';
  }

  @override
  String get nearbySheetWishlistedAction => 'Na lista';

  @override
  String get nearbyTitle => 'Perto';

  @override
  String get nearbyAddPlace => 'Adicionar lugar';

  @override
  String get nearbyHeadingMode => 'Modo de direção';

  @override
  String get nearbySearchThisArea => 'Pesquisar nesta área';

  @override
  String get onThisDayEmptySubtitle =>
      'Assim que você salvar memórias, elas vão aparecer aqui nas próximas datas.';

  @override
  String get onThisDayEmptyTitle => 'Nenhuma memória deste dia';

  @override
  String get onThisDayExploreAdd => 'Explore e adicione memórias';

  @override
  String get onThisDayTitle => 'Neste dia';

  @override
  String get onboardingGetStarted => 'Começar';

  @override
  String get onboardingNext => 'Próximo';

  @override
  String get onboardingPage1Subtitle =>
      'Marque os lugares por onde você passou e guarde as memórias ligadas a eles.';

  @override
  String get onboardingPage1Title => 'Sua vida no mapa';

  @override
  String get onboardingPage2Subtitle =>
      'Encontre lugares por perto, salve o que importa ou transforme o momento em memória em segundos.';

  @override
  String get onboardingPage2Title => 'Veja o que está ao seu redor';

  @override
  String get onboardingPage3Subtitle =>
      'Tudo fica neste dispositivo, a menos que você escolha fazer backup ou compartilhar.';

  @override
  String get onboardingPage3Title => 'Suas memórias continuam privadas';

  @override
  String get onboardingSkip => 'Pular';

  @override
  String get poiAddFirstMemory => 'Adicione sua primeira memória deste lugar.';

  @override
  String get poiAddMemory => 'Adicionar memória';

  @override
  String get poiAddedByYou => 'Adicionado por você';

  @override
  String get poiDeletePlace => 'Mover o local para a Lixeira?';

  @override
  String poiDeletePlaceMessage(Object name) {
    return 'Tem certeza de que deseja excluir \"$name\"? Todas as memórias e fotos serão perdidas.';
  }

  @override
  String get poiFromTouristDatabase => 'Da base turística';

  @override
  String get poiLoadingOnlineDetails => 'Carregando detalhes online...';

  @override
  String get poiLoadingDetails => 'Carregando detalhes…';

  @override
  String get poiMemories => 'Memórias';

  @override
  String get poiNoCachedDescriptionTitle =>
      'Ainda não há uma descrição em cache deste lugar.';

  @override
  String get poiNoCachedDescriptionBody =>
      'Conecte-se para carregar mais detalhes de fontes online.';

  @override
  String get poiNoMemoriesYet => 'Ainda não há memórias';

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
  String get poiPlanned => 'Planejado';

  @override
  String get poiQuickAdd => 'Salvamento rápido';

  @override
  String get poiReadMore => 'Ler mais';

  @override
  String get poiShowLess => 'Mostrar menos';

  @override
  String get poiVisitPlanTitle => 'Plano de visita';

  @override
  String statusPropagationChanged(Object name, Object status) {
    return '$name → $status';
  }

  @override
  String statusPropagationBlockedDowngrade(
    Object currentStatus,
    Object targetStatus,
  ) {
    return 'Não é possível mudar de $currentStatus para $targetStatus.';
  }

  @override
  String statusPropagationBlockedPlaceHasMemories(Object placeName) {
    return '$placeName tem memórias, então o status não pode ser removido.';
  }

  @override
  String get poiTouristSpot => 'Ponto turístico';

  @override
  String get poiTypeFood => 'Gastronomia';

  @override
  String get poiTypeGeneral => 'Geral';

  @override
  String get poiTypeLandmark => 'Marco';

  @override
  String get poiTypeMarket => 'Mercado';

  @override
  String get poiTypeMonument => 'Monumento';

  @override
  String get poiTypeMuseum => 'Museu';

  @override
  String get poiTypeNature => 'Natureza';

  @override
  String get poiTypeOther => 'Outro';

  @override
  String get poiTypePark => 'Parque';

  @override
  String get poiTypePlaceMemoryAnchor => 'Lugar';

  @override
  String get poiTypeReligious => 'Religioso';

  @override
  String get poiVisited => 'Visitado';

  @override
  String get poiWishlist => 'Lista de desejos';

  @override
  String get quickAddAutoTitleHint =>
      'Criado automaticamente a partir do nome do lugar.';

  @override
  String get quickAddAddDetails => 'Adicionar detalhes';

  @override
  String get quickAddAutoTitleLabel => 'Salvo como';

  @override
  String get quickAddChangePhoto => 'Alterar';

  @override
  String get quickAddChooseFromGallery => 'Escolher da galeria';

  @override
  String get quickAddChoosePhoto => 'Adicionar uma foto';

  @override
  String get quickAddDefaultTitle => 'Memória';

  @override
  String get quickAddNoteHelper => 'Uma nota curta é suficiente.';

  @override
  String get quickAddNoteHint => 'Escreva uma nota (opcional)';

  @override
  String get quickAddNoteTitle => 'O que aconteceu?';

  @override
  String get quickAddPhotoHint => 'Adicionar uma foto (opcional)';

  @override
  String get quickAddPhotoTitle => 'Foto';

  @override
  String get quickAddRating => 'Nota';

  @override
  String get quickAddRatingTitle => 'Nota rápida';

  @override
  String get quickAddRemovePhoto => 'Remover foto';

  @override
  String get quickAddSaveMemory => 'Salvar memória';

  @override
  String get quickAddSaved => 'Memória salva.';

  @override
  String get quickAddSaving => 'Salvando…';

  @override
  String get quickAddSubtitle =>
      'Salve o momento agora. Adicione os detalhes depois.';

  @override
  String get quickAddTags => 'Tags rápidas';

  @override
  String get quickAddTakePhoto => 'Tirar foto';

  @override
  String get quickAddTitle => 'Salvamento rápido';

  @override
  String get quickMemorySheetNoDestinations => 'Nenhum destino encontrado';

  @override
  String get quickMemorySheetNoPois => 'Nenhum lugar encontrado';

  @override
  String get quickMemorySheetSearchHint => 'Pesquisar destinos ou locais';

  @override
  String get quickMemorySheetSelectLocationFirst =>
      'Escolha primeiro um país ou destino.';

  @override
  String get quickMemorySheetTitle => 'Adicionar memória';

  @override
  String get memoryPlacePickerPlaceTitle => 'Escolher um lugar';

  @override
  String get memoryPlacePickerDestinationTitle => 'Escolher um destino';

  @override
  String get memoryPlacePickerCountryTitle => 'Escolher país';

  @override
  String get memoryPlacePickerWorldSubtitle => 'Mundo inteiro';

  @override
  String get quickMemorySheetWithoutPoi => 'Adicionar sem lugar';

  @override
  String get quickMemorySheetWithoutPoiHint =>
      'Escolha um lugar, adicione um novo ou continue sem nenhum.';

  @override
  String searchCouldNotOpenPlace(Object error) {
    return 'Não foi possível abrir este lugar: $error';
  }

  @override
  String get searchCountriesLabel => 'Países';

  @override
  String searchCountryNotFound(Object countryId) {
    return 'País $countryId não encontrado';
  }

  @override
  String get searchDiscoveryTip => 'A pesquisar no arquivo e no mapa.';

  @override
  String get searchHint => 'Pesquisar memórias, viagens, destinos ou locais';

  @override
  String get searchLoad => 'Carregar';

  @override
  String searchNoLocalResultsFor(Object query) {
    return 'Nenhum resultado local para \"$query\"';
  }

  @override
  String searchNoResultsFor(Object query) {
    return 'Nenhum resultado para \"$query\"';
  }

  @override
  String get searchNoVisitedCountries => 'Ainda não há países visitados';

  @override
  String get searchOpen => 'Abrir';

  @override
  String searchPlaceAdded(Object name) {
    return '$name adicionado.';
  }

  @override
  String searchPlaceAddedWithCount(Object name, int count) {
    return '$name adicionado. $count lugares carregados.';
  }

  @override
  String searchPlaceAlreadyExists(Object name) {
    return '$name já existe!';
  }

  @override
  String get searchDestinationsLabel => 'Destinos';

  @override
  String get searchPoisLabel => 'Locais';

  @override
  String searchPopulation(Object population) {
    return 'População: $population';
  }

  @override
  String get searchQuickChipIstanbul => 'Istanbul';

  @override
  String get searchQuickChipMonument => 'Monumento';

  @override
  String get searchQuickChipMuseum => 'Museu';

  @override
  String get searchQuickChipParis => 'Paris';

  @override
  String get searchQuickChipTurkey => 'Turquia';

  @override
  String get searchQuickSearch => 'Pesquisa rápida';

  @override
  String get searchTitle => 'Buscar';

  @override
  String get searchRecentSearches => 'Pesquisas recentes';

  @override
  String get searchRemoveRecent => 'Remover pesquisa recente';

  @override
  String get searchStartExploring => 'Comece a explorar seu mapa';

  @override
  String get searchVisitedCountries => 'Países visitados';

  @override
  String searchVisitedCountriesCount(int count) {
    return 'Países visitados ($count)';
  }

  @override
  String get settingsBackup => 'Cópia de segurança';

  @override
  String get settingsContentSubtitle =>
      'As descrições de lugares priorizam o idioma do app e depois o inglês.';

  @override
  String get settingsContentTitle => 'Idioma do conteúdo';

  @override
  String get settingsDebugDatabase => 'Banco de dados de debug';

  @override
  String get settingsGlobeDay => 'Dia';

  @override
  String get settingsGlobeNight => 'Noite';

  @override
  String get settingsGlobeSubtitle =>
      'Escolha se o globo 3D abre no modo dia ou noite.';

  @override
  String get settingsGlobeTitle => 'Visual do globo';

  @override
  String get settingsImportMemories => 'Importar memórias';

  @override
  String get settingsLanguageChinese => '简体中文';

  @override
  String get settingsLanguageEnglish => 'Inglês';

  @override
  String get settingsLanguageFrench => 'Francês';

  @override
  String get settingsLanguageGerman => 'Alemão';

  @override
  String get settingsLanguageJapanese => '日本語';

  @override
  String get settingsLanguageKorean => '한국어';

  @override
  String get settingsLanguagePortuguese => 'Português';

  @override
  String get settingsLanguageSpanish => 'Espanhol';

  @override
  String get settingsLanguageSubtitle =>
      'Escolha Sistema ou um dos idiomas disponíveis para a interface.';

  @override
  String get settingsLanguageSystem => 'Sistema';

  @override
  String get settingsLanguageTitle => 'Idioma do app';

  @override
  String get settingsLanguageTurkish => 'Türkçe';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsToolsTitle => 'Ferramentas';

  @override
  String get statsActivityTitle => 'Atividade';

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
  String get statsCurrentStreak => 'Sequência atual';

  @override
  String statsDayCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias',
      one: '1 dia',
    );
    return '$_temp0';
  }

  @override
  String get statsDebugTooltip => 'Banco de dados de debug';

  @override
  String get statsLongestStreak => 'Maior sequência';

  @override
  String get statsMemoriesCount => 'Memórias';

  @override
  String statsMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memórias',
      one: '1 memória',
    );
    return '$_temp0';
  }

  @override
  String get statsMonthlyTimelineTitle => 'Linha do tempo mensal';

  @override
  String get statsMostActiveMonth => 'Melhor mês';

  @override
  String get statsMostPhotographedTitle => 'Mais fotografados';

  @override
  String get statsNoMemoriesSubtitle =>
      'Adicione memórias para ver sua atividade e seus padrões de viagem.';

  @override
  String get statsNoMemoriesTitle => 'Seus destaques vão aparecer aqui';

  @override
  String get statsOverviewTitle => 'Visão geral';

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
  String get statsPlanned => 'Planejados';

  @override
  String get statsRecentlyVisited => 'Visitados recentemente';

  @override
  String get statsSettingsTooltip => 'Abrir ajustes';

  @override
  String get statsStreaksTitle => 'Sequências';

  @override
  String get statsThisMonth => 'Este mês';

  @override
  String get statsThisYear => 'Este ano';

  @override
  String get statsTitle => 'Resumo';

  @override
  String get statsTopCategoriesTitle => 'Principais categorias';

  @override
  String get statsTopDestinationsTab => 'Destinos';

  @override
  String get statsTopListEmpty =>
      'Adicione mais memórias para revelar seus rankings.';

  @override
  String get statsTopPlacesTab => 'Lugares';

  @override
  String get statsTopSpotsTitle => 'Melhores lugares';

  @override
  String get statsVisited => 'Visitados';

  @override
  String get statsWishlist => 'Lista de desejos';

  @override
  String get statsWorldCoverage => 'Cobertura mundial';

  @override
  String get travelMapDetails => 'Detalhes';

  @override
  String get travelMapLoadingPois => 'Carregando lugares…';

  @override
  String get travelMapPlaceNotFound => 'Lugar não encontrado';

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
    return '$count atrações carregadas!';
  }

  @override
  String get travelMapSearchHint => 'Pesquisar locais';

  @override
  String get travelPlaceFilterAll => 'Tudo';

  @override
  String get destinationLoadingPlacesSubtitle =>
      'A carregar locais neste destino.';

  @override
  String get travelPlaceLoadingPoisTitle => 'Carregando lugares...';

  @override
  String get travelPlaceNoPlacesFoundTitle => 'Nenhum lugar encontrado';

  @override
  String get travelPlaceNoPoisSubtitle =>
      'Ainda não há lugares disponíveis. Puxe para atualizar.';

  @override
  String get travelPlaceRefreshingPois => 'Atualizando POIs...';

  @override
  String get travelPlaceSearchHint => 'Pesquisar locais';

  @override
  String get destinationTitleFallback => 'Destino';

  @override
  String get commonCreate => 'Criar';

  @override
  String get commonEdit => 'Editar';

  @override
  String get commonRemove => 'Remover';

  @override
  String get commonSave => 'Salvar';

  @override
  String get tripLabel => 'Viagem';

  @override
  String get tripsLabel => 'Viagens';

  @override
  String get tripNewDialogTitle => 'Nova viagem';

  @override
  String get tripEditDialogTitle => 'Editar viagem';

  @override
  String get tripTitleHint => 'Título da viagem';

  @override
  String get tripSelectTitle => 'Escolher viagem';

  @override
  String get tripNew => 'Nova viagem';

  @override
  String get tripBrowse => 'Explorar viagens';

  @override
  String get tripRecent => 'Viagens recentes';

  @override
  String get tripsSearchHint => 'Buscar viagens';

  @override
  String get tripsEmptyTitle => 'Ainda não há viagens';

  @override
  String get tripsEmptySubtitle =>
      'Crie sua primeira viagem para agrupar memórias.';

  @override
  String get tripsSearchEmptyTitle => 'Nenhuma viagem correspondente';

  @override
  String get tripsSearchEmptySubtitle =>
      'Experimente outro título ou limpe a pesquisa.';

  @override
  String get tripNoMemories => 'Ainda não há memórias';

  @override
  String get tripDeleteTitle => 'Mover a viagem para a Lixeira?';

  @override
  String get tripDeleteBody =>
      'A viagem ficará na Lixeira durante 30 dias. As memórias continuam na sua biblioteca.';

  @override
  String get tripNotFound => 'Viagem não encontrada';

  @override
  String get tripMemoriesTitle => 'Memórias';

  @override
  String get tripChangeCover => 'Alterar capa';

  @override
  String tripCreatedOn(Object date) {
    return 'Criada em $date';
  }

  @override
  String get tripCreateBook => 'Criar livro de viagem';

  @override
  String get tripSummary => 'Resumo da viagem';

  @override
  String get tripDateRange => 'Período';

  @override
  String get tripDateStart => 'Início';

  @override
  String get tripDateEnd => 'Fim';

  @override
  String get tripEditMemories => 'Editar memórias';

  @override
  String get tripMemoryRemoved => 'Memória removida da viagem';

  @override
  String get tripAddExistingMemory => 'Adicionar memória';

  @override
  String get tripChooseMemory => 'Escolher uma memória';

  @override
  String get tripChooseMemorySubtitle =>
      'Adicione uma memória existente a esta viagem. Se ela estiver em outra viagem, será movida para cá.';

  @override
  String get tripMemoryAdded => 'Memória adicionada a esta viagem.';

  @override
  String get tripNoAvailableMemories => 'Nenhuma memória para adicionar';

  @override
  String get tripNoAvailableMemoriesSubtitle =>
      'Todas as memórias da sua biblioteca já fazem parte desta viagem.';

  @override
  String get tripNoPhotos => 'Ainda não há fotos';

  @override
  String get tripCoverPickerTitle => 'Escolher capa';

  @override
  String get tripCoverPickerSubtitle => 'Escolha uma foto desta viagem.';

  @override
  String get tripTravelBookSoon =>
      'O livro de viagem estará disponível aqui em breve.';

  @override
  String get tripFilterEmpty =>
      'Ainda não há memórias para este filtro de viagem.';

  @override
  String get tripFilterClear => 'Limpar filtro de viagem';

  @override
  String get tripAllMemories => 'Todas as memórias';

  @override
  String get triplessMemories => 'Memórias sem viagem';

  @override
  String get statsTopTripsTitle => 'Principais viagens';

  @override
  String tripMemoryCountLabel(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memórias',
      one: '$count memória',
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
  String get shareMapTitle => 'Compartilhar mapa';

  @override
  String get shareMapFormatSection => 'Formato';

  @override
  String get shareMapThemeSection => 'Tema';

  @override
  String get shareMapLayersSection => 'Camadas';

  @override
  String get shareMapStatsSection => 'Estatísticas';

  @override
  String get shareMapTitleSection => 'Título';

  @override
  String get shareMapFormatPost => 'Publicação';

  @override
  String get shareMapFormatStory => 'História';

  @override
  String get shareMapThemeDark => 'Escuro';

  @override
  String get shareMapThemeLight => 'Claro';

  @override
  String get shareMapExplored => 'Explorado';

  @override
  String get shareMapDefaultTitle => 'Meu mapa de viagens';

  @override
  String get shareMapSave => 'Salvar';

  @override
  String get shareMapShare => 'Compartilhar';

  @override
  String get shareMapSavedToGallery => 'Salvo na galeria';

  @override
  String get shareMapExportFailed =>
      'Não foi possível exportar o mapa. Tente novamente.';

  @override
  String get shareMapCtaTitle => 'Compartilhe seu mapa de viagens';

  @override
  String get shareMapCtaSubtitle => 'Crie um pôster de mapa para compartilhar';

  @override
  String get galleryTitle => 'Galeria de fotos';

  @override
  String get galleryAllPhotos => 'Todas as fotos';

  @override
  String get galleryAll => 'Tudo';

  @override
  String get galleryFilterCountry => 'País';

  @override
  String get galleryFilterDestination => 'Destino';

  @override
  String get galleryFilterPlace => 'Lugar';

  @override
  String get galleryFilterTrip => 'Viagem';

  @override
  String get galleryFilterSearchHint => 'Pesquisar filtros';

  @override
  String get galleryFilterNoResults => 'Nenhuma opção correspondente.';

  @override
  String get galleryEmptyTitle => 'Ainda não há fotos';

  @override
  String get galleryEmptySubtitle =>
      'Adicione fotos a uma memória para as ver aqui.';

  @override
  String galleryFilteredEmptyTitle(String name) {
    return 'Nenhuma foto para $name';
  }

  @override
  String get galleryFilteredEmptySubtitle => 'Experimente outro filtro.';

  @override
  String get galleryClearFilter => 'Limpar filtro';

  @override
  String get galleryLoadMoreFailed => 'Não foi possível carregar as fotos.';

  @override
  String get galleryViewerNotFound => 'Esta foto já não está disponível.';

  @override
  String get galleryViewerInfo => 'Informações da foto';

  @override
  String get galleryViewerMemory => 'Memória';

  @override
  String get galleryViewerExternalMapsMessage =>
      'Isso abrirá as coordenadas salvas em outro app de mapas fora do Travel Archive.';

  @override
  String get galleryViewerShowOnMap => 'Mostrar no mapa';

  @override
  String get galleryViewerMapAction => 'Abrir nos mapas';

  @override
  String get galleryViewerMapFailed => 'Não foi possível abrir os mapas.';

  @override
  String get externalMapsDialogTitle => 'Abrir app de mapas externa?';

  @override
  String get offlineMapNotice =>
      'Está a ver um mapa transferido. As atualizações online não são apresentadas.';

  @override
  String get travelBookPreviewTitle => 'Livro de viagem';

  @override
  String get travelBookEmptyTitle => 'Ainda não há páginas';

  @override
  String get travelBookEmptySubtitle =>
      'Adicione pelo menos uma memória para transformar esta viagem em livro.';

  @override
  String get travelBookSummaryTitle => 'Resumo da viagem';

  @override
  String get travelBookMemories => 'Memórias';

  @override
  String get travelBookPhotos => 'Fotos';

  @override
  String get travelBookPlaces => 'Lugares';

  @override
  String get travelBookCountries => 'Países';

  @override
  String get travelBookSavePdf => 'Salvar PDF';

  @override
  String get travelBookSharePdf => 'Compartilhar PDF';

  @override
  String get travelBookSavingPdf => 'Preparando o PDF…';

  @override
  String get travelBookPdfSaved => 'PDF salvo.';

  @override
  String get travelBookPdfFailed => 'Não foi possível exportar o PDF.';

  @override
  String get travelBookLoading => 'Criando seu livro…';

  @override
  String get travelBookBackCover => 'Criado com o Travel Archive';

  @override
  String travelBookPageLabel(Object current, Object total) {
    return 'Página $current de $total';
  }

  @override
  String get travelBookCreateTitle => 'Criar livro de viagem';

  @override
  String get travelBookCreateFailed =>
      'Não foi possível criar o livro de viagens.';

  @override
  String get travelBookJourneyMapTitle => 'Mapa da jornada';

  @override
  String get travelBookUnavailableTitle => 'Livro de viagem indisponível';

  @override
  String get travelBookUnavailableSubtitle =>
      'Não foi possível carregar esta viagem para geração do livro.';

  @override
  String get travelBookNoTripMemoriesTitle => 'Ainda não há memórias de viagem';

  @override
  String get travelBookNoTripMemoriesSubtitle =>
      'Adicione pelo menos uma lembrança a esta viagem antes de criar um livro de viagens.';

  @override
  String get travelBookBackToTrip => 'De volta à viagem';

  @override
  String get travelBookWizardChooseMemoriesTitle => 'Escolher memórias';

  @override
  String get travelBookWizardChooseMemoriesSubtitle =>
      'Use todas as memórias ou escolha quais entram no livro.';

  @override
  String get travelBookWizardChooseThemeTitle => 'Escolha o tema';

  @override
  String get travelBookWizardChooseThemeSubtitle =>
      'Escolha a direção visual do livro gerado.';

  @override
  String get travelBookWizardPickCoverTitle => 'Escolher capa';

  @override
  String get travelBookWizardPickCoverSubtitle =>
      'Escolha uma foto de capa ou deixe o Travel Archive escolher uma.';

  @override
  String get travelBookWizardAddSubtitleTitle => 'Adicionar legenda';

  @override
  String get travelBookWizardAddSubtitleSubtitle =>
      'Adicione um pequeno subtítulo opcional para a página de rosto.';

  @override
  String get travelBookWizardMapPagesTitle => 'Páginas de mapa';

  @override
  String get travelBookWizardMapPagesSubtitle =>
      'Decida se o livro deve inserir páginas de mapas de jornada inteligentes.';

  @override
  String travelBookWizardSelectionSummary(Object memories, Object photos) {
    return 'Memórias $memories selecionadas • Fotos $photos disponíveis';
  }

  @override
  String get travelBookWizardUseAllMemoriesTitle =>
      'Use todas as memórias de viagem';

  @override
  String get travelBookWizardUseAllMemoriesSubtitle =>
      'Desative esta opção para selecionar memórias específicas para o livro.';

  @override
  String get travelBookWizardAllIncludedTitle => 'Toda a viagem está incluída';

  @override
  String get travelBookWizardAllIncludedSubtitle =>
      'Você pode mudar a seleção antes de criar o livro.';

  @override
  String get travelBookWizardNoPhotosTitle => 'Nenhuma foto nesta seleção';

  @override
  String get travelBookWizardNoPhotosSubtitle =>
      'Você pode criar o livro agora e escolher uma capa depois.';

  @override
  String get travelBookWizardCoverSubtitleLabel => 'Legenda da capa';

  @override
  String get travelBookWizardCoverSubtitleHelp =>
      'Opcional. Use isso para um breve humor, estação ou linha de contexto.';

  @override
  String get travelBookWizardCoverSubtitleHint =>
      'Exemplo: Uma semana tranquila perto da água';

  @override
  String get travelBookWizardNoSubtitle => 'Sem legenda';

  @override
  String get travelBookWizardInsertMapPagesTitle =>
      'Insira páginas de mapas inteligentes';

  @override
  String get travelBookWizardInsertMapPagesSubtitle =>
      'Adicione mapas de rota quando a viagem cobrir distância suficiente.';

  @override
  String get travelBookWizardGenerationSummaryTitle => 'Resumo de geração';

  @override
  String get travelBookWizardCoverAutoNoPhoto =>
      'Automático (nenhuma foto selecionada)';

  @override
  String get travelBookWizardCoverAuto => 'Automática';

  @override
  String get travelBookWizardCoverCustomPhoto => 'Foto personalizada';

  @override
  String get travelBookWizardMapsEnabled => 'Habilitado';

  @override
  String get travelBookWizardMapsDisabled => 'Desabilitado';

  @override
  String get travelBookDatesUnavailable => 'Datas indisponíveis';

  @override
  String travelBookStepOfTotal(Object current, Object total) {
    return 'Etapa $current de $total';
  }

  @override
  String get travelBookWizardBack => 'Voltar';

  @override
  String get travelBookWizardNext => 'Próximo';

  @override
  String get travelBookWizardCreateBook => 'Criar livro';

  @override
  String get travelBookThemeMinimalName => 'Mínimo';

  @override
  String get travelBookThemeMinimalDescription =>
      'Limpo, moderno e contido. Melhor para livros com fotos nítidas.';

  @override
  String get travelBookThemeVintageName => 'Retrô';

  @override
  String get travelBookThemeVintageDescription =>
      'Mais quente e arquivístico, com moldura mais suave e toque de papel.';

  @override
  String get travelBookThemeModernMagazineName => 'Revista Moderna';

  @override
  String get travelBookThemeModernMagazineDescription =>
      'Mais nítido, editorial e com maior contraste para layouts mais ousados.';

  @override
  String get travelBookAutomaticCoverTitle => 'Cobertura automática';

  @override
  String get travelBookAutomaticCoverSubtitle =>
      'Use a capa da viagem ou deixe o Travel Archive escolher uma foto.';

  @override
  String get travelBookSelectedMemoryPhoto => 'Foto de memória selecionada';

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
      other: '$count memórias selecionadas',
      one: '1 memória selecionada',
    );
    return '$_temp0';
  }

  @override
  String get travelBookEditorTitle => 'Editar livro de viagem';

  @override
  String travelBookRegeneratedResult(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Livro de viagens regenerado com $count avisos.',
      one: 'Livro de viagens regenerado com 1 aviso.',
      zero: 'Livro de viagens regenerado.',
    );
    return '$_temp0';
  }

  @override
  String get travelBookRegenerateFailed =>
      'Não foi possível regenerar o livro de viagens.';

  @override
  String get travelBookReorderFailed =>
      'Não foi possível reordenar as páginas.';

  @override
  String get travelBookManualMemoryPageAdded =>
      'Adicionada página de memória manual.';

  @override
  String get travelBookManualMapPageAdded =>
      'Adicionada página de mapa manual.';

  @override
  String get travelBookManualQuotePageAdded => 'Página de texto adicionada.';

  @override
  String get travelBookAddPageFailed => 'Não foi possível adicionar a página.';

  @override
  String get travelBookAddQuotePageDialogTitle => 'Adicionar página de texto';

  @override
  String get travelBookAddQuotePageDialogHint => 'Escreva seu texto';

  @override
  String get travelBookAddQuotePlaceholder => 'Escreva seu texto.';

  @override
  String get travelBookProjectNotFoundTitle => 'Livro de viagem não encontrado';

  @override
  String get travelBookProjectNotFoundSubtitle =>
      'Este projeto pode ter sido removido ou nunca ter sido gerado.';

  @override
  String get travelBookBackToTrips => 'Voltar às viagens';

  @override
  String get travelBookPagesTitle => 'Páginas';

  @override
  String get travelBookSavingOrder => 'Salvando a ordem…';

  @override
  String get travelBookNoPagesGenerated => 'Ainda não há páginas.';

  @override
  String travelBookPageCountChip(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count páginas',
      one: '1 página',
      zero: 'Nenhuma página',
    );
    return '$_temp0';
  }

  @override
  String get travelBookMapsOn => 'Mapas ativados';

  @override
  String get travelBookMapsOff => 'Mapas desativados';

  @override
  String travelBookSelectedMemoriesPhotosReady(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories memórias selecionadas',
      one: '1 memória selecionada',
    );
    String _temp1 = intl.Intl.pluralLogic(
      photos,
      locale: localeName,
      other: '$photos fotos prontas',
      one: '1 foto pronta',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String get travelBookLoadingSelectedMemories =>
      'Carregando as memórias e fotos selecionadas…';

  @override
  String get travelBookSourceMemoriesLoadFailed =>
      'Não foi possível carregar as memórias selecionadas.';

  @override
  String get travelBookRegenerateAll => 'Gerar tudo novamente';

  @override
  String get travelBookAddPageTitle => 'Adicionar página';

  @override
  String get travelBookAddPageButton => 'Adicionar';

  @override
  String get travelBookExportPdf => 'Exportar em PDF';

  @override
  String get travelBookInspect => 'Inspecionar';

  @override
  String get travelBookManualTag => 'Personalizada';

  @override
  String get travelBookAddMemoryPageTitle => 'Página de memória';

  @override
  String get travelBookAddMemoryPageSubtitle =>
      'Crie uma página a partir de uma das memórias selecionadas.';

  @override
  String get travelBookAddMemoryPageDisabledSubtitle =>
      'As memórias selecionadas não têm fotos para uma página de memória.';

  @override
  String get travelBookAddMapPageTitle => 'Página do mapa';

  @override
  String get travelBookAddMapPageSubtitle =>
      'Adicione uma visão geral da rota baseada nas memórias selecionadas.';

  @override
  String get travelBookAddMapPageDisabledSubtitle =>
      'Nenhum dado de coordenadas está disponível para uma página de mapa.';

  @override
  String get travelBookAddQuotePageTitle => 'Página de texto';

  @override
  String get travelBookAddQuotePageSubtitle =>
      'Adicione texto livre entre os capítulos de memórias.';

  @override
  String get travelBookChooseMemory => 'Escolher memória';

  @override
  String get travelBookChoosePhoto => 'Escolher foto';

  @override
  String travelBookPhotoSlotLabel(Object slot) {
    return 'Slot para foto $slot';
  }

  @override
  String get travelBookTapChoosePhoto => 'Toque para escolher uma foto';

  @override
  String get travelBookUserSelectedPhoto => 'Foto selecionada pelo usuário';

  @override
  String get travelBookGeneratedPhoto => 'Foto gerada';

  @override
  String get travelBookReset => 'Reiniciar';

  @override
  String get travelBookPageInspectorTitle => 'Detalhes da página';

  @override
  String get travelBookTemplateSectionTitle => 'Modelo';

  @override
  String get travelBookPhotosSectionTitle => 'Fotos';

  @override
  String get travelBookTextSectionTitle => 'Texto';

  @override
  String get travelBookRemovePage => 'Remover página';

  @override
  String get travelBookSaveChangesFailed =>
      'Não foi possível salvar as alterações da página.';

  @override
  String travelBookEditFieldTitle(Object field) {
    return 'Editar $field';
  }

  @override
  String get travelBookRemovePageTitle => 'Remover página?';

  @override
  String get travelBookRemovePageSubtitle =>
      'Esta página será removida do livro. Você pode adicionar um novo mais tarde.';

  @override
  String get travelBookTemplateCoverHero => 'Herói da capa';

  @override
  String get travelBookTemplateSummary => 'Resumo';

  @override
  String get travelBookTemplateFullBleed => 'Sangramento total';

  @override
  String get travelBookTemplateHeroCaption => 'Legenda do herói';

  @override
  String get travelBookTemplateDuo => 'Duo';

  @override
  String get travelBookTemplateQuad => 'Grade 4';

  @override
  String get travelBookTemplateMap => 'Mapa';

  @override
  String get travelBookTemplateQuote => 'Texto';

  @override
  String get travelBookTemplateBack => 'Voltar';

  @override
  String get travelBookFieldTitle => 'Título';

  @override
  String get travelBookFieldSubtitle => 'Legenda';

  @override
  String get travelBookFieldDate => 'Data';

  @override
  String get travelBookFieldNote => 'Observação';

  @override
  String get travelBookFieldQuote => 'Texto';

  @override
  String get travelBookFieldLocation => 'Localização';

  @override
  String get travelBookFieldBranding => 'Marca';

  @override
  String get travelBookStatusDraft => 'Rascunho';

  @override
  String get travelBookStatusGenerating => 'Gerando';

  @override
  String get travelBookStatusReady => 'Preparar';

  @override
  String get travelBookStatusExporting => 'Exportador';

  @override
  String get travelBookStatusFailed => 'Fracassado';

  @override
  String get travelBookPageKindCover => 'Cobrir';

  @override
  String get travelBookPageKindSummary => 'Resumo';

  @override
  String get travelBookPageKindMemory => 'Memória';

  @override
  String get travelBookPageKindMap => 'Mapa';

  @override
  String get travelBookPageKindQuote => 'Texto';

  @override
  String get travelBookPageKindBack => 'Voltar';

  @override
  String get travelBookExportSaveSubtitle =>
      'Salve o livro gerado como um arquivo PDF local.';

  @override
  String get travelBookExportShareSubtitle =>
      'Crie um PDF temporário e abra a planilha de compartilhamento do sistema.';

  @override
  String get permissionLocationTitle => 'Acesso à localização';

  @override
  String get permissionLocationWhy => 'Por que precisamos da sua localização:';

  @override
  String get permissionLocationNearby => 'Mostrar lugares por perto';

  @override
  String get permissionLocationAccurateMemories =>
      'Salvar memórias com localizações precisas';

  @override
  String get permissionLocationFasterMemories =>
      'Ajudar você a criar memórias mais rápido';

  @override
  String get permissionLocationPrivacy =>
      'Sua localização é usada neste dispositivo para mostrar lugares por perto.';

  @override
  String get permissionNotNow => 'Agora não';

  @override
  String get permissionPhotoTitle => 'Acesso às fotos';

  @override
  String get permissionPhotoWhy => 'Por que precisamos acessar suas fotos:';

  @override
  String get permissionPhotoImportPast =>
      'Importar as fotos de viagem que escolher';

  @override
  String get permissionPhotoAddToMemories => 'Adicionar fotos às suas memórias';

  @override
  String get permissionPhotoBackupRestore =>
      'Incluir fotos ao fazer ou restaurar um backup';

  @override
  String get permissionPhotoPrivacy =>
      'As fotos ficam neste dispositivo, a menos que você escolha fazer backup ou compartilhar.';

  @override
  String get countrySurfaceRegions => 'Regiões';

  @override
  String get countrySurfaceDestinations => 'Destinos';

  @override
  String get travelMapGettingLocation => 'Obtendo sua localização...';

  @override
  String get travelMapOutsideDestinationAreaMessage =>
      'Está fora da área deste destino. Toque sem soltar no mapa para adicionar um local.';

  @override
  String travelMapNewPlacesFound(int count) {
    return 'Novos lugares encontrados: $count';
  }

  @override
  String get travelMapPoiAlreadySaved => 'Já salvo';

  @override
  String get commonUndo => 'Desfazer';

  @override
  String get commonRedo => 'Refazer';

  @override
  String get commonClose => 'Fechar';

  @override
  String get a11yPreviousPhoto => 'Foto anterior';

  @override
  String get a11yNextPhoto => 'Próxima foto';

  @override
  String get a11yZoomIn => 'Ampliar';

  @override
  String get a11yZoomOut => 'Reduzir';

  @override
  String get a11yResetZoom => 'Redefinir zoom';

  @override
  String a11yPhotoPosition(Object current, Object total) {
    return '$current de $total';
  }

  @override
  String a11yZoomValue(Object percent) {
    return 'Zoom de $percent%';
  }

  @override
  String get a11yBrowseCountries => 'Explorar países';

  @override
  String get a11yBrowseList => 'Explorar lista';

  @override
  String get a11yShowOnMap => 'Mostrar no mapa';

  @override
  String get a11yOpenCountry => 'Abrir país';

  @override
  String get a11yMapView => 'Visualização do mapa';

  @override
  String get a11yMapViewHint => 'Explore os lugares como uma lista.';

  @override
  String get a11yExpandList => 'Expandir lista';

  @override
  String get a11yCollapseList => 'Recolher lista';

  @override
  String get a11yMoveUp => 'Mover para cima';

  @override
  String get a11yMoveDown => 'Mover para baixo';

  @override
  String get a11ySelected => 'Selecionado';

  @override
  String get a11yCountryListTitle => 'Países';

  @override
  String a11yCountryListSummary(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count países',
      one: '1 país',
      zero: 'Nenhum país',
    );
    return '$_temp0';
  }

  @override
  String get atlasTopTitle => 'Explore o seu mundo';

  @override
  String get atlasTopSubtitle => 'Suas memórias ganham vida no mapa.';

  @override
  String get atlasSearchTooltip => 'Pesquisar';

  @override
  String get atlasTuneTooltip => 'Alternar visualização';

  @override
  String get atlasModeDay => 'Modo diurno';

  @override
  String get atlasModeNight => 'Modo noturno';

  @override
  String get atlasCountryCta => 'Explorar';

  @override
  String get geographicInfoCta => 'Ver guia';

  @override
  String get geographicInfoCountryTitle => 'Guia do país';

  @override
  String get geographicInfoGuideTitle => 'Guia';

  @override
  String get geographicInfoDestinationTitle => 'Guia';

  @override
  String get geographicInfoCountryLabel => 'País';

  @override
  String get geographicInfoDestinationLabel => 'Destino';

  @override
  String geographicInfoNamedGuide(String name) {
    return 'Guia de $name';
  }

  @override
  String get geographicInfoVisitedPlaces => 'Lugares visitados';

  @override
  String get geographicInfoVisitedDestinations => 'Destinos visitados';

  @override
  String get geographicInfoExploreMap => 'Explorar no mapa';

  @override
  String get atlasCountryLoading => 'Carregando seu arquivo...';

  @override
  String get atlasCountryCopyWithMemories => 'Um destino cheio de memórias.';

  @override
  String get atlasCountryCopyPlanned => 'Um novo destino nos seus planos.';

  @override
  String get atlasCountryCopyWishlist =>
      'Um dos lugares que você deseja conhecer um dia.';

  @override
  String get atlasCountryCopyEmpty =>
      'Suas memórias deste país aparecerão aqui.';

  @override
  String get atlasCountryMetricMemories => 'Memórias';

  @override
  String get atlasCountryMetricDestinations => 'Destinos';

  @override
  String get atlasCountryMetricPlaces => 'Lugares';

  @override
  String get memoryDeleteWarning =>
      'Esta memória ficará na Lixeira durante 30 dias. Poderá restaurá-la durante esse período.';

  @override
  String get memoryMoveToTrashTitle => 'Mover esta memória para a Lixeira?';

  @override
  String get memoryMovedToTrash => 'Memória movida para a Lixeira.';

  @override
  String get memoryRestoreFailed => 'Não foi possível restaurar a memória.';

  @override
  String get memoryPhotoRemoved => 'Foto retirada desta Memória.';

  @override
  String get memoryPhotoRestoreFailed => 'A foto não pôde ser restaurada.';

  @override
  String get memoryDestinationLinkRemoved =>
      'A ligação ao local foi removida. O destino é mantido.';

  @override
  String get memoryPlaceLinkRestoreFailed =>
      'Não foi possível restaurar o link do local.';

  @override
  String get memoryRemovedFromTrip => 'Memória removida do Trip.';

  @override
  String get memoryTripLinkRestoreFailed =>
      'O link da viagem não pôde ser restaurado.';

  @override
  String get memoryTripRequired =>
      'Crie outra viagem antes de mover esta memória.';

  @override
  String get memoryMoveToTripTitle => 'Mover memória para viagem';

  @override
  String get memoryMoveToTripSubtitle =>
      'A relação anterior da viagem pode ser desfeita.';

  @override
  String get memoryTripMoved => 'Memória movida para Trip.';

  @override
  String get memoryTripAssignmentRestoreFailed =>
      'A atribuição da viagem não pôde ser restaurada.';

  @override
  String get memoryDeleteFailed =>
      'Não foi possível mover a memória para a Lixeira.';

  @override
  String get memoryPhotoRemoveFailed => 'A foto não pôde ser removida.';

  @override
  String get memoryPlaceLinkRemoveFailed =>
      'Não foi possível remover o link do local.';

  @override
  String get memoryTripLinkRemoveFailed =>
      'O link da viagem não pôde ser removido.';

  @override
  String get memoryMoveToTripFailed => 'A memória não pôde ser movida.';

  @override
  String get memoryRemoveFromTrip => 'Remover da viagem';

  @override
  String get memoryMoveToAnotherTrip => 'Mudar para outra viagem';

  @override
  String get travelBookPageRemoved => 'Página removida.';

  @override
  String get travelBookMovedToTrash => 'Livro de viagem movido para a Lixeira.';

  @override
  String get travelBookRestoreFailed =>
      'O Livro de Viagem não pôde ser restaurado.';

  @override
  String get travelBookPreparingPdf => 'Preparando PDF…';

  @override
  String exportPdfProgress(Object percent) {
    return 'A exportar PDF… $percent%';
  }

  @override
  String get travelBookDeleteTitle => 'Mover o livro de viagem para a Lixeira?';

  @override
  String get travelBookDeleteWarning =>
      'O livro, as páginas e os conteúdos associados podem ser restaurados durante 30 dias. A viagem de origem e as memórias não mudam.';

  @override
  String get travelBookDeleteFailed =>
      'Não foi possível mover o livro de viagem para a Lixeira.';

  @override
  String get backupMemories => 'Memórias';

  @override
  String backupMemoryCount(int count) {
    return '$count memórias';
  }

  @override
  String backupTravelBookCount(int count) {
    return '$count livros de viagem';
  }

  @override
  String get backupInProgress => 'Fazendo backup…';

  @override
  String get backupPasswordTitle => 'Backup criptografado';

  @override
  String get backupPasswordWarning =>
      'Um backup cuja senha foi esquecida não pode ser restaurado.';

  @override
  String get backupPasswordRestoreInstruction =>
      'Digite a senha para restaurar este backup.';

  @override
  String get backupErrorPassword => 'Esta senha não corresponde ao backup.';

  @override
  String get backupErrorUnsupported =>
      'Esta versão do backup não é compatível.';

  @override
  String get backupErrorMissing =>
      'O arquivo de backup selecionado não foi encontrado.';

  @override
  String get backupErrorStorage =>
      'Não há espaço livre suficiente para concluir esta ação.';

  @override
  String get backupErrorCorrupted =>
      'Este backup está danificado ou incompleto.';

  @override
  String get backupErrorGeneric =>
      'Este backup não pôde ser aberto com segurança. Tente outra cópia.';

  @override
  String get backupErrorCreateGeneric =>
      'Não foi possível criar o backup. Tente novamente.';

  @override
  String get backupErrorBusy =>
      'Há outra operação de dados em andamento. Tente novamente em instantes.';

  @override
  String get backupErrorFileAccess =>
      'Não foi possível ler ou gravar o arquivo de backup. Verifique o acesso aos arquivos e o espaço disponível.';

  @override
  String get backupPasswordLabel => 'Senha';

  @override
  String get backupConfirmPasswordLabel => 'Confirme sua senha';

  @override
  String get backupPasswordMismatch => 'As senhas não coincidem.';

  @override
  String get backupContinue => 'Continuar';

  @override
  String get a11yRevealEntry => 'Mostrar senha';

  @override
  String get a11yConcealEntry => 'Ocultar senha';

  @override
  String get backupProgressPreparing => 'Preparando backup…';

  @override
  String get backupProgressAddingDatabase => 'Adicionando banco de dados…';

  @override
  String backupProgressAddingPhotos(Object current, Object total) {
    return 'Adicionando fotos $current de $total…';
  }

  @override
  String backupProgressAddingThumbnails(Object current, Object total) {
    return 'Adicionando miniaturas $current de $total…';
  }

  @override
  String get backupProgressAddingMetadata => 'Adicionando metadados…';

  @override
  String get backupProgressCreatingArchive => 'Criando arquivo de backup…';

  @override
  String get backupProgressComplete => 'Cópia de segurança concluída.';

  @override
  String get backupProgressDerivingKey => 'Criando chave de criptografia…';

  @override
  String get backupProgressEncrypting => 'Criptografando backup…';

  @override
  String get backupProgressEncrypted => 'Backup criptografado concluído.';

  @override
  String get backupProgressReading => 'Lendo backup…';

  @override
  String get backupProgressRestoringDatabase => 'Restaurando banco de dados…';

  @override
  String backupProgressRestoringPhotos(Object current, Object total) {
    return 'Restaurando fotos $current de $total…';
  }

  @override
  String backupProgressRestoringThumbnails(Object current, Object total) {
    return 'Restaurando miniaturas $current de $total…';
  }

  @override
  String get backupProgressFinalizing => 'Finalizando a restauração…';

  @override
  String get backupProgressRestoreComplete => 'Restauração concluída.';

  @override
  String get backupProgressDecrypting => 'Descriptografando backup…';

  @override
  String get backupProgressVerified => 'Backup criptografado verificado.';

  @override
  String get travelMapSearchNewPlaces => 'Procure novos lugares';

  @override
  String get travelMapSwitchTo2d => 'Mudar para visualização 2D';

  @override
  String get travelMapSwitchTo3d => 'Mudar para visualização 3D';

  @override
  String get travelMapResetNorth => 'Redefinir para o norte';

  @override
  String get travelMapFocusMyLocation => 'Ir para minha localização';

  @override
  String get travelMapPlacePinHint => 'Mova o mapa para colocar o alfinete.';

  @override
  String get travelMapChoosePlaceTitle => 'Este é o lugar?';

  @override
  String get travelMapChoosePlaceBody =>
      'Escolha um dos lugares mostrados no mapa ou adicione seu próprio pin.';

  @override
  String get commonSaved => 'Salvo';

  @override
  String get travelMapAtlasDetail => 'Detalhes do atlas';

  @override
  String get backupCreateEncrypted => 'Crie backup protegido por senha';

  @override
  String get memoryRemovePhoto => 'Remover foto da memória';

  @override
  String get tripCoverChanged => 'Cobertura de viagem alterada.';

  @override
  String get tripCoverChangeFailed =>
      'Não foi possível mudar a capa da viagem.';

  @override
  String get tripCoverRemoved => 'Cobertura de viagem removida.';

  @override
  String get tripCoverRemoveFailed =>
      'A tampa da viagem não pôde ser removida.';

  @override
  String get tripMovedToTrash =>
      'Viagem movida para a Lixeira. As memórias ficam no arquivo.';

  @override
  String get tripRestoreFailed => 'Não foi possível restaurar a viagem.';

  @override
  String get tripDeleteFailed =>
      'Não foi possível mover a viagem para a Lixeira.';

  @override
  String get tripRemoveCover => 'Remover cobertura de viagem';

  @override
  String poiTrashWarning(Object name) {
    return '$name ficará no Lixo durante 30 dias. As memórias mantêm a ligação ao destino e nenhuma fotografia é eliminada.';
  }

  @override
  String get poiMovedToTrash => 'Local movido para a Lixeira.';

  @override
  String get poiRestoreFailed => 'Não foi possível restaurar o lugar.';

  @override
  String get poiDeleteFailed =>
      'Não foi possível mover o local para a Lixeira.';

  @override
  String get poiVisitsTitle => 'Visitas';

  @override
  String get poiVisitsSubtitle =>
      'Corrija uma data ou remova uma visita manual.';

  @override
  String get poiVisitFromMemory => 'Da memória';

  @override
  String get poiVisitManual => 'Visita manual';

  @override
  String get poiEditVisitDate => 'Editar data da visita';

  @override
  String get poiRemoveVisit => 'Remover visita';

  @override
  String get poiVisitUpdated => 'Visita atualizada.';

  @override
  String get poiVisitUpdateFailed => 'A visita não pôde ser atualizada.';

  @override
  String get poiPhotoUnavailable => 'Foto indisponível';

  @override
  String get memoryRemoveSpecificPlace => 'Remover local';

  @override
  String get restoreRecoveryBlockedMessage =>
      'A recuperação precisa de atenção. Seus dados estão seguros. Tente novamente antes de abrir o app.';

  @override
  String get appearanceTitle => 'Aparência';

  @override
  String get appearanceSubtitle => 'Escolha a aparência do Travel Archive.';

  @override
  String get themeSystemDefault => 'Padrão do sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Escuro';

  @override
  String get offlineDestinationDownload => 'Baixar para uso offline';

  @override
  String get offlineDestinationZoom => 'Até o zoom 13';

  @override
  String offlineDestinationTiles(int count) {
    return '$count blocos de mapa';
  }

  @override
  String offlineDestinationEstimate(String min, String max) {
    return 'Cerca de $min–$max';
  }

  @override
  String get offlineDestinationCacheReuse =>
      'Os dados de mapa já armazenados em cache serão reutilizados. O uso real de rede pode ser menor que o tamanho total do mapa.';

  @override
  String offlineMapConfirmationSemantics(String destination) {
    return 'Transferência do mapa offline de $destination';
  }

  @override
  String offlineMapDownloadDestinationTitle(String destination) {
    return 'Transferir $destination para utilização offline';
  }

  @override
  String get offlineMapFixedZoom =>
      'Inclui detalhes do destino e dos arredores';

  @override
  String offlineMapTileCount(int count) {
    return '$count blocos de mapa';
  }

  @override
  String offlineMapEstimate(String minimum, String maximum) {
    return 'Cerca de $minimum–$maximum';
  }

  @override
  String get offlineMapStorageUnknown =>
      'Não foi possível ler o armazenamento disponível';

  @override
  String offlineMapAvailableStorage(String bytes) {
    return 'Armazenamento disponível: $bytes';
  }

  @override
  String get offlineMapLargeCoverageWarning =>
      'Este destino abrange uma área extensa. Confirme antes de transferir.';

  @override
  String get offlineMapCacheReuse =>
      'Os dados de mapa já armazenados em cache serão reutilizados. O uso real de rede pode ser menor que o tamanho total do mapa.';

  @override
  String offlineMapNetworkState(String network) {
    return 'Rede: $network';
  }

  @override
  String get offlineMapAllowMobileData =>
      'Permitir dados móveis para este download';

  @override
  String get offlineMapWifiDefault => 'Somente Wi-Fi é o padrão.';

  @override
  String get offlineMapNetworkWifi => 'Wi-Fi';

  @override
  String get offlineMapNetworkMobile => 'Dados móveis';

  @override
  String get offlineMapNetworkOffline => 'Sem conexão';

  @override
  String get offlineMapNetworkUnknown => 'Estado da rede indisponível';

  @override
  String offlineMapProgress(int completed, int required) {
    return '$completed de $required transferidos';
  }

  @override
  String get offlineMapCancel => 'Cancelar download';

  @override
  String get offlineMapDownloadAction => 'Baixar para uso offline';

  @override
  String get offlineMapErrorInvalidBounds =>
      'Este destino não está disponível offline.';

  @override
  String get offlineMapErrorRegionTooLarge =>
      'Este destino não pode ser guardado por completo offline.';

  @override
  String get offlineMapErrorTileLimit =>
      'Este download excede o limite de segurança de blocos offline.';

  @override
  String get offlineMapErrorStorage =>
      'Não há armazenamento disponível suficiente para este download.';

  @override
  String get offlineMapErrorWifi =>
      'Conecte-se ao Wi-Fi ou permita dados móveis.';

  @override
  String get offlineMapErrorNetwork =>
      'É necessária uma conexão de rede para baixar este mapa.';

  @override
  String get offlineMapErrorProviderDisabled =>
      'As transferências de mapas estão temporariamente indisponíveis. Tente mais tarde.';

  @override
  String get offlineMapErrorProviderUnavailable =>
      'O serviço de transferência de mapas está indisponível. Tente mais tarde.';

  @override
  String get offlineMapErrorRepair => 'Repare este mapa antes de o utilizar.';

  @override
  String get offlineMapErrorPartial =>
      'Apenas um tema de mapa está pronto. Repare o download para concluir o outro tema.';

  @override
  String get offlineMapErrorDelete =>
      'Não foi possível eliminar o mapa transferido. Tente novamente.';

  @override
  String get offlineMapErrorDownload =>
      'Não foi possível transferir o mapa. Tente novamente.';

  @override
  String get offlineMapSettingsTitle => 'Mapas offline';

  @override
  String get offlineMapSettingsEmpty => 'Ainda não há destinos transferidos.';

  @override
  String get offlineMapPause => 'Pausar';

  @override
  String get offlineMapResume => 'Retomar';

  @override
  String get offlineMapRepair => 'Reparar';

  @override
  String get offlineMapStateDownloaded => 'Baixado';

  @override
  String get offlineMapStateDownloading => 'Baixando';

  @override
  String get offlineMapStatePaused => 'Pausado';

  @override
  String get offlineMapStateNeedsRepair => 'Precisa de reparo';

  @override
  String offlineMapThemeStatus(String light, String dark) {
    return 'Claro: $light · Escuro: $dark';
  }

  @override
  String get offlineMapThemeReady => 'pronto';

  @override
  String get offlineMapThemeMissing => 'precisa de reparo';

  @override
  String offlineMapLastValidated(String date) {
    return 'Última verificação: $date';
  }

  @override
  String get offlineMapOutsideCoverage =>
      'Você está fora da área de mapa baixada.';

  @override
  String get offlineMapReturnToCoverage => 'Voltar à área baixada';

  @override
  String get offlineMapChooseDestinationAction =>
      'Escolher um destino para transferir';

  @override
  String get offlineMapChooseDestinationTitle => 'Escolher um destino';

  @override
  String get offlineMapChooseDestinationSubtitle =>
      'Escolha um país ou pesquise um destino.';

  @override
  String get offlineMapSearchDestinationHint => 'Pesquisar destinos ou países';

  @override
  String get offlineMapNoDestinationsFound => 'Nenhum destino encontrado.';

  @override
  String get onThisDayRemindersTitle => 'Lembretes deste dia';

  @override
  String get onThisDayRemindersOff => 'Os lembretes estão desativados.';

  @override
  String get onThisDayRemindersActive =>
      'Os lembretes estão programados neste dispositivo.';

  @override
  String get notificationModeOff => 'Desativado';

  @override
  String get notificationModeHighlights => 'Destaques';

  @override
  String get notificationModeEveryMatchingDay => 'Cada dia correspondente';

  @override
  String get notificationShowDetails =>
      'Mostrar o rótulo Este dia nas notificações';

  @override
  String get notificationPrivacyDescription =>
      'Detalhes de memórias, lugares, notas, fotos e localização nunca aparecem na tela bloqueada.';

  @override
  String get notificationReminderTime => 'Hora do lembrete';

  @override
  String get notificationPermissionDenied =>
      'Ative as notificações nos Ajustes para usar lembretes.';

  @override
  String get notificationChannelName => 'Lembretes do Travel Archive';

  @override
  String get notificationChannelDescription =>
      'Lembretes privados de memórias neste dispositivo';

  @override
  String get offlineMapThemeChoiceTitle => 'Tema de mapa para baixar';

  @override
  String get offlineMapThemeChoiceLight => 'Claro';

  @override
  String get offlineMapThemeChoiceDark => 'Escuro';

  @override
  String get offlineMapThemeChoiceBoth => 'Claro e escuro';

  @override
  String get offlineMapThemeNotSelected => 'não selecionado';

  @override
  String get offlineMapDownloadsTitle => 'Mapas baixados';

  @override
  String get offlineMapDownloadsSubtitle =>
      'Mapas de destinos guardados neste dispositivo';

  @override
  String offlineMapDownloadsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count destinos transferidos',
      one: '1 destino transferido',
    );
    return '$_temp0';
  }

  @override
  String get trashTitle => 'Lixeira';

  @override
  String get trashEmptyBody =>
      'O conteúdo excluído permanece aqui por 30 dias antes de ser removido permanentemente.';

  @override
  String get trashRestore => 'Restaurar';

  @override
  String get trashDeletePermanently => 'Excluir permanentemente';

  @override
  String get trashEmpty => 'Esvaziar lixeira';

  @override
  String get trashPermanentDeleteMessage => 'Esta ação não pode ser desfeita.';

  @override
  String get trashRestored => 'Conteúdo restaurado.';

  @override
  String get trashDeleted => 'Lixeira esvaziada.';

  @override
  String get trashItemDeleted => 'Conteúdo excluído permanentemente.';

  @override
  String get trashDeleteBlocked =>
      'Nada foi excluído porque este conteúdo não pôde ser verificado com segurança.';

  @override
  String get trashDeleteRecovery =>
      'O conteúdo ainda não pôde ser excluído permanentemente.';

  @override
  String get trashEmptyPartial =>
      'Alguns conteúdos foram excluídos permanentemente.';

  @override
  String trashSelectedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count selecionados',
      one: '1 selecionado',
    );
    return '$_temp0';
  }

  @override
  String get trashDeselectAll => 'Desmarcar tudo';

  @override
  String get trashSelectAll => 'Selecionar tudo';

  @override
  String get trashSelect => 'Selecionar';

  @override
  String get trashMoreOptions => 'Mais opções';

  @override
  String trashRestorePartial(int restored, int failed) {
    return 'Restaurados: $restored · Não restaurados: $failed';
  }

  @override
  String trashRestoredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens restaurados',
      one: '1 item restaurado',
    );
    return '$_temp0';
  }

  @override
  String trashDeleteSelectedTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Excluir $count itens permanentemente?',
      one: 'Excluir 1 item permanentemente?',
    );
    return '$_temp0';
  }

  @override
  String get trashDeleteSelectedMessage =>
      'Estes itens serão removidos do dispositivo e não poderão ser recuperados.';

  @override
  String trashEmptyConfirmTitle(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Eliminar permanentemente $count itens da Lixeira?',
      one: 'Eliminar permanentemente 1 item da Lixeira?',
    );
    return '$_temp0';
  }

  @override
  String get trashEmptyConfirmMessage =>
      'Tudo no lixo será removido definitivamente deste dispositivo. Esta ação não pode ser anulada.';

  @override
  String trashDeletedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens excluídos permanentemente',
      one: '1 item excluído permanentemente',
    );
    return '$_temp0';
  }

  @override
  String trashDeletePartial(int deleted, int remaining) {
    String _temp0 = intl.Intl.pluralLogic(
      deleted,
      locale: localeName,
      other: '$deleted itens excluídos',
      one: '1 item excluído',
    );
    String _temp1 = intl.Intl.pluralLogic(
      remaining,
      locale: localeName,
      other: '$remaining ainda na Lixeira',
      one: '1 ainda na Lixeira',
    );
    return '$_temp0 · $_temp1';
  }

  @override
  String trashItemCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens na Lixeira',
      one: '1 item na Lixeira',
    );
    return '$_temp0';
  }

  @override
  String get trashRetentionSummary =>
      'Os itens são eliminados definitivamente após 30 dias. Até lá, pode restaurá-los.';

  @override
  String get trashEmptyTitle => 'O lixo está vazio';

  @override
  String get trashRecoveryRequired => 'Recuperação necessária';

  @override
  String get trashPendingPermanentDeletion => 'Eliminação definitiva pendente';

  @override
  String trashDaysRemaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dias restantes',
      one: '1 dia restante',
    );
    return '$_temp0';
  }

  @override
  String get trashKindMemory => 'Memória';

  @override
  String get trashKindPhoto => 'Fotografia';

  @override
  String get trashKindTrip => 'Viagem';

  @override
  String get trashKindPlace => 'Local';

  @override
  String get trashKindTravelBook => 'Livro de viagem';

  @override
  String get trashKindTravelBookPage => 'Página do livro de viagem';

  @override
  String get trashKindUnknown => 'Item desconhecido';

  @override
  String get trashUntitledMemory => 'Memória sem título';

  @override
  String get trashUntitledPhoto => 'Fotografia sem título';

  @override
  String get trashUntitledTrip => 'Viagem sem título';

  @override
  String get trashUntitledPlace => 'Local sem título';

  @override
  String get trashUntitledTravelBook => 'Livro de viagem sem título';

  @override
  String get trashUntitledTravelBookPage => 'Página sem título';

  @override
  String offlineMapDeleteDestinationTitle(String destination) {
    return 'Eliminar o mapa de $destination?';
  }

  @override
  String get offlineMapDeleteActiveMessage =>
      'A transferência atual será interrompida e os dados do mapa offline serão removidos deste dispositivo.';

  @override
  String get offlineMapDeleteMessage =>
      'Os dados do mapa offline deste destino serão removidos do dispositivo. Pode transferi-los novamente mais tarde.';

  @override
  String get offlineMapDeleteAction => 'Eliminar mapa';

  @override
  String offlineMapProgressPercent(int percent) {
    return '$percent%';
  }

  @override
  String get offlineMapStoredOnDevice =>
      'A área do destino selecionado é guardada apenas neste dispositivo para utilização offline.';

  @override
  String get travelBookFieldStats => 'Fatos da viagem';

  @override
  String get travelBookFieldChapterTitle => 'Título do local';

  @override
  String get travelBookFieldChapterDate => 'Data do local';

  @override
  String get travelBookFieldChapterStats => 'Fatos do local';

  @override
  String get travelBookFieldChapterSummary => 'História do lugar';

  @override
  String get travelBookFieldAttribution => 'Crédito';

  @override
  String get travelBookFieldBrandName => 'Nome do aplicativo';

  @override
  String get travelBookFieldBookType => 'Etiqueta do livro';

  @override
  String get travelBookStudioSource => 'História';

  @override
  String get travelBookStudioPage => 'Página';

  @override
  String get travelBookStudioBook => 'Livro';

  @override
  String get travelBookStudioPreview => 'Visualização';

  @override
  String get travelBookStudioStoryboard => 'Todas as páginas';

  @override
  String get travelBookStudioDuplicatePage => 'Duplicar página';

  @override
  String get travelBookStudioDraftChanged =>
      'Alterações salvas · visualização precisa de atualização';

  @override
  String get travelBookStudioPreviewReady =>
      'Alterações salvas · visualização pronta';

  @override
  String get travelBookStudioEditPage => 'Editar página';

  @override
  String get travelBookStudioPageActions => 'Ações da página';

  @override
  String get travelBookStudioNoMemories =>
      'Nenhuma memória de origem está disponível.';

  @override
  String get travelBookStudioIncluded => 'Incluído';

  @override
  String get travelBookStudioExcluded => 'Excluído';

  @override
  String get travelBookStudioBookStyle => 'Estilo da página';

  @override
  String get travelBookStudioBookStyleDescription =>
      'Altera a tipografia, o espaçamento e o tratamento das fotos em todo o livro.';

  @override
  String get travelBookStudioColorMoodDescription =>
      'Altera a paleta de destaque e capa sem reorganizar suas páginas.';

  @override
  String get travelBookStudioArrangeMemoryPages =>
      'Escolha as fotos e organize suas páginas';

  @override
  String get travelBookStudioPhotoSelectionHint =>
      'Toque em uma foto para incluí-la ou removê-la do livro.';

  @override
  String get travelBookStudioPageDistribution => 'Distribuição de páginas';

  @override
  String get travelBookStudioPageDistributionHint =>
      'Escolha uma divisão e toque em uma foto para movê-la ou reordená-la com precisão.';

  @override
  String get travelBookStudioApplyPagePlan => 'Aplicar e atualizar páginas';

  @override
  String get travelBookStudioMovePhotoHere => 'Mova-se para cá';

  @override
  String get travelBookStudioSelectedPhotoActions => 'Foto selecionada';

  @override
  String get travelBookStudioEarlier => 'Anteriormente';

  @override
  String get travelBookStudioLater => 'Mais tarde';

  @override
  String get travelBookStudioPreviousPage => 'Página anterior';

  @override
  String get travelBookStudioNextPage => 'Próxima página';

  @override
  String get travelBookStudioMoveToNewPage => 'Mover para uma nova página';

  @override
  String get travelBookStudioArrangePhotos => 'Organizar fotos';

  @override
  String get travelBookStudioBookDetails => 'Detalhes do livro';

  @override
  String get travelBookStudioBookDetailsDescription =>
      'Autor, cor da capa, texto da matéria e página final';

  @override
  String get travelBookStudioPageStructure => 'Estrutura do livro';

  @override
  String get travelBookStudioDuplicateFailed =>
      'Não foi possível duplicar a página.';

  @override
  String get travelBookStudioExportCancelled => 'Exportação de PDF cancelada';

  @override
  String get travelBookEditorSaved => 'Salvo';

  @override
  String get travelBookEditorUpdating => 'Atualizando livro…';

  @override
  String get travelBookEditorUpdateFailed =>
      'Não foi possível atualizar a visualização';

  @override
  String get travelBookEditorLayout => 'Layout';

  @override
  String get travelBookEditorContent => 'Conteúdo';

  @override
  String get travelBookEditorAppearance => 'Aparência';

  @override
  String get travelBookEditorPages => 'Páginas';

  @override
  String get travelBookEditorExport => 'Exportar';

  @override
  String get travelBookEditorCompatibleLayouts => 'Layouts desta página';

  @override
  String get travelBookEditorNoAlternateLayouts =>
      'Este é o melhor layout para estas fotos.';

  @override
  String get travelBookEditorRecommended => 'Recomendado';

  @override
  String get travelBookEditorApplyLayout => 'Usar layout';

  @override
  String get travelBookEditorPageStyle => 'Estilo de página';

  @override
  String get travelBookEditorAccentColor => 'Cor de destaque';

  @override
  String get travelBookEditorBackground => 'Plano de fundo';

  @override
  String get travelBookEditorCoverPhoto => 'Foto da capa';

  @override
  String get travelBookEditorBookOrganizerHint =>
      'Mova juntos os capítulos de memórias e, separadamente, as outras páginas.';

  @override
  String get travelBookEditorMemoryChapters => 'Capítulos de lembranças';

  @override
  String get travelBookEditorManualPages => 'Páginas adicionadas';

  @override
  String get travelBookEditorFixedPage => 'Seção fixa do livro';

  @override
  String get travelBookEditorAddedPage => 'Seção de livro adicionada';

  @override
  String get travelBookEditorSelectPhoto => 'Selecione uma foto';

  @override
  String get travelBookEditorEditEnding => 'Editar final';

  @override
  String get travelBookEditorRemoveEnding => 'Remover página final';

  @override
  String get travelBookEditorAddEnding => 'Adicionar página final';

  @override
  String get travelBookEditorEndingPageDescription =>
      'Uma reflexão final que você pode editar quando quiser.';

  @override
  String get travelBookEditorMapPagesTitle => 'Mapas de viagem';

  @override
  String get travelBookEditorMapPagesSubtitle =>
      'Adicione mapas gerais quando houver dados de localização.';

  @override
  String get travelBookEditorPhotoHero => 'Usar como foto principal';

  @override
  String get travelBookEditorPhotoExclude => 'Remover do livro';

  @override
  String get travelBookEditorKeepOneMemory =>
      'Um livro de viagens deve conter pelo menos uma lembrança';

  @override
  String get travelBookEditorMemoryRemoved => 'Memória removida do livro';

  @override
  String get travelBookEditorRemoveMemoryTitle => 'Remover esta memória?';

  @override
  String get travelBookEditorRemoveMemorySubtitle =>
      'As páginas saem deste livro. A memória e as fotos ficam no arquivo.';

  @override
  String get travelBookEditorPageTools => 'Ferramentas de página';

  @override
  String get travelBookEditTitle => 'Título';

  @override
  String get travelBookEditDate => 'Data';

  @override
  String get travelBookEditLocation => 'Localização';

  @override
  String get travelBookEditStory => 'História';

  @override
  String get travelBookEditCover => 'Editar capa';

  @override
  String get travelBookCoverSubtitle => 'Legenda';

  @override
  String get travelBookCoverYear => 'Ano';

  @override
  String get travelBookAddTextPageTitle => 'Página de texto';

  @override
  String get travelBookAddTextPageSubtitle =>
      'Adicione texto livre entre os capítulos de memórias.';

  @override
  String get travelBookAddTextPageDialogTitle => 'Nova página de texto';

  @override
  String get travelBookAddTextPageDialogHint => 'Escreva seu texto';

  @override
  String get travelBookAddCoverPageSubtitle => 'Restaure a capa do livro.';

  @override
  String get travelBookAddSummaryPageSubtitle =>
      'Restaure a página de estatísticas da viagem.';

  @override
  String get travelBookEditorBookUpdated => 'Livro atualizado';

  @override
  String get travelBookPreviewZoomIn => 'Ampliar';

  @override
  String get travelBookPreviewZoomOut => 'Diminuir zoom';

  @override
  String get travelBookMoveEarlier => 'Mover para a esquerda';

  @override
  String get travelBookMoveLater => 'Mover para a direita';

  @override
  String get travelBookMoveToPreviousPage => 'Página anterior';

  @override
  String get travelBookMoveToNextPage => 'Próxima página';

  @override
  String get travelBookMoveToNewPage => 'Nova página';

  @override
  String get travelBookLibraryContinue => 'Continuar';

  @override
  String get travelBookLibraryDuplicate => 'Duplicar livro';

  @override
  String get travelBookLibraryLastEdited => 'Última edição';

  @override
  String get travelBookExportPreflightReady => 'Pronto para exportar como PDF';

  @override
  String get travelBookExportPreflightStale =>
      'A visualização será atualizada antes da exportação';

  @override
  String get travelBookStudioCoverColorSand => 'Areia';

  @override
  String get travelBookStudioCoverColorWarmWhite => 'Branco quente';

  @override
  String get travelBookStudioCoverColorMist => 'Névoa';

  @override
  String get travelBookStudioCoverColorSage => 'Sálvia';

  @override
  String get travelBookStudioCoverColorStone => 'Pedra';

  @override
  String get travelBookStudioCoverColorMidnight => 'Meia-noite';

  @override
  String travelBookLibraryCopyTitle(String title) {
    return 'Cópia de $title';
  }

  @override
  String get poiCategoryHistoricSite => 'Local histórico';

  @override
  String get poiCategoryArchaeologicalSite => 'Sítio arqueológico';

  @override
  String get poiCategoryMonument => 'Monumento e memorial';

  @override
  String get poiCategoryCastle => 'Castelo e palácio';

  @override
  String get poiCategoryHeritageSite => 'Local de patrimônio';

  @override
  String get poiCategoryMuseum => 'Museu';

  @override
  String get poiCategoryArtsCulture => 'Arte e cultura';

  @override
  String get poiCategoryTheatre => 'Teatro e artes cênicas';

  @override
  String get poiCategoryReligious => 'Local religioso';

  @override
  String get poiCategoryNaturalSite => 'Natureza';

  @override
  String get poiCategoryPark => 'Parque e jardim';

  @override
  String get poiCategoryViewpoint => 'Miradouro';

  @override
  String get poiCategoryPublicSquare => 'Praça e espaço público';

  @override
  String get poiCategoryLandmark => 'Ponto emblemático';

  @override
  String get poiCategoryMarket => 'Mercado';

  @override
  String get poiCategoryFood => 'Comida e bebida';

  @override
  String get poiCategoryActivity => 'Atividades e atrações';

  @override
  String get poiCategoryOther => 'Outro';

  @override
  String get countryDestinationAndPlaceSearchHint =>
      'Pesquisar destinos ou locais';

  @override
  String get poiVisitStatusTitle => 'Estado da visita';

  @override
  String get commonContinue => 'Continuar';

  @override
  String get commonSearch => 'Pesquisar';

  @override
  String get commonNoResults => 'Nenhum resultado';

  @override
  String get commonClear => 'Limpar';

  @override
  String get commonSelectAll => 'Selecionar tudo';

  @override
  String get memoriesFutureNoteBody =>
      'Suas memórias, fotos, viagens, livros de viagem e estatísticas ficam juntas em um arquivo privado.';

  @override
  String get travelBookSourcePickerTitle => 'Criar um livro de viagem';

  @override
  String get travelBookSourcePickerHeadline => 'Sobre o que será este livro?';

  @override
  String get travelBookSourcePickerSubtitle =>
      'Escolha memórias por viagem, período, país, destino ou seleção pessoal.';

  @override
  String get travelBookSourceTripTitle => 'De uma viagem';

  @override
  String get travelBookSourceTripSubtitle =>
      'Use memórias já agrupadas em uma viagem.';

  @override
  String get travelBookSourceDateRangeTitle => 'De um período';

  @override
  String get travelBookSourceDateRangeSubtitle =>
      'Reúna todas as memórias registradas entre duas datas.';

  @override
  String get travelBookSourceDestinationTitle => 'De um país ou destino';

  @override
  String get travelBookSourceDestinationSubtitle =>
      'Crie um livro com memórias associadas a um país ou destino.';

  @override
  String get travelBookSourceMemoriesTitle => 'De memórias selecionadas';

  @override
  String get travelBookSourceMemoriesSubtitle =>
      'Escolha memórias de viagens, datas e lugares diferentes.';

  @override
  String get travelBookSourceChooseTrip => 'Escolha uma viagem';

  @override
  String get travelBookSourceChooseDestination => 'Escolher um país ou destino';

  @override
  String get travelBookSourceChooseMemories => 'Escolha memórias';

  @override
  String get travelBookSourceNoTripsTitle => 'Ainda não há viagens';

  @override
  String get travelBookSourceNoTripsMessage =>
      'Crie uma viagem primeiro ou use período, lugar ou memórias selecionadas.';

  @override
  String get travelBookSourceNoMemoriesTitle => 'Nenhuma memória disponível';

  @override
  String get travelBookSourceNoMemoriesMessage =>
      'Adicione ao menos uma memória antes de criar um livro de viagem.';

  @override
  String get travelBookSourceNoDestinationsTitle => 'Ainda não há destinos';

  @override
  String get travelBookSourceNoDestinationsMessage =>
      'Os livros por local aparecem quando as memórias estão associadas a um país ou destino.';

  @override
  String get travelBookEditorPrimaryToolsTitle => 'Edite seu livro';

  @override
  String get travelBookEditorPrimaryToolsSubtitle =>
      'Comece pelas ações que você mais usa.';

  @override
  String get travelBookEditorEditContent => 'Editar conteúdo';

  @override
  String get travelBookEditorThemeTool => 'Escolher tema';

  @override
  String get shareMapCustomize => 'Personalizar';

  @override
  String get shareMapPresetSection => 'Predefinição';

  @override
  String get shareMapPresetBalanced => 'Equilibrado';

  @override
  String get shareMapPresetClean => 'Limpo';

  @override
  String get shareMapPresetStory => 'Narrativa';

  @override
  String get backupCloudTitle => 'Salvar na nuvem ou em arquivos';

  @override
  String get backupCloudBody =>
      'O Travel Archive cria um arquivo .mmbak criptografado. Você escolhe Drive, iCloud, OneDrive, uma pasta ou outro provedor no seletor do sistema.';

  @override
  String get backupCloudCreateEncrypted => 'Criar backup criptografado';

  @override
  String get backupCreateNewEncrypted => 'Criar novo backup criptografado';

  @override
  String get backupCloudSaveAction => 'Salvar na nuvem ou em arquivos';

  @override
  String get backupPlainZipTitle => 'Criar ZIP sem criptografia';

  @override
  String get backupPlainZipSubtitle =>
      'Use apenas para compatibilidade com o formato antigo. Quem tiver o arquivo poderá ler o conteúdo.';

  @override
  String homeOnThisDayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memórias deste dia',
      one: '1 memória deste dia',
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
      other: '$count memórias selecionadas',
      one: '$count memória selecionada',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceTripCounts(int memories, int photos) {
    String _temp0 = intl.Intl.pluralLogic(
      memories,
      locale: localeName,
      other: '$memories memórias',
      one: '1 memória',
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
      other: '$count memórias',
      one: '$count memória',
    );
    return '$_temp0';
  }

  @override
  String travelBookSourceSelectedCount(int count) {
    return '$count selecionadas';
  }

  @override
  String mapMemoryPreviewSemantics(String poiName, int photoCount) {
    String _temp0 = intl.Intl.pluralLogic(
      photoCount,
      locale: localeName,
      other: '$photoCount fotos de memória',
      one: '1 foto de memória',
    );
    return '$poiName, $_temp0';
  }

  @override
  String get mapMemoryPreviewOpenMemories => 'Abrir memórias';

  @override
  String geographicInfoEntityGuideTitle(String entityName) {
    return 'Guia de $entityName';
  }

  @override
  String geographicInfoCountryDestinationsAction(String entityName) {
    return 'Destinos em $entityName';
  }

  @override
  String geographicInfoDestinationPlacesAction(String entityName) {
    return 'Locais em $entityName';
  }

  @override
  String get commonMoveToTrash => 'Mover para a Lixeira';

  @override
  String get countryDestinationsLoadingSubtitle => 'A carregar destinos.';

  @override
  String get drilldownEmptyMemorySubtitle =>
      'Adicione uma memória para a ver aqui.';

  @override
  String get drilldownEmptyVisitedSubtitle =>
      'Marque um destino como visitado para o ver aqui.';

  @override
  String get drilldownEmptyPlannedSubtitle =>
      'Adicione um destino aos seus planos para o ver aqui.';

  @override
  String get drilldownEmptyWishlistSubtitle =>
      'Guarde um destino na lista de desejos para o ver aqui.';

  @override
  String get memoryDetailUnavailableSubtitle =>
      'Pode ter sido removida ou já não estar disponível.';

  @override
  String get galleryLoadingSubtitle => 'A preparar as suas fotos.';

  @override
  String get homeSuggestionImportCta => 'Escolher fotos';

  @override
  String get homeSuggestionDraftCta => 'Continuar';

  @override
  String get homeSuggestionLastPlaceCta => 'Abrir local';

  @override
  String get homeSuggestionTravelBookCta => 'Abrir livro';

  @override
  String get searchMemoriesLabel => 'Memórias';

  @override
  String poiStatusWishlistAdded(String name) {
    return '$name foi adicionado à sua lista de desejos.';
  }

  @override
  String poiStatusWishlistRemoved(String name) {
    return '$name foi removido da sua lista de desejos.';
  }

  @override
  String poiStatusPlannedAdded(String name) {
    return '$name foi adicionado aos seus planos.';
  }

  @override
  String poiStatusPlannedRemoved(String name) {
    return '$name foi removido dos seus planos.';
  }

  @override
  String archiveMemoryCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count memórias',
      one: '$count memória',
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
      other: '$count viagens',
      one: '$count viagem',
    );
    return '$_temp0';
  }

  @override
  String archiveBookCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count livros',
      one: '$count livro',
    );
    return '$_temp0';
  }

  @override
  String get nearbyRadiusTitle => 'Raio de pesquisa';

  @override
  String get welcomeExplore => 'Explorar por enquanto';

  @override
  String get welcomeRestore => 'Restaurar um backup';

  @override
  String get firstMemoryTitle => 'Sua primeira memória';

  @override
  String get firstMemorySubtitle => 'Um momento. Um lugar para lembrar.';

  @override
  String get firstMemoryWhere => 'Onde aconteceu?';

  @override
  String get firstMemorySaved => 'Sua primeira memória foi salva';

  @override
  String get tourDiscover => 'Explorar';

  @override
  String get tourCollect => 'Guardar';

  @override
  String get tourRelive => 'Reviver';

  @override
  String get tourDiscoverTitle => 'Um mundo\npara descobrir.';

  @override
  String get tourDiscoverBody =>
      'Explore países, cidades e lugares no Atlas. Encontre um novo destino, perto ou do outro lado do mundo.';

  @override
  String get tourCollectTitle => 'Seus lugares.\nSuas histórias.';

  @override
  String get tourCollectBody =>
      'Marque onde esteve e onde quer ir. Reúna fotos e notas no seu mapa pessoal e no seu arquivo.';

  @override
  String get tourReliveTitle => 'De uma viagem\na uma lembrança.';

  @override
  String get tourReliveBody =>
      'Reúna suas memórias em um livro de viagem. Crie as páginas e exporte um PDF para guardar ou compartilhar.';

  @override
  String get tourNext => 'Continuar';

  @override
  String get tourStart => 'Começar a explorar';

  @override
  String get tourSample => 'Prévia de exemplo';

  @override
  String get tourSampleTitle => 'Uma manhã na Capadócia';

  @override
  String get tourSampleNote =>
      'Os balões subiram com o sol. Por um tempo, ficamos só olhando.';

  @override
  String get tourBookLabel => 'LIVRO DE VIAGEM';

  @override
  String get tourReplay => 'Conheça o Travel Archive';

  @override
  String get aboutPoweredByFlutter => 'Desenvolvido com Flutter';

  @override
  String get importPhotoAccessSettings => 'Ajustes de acesso às fotos';

  @override
  String get importPhotoAccessDenied =>
      'O acesso às fotos está desativado. Você pode alterá-lo nos Ajustes ou voltar ao app e criar uma memória sem fotos.';

  @override
  String get importPhotoAccessRestricted =>
      'O acesso às fotos está restrito neste dispositivo. Você pode voltar ao app e criar uma memória sem fotos.';

  @override
  String get importPhotoAccessUnavailable =>
      'Não foi possível verificar o acesso às fotos. Tente novamente.';
}

class PhotoViewerItem {
  final String id;
  final String localPath;
  final String? heroTag;
  final PhotoViewerAttribution? attribution;
  final Future<String?> Function()? loadHighDefinitionPath;

  const PhotoViewerItem({
    required this.id,
    required this.localPath,
    this.heroTag,
    this.attribution,
    this.loadHighDefinitionPath,
  });
}

class PhotoViewerAttribution {
  final String title;
  final String sourceLabel;
  final String sourcePageUrl;
  final String? originalUrl;
  final String? author;
  final String? credit;
  final String? licenseName;
  final String? licenseUrl;

  const PhotoViewerAttribution({
    required this.title,
    required this.sourceLabel,
    required this.sourcePageUrl,
    this.originalUrl,
    this.author,
    this.credit,
    this.licenseName,
    this.licenseUrl,
  });

  String get displayFileName {
    final withoutPrefix = title.trim().replaceFirst(
      RegExp(r'^file\s*:\s*', caseSensitive: false),
      '',
    );
    return withoutPrefix.replaceAll('_', ' ');
  }
}

class PhotoViewerRouteArgs {
  final List<PhotoViewerItem> photos;
  final int initialIndex;

  const PhotoViewerRouteArgs({
    required this.photos,
    required this.initialIndex,
  });
}

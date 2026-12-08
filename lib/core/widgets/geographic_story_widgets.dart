import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/design/app_design.dart';
import '../geographic_content/geographic_content_repository.dart';
import '../poi_content/poi_content_models.dart';
import '../poi_content/poi_content_request_session.dart';
import '../poi_content/poi_media_disk_cache.dart';
import 'editorial_widgets.dart';

class GeographicHeroMedia extends StatefulWidget {
  final PoiMediaAsset? asset;
  final PoiMediaDiskCache cache;
  final String semanticLabel;
  final double height;
  final VoidCallback? onTap;

  const GeographicHeroMedia({
    super.key,
    required this.asset,
    required this.cache,
    required this.semanticLabel,
    this.height = 196,
    this.onTap,
  });

  @override
  State<GeographicHeroMedia> createState() => _GeographicHeroMediaState();
}

class _GeographicHeroMediaState extends State<GeographicHeroMedia> {
  final _session = PoiContentRequestSession();
  Future<File?>? _file;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant GeographicHeroMedia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset?.assetKey != widget.asset?.assetKey) _load();
  }

  void _load() {
    final asset = widget.asset;
    _file = asset == null
        ? Future<File?>.value()
        : widget.cache.thumbnailFile(asset, session: _session);
  }

  @override
  void dispose() {
    _session.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final asset = widget.asset;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        ClipRRect(
          borderRadius: AppRadius.borderLg,
          child: SizedBox(
            height: widget.height,
            width: double.infinity,
            child: Stack(
              fit: StackFit.expand,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [colors.surfaceSoft, colors.cardGradientEnd],
                    ),
                  ),
                  child: Icon(
                    Icons.landscape_rounded,
                    size: 52,
                    color: colors.accentWarm.withValues(alpha: 0.52),
                  ),
                ),
                if (asset != null)
                  FutureBuilder<File?>(
                    future: _file,
                    builder: (context, snapshot) {
                      final file = snapshot.data;
                      if (file == null) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Center(
                            child: SizedBox.square(
                              dimension: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.accentWarm,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      }
                      return Semantics(
                        image: true,
                        label: widget.semanticLabel,
                        child: Image.file(
                          file,
                          fit: BoxFit.cover,
                          filterQuality: FilterQuality.medium,
                        ),
                      );
                    },
                  ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x08000000), Color(0x66000000)],
                      stops: [0.38, 1],
                    ),
                  ),
                ),
                if (asset != null && widget.onTap != null)
                  Positioned.fill(
                    child: Semantics(
                      button: true,
                      label: widget.semanticLabel,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(onTap: widget.onTap),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class GeographicProgressCard extends StatelessWidget {
  final int visited;
  final int total;
  final String unitLabel;
  final String title;
  final int? supportingCount;
  final String? supportingLabel;
  final VoidCallback? onTap;

  const GeographicProgressCard({
    super.key,
    required this.visited,
    required this.total,
    required this.unitLabel,
    required this.title,
    this.supportingCount,
    this.supportingLabel,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final safeTotal = total < 0 ? 0 : total;
    final safeVisited = visited.clamp(0, safeTotal).toInt();
    final progress = safeTotal == 0 ? 0.0 : safeVisited / safeTotal;
    final semanticsLabel = '$title: $safeVisited / $safeTotal $unitLabel';

    return Semantics(
      button: onTap != null,
      label: semanticsLabel,
      child: EditorialCard(
        onTap: onTap,
        elevated: false,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: AppTypography.cardTitle(colors.textPrimary),
                  ),
                ),
                if (onTap != null)
                  Icon(Icons.chevron_right_rounded, color: colors.iconMuted),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '$safeVisited',
                  style: AppTypography.display(colors.textPrimary),
                ),
                Text(
                  ' / $safeTotal',
                  style: AppTypography.cardHeading(colors.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ClipRRect(
              borderRadius: AppRadius.borderPill,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: colors.surfaceSoft,
                valueColor: AlwaysStoppedAnimation<Color>(colors.visited),
              ),
            ),
            if (supportingCount != null && supportingLabel != null) ...[
              const SizedBox(height: AppSpacing.md),
              Divider(height: 1, color: colors.dividerSoft),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Text(
                    '$supportingCount $supportingLabel',
                    style: AppTypography.meta(colors.textSecondary),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class GeographicOverviewCard extends StatelessWidget {
  final GeographicContentBundle? bundle;
  final bool loading;
  final String title;

  const GeographicOverviewCard({
    super.key,
    required this.bundle,
    required this.loading,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final content = bundle?.content;
    final body = content?.body?.trim();
    if ((body == null || body.isEmpty) && !loading) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTypography.sectionTitle(colors.textPrimary)),
        const SizedBox(height: AppSpacing.md),
        if (body == null || body.isEmpty)
          const _GeographicStorySkeleton()
        else ...[
          _ReadableStoryBody(body: body),
          if (content?.sourceUrl != null) ...[
            const SizedBox(height: AppSpacing.md),
            TextButton.icon(
              onPressed: () => _open(content!.sourceUrl!),
              icon: const Icon(Icons.open_in_new_rounded, size: 16),
              label: const Text('Wikipedia'),
              style: TextButton.styleFrom(
                foregroundColor: colors.textMuted,
                padding: EdgeInsets.zero,
                minimumSize: const Size(44, 44),
              ),
            ),
          ],
        ],
      ],
    );
  }

  Future<void> _open(String value) async {
    final uri = Uri.tryParse(value);
    if (uri != null && uri.scheme == 'https') {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _ReadableStoryBody extends StatelessWidget {
  final String body;

  const _ReadableStoryBody({required this.body});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final blocks = _storyBlocks(body);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < blocks.length; index++) ...[
          if (index > 0) const SizedBox(height: AppSpacing.md),
          Text(
            blocks[index],
            style: AppTypography.bodyPrimary(
              colors.textSecondary,
            ).copyWith(height: 1.62),
          ),
        ],
      ],
    );
  }

  static List<String> _storyBlocks(String value) {
    final sourceParagraphs = value
        .split(RegExp(r'\n\s*\n'))
        .map((part) => part.trim())
        .where((part) => part.isNotEmpty);
    final result = <String>[];
    for (final paragraph in sourceParagraphs) {
      if (paragraph.length <= 440) {
        result.add(paragraph);
        continue;
      }
      final sentences = paragraph.split(RegExp(r'(?<=[.!?])\s+'));
      var current = '';
      for (final sentence in sentences) {
        final candidate = current.isEmpty ? sentence : '$current $sentence';
        if (current.isNotEmpty && candidate.length > 440) {
          result.add(current);
          current = sentence;
        } else {
          current = candidate;
        }
      }
      if (current.isNotEmpty) result.add(current);
    }
    return result;
  }
}

class _GeographicStorySkeleton extends StatelessWidget {
  const _GeographicStorySkeleton();

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final width in const [1.0, 0.94, 0.82]) ...[
          FractionallySizedBox(
            widthFactor: width,
            child: Container(
              height: 12,
              decoration: BoxDecoration(
                color: colors.surfaceSoft,
                borderRadius: AppRadius.borderPill,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
      ],
    );
  }
}

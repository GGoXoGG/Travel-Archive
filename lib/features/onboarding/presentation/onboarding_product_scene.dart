import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import 'onboarding_book_spread.dart';

const _coast = 'assets/onboarding/demo_goreme_02.jpg';
const _ink = Color(0xFF203E39);
const _paper = Color(0xFFF5EFDF);

/// Local product previews, intentionally isolated from repositories and native
/// map ownership. The globe is captured from the real Atlas renderer.
class OnboardingProductScene extends StatelessWidget {
  const OnboardingProductScene({
    super.key,
    required this.step,
    this.onOpenAtlas,
  });
  final int step;
  final VoidCallback? onOpenAtlas;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: AspectRatio(
          aspectRatio: 1.16,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: dark
                    ? [const Color(0xFF243B35), const Color(0xFF152520)]
                    : [const Color(0xFFE7EADD), const Color(0xFFD3DDD1)],
              ),
            ),
            child: switch (step) {
              0 =>
                onOpenAtlas == null
                    ? const _AtlasPreview()
                    : Semantics(
                        button: onOpenAtlas != null,
                        label: context.l10n.homeAtlasCta,
                        child: GestureDetector(
                          key: const ValueKey('tour-open-atlas'),
                          onTap: onOpenAtlas,
                          child: const _AtlasPreview(),
                        ),
                      ),
              1 => const _MemoryPreview(),
              _ => const _BookPreview(),
            },
          ),
        ),
      ),
    );
  }
}

class _AtlasPreview extends StatefulWidget {
  const _AtlasPreview();
  @override
  State<_AtlasPreview> createState() => _AtlasPreviewState();
}

class _AtlasPreviewState extends State<_AtlasPreview>
    with WidgetsBindingObserver {
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (_foreground != foreground) setState(() => _foreground = foreground);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).brightness == Brightness.dark
        ? 'night'
        : 'day';
    final animate =
        _foreground &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context);
    final variant = animate ? 'rotation' : 'still';
    return Image.asset(
      'assets/onboarding/atlas_${theme}_$variant.webp',
      key: const ValueKey('tour-atlas-preview'),
      fit: BoxFit.cover,
      semanticLabel: context.l10n.tourDiscover,
    );
  }
}

class _MemoryPreview extends StatelessWidget {
  const _MemoryPreview();
  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    // Preview scales as one composition; full accessible copy lives below it.
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (_, constraints) {
          return FittedBox(
            fit: BoxFit.contain,
            child: SizedBox(
              width: 345,
              height: 297,
              child: Stack(
                children: [
                  Positioned(
                    left: 29,
                    right: 29,
                    top: 27,
                    bottom: 26,
                    child: Transform.rotate(
                      angle: -.035,
                      child: Container(
                        decoration: BoxDecoration(
                          color: _paper.withValues(alpha: .5),
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 23,
                    right: 23,
                    top: 19,
                    bottom: 35,
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: _paper,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .17),
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Image.asset(
                            _coast,
                            height: 145,
                            fit: BoxFit.cover,
                            cacheWidth: 900,
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                            child: Text(
                              l.tourSampleTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                color: _ink,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 7, 16, 12),
                            child: Text(
                              l.tourSampleNote,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textScaler: TextScaler.noScaling,
                              style: const TextStyle(
                                color: Color(0xFF647269),
                                fontSize: 11,
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 11,
                    left: 0,
                    right: 0,
                    child: Text(
                      l.tourSample,
                      textAlign: TextAlign.center,
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 10,
                        color: Theme.of(context).brightness == Brightness.dark
                            ? _paper
                            : _ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Real localized book pages presented as a curved open hardcover.
class _BookPreview extends StatelessWidget {
  const _BookPreview();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Stack(
      fit: StackFit.expand,
      children: [
        OnboardingBookSpread(
          locale: Localizations.localeOf(context).languageCode,
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 16,
          child: Text(
            context.l10n.tourSample,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).brightness == Brightness.dark
                  ? _paper
                  : _ink,
            ),
          ),
        ),
      ],
    ),
  );
}

import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_design.dart';
import '../../../app/providers/database_providers.dart';
import '../../../app/providers/settings_providers.dart';
import '../../../core/services/app_settings_service.dart';
import '../../../core/widgets/app_modal_sheet.dart';
import '../../../core/widgets/app_state_widgets.dart';
import '../../../l10n/app_localizations.dart';
import '../../globe/application/atlas_frame_signal.dart';
import 'onboarding_product_scene.dart';

/// An optional, permission-free introduction to the product's three connected
/// capabilities. Demo content is local and never enters the user's archive.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});
  final bool replay;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  late int _step;
  bool _busy = false;
  final _sceneKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _step = widget.replay ? 0 : ref.read(onboardingServiceProvider).introStep;
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        AppFeedback.showStatus(
          context,
          kind: AppFeedbackKind.error,
          title: context.l10n.commonSomethingWentWrong,
          detail: context.l10n.commonTryAgainLater,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _select(int step) => _run(() async {
    await ref.read(onboardingServiceProvider).saveIntroStep(step);
    if (mounted) setState(() => _step = step);
  });

  Future<void> _explore() => _run(() async {
    await ref.read(onboardingServiceProvider).markCompleted();
    if (!mounted) return;
    if (widget.replay && context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  });

  Future<void> _openAtlas() => _run(() async {
    final router = GoRouter.of(context);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final navigator = Navigator.of(context, rootNavigator: true);
    final overlay = navigator.overlay!;
    final sceneBox = _sceneKey.currentContext?.findRenderObject() as RenderBox?;
    final overlayBox = overlay.context.findRenderObject()! as RenderBox;
    final origin = sceneBox == null
        ? Offset.zero & overlayBox.size
        : sceneBox.localToGlobal(Offset.zero, ancestor: overlayBox) &
              sceneBox.size;
    final theme = Theme.of(context).brightness == Brightness.dark
        ? 'night'
        : 'day';
    await ref.read(onboardingServiceProvider).markCompleted();
    if (!mounted) return;
    final signal = ref.read(atlasFrameSignalProvider);
    final ready = Completer<bool>();
    void checkReady() {
      if (signal.value && !ready.isCompleted) ready.complete(true);
    }

    final expansion = AnimationController(
      vsync: navigator,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 480),
    );
    final fade = AnimationController(
      vsync: navigator,
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 220),
    );
    final destination = Offset.zero & overlayBox.size;
    // Freeze both endpoints before the overlay starts changing shape. The
    // original square asset uses cover fit inside the onboarding scene.
    final initialGlobeSide = math.max(origin.width, origin.height);
    final finalGlobeSide = math.max(
      initialGlobeSide,
      math.min(destination.width, destination.height),
    );
    final waiting = ValueNotifier(false);
    final waitTimer = Timer(
      const Duration(seconds: 1),
      () => waiting.value = true,
    );
    final loadingLabel = context.l10n.commonLoading;
    final failureLabel = context.l10n.commonSomethingWentWrong;
    final feedbackOverlay = Overlay.of(context, rootOverlay: true);
    final entry = OverlayEntry(
      builder: (_) => AnimatedBuilder(
        animation: Listenable.merge([expansion, fade, waiting]),
        builder: (overlayContext, _) {
          final progress = Curves.easeInOutCubic.transform(expansion.value);
          final globeSide =
              initialGlobeSide + (finalGlobeSide - initialGlobeSide) * progress;
          return Positioned.fromRect(
            rect: Rect.lerp(origin, destination, progress)!,
            child: Material(
              key: const ValueKey('atlas-handoff'),
              color: Colors.transparent,
              child: Opacity(
                opacity: 1 - fade.value,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(
                    28 * (1 - expansion.value),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(
                        color: theme == 'day'
                            ? const Color(0xFFF4E7D3)
                            : const Color(0xFF05070E),
                        child: OverflowBox(
                          minWidth: globeSide,
                          maxWidth: globeSide,
                          minHeight: globeSide,
                          maxHeight: globeSide,
                          child: Image.asset(
                            'assets/onboarding/atlas_${theme}_still.webp',
                            key: const ValueKey('atlas-handoff-globe'),
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                          ),
                        ),
                      ),
                      if (waiting.value)
                        Positioned(
                          left: 24,
                          right: 24,
                          bottom: 48,
                          child: Center(
                            child: Semantics(
                              liveRegion: true,
                              child: Chip(label: Text(loadingLabel)),
                            ),
                          ),
                        ),
                      if (expansion.isCompleted)
                        Positioned(
                          top: MediaQuery.paddingOf(overlayContext).top + 8,
                          left: 12,
                          child: IconButton.filledTonal(
                            tooltip: MaterialLocalizations.of(
                              overlayContext,
                            ).backButtonTooltip,
                            onPressed: () {
                              if (!ready.isCompleted) ready.complete(false);
                            },
                            icon: const Icon(Icons.arrow_back_rounded),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
    void routeChanged() {
      if (router.routeInformationProvider.value.uri.path != '/globe' &&
          !ready.isCompleted) {
        ready.complete(false);
      }
    }

    signal.addListener(checkReady);
    overlay.insert(entry);
    router.routeInformationProvider.addListener(routeChanged);
    var timedOut = false;
    try {
      router.go('/globe');
      await expansion.forward().orCancel;
      checkReady();
      final success = await ready.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () {
          timedOut = true;
          return false;
        },
      );
      if (success) {
        await fade.forward().orCancel;
      } else if (router.routeInformationProvider.value.uri.path == '/globe') {
        router.go('/onboarding');
        if (timedOut && feedbackOverlay.mounted) {
          AppFeedback.showStatus(
            feedbackOverlay.context,
            kind: AppFeedbackKind.error,
            title: failureLabel,
          );
        }
      }
    } finally {
      waitTimer.cancel();
      waiting.dispose();
      signal.removeListener(checkReady);
      router.routeInformationProvider.removeListener(routeChanged);
      entry.remove();
      entry.dispose();
      expansion.dispose();
      fade.dispose();
    }
  });

  Future<void> _restore() => _run(() async {
    final db = ref.read(databaseProvider);
    final service = ref.read(onboardingServiceProvider);
    await context.push('/backup');
    final content = await db
        .customSelect(
          'SELECT EXISTS(SELECT 1 FROM memory_entries) OR EXISTS(SELECT 1 FROM trips) OR EXISTS(SELECT 1 FROM travel_book_projects) AS present',
        )
        .getSingle();
    if (content.read<int>('present') != 0) {
      await service.markCompleted();
      if (mounted) context.go('/home');
    }
  });

  Future<void> _language() async {
    final selected = await showAppModalBottomSheet<AppLocalePreference>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * .65,
        child: ListView(
          children: [
            for (final language in AppLocalePreference.values.where(
              (l) => l.locale != null,
            ))
              ListTile(
                title: Text(language.autonym),
                selected:
                    Localizations.localeOf(context).languageCode ==
                    language.locale?.languageCode,
                onTap: () => Navigator.of(sheetContext).pop(language),
              ),
          ],
        ),
      ),
    );
    if (!mounted || selected == null) return;
    await _run(
      () => ref.read(appLocalePreferenceProvider.notifier).update(selected),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final l = context.l10n;
    final labels = [l.tourDiscover, l.tourCollect, l.tourRelive];
    final titles = [l.tourDiscoverTitle, l.tourCollectTitle, l.tourReliveTitle];
    final bodies = [l.tourDiscoverBody, l.tourCollectBody, l.tourReliveBody];
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 300);
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _select(_step - 1);
      },
      child: Scaffold(
        backgroundColor: colors.appBackground,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: 520,
                      minHeight: constraints.maxHeight,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Image.asset(
                                'assets/brand/memory_map_final_logo.png',
                                width: 32,
                                height: 32,
                                excludeFromSemantics: true,
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  'Travel Archive',
                                  style: AppTypography.cardTitle(
                                    colors.textPrimary,
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: l.settingsLanguageTitle,
                                onPressed: _busy ? null : _language,
                                icon: const Icon(
                                  Icons.language_rounded,
                                  size: 22,
                                ),
                              ),
                              PopupMenuButton<String>(
                                tooltip: l.welcomeRestore,
                                onSelected: (_) => _restore(),
                                enabled: !_busy,
                                itemBuilder: (_) => [
                                  PopupMenuItem(
                                    value: 'restore',
                                    child: Text(l.welcomeRestore),
                                  ),
                                ],
                                icon: const Icon(Icons.more_horiz_rounded),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              for (var i = 0; i < 3; i++) ...[
                                if (i > 0) const SizedBox(width: 8),
                                Expanded(
                                  child: Semantics(
                                    selected: _step == i,
                                    child: InkWell(
                                      key: ValueKey('tour-step-$i'),
                                      borderRadius: BorderRadius.circular(12),
                                      onTap: _busy ? null : () => _select(i),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        child: Column(
                                          children: [
                                            AnimatedContainer(
                                              duration: motion,
                                              height: 3,
                                              decoration: BoxDecoration(
                                                color: _step == i
                                                    ? colors.accentWarm
                                                    : colors.textSecondary
                                                          .withValues(
                                                            alpha: .18,
                                                          ),
                                                borderRadius:
                                                    BorderRadius.circular(2),
                                              ),
                                            ),
                                            const SizedBox(height: 9),
                                            Text(
                                              labels[i],
                                              textAlign: TextAlign.center,
                                              style: TextStyle(
                                                fontSize: 12,
                                                height: 1.25,
                                                fontWeight: _step == i
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: _step == i
                                                    ? colors.textPrimary
                                                    : colors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 8),
                          KeyedSubtree(
                            key: _sceneKey,
                            child: AnimatedSwitcher(
                              duration: motion,
                              child: OnboardingProductScene(
                                key: ValueKey('tour-scene-$_step'),
                                step: _step,
                                onOpenAtlas: _busy ? null : _openAtlas,
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          Semantics(
                            header: true,
                            liveRegion: true,
                            child: Text(
                              titles[_step],
                              key: ValueKey('tour-title-$_step'),
                              style: TextStyle(
                                fontSize: 32,
                                height: 1.12,
                                letterSpacing: -.8,
                                fontWeight: FontWeight.w700,
                                color: colors.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            bodies[_step],
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.5,
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 24),
                          if (_step < 2) ...[
                            _TourAction(
                              key: const ValueKey('tour-next'),
                              label: l.tourNext,
                              filled: true,
                              onPressed: _busy
                                  ? null
                                  : () => _select(_step + 1),
                            ),
                            const SizedBox(height: 10),
                          ],
                          _TourAction(
                            key: const ValueKey('welcome-explore'),
                            label: _step == 2 ? l.tourStart : l.welcomeExplore,
                            filled: _step == 2,
                            onPressed: _busy ? null : _explore,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _TourAction extends StatelessWidget {
  const _TourAction({
    super.key,
    required this.label,
    required this.filled,
    required this.onPressed,
  });
  final String label;
  final bool filled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final style = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size.fromHeight(52)),
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(
          fontFamily: AppTypography.fontFamily,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    if (filled) {
      return FilledButton(
        onPressed: onPressed,
        style: style.copyWith(
          backgroundColor: WidgetStatePropertyAll(colors.textPrimary),
          foregroundColor: WidgetStatePropertyAll(colors.appBackground),
        ),
        child: Text(label, textAlign: TextAlign.center),
      );
    }
    return OutlinedButton(
      onPressed: onPressed,
      style: style.copyWith(
        foregroundColor: WidgetStatePropertyAll(colors.textPrimary),
        side: WidgetStatePropertyAll(
          BorderSide(color: colors.textSecondary.withValues(alpha: .5)),
        ),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
  }
}

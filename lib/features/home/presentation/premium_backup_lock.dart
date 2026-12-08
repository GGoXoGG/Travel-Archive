import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/design/app_design.dart';
import '../../../core/services/app_haptics.dart';
import '../../../l10n/app_localizations.dart';

enum BackupLockVisualState { openIdle, ready, closing, locked, opening, error }

@immutable
class PremiumLockPalette {
  const PremiumLockPalette({
    required this.metalDark,
    required this.metalMid,
    required this.metalLight,
    required this.socket,
    required this.error,
  });

  factory PremiumLockPalette.fromContext(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return PremiumLockPalette(
      metalDark: colors.primaryActionDark.withValues(alpha: .86),
      metalMid: colors.accentWarm.withValues(alpha: .82),
      metalLight: colors.surface,
      socket: colors.primaryActionDark,
      error: colors.error,
    );
  }

  final Color metalDark;
  final Color metalMid;
  final Color metalLight;
  final Color socket;
  final Color error;
}

@immutable
class LockMotionFrame {
  const LockMotionFrame({
    required this.rotationRadians,
    required this.verticalLift,
    required this.compression,
    required this.contactOpacity,
    required this.socketDepthOpacity,
    required this.gleamProgress,
    required this.emblemProgress,
    this.vibrationX = 0,
    this.vibrationAngle = 0,
  });

  final double rotationRadians;
  final double verticalLift;
  final double compression;
  final double contactOpacity;
  final double socketDepthOpacity;
  final double gleamProgress;
  final double emblemProgress;
  final double vibrationX;
  final double vibrationAngle;
}

double _unit(double value) => value.clamp(0.0, 1.0).toDouble();
double _interval(double value, double begin, double end, Curve curve) {
  return curve.transform(_unit((value - begin) / (end - begin)));
}

/// Pure mappings deliberately keep mechanical values out of the painters.
LockMotionFrame evaluateClosingFrame(double progress) {
  final p = _unit(progress);
  final alignment = _interval(p, 0, .42, Curves.easeInOutCubic);
  final insertion = _interval(p, .30, .80, const Cubic(.25, .0, .05, 1));
  final contact = _interval(p, .80, .88, Curves.easeOut);
  final settle = _interval(p, .88, 1, Curves.easeOutCubic);
  final lift = 21 * (1 - insertion) + math.sin(settle * math.pi) * .8;
  return LockMotionFrame(
    rotationRadians: (-11 * math.pi / 180) * (1 - alignment),
    verticalLift: lift,
    compression: contact * 1.5 - math.sin(settle * math.pi) * .7,
    contactOpacity: contact,
    socketDepthOpacity: 1 - insertion,
    gleamProgress: settle,
    emblemProgress: _interval(p, .80, 1, Curves.easeOutCubic),
  );
}

LockMotionFrame evaluateOpeningFrame(double progress) {
  final p = _unit(progress);
  final release = _interval(p, 0, .18, Curves.easeOut);
  final lift = _interval(p, .10, .72, Curves.easeInOutCubic);
  final turn = _interval(p, .48, 1, Curves.easeOutCubic);
  return LockMotionFrame(
    rotationRadians: -11 * math.pi / 180 * turn,
    verticalLift: 21 * lift,
    compression: (1 - release) * 1.2,
    contactOpacity: 1 - lift,
    socketDepthOpacity: lift,
    gleamProgress: 0,
    emblemProgress: 1 - lift,
  );
}

LockMotionFrame evaluateErrorFrame(double progress) {
  final p = _unit(progress);
  const positions = <double>[0, -5, 5, -3, 2, 0];
  final scaled = p * (positions.length - 1);
  final index = scaled.floor().clamp(0, positions.length - 2);
  final local = scaled - index;
  final x =
      positions[index] + (positions[index + 1] - positions[index]) * local;
  return LockMotionFrame(
    rotationRadians: math.sin(p * math.pi * 4) * math.pi / 180 * .75,
    verticalLift: 0,
    compression: 0,
    contactOpacity: 1,
    socketDepthOpacity: 0,
    gleamProgress: 0,
    emblemProgress: 1,
    vibrationX: x,
    vibrationAngle: math.sin(p * math.pi * 4) * math.pi / 180 * .75,
  );
}

@immutable
class PremiumLockGeometry {
  const PremiumLockGeometry({
    required this.bodyTopY,
    required this.leftSocketCenter,
    required this.rightSocketCenter,
    required this.leftPivot,
    required this.shacklePath,
    required this.shackleBounds,
    required this.socketRects,
    required this.emblemBounds,
  });

  final double bodyTopY;
  final Offset leftSocketCenter;
  final Offset rightSocketCenter;
  final Offset leftPivot;
  final Path shacklePath;
  final Rect shackleBounds;
  final List<RRect> socketRects;
  final Rect emblemBounds;

  factory PremiumLockGeometry.forSize(Size size, {required bool compact}) {
    final width = size.width;
    final bodyTop = compact ? 92.0 : 108.0;
    final shackleWidth = (width * .46).clamp(142.0, 216.0);
    final left = (width - shackleWidth) / 2;
    final right = left + shackleWidth;
    final top = compact ? 13.0 : 10.0;
    final shoulder = compact ? 44.0 : 50.0;
    final base = bodyTop + 5;
    final path = Path()
      ..moveTo(left, base)
      ..lineTo(left, shoulder)
      ..cubicTo(left, top, right, top - 2, right, shoulder)
      ..lineTo(right, base);
    return PremiumLockGeometry(
      bodyTopY: bodyTop,
      leftSocketCenter: Offset(left, base),
      rightSocketCenter: Offset(right, base),
      leftPivot: Offset(left, base),
      shacklePath: path,
      shackleBounds: path.getBounds(),
      socketRects: <RRect>[
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(left, base + 3),
            width: 30,
            height: 15,
          ),
          const Radius.circular(6),
        ),
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(right, base + 3),
            width: 30,
            height: 15,
          ),
          const Radius.circular(6),
        ),
      ],
      emblemBounds: Rect.fromCenter(
        center: Offset(width / 2, bodyTop + 34),
        width: 29,
        height: 31,
      ),
    );
  }
}

class PremiumBackupLockVisual extends StatefulWidget {
  const PremiumBackupLockVisual({
    super.key,
    required this.state,
    required this.semanticLabel,
    this.onShackleContact,
    this.onLockAnimationCompleted,
    this.onUnlockAnimationCompleted,
  });

  final BackupLockVisualState state;
  final String semanticLabel;
  final VoidCallback? onShackleContact;
  final VoidCallback? onLockAnimationCompleted;
  final VoidCallback? onUnlockAnimationCompleted;

  @override
  State<PremiumBackupLockVisual> createState() =>
      _PremiumBackupLockVisualState();
}

class _PremiumBackupLockVisualState extends State<PremiumBackupLockVisual>
    with TickerProviderStateMixin {
  late final AnimationController _motion;
  late final AnimationController _error;
  bool _contactSent = false;

  @override
  void initState() {
    super.initState();
    _motion = AnimationController(vsync: this, value: _initialValue());
    _error = AnimationController(
      vsync: this,
      duration: AppComponentMotionSpecs.premiumLockError,
    );
    _motion.addListener(_observeMilestones);
    _motion.addStatusListener((status) {
      if (status != AnimationStatus.completed || !mounted) return;
      if (widget.state == BackupLockVisualState.closing) {
        widget.onLockAnimationCompleted?.call();
      }
      if (widget.state == BackupLockVisualState.opening) {
        widget.onUnlockAnimationCompleted?.call();
      }
    });
  }

  double _initialValue() => switch (widget.state) {
    BackupLockVisualState.openIdle || BackupLockVisualState.ready => 0,
    _ => 1,
  };

  @override
  void didUpdateWidget(covariant PremiumBackupLockVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state == widget.state) return;
    final reduced = AppMotion.reduceMotionOf(context);
    if (widget.state == BackupLockVisualState.error) {
      if (!reduced) _error.forward(from: 0);
      return;
    }
    _contactSent = false;
    final closing = widget.state == BackupLockVisualState.closing;
    final opening = widget.state == BackupLockVisualState.opening;
    if (reduced) {
      _motion.value = closing || widget.state == BackupLockVisualState.locked
          ? 1
          : 0;
      if (closing) widget.onLockAnimationCompleted?.call();
      if (opening) widget.onUnlockAnimationCompleted?.call();
    } else if (closing) {
      _motion.animateTo(
        1,
        duration: AppComponentMotionSpecs.premiumLockClose,
        curve: Curves.easeInOutCubic,
      );
    } else if (opening) {
      _motion.animateTo(
        0,
        duration: AppComponentMotionSpecs.premiumLockOpen,
        curve: Curves.easeInOutCubic,
      );
    } else {
      _motion.value = widget.state == BackupLockVisualState.locked ? 1 : 0;
    }
  }

  void _observeMilestones() {
    if (!_contactSent &&
        widget.state == BackupLockVisualState.closing &&
        _motion.value >= .84) {
      _contactSent = true;
      AppHaptics.confirm();
      widget.onShackleContact?.call();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    _error.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).height < 650;
    final palette = PremiumLockPalette.fromContext(context);
    return RepaintBoundary(
      child: Semantics(
        container: true,
        label: widget.semanticLabel,
        child: ExcludeSemantics(
          child: SizedBox(
            height: compact ? 144 : 162,
            child: CustomPaint(
              painter: PremiumLockBackPainter(
                motion: _motion,
                error: _error,
                palette: palette,
                compact: compact,
                mode: widget.state,
              ),
              foregroundPainter: PremiumLockFrontPainter(
                motion: _motion,
                error: _error,
                palette: palette,
                compact: compact,
                mode: widget.state,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

abstract class _PremiumPainterBase extends CustomPainter {
  _PremiumPainterBase({
    required this.motion,
    required this.error,
    required this.palette,
    required this.compact,
    required this.mode,
  }) : super(repaint: Listenable.merge(<Listenable>[motion, error]));
  final Animation<double> motion;
  final Animation<double> error;
  final PremiumLockPalette palette;
  final bool compact;
  final BackupLockVisualState mode;
  Size? _cachedSize;
  PremiumLockGeometry? _cachedGeometry;
  PremiumLockGeometry geometryFor(Size size) {
    if (_cachedSize != size) {
      _cachedSize = size;
      _cachedGeometry = PremiumLockGeometry.forSize(size, compact: compact);
    }
    return _cachedGeometry!;
  }

  LockMotionFrame frame() {
    final base = switch (mode) {
      BackupLockVisualState.opening => evaluateOpeningFrame(1 - motion.value),
      BackupLockVisualState.openIdle ||
      BackupLockVisualState.ready => evaluateClosingFrame(0),
      BackupLockVisualState.locked ||
      BackupLockVisualState.error => evaluateClosingFrame(1),
      BackupLockVisualState.closing => evaluateClosingFrame(motion.value),
    };
    final shake = evaluateErrorFrame(error.value);
    return LockMotionFrame(
      rotationRadians: base.rotationRadians + shake.vibrationAngle,
      verticalLift: base.verticalLift,
      compression: base.compression,
      contactOpacity: base.contactOpacity,
      socketDepthOpacity: base.socketDepthOpacity,
      gleamProgress: base.gleamProgress,
      emblemProgress: base.emblemProgress,
      vibrationX: shake.vibrationX,
      vibrationAngle: shake.vibrationAngle,
    );
  }

  @override
  bool shouldRepaint(covariant _PremiumPainterBase old) =>
      old.palette != palette ||
      old.compact != compact ||
      old.motion != motion ||
      old.error != error ||
      old.mode != mode;
}

class PremiumLockBackPainter extends _PremiumPainterBase {
  PremiumLockBackPainter({
    required super.motion,
    required super.error,
    required super.palette,
    required super.compact,
    required super.mode,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final g = geometryFor(size);
    final f = frame();
    final stroke = compact ? 16.0 : 18.0;
    canvas.save();
    canvas.translate(f.vibrationX, -f.verticalLift + f.compression);
    canvas.translate(g.leftPivot.dx, g.leftPivot.dy);
    canvas.rotate(f.rotationRadians);
    canvas.translate(-g.leftPivot.dx, -g.leftPivot.dy);
    final shadow = Paint()
      ..color = Colors.black.withValues(alpha: .13)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawPath(g.shacklePath.shift(const Offset(0, 3)), shadow);
    final contour = Paint()
      ..color = palette.metalDark.withValues(alpha: .72)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(g.shacklePath, contour);
    final body = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: <Color>[
          palette.metalDark,
          palette.metalMid,
          palette.metalLight.withValues(alpha: .86),
          palette.metalMid,
          palette.metalDark,
        ],
      ).createShader(g.shackleBounds.inflate(stroke))
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(g.shacklePath, body);
    final metric = g.shacklePath.computeMetrics().first;
    final highlight = metric.extractPath(
      metric.length * .10,
      metric.length * .58,
    );
    final highlightPaint = Paint()
      ..color = palette.metalLight.withValues(alpha: .46)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(highlight, highlightPaint);
    final lowlight = metric.extractPath(
      metric.length * .58,
      metric.length * .94,
    );
    canvas.drawPath(
      lowlight,
      Paint()
        ..color = palette.metalDark.withValues(alpha: .28)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    if (f.gleamProgress > 0 && f.gleamProgress < 1) {
      final gleam = metric.extractPath(
        metric.length * (.28 + f.gleamProgress * .35),
        metric.length * (.36 + f.gleamProgress * .35),
      );
      canvas.drawPath(
        gleam,
        Paint()
          ..color = palette.metalLight.withValues(
            alpha: math.sin(f.gleamProgress * math.pi) * .72,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
    }
    canvas.restore();
  }
}

class PremiumLockFrontPainter extends _PremiumPainterBase {
  PremiumLockFrontPainter({
    required super.motion,
    required super.error,
    required super.palette,
    required super.compact,
    required super.mode,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final g = geometryFor(size);
    final f = frame();
    final errorTone = error.value > 0 ? palette.error : palette.socket;
    for (final socket in g.socketRects) {
      canvas.drawRRect(
        socket.shift(const Offset(0, 2)),
        Paint()
          ..color = Colors.black.withValues(alpha: .12)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
      );
      canvas.drawRRect(
        socket,
        Paint()
          ..shader = LinearGradient(
            colors: <Color>[
              palette.metalDark,
              palette.metalLight.withValues(alpha: .78),
              palette.metalDark,
            ],
          ).createShader(socket.outerRect),
      );
      final recess = socket.inflate(-5);
      canvas.drawRRect(
        recess,
        Paint()
          ..color = palette.socket.withValues(
            alpha: .22 + f.socketDepthOpacity * .42,
          ),
      );
      canvas.drawRRect(
        recess,
        Paint()
          ..color = palette.metalLight.withValues(alpha: .36)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      if (f.contactOpacity > 0) {
        canvas.drawRRect(
          socket.inflate(-2),
          Paint()
            ..color = Colors.black.withValues(alpha: f.contactOpacity * .16),
        );
      }
    }
    final e = g.emblemBounds;
    final body = RRect.fromRectAndRadius(
      Rect.fromLTWH(e.left + 4, e.top + 12, e.width - 8, e.height - 12),
      const Radius.circular(6),
    );
    final p = Paint()..color = errorTone.withValues(alpha: .82);
    canvas.drawRRect(body, p);
    final shackle = Path()
      ..moveTo(e.left + 9, e.top + 13)
      ..lineTo(e.left + 9, e.top + 8)
      ..cubicTo(
        e.left + 9,
        e.top + 1,
        e.right - 9,
        e.top + 1,
        e.right - 9,
        e.top + 8,
      )
      ..lineTo(e.right - 9, e.top + 13);
    canvas.drawPath(
      shackle,
      Paint()
        ..color = errorTone.withValues(alpha: .82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(
      Offset(e.center.dx, e.top + 21),
      2.1,
      Paint()..color = Colors.white.withValues(alpha: .72),
    );
  }
}

/// Real Flutter form controls deliberately remain outside the painters.
class PremiumBackupLockDialog extends StatefulWidget {
  const PremiumBackupLockDialog({
    super.key,
    required this.confirm,
    this.verifyRestorePassword,
  });
  final bool confirm;
  final Future<bool> Function(String password)? verifyRestorePassword;
  @override
  State<PremiumBackupLockDialog> createState() =>
      _PremiumBackupLockDialogState();
}

class _PremiumBackupLockDialogState extends State<PremiumBackupLockDialog> {
  final _first = TextEditingController();
  final _second = TextEditingController();
  final _firstFocus = FocusNode(debugLabel: 'backup-password');
  final _secondFocus = FocusNode(debugLabel: 'backup-password-confirmation');
  late BackupLockVisualState _state;
  String? _error;
  bool _showFirst = false;
  bool _showSecond = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _state = widget.confirm
        ? BackupLockVisualState.openIdle
        : BackupLockVisualState.locked;
  }

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    _firstFocus.dispose();
    _secondFocus.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_submitting) return;
    final value = _first.text;
    if (value.isEmpty || (widget.confirm && value != _second.text)) {
      setState(() {
        _error = context.l10n.backupPasswordMismatch;
        _state = BackupLockVisualState.error;
      });
      _firstFocus.requestFocus();
      return;
    }
    if (!widget.confirm) {
      setState(() => _submitting = true);
      try {
        final verified =
            await widget.verifyRestorePassword?.call(value) ?? true;
        if (!mounted) return;
        if (!verified) {
          setState(() {
            _submitting = false;
            _error = context.l10n.backupErrorPassword;
            _state = BackupLockVisualState.error;
          });
          _firstFocus.requestFocus();
          return;
        }
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _state = BackupLockVisualState.opening);
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _submitting = false;
          _state = BackupLockVisualState.error;
        });
        rethrow;
      }
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _submitting = true;
      _state = BackupLockVisualState.closing;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final compact = MediaQuery.sizeOf(context).height < 650;
    final label = _state == BackupLockVisualState.error
        ? context.l10n.backupErrorPassword
        : context.l10n.backupPasswordTitle;
    return Dialog(
      backgroundColor: Colors.transparent,
      clipBehavior: Clip.none,
      insetPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: AnimatedPadding(
        duration: AppMotion.durationOf(context, AppMotion.contentSwap),
        curve: AppMotion.standardEnterCurve,
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom > 0
              ? AppSpacing.sm
              : 0,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 520,
            maxHeight:
                MediaQuery.sizeOf(context).height -
                MediaQuery.viewInsetsOf(context).bottom -
                AppSpacing.lg,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Padding(
                padding: EdgeInsets.only(top: compact ? 92 : 108),
                child: Material(
                  color: colors.surface,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(38),
                    side: BorderSide(
                      color: colors.primaryActionDark.withValues(alpha: .18),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.xl,
                      58,
                      AppSpacing.xl,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          context.l10n.backupPasswordTitle,
                          textAlign: TextAlign.center,
                          style: AppTypography.sectionTitle(
                            colors.textPrimary,
                          ).copyWith(fontSize: 30),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          widget.confirm
                              ? context.l10n.backupPasswordWarning
                              : context.l10n.backupPasswordRestoreInstruction,
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall(colors.textSecondary),
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        _field(
                          _first,
                          _firstFocus,
                          context.l10n.backupPasswordLabel,
                          _showFirst,
                          () => setState(() => _showFirst = !_showFirst),
                          widget.confirm
                              ? TextInputAction.next
                              : TextInputAction.done,
                        ),
                        if (widget.confirm) ...[
                          const SizedBox(height: AppSpacing.sm),
                          _field(
                            _second,
                            _secondFocus,
                            context.l10n.backupConfirmPasswordLabel,
                            _showSecond,
                            () => setState(() => _showSecond = !_showSecond),
                            TextInputAction.done,
                          ),
                        ],
                        const SizedBox(height: AppSpacing.md),
                        Row(
                          children: [
                            Expanded(
                              child: TextButton(
                                onPressed: _submitting
                                    ? null
                                    : () => Navigator.pop(context),
                                child: Text(context.l10n.commonCancel),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              flex: 2,
                              child: FilledButton(
                                onPressed: _submitting ? null : _continue,
                                style: FilledButton.styleFrom(
                                  backgroundColor: colors.primaryActionDark,
                                  foregroundColor:
                                      colors.primaryActionForeground,
                                  minimumSize: const Size.fromHeight(56),
                                ),
                                child: _submitting
                                    ? SizedBox.square(
                                        dimension: 22,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2.4,
                                          color: colors.primaryActionForeground,
                                        ),
                                      )
                                    : Text(context.l10n.backupContinue),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: PremiumBackupLockVisual(
                  state: _state,
                  semanticLabel: label,
                  onLockAnimationCompleted: () {
                    if (mounted) Navigator.pop(context, _first.text);
                  },
                  onUnlockAnimationCompleted: () {
                    if (mounted) Navigator.pop(context, _first.text);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    FocusNode focus,
    String label,
    bool visible,
    VoidCallback toggle,
    TextInputAction action,
  ) => TextField(
    controller: controller,
    focusNode: focus,
    enabled: !_submitting,
    obscureText: !visible,
    enableSuggestions: false,
    autocorrect: false,
    maxLength: 1024,
    buildCounter:
        (_, {required currentLength, maxLength, required isFocused}) =>
            const SizedBox.shrink(),
    textInputAction: action,
    onSubmitted: (_) {
      if (action == TextInputAction.next) _secondFocus.requestFocus();
    },
    decoration: InputDecoration(
      labelText: label,
      errorText: _error,
      suffixIcon: IconButton(
        tooltip: visible
            ? context.l10n.a11yConcealEntry
            : context.l10n.a11yRevealEntry,
        onPressed: _submitting ? null : toggle,
        icon: Icon(
          visible ? Icons.visibility_off_rounded : Icons.visibility_rounded,
        ),
      ),
    ),
  );
}

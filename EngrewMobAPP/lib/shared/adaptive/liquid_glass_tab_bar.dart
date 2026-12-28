import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

import '../../core/theme/engrew_colors.dart';
import '../../core/theme/liquid_glass.dart';
import 'adaptive_shell_scaffold.dart';

/// iOS 26 / WhatsApp-style **Liquid Glass Capsule Tab Bar** with an interactive,
/// draggable magnifying glass droplet lens that expands past the bar edges,
/// refracts subtle chromatic prism highlights, stretches with drag velocity,
/// and fires tactile haptics when crossing tab boundaries.
class LiquidGlassTabBar extends StatefulWidget {
  const LiquidGlassTabBar({
    super.key,
    required this.currentIndex,
    required this.destinations,
    required this.onSelected,
  });

  final int currentIndex;
  final List<ShellDestination> destinations;
  final ValueChanged<int> onSelected;

  @override
  State<LiquidGlassTabBar> createState() => _LiquidGlassTabBarState();
}

class _LiquidGlassTabBarState extends State<LiquidGlassTabBar>
    with TickerProviderStateMixin {
  static const double _capsuleHeight = 64;
  static const double _innerPadX = 6;
  static const double _restInsetY = 5;
  static const double _lensOverflowY = 10;
  static const double _lensOverflowX = 10;

  late final AnimationController _posController;
  late final AnimationController _liftController;
  late final AnimationController _stretchController;

  bool _isDragging = false;
  int _lastHapticIndex = 0;
  double _dragVelocityStretch = 0;
  double _itemWidth = 64;
  double _trackWidth = 320;

  double get _maxIndex =>
      math.max(0, widget.destinations.length - 1).toDouble();

  @override
  void initState() {
    super.initState();
    _lastHapticIndex = widget.currentIndex;
    _posController = AnimationController.unbounded(
      vsync: this,
      value: widget.currentIndex.toDouble(),
    );
    _liftController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
      reverseDuration: const Duration(milliseconds: 300),
    );
    _stretchController = AnimationController.unbounded(vsync: this, value: 0);
  }

  @override
  void didUpdateWidget(covariant LiquidGlassTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging &&
        widget.currentIndex != oldWidget.currentIndex &&
        widget.currentIndex != _posController.value.round()) {
      _animateToTab(widget.currentIndex, pulseLift: true);
    }
    _lastHapticIndex = widget.currentIndex;
  }

  @override
  void dispose() {
    _posController.dispose();
    _liftController.dispose();
    _stretchController.dispose();
    super.dispose();
  }

  void _animateToTab(int index, {bool pulseLift = false}) {
    final target = index.clamp(0, widget.destinations.length - 1).toDouble();
    final distance = (target - _posController.value).abs();

    const spring = SpringDescription(mass: 0.9, stiffness: 320, damping: 26);
    _posController.animateWith(
      SpringSimulation(spring, _posController.value, target, 0),
    );

    if (pulseLift && distance > 0.05) {
      _liftController.forward().then((_) {
        if (mounted && !_isDragging) {
          _liftController.reverse();
        }
      });
    } else if (!_isDragging) {
      _liftController.reverse();
    }

    _stretchController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
    _dragVelocityStretch = 0;
  }

  int _visualIndexFromLocalX(double localX, bool isRtl) {
    final trackX = (localX - _innerPadX).clamp(0.0, _trackWidth);
    final raw = (trackX / _itemWidth).floor().clamp(
      0,
      widget.destinations.length - 1,
    );
    return isRtl ? (widget.destinations.length - 1 - raw) : raw;
  }

  double _visualFracFromLocalX(double localX, bool isRtl) {
    final centerRelative = (localX - _innerPadX - _itemWidth / 2) / _itemWidth;
    final mapped = isRtl ? (_maxIndex - centerRelative) : centerRelative;
    // Slight rubber-band overscroll past the capsule ends like WhatsApp/iOS 26.
    if (mapped < 0) {
      return -0.16 * (1 - math.exp(mapped * 2.4));
    }
    if (mapped > _maxIndex) {
      final over = mapped - _maxIndex;
      return _maxIndex + 0.16 * (1 - math.exp(-over * 2.4));
    }
    return mapped;
  }

  void _handlePointerDown() {
    _liftController.forward();
  }

  void _handleTapUp(TapUpDetails details, bool isRtl) {
    final idx = _visualIndexFromLocalX(details.localPosition.dx, isRtl);
    if (idx != widget.currentIndex) {
      HapticFeedback.selectionClick();
      widget.onSelected(idx);
    }
    _animateToTab(idx, pulseLift: idx != _posController.value.round());
    if (!_isDragging && idx == _posController.value.round()) {
      _liftController.reverse();
    }
  }

  void _handleDragStart(DragStartDetails details, bool isRtl) {
    _isDragging = true;
    _posController.stop();
    _liftController.forward();
    final frac = _visualFracFromLocalX(details.localPosition.dx, isRtl);
    _posController.value = frac;
    final rounded = frac.round().clamp(0, widget.destinations.length - 1);
    if (rounded != _lastHapticIndex) {
      _lastHapticIndex = rounded;
      HapticFeedback.selectionClick();
    }
  }

  void _handleDragUpdate(DragUpdateDetails details, bool isRtl) {
    if (!_isDragging) return;
    final frac = _visualFracFromLocalX(details.localPosition.dx, isRtl);
    _posController.value = frac;

    final speed = details.primaryDelta?.abs() ?? 0;
    final targetStretch = (speed / 28).clamp(0.0, 0.24);
    _dragVelocityStretch = _dragVelocityStretch * 0.6 + targetStretch * 0.4;
    _stretchController.value = _dragVelocityStretch;

    final rounded = frac.round().clamp(0, widget.destinations.length - 1);
    if (rounded != _lastHapticIndex) {
      _lastHapticIndex = rounded;
      HapticFeedback.selectionClick();
    }
  }

  void _handleDragEnd(DragEndDetails details, bool isRtl) {
    if (!_isDragging) return;
    _isDragging = false;

    final vx = details.primaryVelocity ?? 0;
    final logicalVx = isRtl ? -vx : vx;
    double projected = _posController.value;
    // Allow a snappy short flick to advance/retreat by one tab.
    if (logicalVx.abs() > 260) {
      projected += logicalVx.sign * 0.35;
    }

    final targetIndex = projected.round().clamp(
      0,
      widget.destinations.length - 1,
    );
    if (targetIndex != widget.currentIndex) {
      HapticFeedback.selectionClick();
      widget.onSelected(targetIndex);
    }
    _animateToTab(targetIndex);
  }

  void _handleDragCancel() {
    if (!_isDragging) return;
    _isDragging = false;
    _animateToTab(widget.currentIndex);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final highContrast = MediaQuery.highContrastOf(context);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final count = widget.destinations.length;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: EngrewSpacing.md),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalWidth = constraints.maxWidth;
          _trackWidth = math.max(1, totalWidth - _innerPadX * 2);
          _itemWidth = _trackWidth / math.max(1, count);

          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (_) => _handlePointerDown(),
            onTapCancel: () {
              if (!_isDragging) _liftController.reverse();
            },
            onTapUp: (d) => _handleTapUp(d, isRtl),
            onHorizontalDragStart: (d) => _handleDragStart(d, isRtl),
            onHorizontalDragUpdate: (d) => _handleDragUpdate(d, isRtl),
            onHorizontalDragEnd: (d) => _handleDragEnd(d, isRtl),
            onHorizontalDragCancel: _handleDragCancel,
            child: SizedBox(
              height: _capsuleHeight,
              width: totalWidth,
              child: AnimatedBuilder(
                animation: Listenable.merge([
                  _posController,
                  _liftController,
                  _stretchController,
                ]),
                builder: (context, _) {
                  final pos = _posController.value;
                  final lift = Curves.easeOutCubic.transform(
                    _liftController.value.clamp(0.0, 1.0),
                  );
                  final stretch = _stretchController.value.clamp(0.0, 0.25);

                  final visualPos = isRtl ? (_maxIndex - pos) : pos;
                  final lensBaseWidth = _itemWidth + 4;
                  final lensWidth =
                      lensBaseWidth +
                      (_lensOverflowX * 2 * lift) +
                      (lensBaseWidth * stretch * 0.65);
                  final lensHeight =
                      (_capsuleHeight - _restInsetY * 2) +
                      (_lensOverflowY * 2 * lift) -
                      (stretch * 10);

                  final itemCenterX =
                      _innerPadX + (visualPos * _itemWidth) + (_itemWidth / 2);
                  final lensLeft = itemCenterX - (lensWidth / 2);
                  final lensTop = (_capsuleHeight - lensHeight) / 2;

                  return Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      // 1. Floating frosted glass base capsule
                      Positioned.fill(
                        child: _GlassCapsuleBase(
                          isDark: isDark,
                          highContrast: highContrast,
                        ),
                      ),

                      // 2. Resting translucent crystal droplet inside the bar
                      if (lift < 0.98)
                        Positioned(
                          left: lensLeft,
                          top: _restInsetY,
                          width: lensWidth,
                          height: _capsuleHeight - _restInsetY * 2,
                          child: Opacity(
                            opacity: (1.0 - lift).clamp(0.0, 1.0),
                            child: _RestingGlassPill(
                              isDark: isDark,
                              highContrast: highContrast,
                            ),
                          ),
                        ),

                      // 3. Tab icons + labels (react smoothly as lens glides over them)
                      Positioned.fill(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: _innerPadX,
                          ),
                          child: Row(
                            children: [
                              for (var i = 0; i < count; i++)
                                _LiquidNavTabItem(
                                  destination: widget.destinations[i],
                                  proximity: (1.0 - (pos - i).abs()).clamp(
                                    0.0,
                                    1.0,
                                  ),
                                  lift: lift,
                                  isDark: isDark,
                                  isSelected: i == widget.currentIndex,
                                ),
                            ],
                          ),
                        ),
                      ),

                      // 4. WhatsApp / iOS 26 Liquid Glass floating magnifying lens droplet
                      //    (overflows capsule edges with chromatic prism rim refraction!)
                      if (lift > 0.01)
                        Positioned(
                          left: lensLeft,
                          top: lensTop,
                          width: lensWidth,
                          height: lensHeight,
                          child: IgnorePointer(
                            child: _LiquidGlassLensDroplet(
                              lift: lift,
                              isDark: isDark,
                              highContrast: highContrast,
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GlassCapsuleBase extends StatelessWidget {
  const _GlassCapsuleBase({required this.isDark, required this.highContrast});

  final bool isDark;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(EngrewRadii.pill);

    if (highContrast) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: isDark ? const Color(0xF011161A) : const Color(0xF5FFFFFF),
          border: Border.all(
            color: isDark ? Colors.white38 : Colors.black26,
            width: 1.2,
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x66000000) : const Color(0x1F04222D),
            blurRadius: 28,
            offset: const Offset(0, 11),
          ),
          BoxShadow(
            color: isDark ? const Color(0x28000000) : const Color(0x120C4A60),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: LiquidGlassTokens.sheetBlurSigma,
            sigmaY: LiquidGlassTokens.sheetBlurSigma,
          ),
          child: CustomPaint(
            foregroundPainter: _CapsuleRimPainter(isDark: isDark),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: radius,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: isDark
                      ? const [
                          Color(0x4D3A464E), // ~30% cool specular top
                          Color(0x30162026), // ~19% translucent refractive core
                          Color(0x470E161C), // ~28% grounded dark glass base
                        ]
                      : const [
                          Color(0x6BFFFFFF), // ~42% luminous crystal top
                          Color(0x47F4FAFC), // ~28% airy refractive clear core
                          Color(0x5CEAF3F7), // ~36% cool frosted glass base
                        ],
                  stops: const [0.0, 0.46, 1.0],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CapsuleRimPainter extends CustomPainter {
  const _CapsuleRimPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final capsuleRadius = Radius.circular(size.height / 2);
    final rrect = RRect.fromRectAndRadius(rect.deflate(0.6), capsuleRadius);

    // 1. Subtle curved-glass inner top sheen (luminous overhead refraction)
    final innerSheenRect = Rect.fromLTWH(0, 0, size.width, size.height * 0.48);
    final innerSheenPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0x28FFFFFF), Color(0x00FFFFFF)]
            : const [Color(0x66FFFFFF), Color(0x00FFFFFF)],
      ).createShader(innerSheenRect);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(rect, capsuleRadius));
    canvas.drawRect(innerSheenRect, innerSheenPaint);
    canvas.restore();

    // 2. Refined pearlescent / chromatic inner rim shimmer
    final prismRimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
      ..shader = SweepGradient(
        colors: isDark
            ? const [
                Color(0x3338BDF8), // soft cyan
                Color(0x26FFFFFF), // crystal white
                Color(0x26F6DE96), // warm Engrew gold
                Color(0x24A78BFA), // violet mist
                Color(0x3338BDF8), // loop cyan
              ]
            : const [
                Color(0x4038BDF8), // soft cyan
                Color(0x55FFFFFF), // bright pearl
                Color(0x38F6DE96), // warm Engrew gold
                Color(0x33A78BFA), // soft violet
                Color(0x4038BDF8), // loop cyan
              ],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(1.0), prismRimPaint);

    // 3. Delicate contrast hairline in Light Mode so the pill stays crisp over white
    if (!isDark) {
      final contrastHairline = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.75
        ..color = const Color(0x1C04222D);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect.deflate(0.35), capsuleRadius),
        contrastHairline,
      );
    }

    // 4. Crisp outer specular glass rim border
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [
                Color(0x99FFFFFF),
                Color(0x2EFFFFFF),
                Color(0x14FFFFFF),
                Color(0x55FFFFFF),
              ]
            : const [
                Color(0xF5FFFFFF),
                Color(0x88FFFFFF),
                Color(0x2604222D),
                Color(0xCCFFFFFF),
              ],
        stops: const [0.0, 0.28, 0.68, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);

    // 5. Crisp luminous specular top-edge catchlight
    final topEdgePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: isDark ? 0.55 : 0.92),
          Colors.white.withValues(alpha: isDark ? 0.55 : 0.92),
          Colors.white.withValues(alpha: 0.0),
        ],
        stops: const [0.06, 0.24, 0.76, 0.94],
      ).createShader(rect);
    final insetX = size.height * 0.42;
    canvas.drawLine(
      Offset(insetX, 1.15),
      Offset(size.width - insetX, 1.15),
      topEdgePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _CapsuleRimPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _RestingGlassPill extends StatelessWidget {
  const _RestingGlassPill({required this.isDark, required this.highContrast});

  final bool isDark;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(EngrewRadii.pill);

    if (highContrast) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          color: isDark
              ? Colors.white.withValues(alpha: 0.18)
              : EngrewColors.teal900.withValues(alpha: 0.12),
          border: Border.all(
            color: isDark ? Colors.white60 : EngrewColors.teal800,
            width: 1.2,
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: isDark ? const Color(0x36000000) : const Color(0x1604222D),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: CustomPaint(
          foregroundPainter: _RestingPillOpticalPainter(isDark: isDark),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? const [
                        Color(0x40FFFFFF), // ~25% crisp top specular
                        Color(0x1CFFFFFF), // ~11% clear crystal core
                        Color(0x2838BDF8), // ~16% subtle cool glass bounce
                      ]
                    : const [
                        Color(0x88FFFFFF), // ~53% bright crystal top sheen
                        Color(0x240C4A60), // ~14% subtle Engrew teal tint
                        Color(0x52FFFFFF), // ~32% reflective glass base
                      ],
                stops: const [0.0, 0.54, 1.0],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RestingPillOpticalPainter extends CustomPainter {
  const _RestingPillOpticalPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(0.6),
      Radius.circular(size.height / 2),
    );

    // Subtle prism edge shimmer on the resting droplet
    final prismPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0)
      ..shader = const SweepGradient(
        colors: [
          Color(0x4438BDF8),
          Color(0x3834D399),
          Color(0x44F6DE96),
          Color(0x38A78BFA),
          Color(0x4438BDF8),
        ],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(0.8), prismPaint);

    // Crisp specular crystal rim
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.05
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: isDark
            ? const [Color(0x88FFFFFF), Color(0x26FFFFFF), Color(0x55FFFFFF)]
            : const [Color(0xFAFFFFFF), Color(0x440C4A60), Color(0xD8FFFFFF)],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect, rimPaint);

    // Soft top glossy highlight arc
    final topGloss = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white.withValues(alpha: 0.0),
          Colors.white.withValues(alpha: isDark ? 0.50 : 0.85),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    final insetX = size.width * 0.22;
    canvas.drawLine(
      Offset(insetX, 1.4),
      Offset(size.width - insetX, 1.4),
      topGloss,
    );
  }

  @override
  bool shouldRepaint(covariant _RestingPillOpticalPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _LiquidNavTabItem extends StatelessWidget {
  const _LiquidNavTabItem({
    required this.destination,
    required this.proximity,
    required this.lift,
    required this.isDark,
    required this.isSelected,
  });

  final ShellDestination destination;
  final double proximity;
  final double lift;
  final bool isDark;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final activeColor = isDark ? Colors.white : EngrewColors.teal900;
    final inactiveColor = isDark
        ? Colors.white.withValues(alpha: 0.78)
        : EngrewColors.slate750.withValues(alpha: 0.84);
    final color = Color.lerp(inactiveColor, activeColor, proximity)!;
    final scale = 1.0 + (proximity * (0.04 + 0.11 * lift));
    final legibilityShadow = Shadow(
      color: isDark
          ? Colors.black.withValues(alpha: 0.45)
          : Colors.white.withValues(alpha: 0.55),
      blurRadius: 4,
    );

    return Expanded(
      child: Center(
        child: Transform.scale(
          scale: scale,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                (proximity > 0.5 || isSelected)
                    ? destination.selectedIcon
                    : destination.icon,
                size: 22,
                color: color,
                shadows: [legibilityShadow],
              ),
              const SizedBox(height: 2),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10.5,
                  letterSpacing: 0.1,
                  color: color,
                  shadows: [legibilityShadow],
                  fontWeight: proximity > 0.45
                      ? FontWeight.w700
                      : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassLensDroplet extends StatelessWidget {
  const _LiquidGlassLensDroplet({
    required this.lift,
    required this.isDark,
    required this.highContrast,
  });

  final double lift;
  final bool isDark;
  final bool highContrast;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(EngrewRadii.pill);

    return Opacity(
      opacity: lift.clamp(0.0, 1.0),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.48 : 0.18),
              blurRadius: 18 * lift,
              offset: Offset(0, 6 * lift),
            ),
            BoxShadow(
              color: EngrewColors.teal400.withValues(alpha: 0.16 * lift),
              blurRadius: 14 * lift,
              spreadRadius: -2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: radius,
          child: highContrast
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(
                      color: isDark ? Colors.white : EngrewColors.teal800,
                      width: 2,
                    ),
                    color: Colors.white.withValues(alpha: 0.15),
                  ),
                )
              : BackdropFilter(
                  filter: ImageFilter.blur(
                    sigmaX: 1.5 + 3.5 * lift,
                    sigmaY: 1.5 + 3.5 * lift,
                  ),
                  child: CustomPaint(
                    painter: _LiquidLensOpticalPainter(isDark: isDark),
                    child: const SizedBox.expand(),
                  ),
                ),
        ),
      ),
    );
  }
}

/// Renders the exact iOS 26 / WhatsApp Liquid Glass droplet optics:
/// clear magnifying core, iridescent prism rim refraction (cyan, gold, violet,
/// emerald), and dual glossy crescent specular highlights.
class _LiquidLensOpticalPainter extends CustomPainter {
  const _LiquidLensOpticalPainter({required this.isDark});

  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final radius = Radius.circular(size.height / 2);
    final outer = RRect.fromRectAndRadius(rect, radius);

    // Subtle translucent lens body tint (mostly clear in the center like crystal glass)
    final bodyPaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.18),
        radius: 0.94,
        colors: isDark
            ? const [Color(0x18FFFFFF), Color(0x08FFFFFF), Color(0x36FFFFFF)]
            : const [Color(0x32FFFFFF), Color(0x10FFFFFF), Color(0x4AFFFFFF)],
        stops: const [0.0, 0.62, 1.0],
      ).createShader(rect);
    canvas.drawRRect(outer, bodyPaint);

    // Chromatic aberration / prism rainbow rim sheen (like WhatsApp's bubble edge)
    final prismPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.8)
      ..shader = const SweepGradient(
        colors: [
          Color(0x9938BDF8), // cyan
          Color(0x8834D399), // emerald
          Color(0x99F6DE96), // warm Engrew gold
          Color(0x88F472B6), // soft rose
          Color(0x88A78BFA), // violet
          Color(0x9938BDF8), // loop cyan
        ],
      ).createShader(rect);
    canvas.drawRRect(outer.deflate(1.4), prismPaint);

    // Crisp outer specular glass rim
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isDark
            ? const [
                Color(0xDDFFFFFF),
                Color(0x44FFFFFF),
                Color(0x1EFFFFFF),
                Color(0xB8FFFFFF),
              ]
            : const [
                Color(0xFFFFFFFF),
                Color(0x99FFFFFF),
                Color(0x4D04222D),
                Color(0xEEFFFFFF),
              ],
        stops: const [0.0, 0.34, 0.64, 1.0],
      ).createShader(rect);
    canvas.drawRRect(outer.deflate(0.7), rimPaint);

    // Top-left glossy crescent reflection
    final topGloss = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.0)
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.68 : 0.90),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    final glossPath = Path()
      ..moveTo(size.width * 0.22, size.height * 0.11)
      ..quadraticBezierTo(
        size.width * 0.45,
        size.height * 0.04,
        size.width * 0.72,
        size.height * 0.12,
      );
    canvas.drawPath(glossPath, topGloss);

    // Bottom-right soft internal bounce reflection
    final bottomGloss = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.2)
      ..shader = LinearGradient(
        begin: Alignment.bottomRight,
        end: Alignment.centerLeft,
        colors: [
          Colors.white.withValues(alpha: isDark ? 0.44 : 0.70),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(rect);
    final bottomPath = Path()
      ..moveTo(size.width * 0.78, size.height * 0.89)
      ..quadraticBezierTo(
        size.width * 0.55,
        size.height * 0.96,
        size.width * 0.28,
        size.height * 0.88,
      );
    canvas.drawPath(bottomPath, bottomGloss);
  }

  @override
  bool shouldRepaint(covariant _LiquidLensOpticalPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

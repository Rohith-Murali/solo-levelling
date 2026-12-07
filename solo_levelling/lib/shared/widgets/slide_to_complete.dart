import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_colors.dart';

class SlideToComplete extends StatefulWidget {
  const SlideToComplete({required this.onComplete, super.key});

  final Future<void> Function() onComplete;

  @override
  State<SlideToComplete> createState() => _SlideToCompleteState();
}

class _SlideToCompleteState extends State<SlideToComplete> {
  double _value = 0;
  bool _isCompleting = false;

  Future<void> _finishSlide(double value) async {
    if (_isCompleting) return;
    if (value < 0.98) {
      setState(() => _value = 0);
      return;
    }

    setState(() => _isCompleting = true);
    try {
      await widget.onComplete();
    } finally {
      if (mounted) {
        setState(() {
          _value = 0;
          _isCompleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 35,
    child: SliderTheme(
      data: SliderTheme.of(context).copyWith(
        trackHeight: 35,
        activeTrackColor: AppColors.primaryGlow.withValues(alpha: 0.8),
        inactiveTrackColor: AppColors.accent.withValues(alpha: 0.2),
        disabledActiveTrackColor: AppColors.primaryGlow.withValues(alpha: 0.8),
        disabledInactiveTrackColor: AppColors.accent.withValues(alpha: 0.2),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 21),
        trackShape: _HolographicSliderTrackShape(
          label: _isCompleting ? 'COMPLETING...' : 'SLIDE TO COMPLETE',
        ),
        thumbShape: const _TargetSliderThumbShape(),
        overlayColor: AppColors.accent.withValues(alpha: 0.18),
      ),
      child: Slider(
        key: const ValueKey<String>('slide-to-complete-slider'),
        value: _value,
        padding: EdgeInsets.zero,
        semanticFormatterCallback: (_) => 'Target, slide to complete',
        onChanged: _isCompleting
            ? null
            : (value) => setState(() => _value = value),
        onChangeEnd: _isCompleting ? null : _finishSlide,
      ),
    ),
  );
}

class _HolographicSliderTrackShape extends RoundedRectSliderTrackShape {
  const _HolographicSliderTrackShape({required this.label});

  final String label;

  @override
  void paint(
    PaintingContext context,
    Offset offset, {
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required Animation<double> enableAnimation,
    required TextDirection textDirection,
    required Offset thumbCenter,
    Offset? secondaryOffset,
    bool isDiscrete = false,
    bool isEnabled = false,
    double additionalActiveTrackHeight = 2,
  }) {
    final bounds = offset & parentBox.size;
    final outerRadius = Radius.circular(bounds.height / 2);
    final background = RRect.fromRectAndRadius(bounds, outerRadius);
    context.canvas.drawRRect(
      background,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [AppColors.surfaceElevated, AppColors.surface],
        ).createShader(bounds),
    );

    super.paint(
      context,
      offset,
      parentBox: parentBox,
      sliderTheme: sliderTheme,
      enableAnimation: enableAnimation,
      textDirection: textDirection,
      thumbCenter: thumbCenter,
      secondaryOffset: secondaryOffset,
      isDiscrete: isDiscrete,
      isEnabled: isEnabled,
      additionalActiveTrackHeight: additionalActiveTrackHeight,
    );

    final trackRect = getPreferredRect(
      parentBox: parentBox,
      offset: offset,
      sliderTheme: sliderTheme,
      isEnabled: isEnabled,
      isDiscrete: isDiscrete,
    );
    final textPainter = TextPainter(
      text: TextSpan(
        text: label,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1,
          shadows: [Shadow(color: AppColors.primaryGlow, blurRadius: 8)],
        ),
      ),
      textDirection: textDirection,
      maxLines: 1,
      ellipsis: '...',
    )..layout(maxWidth: trackRect.width - 64);
    textPainter.paint(
      context.canvas,
      Offset(
        trackRect.center.dx - textPainter.width / 2,
        trackRect.center.dy - textPainter.height / 2,
      ),
    );

    final border = RRect.fromRectAndRadius(
      bounds.deflate(0.75),
      Radius.circular((bounds.height - 1.5) / 2),
    );
    context.canvas.drawRRect(
      border,
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    context.canvas.drawRRect(
      border,
      Paint()
        ..color = AppColors.accent.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }
}

class _TargetSliderThumbShape extends SliderComponentShape {
  const _TargetSliderThumbShape();

  static const _radius = 21.0;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size.square(_radius * 2);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final enabled = enableAnimation.value;
    final fillColor =
        Color.lerp(AppColors.primary, AppColors.primaryGlow, enabled) ??
        AppColors.primary;

    canvas.drawCircle(
      center,
      _radius + 3,
      Paint()
        ..color = AppColors.accent.withValues(
          alpha: 0.22 * activationAnimation.value,
        )
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawCircle(center, _radius, Paint()..color = fillColor);
    canvas.drawCircle(
      center,
      _radius,
      Paint()
        ..color = AppColors.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawCircle(
      center,
      _radius - 4,
      Paint()
        ..color = AppColors.textPrimary.withValues(alpha: 0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    const targetIcon = Icons.gps_fixed;
    final iconPainter = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(targetIcon.codePoint),
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 19,
          fontFamily: targetIcon.fontFamily,
          package: targetIcon.fontPackage,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    iconPainter.paint(
      canvas,
      center - Offset(iconPainter.width / 2, iconPainter.height / 2),
    );
  }
}
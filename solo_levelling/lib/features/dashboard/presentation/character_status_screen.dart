import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/logging/app_logger.dart';
import '../../../core/network/api_client.dart';
import '../domain/dashboard_data.dart';
import '../domain/dashboard_repository.dart';
import 'dashboard_screen.dart';

class CharacterStatusScreen extends StatefulWidget {
  const CharacterStatusScreen({
    required this.repository,
    required this.accessToken,
    required this.isActive,
    super.key,
  });

  final DashboardRepository repository;
  final String? accessToken;
  final bool isActive;

  @override
  State<CharacterStatusScreen> createState() => _CharacterStatusScreenState();
}

class _CharacterStatusScreenState extends State<CharacterStatusScreen> {
  DashboardData? _data;
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant CharacterStatusScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) _load();
  }

  Future<void> _load() async {
    final token = widget.accessToken;
    if (token == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = 'Your session expired. Please sign in again.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final data = await widget.repository.load(token);
      if (!mounted) return;
      setState(() => _data = data);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _errorMessage = error.message);
    } catch (error, stackTrace) {
      AppLogger.unexpected('character-status-load', error, stackTrace);
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Character status could not be loaded. Try again.';
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;

    return RefreshIndicator(
      onRefresh: _load,
      color: AppColors.accent,
      backgroundColor: AppColors.surface,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          Text(
            'CHARACTER STATUS',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 12),
            _StatusMessage(message: _errorMessage!, onRetry: _load),
          ],
          if (_isLoading && data == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            ),
          if (data != null) ...[
            const SizedBox(height: 16),
            DashboardCharacterStatusPanel(character: data.character),
            const SizedBox(height: 18),
            DashboardProgressionOverviewSection(
              statistics: data.statistics,
              overview: data.progressionOverview,
            ),
            const SizedBox(height: 18),
            Text(
              'CHARACTER STATS',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(color: AppColors.accent, letterSpacing: 1),
            ),
            const SizedBox(height: 10),
            _CharacterStats(stats: data.character.stats),
          ],
        ],
      ),
    );
  }
}

class _CharacterStats extends StatelessWidget {
  const _CharacterStats({required this.stats});
  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final values = <String, int>{
      'STRENGTH': stats.strength,
      'INTELLIGENCE': stats.intelligence,
      'VITALITY': stats.vitality,
      'DISCIPLINE': stats.discipline,
      'PERCEPTION': stats.perception,
    };
    final maxStat = values.values.reduce((a, b) => a > b ? a : b);
    final maxValue = maxStat < 5 ? 5 : maxStat;

    return Container(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 14),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: .7),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 315,
            width: double.infinity,
            child: CustomPaint(
              painter: _StatsRadarPainter(
                labels: values.keys.toList(growable: false),
                values: values.values.toList(growable: false),
                maxValue: maxValue,
              ),
            ),
          ),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              for (final entry in values.entries)
                _RadarValue(label: entry.key, value: entry.value),
            ],
          ),
        ],
      ),
    );
  }
}

class _RadarValue extends StatelessWidget {
  const _RadarValue({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 7,
        height: 7,
        decoration: const BoxDecoration(
          color: AppColors.primaryGlow,
          shape: BoxShape.circle,
        ),
      ),
      const SizedBox(width: 5),
      Text(
        '$label  $value',
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 10,
          letterSpacing: .4,
        ),
      ),
    ],
  );
}

class _StatsRadarPainter extends CustomPainter {
  _StatsRadarPainter({
    required this.labels,
    required this.values,
    required this.maxValue,
  });

  final List<String> labels;
  final List<int> values;
  final int maxValue;

  @override
  void paint(Canvas canvas, Size size) {
    const sides = 5;
    final center = Offset(size.width / 2, size.height / 2 + 3);
    final radius = math
        .min(size.width / 2 - 62, size.height / 2 - 48)
        .toDouble();
    final angles = List<double>.generate(
      sides,
      (index) => -math.pi / 2 + (2 * math.pi * index / sides),
    );

    Offset point(double distance, int index) =>
        center +
        Offset(
          math.cos(angles[index]) * distance,
          math.sin(angles[index]) * distance,
        );

    final gridPaint = Paint()
      ..color = AppColors.textMuted.withValues(alpha: .48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (var level = 1; level <= 5; level++) {
      final path = Path()
        ..moveTo(
          point(radius * level / 5, 0).dx,
          point(radius * level / 5, 0).dy,
        );
      for (var index = 1; index < sides; index++) {
        final vertex = point(radius * level / 5, index);
        path.lineTo(vertex.dx, vertex.dy);
      }
      path.close();
      canvas.drawPath(path, gridPaint);
    }

    for (var index = 0; index < sides; index++) {
      final vertex = point(radius, index);
      canvas.drawLine(center, vertex, gridPaint);
    }

    final dataPath = Path();
    for (var index = 0; index < sides; index++) {
      final value = (values[index].clamp(0, maxValue) / maxValue).toDouble();
      final vertex = point(radius * value, index);
      if (index == 0) {
        dataPath.moveTo(vertex.dx, vertex.dy);
      } else {
        dataPath.lineTo(vertex.dx, vertex.dy);
      }
    }
    dataPath.close();
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = AppColors.primary.withValues(alpha: .38)
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      dataPath,
      Paint()
        ..color = AppColors.primaryGlow
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final labelStyle = const TextStyle(
      color: AppColors.textPrimary,
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: .5,
    );
    for (var index = 0; index < sides; index++) {
      final labelPosition = point(radius + 28, index);
      final text = TextPainter(
        text: TextSpan(text: labels[index], style: labelStyle),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 110);
      final x = labelPosition.dx - text.width / 2;
      final y = labelPosition.dy - text.height / 2;
      text.paint(
        canvas,
        Offset(x.clamp(0, size.width - text.width).toDouble(), y),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StatsRadarPainter oldDelegate) =>
      oldDelegate.maxValue != maxValue ||
      oldDelegate.values != values ||
      oldDelegate.labels != labels;
}

class _StatusMessage extends StatelessWidget {
  const _StatusMessage({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: AppColors.border),
    ),
    child: Row(
      children: [
        Expanded(child: Text(message)),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

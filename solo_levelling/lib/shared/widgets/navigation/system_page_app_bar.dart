import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';

class SystemPageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SystemPageAppBar({
    required this.title,
    this.onBack,
    this.actions = const [],
    super.key,
  });

  final String title;
  final VoidCallback? onBack;
  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) => AppBar(
    backgroundColor: AppColors.surface,
    elevation: 0,
    scrolledUnderElevation: 0,
    surfaceTintColor: Colors.transparent,
    titleSpacing: 8,
    leadingWidth: 56,
    flexibleSpace: DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xF0122C50), AppColors.surface, AppColors.background],
        ),
        border: Border(
          bottom: BorderSide(color: AppColors.accent.withValues(alpha: 0.5)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryGlow.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
    ),
    title: Text(
      title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.4,
      ),
    ),
    leading: IconButton(
      tooltip: 'Back',
      onPressed: onBack ?? () => Navigator.pop(context),
      padding: EdgeInsets.zero,
      style: IconButton.styleFrom(
        foregroundColor: AppColors.accent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xCC12345A), Color(0x9908142B)],
          ),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.75)),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent.withValues(alpha: 0.18),
              blurRadius: 10,
            ),
          ],
        ),
        child: const Icon(Icons.arrow_back, size: 18),
      ),
    ),
    actions: actions,
  );
}

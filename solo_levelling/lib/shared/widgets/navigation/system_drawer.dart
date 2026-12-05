import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/navigation/navigation_config.dart';
import '../../../features/dashboard/domain/dashboard_data.dart';

class SystemDrawer extends StatelessWidget {
  const SystemDrawer({
    required this.character,
    required this.selectedIndex,
    required this.onPrimarySelected,
    required this.onSecondarySelected,
    required this.onLogout,
    super.key,
  });
  final DashboardCharacter? character;
  final int selectedIndex;
  final ValueChanged<int> onPrimarySelected;
  final ValueChanged<String> onSecondarySelected;
  final Future<void> Function() onLogout;

  @override
  Widget build(BuildContext context) {
    final data = character;
    final progress = data == null || data.xpToNextLevel <= 0
        ? 0.0
        : (data.currentLevelXp / data.xpToNextLevel).clamp(0.0, 1.0);
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF102C4D),
              AppColors.surface,
              AppColors.background,
            ],
          ),
          border: Border(
            right: BorderSide(color: AppColors.accent.withValues(alpha: .55)),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryGlow.withValues(alpha: .18),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  Navigator.pop(context);
                  onPrimarySelected(4);
                },
                child: Container(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xE0163B69), Color(0xD008142B)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.accent.withValues(alpha: .65),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: .12),
                        blurRadius: 18,
                      ),
                      BoxShadow(
                        color: AppColors.primaryGlow.withValues(alpha: .12),
                        blurRadius: 30,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.accent.withValues(alpha: .1),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.accent.withValues(alpha: .55),
                          ),
                        ),
                        child: const Icon(
                          Icons.bolt,
                          color: AppColors.accent,
                          size: 22,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        data?.name ?? 'Character loading…',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        data == null
                            ? 'Synchronizing status'
                            : 'LV.${data.level}  ·  ${data.title}',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: data == null ? null : progress,
                          minHeight: 5,
                          color: AppColors.accent,
                          backgroundColor: AppColors.background,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        data == null
                            ? 'XP unavailable'
                            : '${data.currentLevelXp} / ${data.xpToNextLevel} XP',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const _DrawerSectionLabel(title: 'NAVIGATION'),
              for (var index = 0; index < primaryDestinations.length; index++)
                _DrawerMenuItem(
                  icon: primaryDestinations[index].icon,
                  label: primaryDestinations[index].drawerLabel,
                  selected:
                      primaryDestinations[index].tabIndex == selectedIndex,
                  onTap: () {
                    Navigator.pop(context);
                    onPrimarySelected(primaryDestinations[index].tabIndex);
                  },
                ),
              const _DrawerSectionLabel(title: 'SYSTEM'),
              for (final label in [
                'Character Titles',
                'Settings',
                'App Preferences',
                'About',
              ])
                _DrawerMenuItem(
                  icon: label == 'Character Titles'
                      ? Icons.workspace_premium_outlined
                      : label == 'About'
                      ? Icons.info_outline
                      : Icons.settings_outlined,
                  label: label,
                  onTap: () {
                    Navigator.pop(context);
                    onSecondarySelected(label);
                  },
                ),
              const SizedBox(height: 10),
              const Divider(color: AppColors.divider, height: 1),
              const SizedBox(height: 8),
              _DrawerMenuItem(
                icon: Icons.logout,
                label: 'Sign out',
                onTap: () => onLogout(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerSectionLabel extends StatelessWidget {
  const _DrawerSectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 22, 12, 8),
    child: Row(
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.accent,
            letterSpacing: 1.2,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(child: Divider(color: AppColors.divider, height: 1)),
      ],
    ),
  );
}

class _DrawerMenuItem extends StatelessWidget {
  const _DrawerMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 3),
    decoration: BoxDecoration(
      color: selected ? AppColors.primary.withValues(alpha: .16) : null,
      gradient: selected
          ? const LinearGradient(colors: [Color(0xAA12345A), Color(0x55102645)])
          : null,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(
        color: selected
            ? AppColors.accent.withValues(alpha: .55)
            : Colors.transparent,
      ),
      boxShadow: selected
          ? [
              BoxShadow(
                color: AppColors.primaryGlow.withValues(alpha: .15),
                blurRadius: 12,
              ),
            ]
          : null,
    ),
    child: Material(
      color: Colors.transparent,
      child: ListTile(
        selected: selected,
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14),
        leading: Icon(
          icon,
          color: selected ? AppColors.accent : AppColors.textSecondary,
        ),
        title: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.textPrimary : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    ),
  );
}

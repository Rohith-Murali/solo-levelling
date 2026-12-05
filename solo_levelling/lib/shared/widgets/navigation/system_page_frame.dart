import 'package:material_ui/material_ui.dart';

import '../../../features/dashboard/domain/dashboard_data.dart';
import 'system_bottom_nav.dart';
import 'system_drawer.dart';
import 'system_top_bar.dart';

class SystemPageFrame extends StatelessWidget {
  const SystemPageFrame({
    required this.character,
    required this.selectedIndex,
    required this.onPrimarySelected,
    required this.onSecondarySelected,
    required this.onLogout,
    required this.child,
    super.key,
  });

  final DashboardCharacter? character;
  final int selectedIndex;
  final ValueChanged<int> onPrimarySelected;
  final ValueChanged<String> onSecondarySelected;
  final Future<void> Function() onLogout;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: SystemTopBar(
      character: character,
      onCharacterTap: () => onPrimarySelected(3),
    ),
    drawer: SystemDrawer(
      character: character,
      selectedIndex: selectedIndex,
      onPrimarySelected: onPrimarySelected,
      onSecondarySelected: onSecondarySelected,
      onLogout: onLogout,
    ),
    body: child,
    bottomNavigationBar: SystemBottomNav(
      selectedIndex: selectedIndex,
      onSelected: onPrimarySelected,
    ),
  );
}

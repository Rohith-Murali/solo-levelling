import 'package:material_ui/material_ui.dart';

import '../features/auth/application/auth_controller.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/character/domain/character_repository.dart';
import '../features/character/presentation/character_creation_screen.dart';
import '../features/dashboard/domain/dashboard_repository.dart';
import '../features/progression/domain/progression_repository.dart';
import '../shared/widgets/navigation/main_shell.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class SoloLevelingApp extends StatefulWidget {
  const SoloLevelingApp({
    required this.authController,
    required this.characterRepository,
    required this.dashboardRepository,
    this.progressionRepository,
    super.key,
  });

  final AuthController authController;
  final CharacterRepository characterRepository;
  final DashboardRepository dashboardRepository;
  final ProgressionRepository? progressionRepository;

  @override
  State<SoloLevelingApp> createState() => _SoloLevelingAppState();
}

class _SoloLevelingAppState extends State<SoloLevelingApp> {
  bool _showRegistration = false;

  @override
  void initState() {
    super.initState();
    widget.authController.restoreSession();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Solo Leveling',
      theme: AppTheme.dark,
      home: AnimatedBuilder(
        animation: widget.authController,
        builder: (context, _) {
          final state = widget.authController.state;
          if (state.status == AuthStatus.initializing) {
            return const _ConnectingToSystemScreen();
          }

          if (state.status == AuthStatus.serverUnavailable) {
            return _ServerUnavailableScreen(
              onRetry: widget.authController.restoreSession,
            );
          }

          final user = state.user;
          if (state.status == AuthStatus.signedIn && user != null) {
            if (!user.hasCharacter) {
              return CharacterCreationScreen(
                repository: widget.characterRepository,
                accessToken: widget.authController.accessToken,
                onCreated: widget.authController.markCharacterCreated,
              );
            }
            return MainShell(
              user: user,
              repository: widget.dashboardRepository,
              accessTokenProvider: () => widget.authController.accessToken,
              onLogout: widget.authController.logout,
              onCharacterRequired: widget.authController.markCharacterMissing,
              progressionRepository: widget.progressionRepository,
            );
          }

          if (_showRegistration) {
            return RegisterScreen(
              controller: widget.authController,
              errorMessage: state.errorMessage,
              onShowLogin: () => setState(() => _showRegistration = false),
            );
          }

          return LoginScreen(
            controller: widget.authController,
            errorMessage: state.errorMessage,
            onShowRegister: () => setState(() => _showRegistration = true),
          );
        },
      ),
    );
  }
}

class _ConnectingToSystemScreen extends StatelessWidget {
  const _ConnectingToSystemScreen();

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 42,
              height: 42,
              child: CircularProgressIndicator(
                color: AppColors.accent,
                strokeWidth: 2,
                semanticsLabel: 'Connecting to System',
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Connecting to System',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Establishing a secure connection...',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ServerUnavailableScreen extends StatelessWidget {
  const _ServerUnavailableScreen({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off, color: AppColors.accent, size: 44),
              const SizedBox(height: 18),
              Text(
                'SERVER UNAVAILABLE',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'Unable to connect to the server. Check your connection and try again.',
                style: TextStyle(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

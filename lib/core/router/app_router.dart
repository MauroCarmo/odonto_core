import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/acesso_bloqueado_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';
import '../../features/pacientes/models/paciente_model.dart';
import '../../features/pacientes/presentation/screens/anamnese_screen.dart';
import '../../features/pacientes/presentation/screens/paciente_form_screen.dart';
import '../../features/pacientes/presentation/screens/pacientes_list_screen.dart';

class _RouterNotifier extends ChangeNotifier {
  final Ref _ref;

  _RouterNotifier(this._ref) {
    _ref.listen<AuthState>(authProvider, (_, __) => notifyListeners());
  }
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final notifier = _RouterNotifier(ref);

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: notifier,
    redirect: (context, state) {
      final authState = ref.read(authProvider);
      final location = state.matchedLocation;

      if (authState.isLoading && location == '/splash') {
        return null;
      }
      if (!authState.isLoggedIn) {
        return location == '/login' ? null : '/login';
      }
      if (authState.perfil == null) {
        return location == '/onboarding' ? null : '/onboarding';
      }
      if (authState.perfil!.clinica.isBloqueada) {
        return location == '/bloqueado' ? null : '/bloqueado';
      }
      if (location == '/splash' ||
          location == '/login' ||
          location == '/onboarding' ||
          location == '/bloqueado') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, __) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/bloqueado',
        builder: (_, __) => const AcessoBloqueadoScreen(),
      ),
      GoRoute(path: '/home', builder: (_, __) => const PacientesListScreen()),
      GoRoute(
        path: '/pacientes/novo',
        builder: (_, __) => const PacienteFormScreen(),
      ),
      GoRoute(
        path: '/pacientes/:id/editar',
        builder: (_, state) {
          final paciente = state.extra as PacienteModel?;
          return PacienteFormScreen(pacienteEdicao: paciente);
        },
      ),
      GoRoute(
        path: '/pacientes/:id/anamnese',
        builder: (_, state) {
          final paciente = state.extra as PacienteModel;
          return AnamneseScreen(paciente: paciente);
        },
      ),
    ],
  );
});

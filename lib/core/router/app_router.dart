import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/auth/presentation/screens/acesso_bloqueado_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/onboarding_screen.dart';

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

      // 1. Ainda verificando sessão inicial
      if (authState.isLoading && location == '/splash') {
        return null;
      }

      // 2. Não autenticado -> vai para Login
      if (!authState.isLoggedIn) {
        return location == '/login' ? null : '/login';
      }

      // 3. Autenticado, mas ainda não configurou o consultório -> vai para Onboarding
      if (authState.perfil == null) {
        return location == '/onboarding' ? null : '/onboarding';
      }

      // 4. Assinatura bloqueada -> vai para tela de bloqueio
      if (authState.perfil!.clinica.isBloqueada) {
        return location == '/bloqueado' ? null : '/bloqueado';
      }

      // 5. Tudo liberado -> se estava em rotas de auth/splash, vai para Home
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
      GoRoute(
        path: '/home',
        builder: (context, state) => const _HomePlaceholderScreen(),
      ),
    ],
  );
});

/// Tela inicial temporária apenas para validar o tema dinâmico e os dados da Etapa 1
class _HomePlaceholderScreen extends ConsumerWidget {
  const _HomePlaceholderScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(authProvider).perfil;

    // Evita erro de null durante o frame de transição do logout
    if (perfil == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
        title: Text(perfil.clinica.nome),
        actions: [
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.check_circle_outline,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Bem-vindo(a), ${perfil.nome}!',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text('${perfil.cro} • ${perfil.especialidades.join(", ")}'),
              const SizedBox(height: 4),
              Text(
                perfil.enderecoConsultorio,
                style: const TextStyle(color: Color(0xFF64748B)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

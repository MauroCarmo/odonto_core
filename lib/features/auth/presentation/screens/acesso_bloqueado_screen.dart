import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/auth_provider.dart';

class AcessoBloqueadoScreen extends ConsumerWidget {
  const AcessoBloqueadoScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clinica = ref.watch(authProvider).perfil?.clinica;

    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_clock, size: 64, color: Colors.orange),
                const SizedBox(height: 16),
                Text(
                  'Acesso Temporariamente Suspenso',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'A assinatura da clínica "${clinica?.nome ?? ''}" encontra-se pendente. '
                  'Entre em contato com o suporte para regularizar e liberar o acesso imediatamente.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFF64748B)),
                ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.read(authProvider.notifier).carregarSessao(),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Verificar Novamente'),
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () => ref.read(authProvider.notifier).logout(),
                  child: const Text('Sair da conta'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

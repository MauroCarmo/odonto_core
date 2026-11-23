import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../models/paciente_model.dart';
import '../providers/pacientes_provider.dart';

class PacientesListScreen extends ConsumerWidget {
  const PacientesListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(authProvider).perfil;
    final state = ref.watch(pacientesProvider);

    if (perfil == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final primary = Theme.of(context).colorScheme.primary;
    final pacientes = state.filtrados;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              perfil.clinica.nome,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Text(
              '${perfil.nome} • ${perfil.cro}',
              style: const TextStyle(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar lista',
            icon: const Icon(Icons.refresh),
            onPressed: () =>
                ref.read(pacientesProvider.notifier).carregarPacientes(),
          ),
          IconButton(
            tooltip: 'Sair',
            icon: const Icon(Icons.logout),
            onPressed: () => ref.read(authProvider.notifier).logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        onPressed: () => context.push('/pacientes/novo'),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Novo Paciente'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (v) => ref
                            .read(pacientesProvider.notifier)
                            .atualizarBusca(v),
                        decoration: const InputDecoration(
                          hintText: 'Buscar por nome, telefone ou CPF...',
                          prefixIcon: Icon(Icons.search),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Chip(
                      avatar: Icon(
                        Icons.people_outline,
                        color: primary,
                        size: 18,
                      ),
                      label: Text('${state.todos.length} ativos'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Expanded(child: _buildConteudo(context, ref, state, pacientes)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConteudo(
    BuildContext context,
    WidgetRef ref,
    PacientesState state,
    List<PacienteModel> pacientes,
  ) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.erro != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 8),
            Text('Erro ao carregar pacientes: ${state.erro}'),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () =>
                  ref.read(pacientesProvider.notifier).carregarPacientes(),
              child: const Text('Tentar novamente'),
            ),
          ],
        ),
      );
    }

    if (pacientes.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_shared_outlined,
              size: 64,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 12),
            Text(
              state.termoBusca.isEmpty
                  ? 'Nenhum paciente cadastrado ainda.'
                  : 'Nenhum paciente encontrado para "${state.termoBusca}".',
              style: const TextStyle(fontSize: 16, color: Color(0xFF64748B)),
            ),
            if (state.termoBusca.isEmpty) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () => context.push('/pacientes/novo'),
                icon: const Icon(Icons.person_add_alt_1),
                label: const Text('Cadastrar Primeiro Paciente'),
              ),
            ],
          ],
        ),
      );
    }

    return ListView.separated(
      itemCount: pacientes.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final p = pacientes[index];
        final iniciais = p.nome
            .trim()
            .split(RegExp(r'\s+'))
            .take(2)
            .map((e) => e[0].toUpperCase())
            .join();

        return Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            leading: CircleAvatar(
              backgroundColor: Theme.of(
                context,
              ).colorScheme.primary.withOpacity(0.12),
              foregroundColor: Theme.of(context).colorScheme.primary,
              child: Text(
                iniciais,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            title: Text(
              p.nome,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                [
                  p.telefone,
                  if (p.idade != null) '${p.idade} anos',
                  if (p.cpfFormatado.isNotEmpty) 'CPF: ${p.cpfFormatado}',
                ].join(' • '),
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                OutlinedButton.icon(
                  onPressed: () =>
                      context.push('/pacientes/${p.id}/anamnese', extra: p),
                  icon: const Icon(Icons.assignment_outlined, size: 18),
                  label: const Text('Anamnese'),
                ),
                const SizedBox(width: 8),
                IconButton(
                  tooltip: 'Editar cadastro',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () =>
                      context.push('/pacientes/${p.id}/editar', extra: p),
                ),
              ],
            ),
            onTap: () => context.push('/pacientes/${p.id}/anamnese', extra: p),
          ),
        );
      },
    );
  }
}

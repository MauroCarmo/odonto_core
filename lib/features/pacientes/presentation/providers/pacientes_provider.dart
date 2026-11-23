import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../data/pacientes_repository.dart';
import '../../models/anamnese_model.dart';
import '../../models/paciente_model.dart';

final pacientesRepositoryProvider = Provider<PacientesRepository>((ref) {
  return SupabasePacientesRepository();
});

class PacientesState {
  final bool isLoading;
  final List<PacienteModel> todos;
  final String termoBusca;
  final String? erro;

  const PacientesState({
    this.isLoading = false,
    this.todos = const [],
    this.termoBusca = '',
    this.erro,
  });

  List<PacienteModel> get filtrados {
    if (termoBusca.trim().isEmpty) return todos;
    final query = termoBusca.toLowerCase().trim();
    final queryDigits = termoBusca.replaceAll(RegExp(r'\D'), '');

    return todos.where((p) {
      final matchNome = p.nome.toLowerCase().contains(query);
      final matchTel =
          queryDigits.isNotEmpty &&
          p.telefone.replaceAll(RegExp(r'\D'), '').contains(queryDigits);
      final matchCpf =
          queryDigits.isNotEmpty && (p.cpf ?? '').contains(queryDigits);
      return matchNome || matchTel || matchCpf;
    }).toList();
  }

  PacientesState copyWith({
    bool? isLoading,
    List<PacienteModel>? todos,
    String? termoBusca,
    String? erro,
  }) {
    return PacientesState(
      isLoading: isLoading ?? this.isLoading,
      todos: todos ?? this.todos,
      termoBusca: termoBusca ?? this.termoBusca,
      erro: erro,
    );
  }
}

class PacientesNotifier extends Notifier<PacientesState> {
  late final PacientesRepository _repo;

  @override
  PacientesState build() {
    _repo = ref.watch(pacientesRepositoryProvider);
    final clinicaId = ref.watch(authProvider).perfil?.clinica.id;

    if (clinicaId != null) {
      Future.microtask(() => carregarPacientes());
      return const PacientesState(isLoading: true);
    }
    return const PacientesState();
  }

  Future<void> carregarPacientes() async {
    final clinicaId = ref.read(authProvider).perfil?.clinica.id;
    if (clinicaId == null) return;

    state = state.copyWith(isLoading: true, erro: null);
    try {
      final lista = await _repo.listarPacientes(clinicaId);
      state = state.copyWith(isLoading: false, todos: lista);
    } catch (e) {
      state = state.copyWith(isLoading: false, erro: e.toString());
    }
  }

  void atualizarBusca(String termo) {
    state = state.copyWith(termoBusca: termo);
  }

  Future<PacienteModel> salvarPaciente(PacienteModel paciente) async {
    final salvo = await _repo.salvarPaciente(paciente);
    await carregarPacientes();
    return salvo;
  }

  Future<void> inativarPaciente(String pacienteId) async {
    await _repo.inativarPaciente(pacienteId);
    await carregarPacientes();
  }
}

final pacientesProvider = NotifierProvider<PacientesNotifier, PacientesState>(
  PacientesNotifier.new,
);

/// Provider assíncrono por paciente para carregar o histórico de anamneses sob demanda
final historicoAnamneseProvider =
    FutureProvider.family<List<AnamneseModel>, String>((ref, pacienteId) async {
      final repo = ref.watch(pacientesRepositoryProvider);
      return repo.listarHistoricoAnamneses(pacienteId);
    });

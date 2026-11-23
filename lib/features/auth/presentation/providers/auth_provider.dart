import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/auth_repository.dart';
import '../../models/dentista_model.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return SupabaseAuthRepository();
});

class AuthState {
  final bool isLoading;
  final bool isLoggedIn;
  final DentistaModel? perfil;

  const AuthState({
    this.isLoading = false,
    this.isLoggedIn = false,
    this.perfil,
  });

  AuthState copyWith({
    bool? isLoading,
    bool? isLoggedIn,
    DentistaModel? perfil,
    bool clearPerfil = false,
  }) {
    return AuthState(
      isLoading: isLoading ?? this.isLoading,
      isLoggedIn: isLoggedIn ?? this.isLoggedIn,
      perfil: clearPerfil ? null : (perfil ?? this.perfil),
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  late final AuthRepository _repo;

  @override
  AuthState build() {
    _repo = ref.watch(authRepositoryProvider);

    final sub = _repo.onAuthStateChanged.listen((isAuth) {
      if (!isAuth && state.isLoggedIn) {
        state = const AuthState(isLoading: false, isLoggedIn: false);
      }
    });
    ref.onDispose(sub.cancel);

    Future.microtask(() => carregarSessao());
    return const AuthState(isLoading: true);
  }

  Future<void> carregarSessao() async {
    state = state.copyWith(isLoading: true);
    try {
      if (!_repo.isAuthenticated) {
        state = const AuthState(isLoading: false, isLoggedIn: false);
        return;
      }
      final perfil = await _repo.getPerfilAtual();
      state = AuthState(isLoading: false, isLoggedIn: true, perfil: perfil);
    } catch (_) {
      state = const AuthState(isLoading: false, isLoggedIn: false);
    }
  }

  Future<void> login(String email, String password) async {
    state = state.copyWith(isLoading: true);
    try {
      await _repo.signIn(email: email, password: password);
      await carregarSessao();
    } catch (e) {
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  Future<void> registrarUsuario(String email, String password) async {
    state = state.copyWith(isLoading: true);
    try {
      await _repo.signUp(email: email, password: password);
      await carregarSessao();
    } catch (e) {
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  Future<void> finalizarOnboarding({
    required String nomeClinica,
    required String corPrimaria,
    required String nomeDentista,
    required String cro,
    required String endereco,
    required String telefone,
    required List<String> especialidades,
  }) async {
    state = state.copyWith(isLoading: true);
    try {
      await _repo.cadastrarConsultorio(
        nomeClinica: nomeClinica,
        corPrimaria: corPrimaria,
        nomeDentista: nomeDentista,
        cro: cro,
        endereco: endereco,
        telefone: telefone,
        especialidades: especialidades,
      );
      await carregarSessao();
    } catch (e) {
      state = state.copyWith(isLoading: false);
      rethrow;
    }
  }

  Future<void> logout() async {
    await _repo.signOut();
    state = const AuthState(isLoading: false, isLoggedIn: false);
  }
}

final authProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);

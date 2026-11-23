import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';
import '../models/dentista_model.dart';

/// Se trocar o Supabase por API própria no futuro apenas a implementação abaixo muda.
abstract class AuthRepository {
  Stream<bool> get onAuthStateChanged;
  bool get isAuthenticated;
  Future<void> signIn({required String email, required String password});
  Future<void> signUp({required String email, required String password});
  Future<void> signOut();
  Future<DentistaModel?> getPerfilAtual();
  Future<void> cadastrarConsultorio({
    required String nomeClinica,
    required String corPrimaria,
    required String nomeDentista,
    required String cro,
    required String endereco,
    required String telefone,
    required List<String> especialidades,
  });
}

class SupabaseAuthRepository implements AuthRepository {
  final SupabaseClient _client = SupabaseConfig.client;

  @override
  bool get isAuthenticated => _client.auth.currentSession != null;

  @override
  Future<void> signIn({required String email, required String password}) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<void> signUp({required String email, required String password}) async {
    await _client.auth.signUp(email: email, password: password);
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  @override
  Future<DentistaModel?> getPerfilAtual() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final data = await _client
        .from('dentistas')
        .select('*, clinicas(*)')
        .eq('user_id', user.id)
        .maybeSingle();

    if (data == null) return null;
    return DentistaModel.fromJson(data);
  }

  @override
  Future<void> cadastrarConsultorio({
    required String nomeClinica,
    required String corPrimaria,
    required String nomeDentista,
    required String cro,
    required String endereco,
    required String telefone,
    required List<String> especialidades,
  }) async {
    await _client.rpc(
      'cadastrar_consultorio_inicial',
      params: {
        'p_nome_clinica': nomeClinica,
        'p_cor_primaria': corPrimaria,
        'p_nome_dentista': nomeDentista,
        'p_cro': cro,
        'p_endereco': endereco,
        'p_telefone': telefone,
        'p_especialidades': especialidades,
      },
    );
  }

  @override
  Stream<bool> get onAuthStateChanged =>
      _client.auth.onAuthStateChange.map((event) => event.session != null);
}

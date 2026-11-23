import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/config/supabase_config.dart';
import '../models/anamnese_model.dart';
import '../models/paciente_model.dart';

abstract class PacientesRepository {
  Future<List<PacienteModel>> listarPacientes(String clinicaId);
  Future<PacienteModel> salvarPaciente(PacienteModel paciente);
  Future<void> inativarPaciente(String pacienteId);
  Future<List<AnamneseModel>> listarHistoricoAnamneses(String pacienteId);
  Future<AnamneseModel> salvarRascunhoAnamnese(AnamneseModel anamnese);
  Future<AnamneseModel> assinarAnamnese({
    required String anamneseId,
    required String assinaturaBase64,
    required String textoDeclaracao,
    required Map<String, dynamic> metadadosDispositivo,
  });
}

class SupabasePacientesRepository implements PacientesRepository {
  final SupabaseClient _client = SupabaseConfig.client;

  @override
  Future<List<PacienteModel>> listarPacientes(String clinicaId) async {
    final data = await _client
        .from('pacientes')
        .select()
        .eq('clinica_id', clinicaId)
        .eq('ativo', true)
        .order('nome', ascending: true);

    return (data as List)
        .map((item) => PacienteModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<PacienteModel> salvarPaciente(PacienteModel paciente) async {
    final payload = paciente.toPayload();

    if (paciente.id.isEmpty) {
      final inserted = await _client
          .from('pacientes')
          .insert(payload)
          .select()
          .single();
      return PacienteModel.fromJson(inserted);
    } else {
      final updated = await _client
          .from('pacientes')
          .update({
            ...payload,
            'updated_at': DateTime.now().toIso8601String(),
          })
          .eq('id', paciente.id)
          .select()
          .single();
      return PacienteModel.fromJson(updated);
    }
  }

  @override
  Future<void> inativarPaciente(String pacienteId) async {
    // Soft delete: preserva histórico clínico e financeiro do paciente
    await _client
        .from('pacientes')
        .update({
          'ativo': false,
          'updated_at': DateTime.now().toIso8601String(),
        })
        .eq('id', pacienteId);
  }

  @override
  Future<List<AnamneseModel>> listarHistoricoAnamneses(
    String pacienteId,
  ) async {
    final data = await _client
        .from('anamneses')
        .select()
        .eq('paciente_id', pacienteId)
        .order('versao', ascending: false);

    return (data as List)
        .map((item) => AnamneseModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<AnamneseModel> salvarRascunhoAnamnese(AnamneseModel anamnese) async {
    final payload = anamnese.toRascunhoPayload();

    if (anamnese.id == null || anamnese.id!.isEmpty) {
      final inserted = await _client
          .from('anamneses')
          .insert(payload)
          .select()
          .single();
      return AnamneseModel.fromJson(inserted);
    } else {
      final updated = await _client
          .from('anamneses')
          .update(payload)
          .eq('id', anamnese.id!)
          .select()
          .single();
      return AnamneseModel.fromJson(updated);
    }
  }

  @override
  Future<AnamneseModel> assinarAnamnese({
    required String anamneseId,
    required String assinaturaBase64,
    required String textoDeclaracao,
    required Map<String, dynamic> metadadosDispositivo,
  }) async {
    final result = await _client.rpc(
      'assinar_anamnese',
      params: {
        'p_anamnese_id': anamneseId,
        'p_assinatura_base64': assinaturaBase64,
        'p_texto_declaracao': textoDeclaracao,
        'p_metadados_dispositivo': metadadosDispositivo,
      },
    );

    return AnamneseModel.fromJson(result as Map<String, dynamic>);
  }
}
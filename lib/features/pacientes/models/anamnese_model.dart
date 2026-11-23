class AnamneseModel {
  final String? id;
  final String clinicaId;
  final String pacienteId;
  final int versao;
  final String? queixaPrincipal;
  final String? alergias;
  final String? medicamentosEmUso;
  final List<String> condicoesSistemicas;
  final bool gestante;
  final bool fumante;
  final bool sangramentoExcessivo;
  final bool problemasAnestesia;
  final String? contatoEmergencia;
  final String? observacoesClinicas;
  final String? assinaturaBase64;
  final DateTime? assinadoEm;
  final String? assinaturaHash;

  const AnamneseModel({
    this.id,
    required this.clinicaId,
    required this.pacienteId,
    this.versao = 1,
    this.queixaPrincipal,
    this.alergias,
    this.medicamentosEmUso,
    this.condicoesSistemicas = const [],
    this.gestante = false,
    this.fumante = false,
    this.sangramentoExcessivo = false,
    this.problemasAnestesia = false,
    this.contatoEmergencia,
    this.observacoesClinicas,
    this.assinaturaBase64,
    this.assinadoEm,
    this.assinaturaHash,
  });

  bool get isAssinada =>
      assinaturaHash != null &&
      assinaturaHash!.isNotEmpty &&
      assinaturaBase64 != null &&
      assinadoEm != null;

  bool get possuiAlertasCriticos =>
      (alergias != null && alergias!.trim().isNotEmpty) ||
      (medicamentosEmUso != null && medicamentosEmUso!.trim().isNotEmpty) ||
      condicoesSistemicas.isNotEmpty ||
      gestante ||
      sangramentoExcessivo ||
      problemasAnestesia;

  factory AnamneseModel.fromJson(Map<String, dynamic> json) {
    return AnamneseModel(
      id: json['id'] as String?,
      clinicaId: json['clinica_id'] as String,
      pacienteId: json['paciente_id'] as String,
      versao: (json['versao'] as int?) ?? 1,
      queixaPrincipal: json['queixa_principal'] as String?,
      alergias: json['alergias'] as String?,
      medicamentosEmUso: json['medicamentos_em_uso'] as String?,
      condicoesSistemicas: List<String>.from(
        json['condicoes_sistemicas'] ?? [],
      ),
      gestante: (json['gestante'] as bool?) ?? false,
      fumante: (json['fumante'] as bool?) ?? false,
      sangramentoExcessivo: (json['sangramento_excessivo'] as bool?) ?? false,
      problemasAnestesia: (json['problemas_anestesia'] as bool?) ?? false,
      contatoEmergencia: json['contato_emergencia'] as String?,
      observacoesClinicas: json['observacoes_clinicas'] as String?,
      assinaturaBase64: json['assinatura_base64'] as String?,
      assinadoEm: json['assinado_em'] != null
          ? DateTime.parse(json['assinado_em'] as String).toLocal()
          : null,
      assinaturaHash: json['assinatura_hash'] as String?,
    );
  }

  Map<String, dynamic> toRascunhoPayload() {
    String? clean(String? v) =>
        (v == null || v.trim().isEmpty) ? null : v.trim();

    return {
      'clinica_id': clinicaId,
      'paciente_id': pacienteId,
      'versao': versao,
      'queixa_principal': clean(queixaPrincipal),
      'alergias': clean(alergias),
      'medicamentos_em_uso': clean(medicamentosEmUso),
      'condicoes_sistemicas': condicoesSistemicas,
      'gestante': gestante,
      'fumante': fumante,
      'sangramento_excessivo': sangramentoExcessivo,
      'problemas_anestesia': problemasAnestesia,
      'contato_emergencia': clean(contatoEmergencia),
      'observacoes_clinicas': clean(observacoesClinicas),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }
}

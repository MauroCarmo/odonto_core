class ClinicaModel {
  final String id;
  final String nome;
  final String corPrimaria;
  final String? logoUrl;
  final String statusAssinatura;

  ClinicaModel({
    required this.id,
    required this.nome,
    required this.corPrimaria,
    this.logoUrl,
    required this.statusAssinatura,
  });

  bool get isBloqueada => statusAssinatura == 'bloqueado';

  factory ClinicaModel.fromJson(Map<String, dynamic> json) {
    return ClinicaModel(
      id: json['id'] as String,
      nome: json['nome'] as String,
      corPrimaria: (json['cor_primaria'] as String?) ?? '#0D9488',
      logoUrl: json['logo_url'] as String?,
      statusAssinatura: (json['status_assinatura'] as String?) ?? 'ativo',
    );
  }
}

class DentistaModel {
  final String id;
  final String userId;
  final String clinicaId;
  final String nome;
  final String cro;
  final String enderecoConsultorio;
  final String telefoneConsultorio;
  final List<String> especialidades;
  final ClinicaModel clinica;

  DentistaModel({
    required this.id,
    required this.userId,
    required this.clinicaId,
    required this.nome,
    required this.cro,
    required this.enderecoConsultorio,
    required this.telefoneConsultorio,
    required this.especialidades,
    required this.clinica,
  });

  factory DentistaModel.fromJson(Map<String, dynamic> json) {
    return DentistaModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      clinicaId: json['clinica_id'] as String,
      nome: json['nome'] as String,
      cro: json['cro'] as String,
      enderecoConsultorio: json['endereco_consultorio'] as String,
      telefoneConsultorio: json['telefone_consultorio'] as String,
      especialidades: List<String>.from(json['especialidades'] ?? []),
      clinica: ClinicaModel.fromJson(json['clinicas'] as Map<String, dynamic>),
    );
  }
}

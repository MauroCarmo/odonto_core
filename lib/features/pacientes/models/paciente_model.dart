class PacienteModel {
  final String id;
  final String clinicaId;
  final String nome;
  final String? cpf;
  final DateTime? dataNascimento;
  final String telefone;
  final String? email;
  final String? endereco;
  final String? observacoesGerais;
  final bool ativo;

  const PacienteModel({
    required this.id,
    required this.clinicaId,
    required this.nome,
    this.cpf,
    this.dataNascimento,
    required this.telefone,
    this.email,
    this.endereco,
    this.observacoesGerais,
    this.ativo = true,
  });

  int? get idade {
    if (dataNascimento == null) return null;
    final hoje = DateTime.now();
    int anos = hoje.year - dataNascimento!.year;
    if (hoje.month < dataNascimento!.month ||
        (hoje.month == dataNascimento!.month &&
            hoje.day < dataNascimento!.day)) {
      anos--;
    }
    return anos;
  }

  String get cpfFormatado {
    if (cpf == null || cpf!.length != 11) return '';
    return '${cpf!.substring(0, 3)}.${cpf!.substring(3, 6)}.${cpf!.substring(6, 9)}-${cpf!.substring(9, 11)}';
  }

  String get dataNascimentoFormatada {
    if (dataNascimento == null) return '';
    final d = dataNascimento!.day.toString().padLeft(2, '0');
    final m = dataNascimento!.month.toString().padLeft(2, '0');
    final y = dataNascimento!.year.toString();
    return '$d/$m/$y';
  }

  factory PacienteModel.fromJson(Map<String, dynamic> json) {
    return PacienteModel(
      id: json['id'] as String,
      clinicaId: json['clinica_id'] as String,
      nome: json['nome'] as String,
      cpf: json['cpf'] as String?,
      dataNascimento: json['data_nascimento'] != null
          ? DateTime.parse(json['data_nascimento'] as String)
          : null,
      telefone: json['telefone'] as String,
      email: json['email'] as String?,
      endereco: json['endereco'] as String?,
      observacoesGerais: json['observacoes_gerais'] as String?,
      ativo: (json['ativo'] as bool?) ?? true,
    );
  }

  Map<String, dynamic> toPayload() {
    final cpfLimpo = cpf?.replaceAll(RegExp(r'\D'), '');
    return {
      'clinica_id': clinicaId,
      'nome': nome.trim(),
      'cpf': (cpfLimpo == null || cpfLimpo.isEmpty) ? null : cpfLimpo,
      'data_nascimento': dataNascimento != null
          ? '${dataNascimento!.year}-${dataNascimento!.month.toString().padLeft(2, '0')}-${dataNascimento!.day.toString().padLeft(2, '0')}'
          : null,
      'telefone': telefone.trim(),
      'email': (email == null || email!.trim().isEmpty) ? null : email!.trim(),
      'endereco': (endereco == null || endereco!.trim().isEmpty)
          ? null
          : endereco!.trim(),
      'observacoes_gerais':
          (observacoesGerais == null || observacoesGerais!.trim().isEmpty)
          ? null
          : observacoesGerais!.trim(),
      'ativo': ativo,
    };
  }
}

class AppValidators {
  static const Set<String> _ufsValidas = {
    'AC',
    'AL',
    'AP',
    'AM',
    'BA',
    'CE',
    'DF',
    'ES',
    'GO',
    'MA',
    'MT',
    'MS',
    'MG',
    'PA',
    'PB',
    'PR',
    'PE',
    'PI',
    'RJ',
    'RN',
    'RS',
    'RO',
    'RR',
    'SC',
    'SP',
    'SE',
    'TO',
  };

  static String? obrigatorio(String? value, [String campo = 'Este campo']) {
    if (value == null || value.trim().isEmpty) {
      return '$campo é obrigatório.';
    }
    return null;
  }

  static String? tamanhoMinimo(
    String? value,
    int min, [
    String campo = 'Este campo',
  ]) {
    final erro = obrigatorio(value, campo);
    if (erro != null) return erro;
    if (value!.trim().length < min) {
      return '$campo deve ter no mínimo $min caracteres.';
    }
    return null;
  }

  static String? email(String? value) {
    final erro = obrigatorio(value, 'O e-mail');
    if (erro != null) return erro;
    final regex = RegExp(r'^[\w\.-]+@[\w\.-]+\.\w{2,}$');
    if (!regex.hasMatch(value!.trim())) {
      return 'Informe um e-mail válido.';
    }
    return null;
  }

  static String? senha(String? value, {bool validarComplexidade = false}) {
    if (value == null || value.isEmpty) {
      return 'A senha é obrigatória.';
    }
    if (!validarComplexidade) {
      return value.length < 6 ? 'Senha inválida.' : null;
    }
    if (value.length < 8) {
      return 'A senha deve ter no mínimo 8 caracteres.';
    }
    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return 'Use pelo menos uma letra e um número.';
    }
    return null;
  }

  static String? telefone(String? value) {
    final erro = obrigatorio(value, 'O telefone');
    if (erro != null) return erro;
    final digits = value!.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 11) {
      return 'Telefone inválido. Use DDD + número.';
    }
    return null;
  }

  static String? croSemPrefixo(String? value) {
    final erro = obrigatorio(value, 'O CRO');
    if (erro != null) return erro;

    final partes = value!.trim().toUpperCase().split(RegExp(r'\s+'));
    if (partes.length != 2) {
      return 'Use o formato UF + número (ex: SP 123456).';
    }
    if (!_ufsValidas.contains(partes[0])) {
      return 'UF inválida (${partes[0]}).';
    }
    if (partes[1].length < 3 || int.tryParse(partes[1]) == null) {
      return 'Número do CRO inválido.';
    }
    return null;
  }

  /// Validação matemática completa dos dígitos verificadores do CPF
  static String? cpf(String? value, {bool isObrigatorio = false}) {
    if (value == null || value.trim().isEmpty) {
      return isObrigatorio ? 'O CPF é obrigatório.' : null;
    }
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length != 11 || RegExp(r'^(\d)\1{10}$').hasMatch(digits)) {
      return 'CPF inválido.';
    }

    int calcDigito(int length) {
      int soma = 0;
      for (int i = 0; i < length; i++) {
        soma += int.parse(digits[i]) * ((length + 1) - i);
      }
      final resto = (soma * 10) % 11;
      return resto == 10 ? 0 : resto;
    }

    if (calcDigito(9) != int.parse(digits[9]) ||
        calcDigito(10) != int.parse(digits[10])) {
      return 'CPF inválido.';
    }
    return null;
  }

  static DateTime? parseDataBr(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final partes = value.trim().split('/');
    if (partes.length != 3) return null;

    final dia = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final ano = int.tryParse(partes[2]);
    if (dia == null || mes == null || ano == null) return null;
    if (ano < 1900 || ano > DateTime.now().year) return null;

    final data = DateTime(ano, mes, dia);
    if (data.year != ano || data.month != mes || data.day != dia) return null;
    if (data.isAfter(DateTime.now())) return null;
    return data;
  }

  static String? dataNascimento(String? value, {bool isObrigatorio = false}) {
    if (value == null || value.trim().isEmpty) {
      return isObrigatorio ? 'A data de nascimento é obrigatória.' : null;
    }
    if (parseDataBr(value) == null) {
      return 'Data inválida. Use DD/MM/AAAA.';
    }
    return null;
  }
}

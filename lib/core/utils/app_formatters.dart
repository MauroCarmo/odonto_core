import 'package:flutter/services.dart';

class AppFormatters {
  /// Formata telefone brasileiro dinamicamente: (00) 0000-0000 ou (00) 00000-0000
  static TextInputFormatter telefone() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
      final limited = digits.length > 11 ? digits.substring(0, 11) : digits;

      final buffer = StringBuffer();
      for (int i = 0; i < limited.length; i++) {
        if (i == 0) buffer.write('(');
        if (i == 2) buffer.write(') ');
        if (limited.length == 11 && i == 7) buffer.write('-');
        if (limited.length <= 10 && i == 6) buffer.write('-');
        buffer.write(limited[i]);
      }

      final formatted = buffer.toString();
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    });
  }

  /// Formata CPF: 000.000.000-00 (já pronto para a feature Pacientes)
  static TextInputFormatter cpf() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
      final limited = digits.length > 11 ? digits.substring(0, 11) : digits;

      final buffer = StringBuffer();
      for (int i = 0; i < limited.length; i++) {
        if (i == 3 || i == 6) buffer.write('.');
        if (i == 9) buffer.write('-');
        buffer.write(limited[i]);
      }

      final formatted = buffer.toString();
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    });
  }

  /// Formata CRO sem o prefixo (pois o campo exibe "CRO-"): Ex: SP 123456
  static TextInputFormatter croSemPrefixo() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final raw = newValue.text.toUpperCase().replaceAll(
        RegExp(r'[^A-Z0-9]'),
        '',
      );
      final letters = raw.replaceAll(RegExp(r'[^A-Z]'), '');
      final numbers = raw.replaceAll(RegExp(r'[^0-9]'), '');

      final uf = letters.length > 2 ? letters.substring(0, 2) : letters;
      final num = numbers.length > 7 ? numbers.substring(0, 7) : numbers;

      final formatted = uf.length == 2 && num.isNotEmpty
          ? '$uf $num'
          : '$uf$num';
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    });
  }

  /// Formata Data DD/MM/AAAA (já pronto para Anamnese e Pacientes)
  static TextInputFormatter data() {
    return TextInputFormatter.withFunction((oldValue, newValue) {
      final digits = newValue.text.replaceAll(RegExp(r'\D'), '');
      final limited = digits.length > 8 ? digits.substring(0, 8) : digits;

      final buffer = StringBuffer();
      for (int i = 0; i < limited.length; i++) {
        if (i == 2 || i == 4) buffer.write('/');
        buffer.write(limited[i]);
      }

      final formatted = buffer.toString();
      return TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    });
  }
}

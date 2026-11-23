import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/utils/app_formatters.dart';
import '../../../../core/utils/app_validators.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../models/paciente_model.dart';
import '../providers/pacientes_provider.dart';

class PacienteFormScreen extends ConsumerStatefulWidget {
  final PacienteModel? pacienteEdicao;

  const PacienteFormScreen({super.key, this.pacienteEdicao});

  @override
  ConsumerState<PacienteFormScreen> createState() => _PacienteFormScreenState();
}

class _PacienteFormScreenState extends ConsumerState<PacienteFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeController;
  late final TextEditingController _cpfController;
  late final TextEditingController _dataNascController;
  late final TextEditingController _telefoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _enderecoController;
  late final TextEditingController _obsController;

  bool _salvando = false;

  bool get _isEdicao => widget.pacienteEdicao != null;

  @override
  void initState() {
    super.initState();
    final p = widget.pacienteEdicao;
    _nomeController = TextEditingController(text: p?.nome ?? '');
    _cpfController = TextEditingController(text: p?.cpfFormatado ?? '');
    _dataNascController = TextEditingController(
      text: p?.dataNascimentoFormatada ?? '',
    );
    _telefoneController = TextEditingController(text: p?.telefone ?? '');
    _emailController = TextEditingController(text: p?.email ?? '');
    _enderecoController = TextEditingController(text: p?.endereco ?? '');
    _obsController = TextEditingController(text: p?.observacoesGerais ?? '');
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _cpfController.dispose();
    _dataNascController.dispose();
    _telefoneController.dispose();
    _emailController.dispose();
    _enderecoController.dispose();
    _obsController.dispose();
    super.dispose();
  }

  Future<void> _salvar({bool abrirAnamneseDepois = false}) async {
    if (!_formKey.currentState!.validate()) return;

    final clinicaId = ref.read(authProvider).perfil?.clinica.id;
    if (clinicaId == null) return;

    setState(() => _salvando = true);

    try {
      final paciente = PacienteModel(
        id: widget.pacienteEdicao?.id ?? '',
        clinicaId: clinicaId,
        nome: _nomeController.text.trim(),
        cpf: _cpfController.text.trim(),
        dataNascimento: AppValidators.parseDataBr(_dataNascController.text),
        telefone: _telefoneController.text.trim(),
        email: _emailController.text.trim(),
        endereco: _enderecoController.text.trim(),
        observacoesGerais: _obsController.text.trim(),
      );

      final salvo = await ref
          .read(pacientesProvider.notifier)
          .salvarPaciente(paciente);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEdicao
                ? 'Cadastro atualizado com sucesso!'
                : 'Paciente cadastrado com sucesso!',
          ),
        ),
      );

      if (abrirAnamneseDepois) {
        context.pushReplacement(
          '/pacientes/${salvo.id}/anamnese',
          extra: salvo,
        );
      } else {
        context.pop();
      }
    } catch (e) {
      if (!mounted) return;
      final msg = e.toString().contains('idx_pacientes_clinica_cpf')
          ? 'Já existe um paciente cadastrado com este CPF nesta clínica.'
          : 'Erro ao salvar paciente: $e';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red.shade700),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _confirmarInativacao() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Inativar Paciente'),
        content: Text(
          'Deseja inativar o cadastro de ${widget.pacienteEdicao!.nome}? '
          'O histórico clínico será preservado no banco.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Inativar'),
          ),
        ],
      ),
    );

    if (confirmar != true) return;
    setState(() => _salvando = true);
    try {
      await ref
          .read(pacientesProvider.notifier)
          .inativarPaciente(widget.pacienteEdicao!.id);
      if (!mounted) return;
      context.pop();
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEdicao ? 'Editar Paciente' : 'Novo Paciente'),
        actions: [
          if (_isEdicao)
            IconButton(
              tooltip: 'Inativar paciente',
              icon: const Icon(Icons.person_off_outlined, color: Colors.red),
              onPressed: _salvando ? null : _confirmarInativacao,
            ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _nomeController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nome completo *',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) =>
                          AppValidators.tamanhoMinimo(v, 3, 'O nome'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _cpfController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [AppFormatters.cpf()],
                            decoration: const InputDecoration(
                              labelText: 'CPF (opcional)',
                              hintText: '000.000.000-00',
                            ),
                            validator: (v) => AppValidators.cpf(v),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _dataNascController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [AppFormatters.data()],
                            decoration: const InputDecoration(
                              labelText: 'Data de Nascimento',
                              hintText: 'DD/MM/AAAA',
                            ),
                            validator: (v) => AppValidators.dataNascimento(v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _telefoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [AppFormatters.telefone()],
                            decoration: const InputDecoration(
                              labelText: 'Telefone / WhatsApp *',
                              hintText: '(11) 99999-9999',
                            ),
                            validator: AppValidators.telefone,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: _emailController,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'E-mail (opcional)',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().isEmpty) return null;
                              return AppValidators.email(v);
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _enderecoController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Endereço (opcional)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _obsController,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Observações administrativas / convênio',
                      ),
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton(
                      onPressed: _salvando ? null : () => _salvar(),
                      child: _salvando
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              _isEdicao
                                  ? 'Salvar Alterações'
                                  : 'Salvar Paciente',
                            ),
                    ),
                    if (!_isEdicao) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _salvando
                            ? null
                            : () => _salvar(abrirAnamneseDepois: true),
                        icon: const Icon(Icons.assignment_add),
                        label: const Text('Salvar e Preencher Anamnese'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

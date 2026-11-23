import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/app_formatters.dart';
import '../../../../core/utils/app_validators.dart';
import '../providers/auth_provider.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nomeClinicaController = TextEditingController();
  final _nomeDentistaController = TextEditingController();
  final _croController = TextEditingController();
  final _enderecoController = TextEditingController();
  final _telefoneController = TextEditingController();

  String _corSelecionada = '#0D9488';

  final _paletaCores = const [
    {'nome': 'Verde Clínica', 'hex': '#0D9488'},
    {'nome': 'Azul Safira', 'hex': '#2563EB'},
    {'nome': 'Índigo', 'hex': '#4F46E5'},
    {'nome': 'Rosê', 'hex': '#DB2777'},
    {'nome': 'Esmeralda', 'hex': '#059669'},
    {'nome': 'Grafite', 'hex': '#334155'},
  ];

  final _especialidadesDisponiveis = const [
    'Clínica Geral',
    'Ortodontia',
    'Endodontia',
    'Implantodontia',
    'Periodontia',
    'Prótese Dentária',
    'Odontopediatria',
    'Harmonização Orofacial',
  ];

  final Set<String> _especialidadesSelecionadas = {'Clínica Geral'};

  @override
  void dispose() {
    _nomeClinicaController.dispose();
    _nomeDentistaController.dispose();
    _croController.dispose();
    _enderecoController.dispose();
    _telefoneController.dispose();
    super.dispose();
  }

  Future<void> _concluirCadastro() async {
    if (!_formKey.currentState!.validate()) return;

    if (_especialidadesSelecionadas.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecione ao menos uma especialidade.')),
      );
      return;
    }

    try {
      await ref
          .read(authProvider.notifier)
          .finalizarOnboarding(
            nomeClinica: _nomeClinicaController.text.trim(),
            corPrimaria: _corSelecionada,
            nomeDentista: _nomeDentistaController.text.trim(),
            cro: 'CRO-${_croController.text.trim().toUpperCase()}',
            endereco: _enderecoController.text.trim(),
            telefone: _telefoneController.text.trim(),
            especialidades: _especialidadesSelecionadas.toList(),
          );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao salvar consultório: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final corAtual = AppTheme.colorFromHex(_corSelecionada);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurar Consultório'),
        actions: [
          TextButton.icon(
            onPressed: authState.isLoading
                ? null
                : () => ref.read(authProvider.notifier).logout(),
            icon: const Icon(Icons.logout),
            label: const Text('Sair'),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Identidade do Consultório',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Essas informações aparecerão no sistema e no cabeçalho de receitas e orçamentos.',
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _nomeClinicaController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nome do Consultório / Clínica',
                        hintText: 'Ex: Consultório Dra. Ana Paula',
                      ),
                      validator: (v) => AppValidators.tamanhoMinimo(
                        v,
                        3,
                        'O nome da clínica',
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Cor principal do sistema:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _paletaCores.map((item) {
                        final hex = item['hex']!;
                        final color = AppTheme.colorFromHex(hex);
                        final selecionada = _corSelecionada == hex;

                        return InkWell(
                          onTap: () => setState(() => _corSelecionada = hex),
                          borderRadius: BorderRadius.circular(24),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: selecionada
                                  ? color.withOpacity(0.12)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: selecionada
                                    ? color
                                    : const Color(0xFFCBD5E1),
                                width: selecionada ? 2 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircleAvatar(
                                  radius: 10,
                                  backgroundColor: color,
                                ),
                                const SizedBox(width: 8),
                                Text(item['nome']!),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Dados Profissionais (Carimbo)',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _nomeDentistaController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Nome completo do(a) Dentista',
                        hintText: 'Ex: Dra. Ana Paula Souza',
                      ),
                      validator: (v) => AppValidators.tamanhoMinimo(
                        v,
                        3,
                        'O nome do dentista',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: TextFormField(
                            controller: _croController,
                            textCapitalization: TextCapitalization.characters,
                            inputFormatters: [AppFormatters.croSemPrefixo()],
                            decoration: const InputDecoration(
                              labelText: 'CRO',
                              prefixText: 'CRO-',
                              hintText: 'SP 123456',
                            ),
                            validator: AppValidators.croSemPrefixo,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            controller: _telefoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [AppFormatters.telefone()],
                            decoration: const InputDecoration(
                              labelText: 'Telefone / WhatsApp',
                              hintText: '(11) 99999-9999',
                            ),
                            validator: AppValidators.telefone,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _enderecoController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Endereço do Consultório',
                        hintText: 'Rua, número, sala, bairro, cidade',
                      ),
                      validator: (v) =>
                          AppValidators.tamanhoMinimo(v, 6, 'O endereço'),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'Especialidades:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _especialidadesDisponiveis.map((esp) {
                        final ativo = _especialidadesSelecionadas.contains(esp);
                        return FilterChip(
                          label: Text(esp),
                          selected: ativo,
                          selectedColor: corAtual.withOpacity(0.2),
                          onSelected: (selected) {
                            setState(() {
                              if (selected) {
                                _especialidadesSelecionadas.add(esp);
                              } else {
                                _especialidadesSelecionadas.remove(esp);
                              }
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: corAtual,
                      ),
                      onPressed: authState.isLoading ? null : _concluirCadastro,
                      child: authState.isLoading
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Concluir e Entrar no Sistema',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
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

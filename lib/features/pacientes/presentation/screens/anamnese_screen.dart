import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:odonto_core/features/pacientes/presentation/widgets/assinatura_pad_dialog.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../models/anamnese_model.dart';
import '../../models/paciente_model.dart';
import '../providers/pacientes_provider.dart';

class AnamneseScreen extends ConsumerStatefulWidget {
  final PacienteModel paciente;

  const AnamneseScreen({super.key, required this.paciente});

  @override
  ConsumerState<AnamneseScreen> createState() => _AnamneseScreenState();
}

class _AnamneseScreenState extends ConsumerState<AnamneseScreen> {
  static const _textoDeclaracaoLegal =
      'Declaro, para os devidos fins clínicos e legais, que todas as informações de saúde prestadas nesta ficha de anamnese são verdadeiras, completas e atuais, comprometendo-me a comunicar imediatamente ao(à) cirurgião(ã)-dentista qualquer alteração futura no meu estado de saúde, alergias ou uso de medicamentos.';

  final _queixaController = TextEditingController();
  final _alergiasController = TextEditingController();
  final _medicamentosController = TextEditingController();
  final _contatoEmergenciaController = TextEditingController();
  final _obsClinicasController = TextEditingController();

  final _condicoesOpcoes = const [
    'Hipertensão',
    'Diabetes',
    'Cardiopatia',
    'Asma / Bronquite',
    'Gastrite / Úlcera',
    'Hepatite',
    'Distúrbio Renal',
    'Osteoporose (Bisfosfonatos)',
  ];

  final Set<String> _condicoesSelecionadas = {};
  bool _gestante = false;
  bool _fumante = false;
  bool _sangramentoExcessivo = false;
  bool _problemasAnestesia = false;

  String? _versaoSelecionadaId;
  bool _modoEdicao = false;
  bool _criandoNovaVersao = false;
  bool _salvando = false;

  @override
  void dispose() {
    _queixaController.dispose();
    _alergiasController.dispose();
    _medicamentosController.dispose();
    _contatoEmergenciaController.dispose();
    _obsClinicasController.dispose();
    super.dispose();
  }

  void _carregarVersaoNosCampos(AnamneseModel? anamnese) {
    if (anamnese == null) {
      _queixaController.clear();
      _alergiasController.clear();
      _medicamentosController.clear();
      _contatoEmergenciaController.clear();
      _obsClinicasController.clear();
      _condicoesSelecionadas.clear();
      _gestante = false;
      _fumante = false;
      _sangramentoExcessivo = false;
      _problemasAnestesia = false;
      return;
    }

    _queixaController.text = anamnese.queixaPrincipal ?? '';
    _alergiasController.text = anamnese.alergias ?? '';
    _medicamentosController.text = anamnese.medicamentosEmUso ?? '';
    _contatoEmergenciaController.text = anamnese.contatoEmergencia ?? '';
    _obsClinicasController.text = anamnese.observacoesClinicas ?? '';
    _condicoesSelecionadas
      ..clear()
      ..addAll(anamnese.condicoesSistemicas);
    _gestante = anamnese.gestante;
    _fumante = anamnese.fumante;
    _sangramentoExcessivo = anamnese.sangramentoExcessivo;
    _problemasAnestesia = anamnese.problemasAnestesia;
  }

  Future<AnamneseModel> _salvarRascunho(List<AnamneseModel> historico) async {
    final clinicaId = ref.read(authProvider).perfil!.clinica.id;
    final atual = _obterVersaoAtual(historico);
    final isNova = _criandoNovaVersao || atual == null;
    final proximaVersao = historico.isEmpty ? 1 : (historico.first.versao + 1);

    final modelo = AnamneseModel(
      id: isNova ? null : atual.id,
      clinicaId: clinicaId,
      pacienteId: widget.paciente.id,
      versao: isNova ? proximaVersao : atual.versao,
      queixaPrincipal: _queixaController.text,
      alergias: _alergiasController.text,
      medicamentosEmUso: _medicamentosController.text,
      condicoesSistemicas: _condicoesSelecionadas.toList(),
      gestante: _gestante,
      fumante: _fumante,
      sangramentoExcessivo: _sangramentoExcessivo,
      problemasAnestesia: _problemasAnestesia,
      contatoEmergencia: _contatoEmergenciaController.text,
      observacoesClinicas: _obsClinicasController.text,
    );

    return ref.read(pacientesRepositoryProvider).salvarRascunhoAnamnese(modelo);
  }

  Future<void> _aoClicarSalvarRascunho(List<AnamneseModel> historico) async {
    setState(() => _salvando = true);
    try {
      final salva = await _salvarRascunho(historico);
      ref.invalidate(historicoAnamneseProvider(widget.paciente.id));

      if (!mounted) return;
      setState(() {
        _versaoSelecionadaId = salva.id;
        _modoEdicao = false;
        _criandoNovaVersao = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Rascunho salvo! Colete a assinatura do paciente para selar o documento.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao salvar: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _coletarESelarAssinatura(AnamneseModel anamnese) async {
    final base64Png = await AssinaturaPadDialog.coletar(
      context,
      nomePaciente: widget.paciente.nome,
      textoDeclaracao: _textoDeclaracaoLegal,
    );
    if (base64Png == null || anamnese.id == null) return;

    setState(() => _salvando = true);
    try {
      await ref
          .read(pacientesRepositoryProvider)
          .assinarAnamnese(
            anamneseId: anamnese.id!,
            assinaturaBase64: base64Png,
            textoDeclaracao: _textoDeclaracaoLegal,
            metadadosDispositivo: {
              'plataforma': kIsWeb ? 'Web' : defaultTargetPlatform.name,
              'fuso_horario_local': DateTime.now().timeZoneName,
            },
          );

      ref.invalidate(historicoAnamneseProvider(widget.paciente.id));

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Documento assinado e selado com Hash SHA-256!'),
          backgroundColor: Color(0xFF059669),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao selar assinatura: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  AnamneseModel? _obterVersaoAtual(List<AnamneseModel> historico) {
    if (historico.isEmpty) return null;
    if (_versaoSelecionadaId == null) return historico.first;
    return historico.firstWhere(
      (a) => a.id == _versaoSelecionadaId,
      orElse: () => historico.first,
    );
  }

  List<String> _listarAlertas(AnamneseModel? a) {
    final alergias = _modoEdicao
        ? _alergiasController.text
        : (a?.alergias ?? '');
    final meds = _modoEdicao
        ? _medicamentosController.text
        : (a?.medicamentosEmUso ?? '');
    final conds = _modoEdicao
        ? _condicoesSelecionadas
        : (a?.condicoesSistemicas ?? []);
    final gest = _modoEdicao ? _gestante : (a?.gestante ?? false);
    final anest = _modoEdicao
        ? _problemasAnestesia
        : (a?.problemasAnestesia ?? false);
    final sang = _modoEdicao
        ? _sangramentoExcessivo
        : (a?.sangramentoExcessivo ?? false);

    final alertas = <String>[];
    if (alergias.trim().isNotEmpty) alertas.add('Alergias: ${alergias.trim()}');
    if (meds.trim().isNotEmpty) alertas.add('Medicamentos: ${meds.trim()}');
    if (conds.isNotEmpty) alertas.add('Condições: ${conds.join(", ")}');
    if (gest) alertas.add('Gestante / Lactante');
    if (anest) alertas.add('Histórico de problema com anestesia');
    if (sang) alertas.add('Risco de sangramento excessivo');
    return alertas;
  }

  String _formatarDataHora(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString();
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y às $h:$min';
  }

  @override
  Widget build(BuildContext context) {
    final historicoAsync = ref.watch(
      historicoAnamneseProvider(widget.paciente.id),
    );

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Ficha de Anamnese', style: TextStyle(fontSize: 17)),
            Text(
              widget.paciente.nome,
              style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
            ),
          ],
        ),
        actions: [
          if (historicoAsync.value != null &&
              historicoAsync.value!.isNotEmpty &&
              !_modoEdicao) ...[
            Builder(
              builder: (context) {
                final atual = _obterVersaoAtual(historicoAsync.value!)!;
                if (atual.isAssinada) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: FilledButton.icon(
                      onPressed: () {
                        _carregarVersaoNosCampos(atual);
                        setState(() {
                          _criandoNovaVersao = true;
                          _modoEdicao = true;
                        });
                      },
                      icon: const Icon(Icons.post_add, size: 18),
                      label: const Text('Nova Atualização'),
                    ),
                  );
                }
                return Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: FilledButton.icon(
                    onPressed: () {
                      _carregarVersaoNosCampos(atual);
                      setState(() {
                        _criandoNovaVersao = false;
                        _modoEdicao = true;
                      });
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar Rascunho'),
                  ),
                );
              },
            ),
          ],
        ],
      ),
      body: historicoAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Erro ao carregar ficha: $err')),
        data: (historico) {
          final abrirFormulario = historico.isEmpty || _modoEdicao;
          final atual = _obterVersaoAtual(historico);
          final alertas = _listarAlertas(atual);

          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (historico.length > 1 && !abrirFormulario)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Wrap(
                            spacing: 8,
                            children: historico.map((item) {
                              final selecionada = item.id == atual?.id;
                              return ChoiceChip(
                                label: Text(
                                  'Versão ${item.versao} ${item.isAssinada ? "(Assinada)" : "(Rascunho)"}',
                                ),
                                selected: selecionada,
                                onSelected: (_) => setState(
                                  () => _versaoSelecionadaId = item.id,
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      if (alertas.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 20),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.red.shade50,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.red.shade300),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: Colors.red.shade700,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Alertas Clínicos do Paciente',
                                      style: TextStyle(
                                        color: Colors.red.shade900,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    ...alertas.map(
                                      (a) => Text(
                                        '• $a',
                                        style: TextStyle(
                                          color: Colors.red.shade900,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      if (!abrirFormulario && atual != null)
                        _buildModoLeitura(atual)
                      else
                        _buildModoEdicao(historico),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildModoLeitura(AnamneseModel anamnese) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Chip(
                      label: Text('Ficha v${anamnese.versao}'),
                      visualDensity: VisualDensity.compact,
                    ),
                    const SizedBox(width: 8),
                    if (anamnese.isAssinada)
                      Chip(
                        avatar: const Icon(
                          Icons.lock,
                          size: 16,
                          color: Colors.green,
                        ),
                        label: const Text('Registro Imutável'),
                        backgroundColor: Colors.green.shade50,
                        visualDensity: VisualDensity.compact,
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _itemLeitura('Queixa Principal', anamnese.queixaPrincipal),
                _itemLeitura('Alergias', anamnese.alergias),
                _itemLeitura('Medicamentos em uso', anamnese.medicamentosEmUso),
                _itemLeitura(
                  'Condições Sistêmicas',
                  anamnese.condicoesSistemicas.isEmpty
                      ? null
                      : anamnese.condicoesSistemicas.join(', '),
                ),
                _itemLeitura(
                  'Contato de Emergência',
                  anamnese.contatoEmergencia,
                ),
                const Divider(height: 28),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _badgeStatus('Gestante / Lactante', anamnese.gestante),
                    _badgeStatus(
                      'Problema c/ Anestesia',
                      anamnese.problemasAnestesia,
                    ),
                    _badgeStatus(
                      'Sangramento Excessivo',
                      anamnese.sangramentoExcessivo,
                    ),
                    _badgeStatus('Tabagista', anamnese.fumante),
                  ],
                ),
                if (anamnese.observacoesClinicas != null &&
                    anamnese.observacoesClinicas!.isNotEmpty) ...[
                  const Divider(height: 28),
                  _itemLeitura(
                    'Observações Clínicas',
                    anamnese.observacoesClinicas,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildCertificadoAssinatura(anamnese),
      ],
    );
  }

  Widget _buildCertificadoAssinatura(AnamneseModel anamnese) {
    if (anamnese.isAssinada) {
      final bytes = base64Decode(anamnese.assinaturaBase64!);
      return Card(
        elevation: 0,
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.green.shade400),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.verified_user_outlined,
                    color: Colors.green.shade700,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Assinado eletronicamente em ${_formatarDataHora(anamnese.assinadoEm!)}',
                      style: TextStyle(
                        color: Colors.green.shade900,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 120,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Image.memory(bytes, fit: BoxFit.contain),
              ),
              const SizedBox(height: 8),
              Text(
                widget.paciente.nome,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SelectableText(
                  'Selo de Integridade SHA-256 (Lei 14.063/2020):\n${anamnese.assinaturaHash}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontFamily: 'monospace',
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.amber.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.pending_actions_outlined,
                color: Colors.amber.shade900,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Rascunho — Aguardando assinatura do paciente',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Após a assinatura, esta versão será selada com Hash SHA-256 e bloqueada contra alterações.',
            style: TextStyle(fontSize: 13, color: Colors.amber.shade900),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: _salvando
                ? null
                : () => _coletarESelarAssinatura(anamnese),
            icon: const Icon(Icons.draw_outlined),
            label: const Text('Coletar Assinatura e Selar Documento'),
          ),
        ],
      ),
    );
  }

  Widget _itemLeitura(String titulo, String? valor) {
    final texto = (valor == null || valor.trim().isEmpty)
        ? 'Nada declarado'
        : valor.trim();
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 4),
          Text(texto, style: const TextStyle(fontSize: 15)),
        ],
      ),
    );
  }

  Widget _badgeStatus(String label, bool ativo) {
    return Chip(
      avatar: Icon(
        ativo ? Icons.check_circle : Icons.remove_circle_outline,
        size: 18,
        color: ativo ? Colors.orange.shade800 : const Color(0xFF94A3B8),
      ),
      label: Text('$label: ${ativo ? "Sim" : "Não"}'),
      backgroundColor: ativo ? Colors.orange.shade50 : const Color(0xFFF8FAFC),
    );
  }

  Widget _buildModoEdicao(List<AnamneseModel> historico) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_criandoNovaVersao)
          Container(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              'Criando Versão ${historico.first.versao + 1}: a versão anterior assinada continuará preservada no histórico.',
              style: TextStyle(color: Colors.blue.shade900, fontSize: 13),
            ),
          ),
        TextFormField(
          controller: _queixaController,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Queixa Principal / Motivo da Consulta',
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _alergiasController,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Alergias (medicamentos, látex, anestésicos)',
            prefixIcon: Icon(Icons.health_and_safety_outlined),
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _medicamentosController,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Medicamentos em uso contínuo',
            prefixIcon: Icon(Icons.medication_outlined),
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _contatoEmergenciaController,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Contato de Emergência (Nome e Telefone)',
            prefixIcon: Icon(Icons.contact_phone_outlined),
            hintText: 'Ex: Maria (Mãe) - (11) 98888-7777',
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Condições Sistêmicas:',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _condicoesOpcoes.map((condicao) {
            final ativo = _condicoesSelecionadas.contains(condicao);
            return FilterChip(
              label: Text(condicao),
              selected: ativo,
              onSelected: (sel) {
                setState(() {
                  if (sel) {
                    _condicoesSelecionadas.add(condicao);
                  } else {
                    _condicoesSelecionadas.remove(condicao);
                  }
                });
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 20),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Gestante / Lactante'),
          value: _gestante,
          onChanged: (v) => setState(() => _gestante = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Histórico de problemas com anestesia'),
          value: _problemasAnestesia,
          onChanged: (v) => setState(() => _problemasAnestesia = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Sangramento excessivo / Cicatrização lenta'),
          value: _sangramentoExcessivo,
          onChanged: (v) => setState(() => _sangramentoExcessivo = v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Tabagista (Fumante)'),
          value: _fumante,
          onChanged: (v) => setState(() => _fumante = v),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: _obsClinicasController,
          maxLines: 3,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Observações Clínicas Adicionais',
          ),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            if (historico.isNotEmpty) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: _salvando
                      ? null
                      : () => setState(() {
                          _modoEdicao = false;
                          _criandoNovaVersao = false;
                        }),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _salvando
                    ? null
                    : () => _aoClicarSalvarRascunho(historico),
                icon: _salvando
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined),
                label: const Text('Salvar Rascunho da Ficha'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

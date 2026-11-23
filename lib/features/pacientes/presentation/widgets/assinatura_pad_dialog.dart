import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

class AssinaturaPadDialog extends StatefulWidget {
  final String titulo;
  final String subtitulo;
  final String textoDeclaracao;

  const AssinaturaPadDialog({
    super.key,
    this.titulo = 'Assinatura do Paciente',
    required this.subtitulo,
    this.textoDeclaracao =
        'Declaro que as informações acima são verdadeiras e comprometo-me a informar qualquer alteração no meu estado de saúde ou uso de medicamentos.',
  });

  static Future<String?> coletar(
    BuildContext context, {
    required String nomePaciente,
    String? textoDeclaracao,
  }) {
    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AssinaturaPadDialog(
        subtitulo: nomePaciente,
        textoDeclaracao:
            textoDeclaracao ??
            'Declaro que as informações acima são verdadeiras e comprometo-me a informar qualquer alteração no meu estado de saúde ou uso de medicamentos.',
      ),
    );
  }

  @override
  State<AssinaturaPadDialog> createState() => _AssinaturaPadDialogState();
}

class _AssinaturaPadDialogState extends State<AssinaturaPadDialog> {
  final GlobalKey _canvasKey = GlobalKey();
  final List<List<Offset>> _tracos = [];
  List<Offset> _tracoAtual = [];
  bool _exportando = false;

  bool get _temAssinatura =>
      _tracos.any((t) => t.length > 1) || _tracoAtual.length > 1;

  void _limpar() {
    setState(() {
      _tracos.clear();
      _tracoAtual = [];
    });
  }

  Future<void> _confirmar() async {
    if (!_temAssinatura) return;
    setState(() => _exportando = true);

    try {
      final renderBox =
          _canvasKey.currentContext?.findRenderObject() as RenderBox?;
      final size = renderBox?.size ?? const Size(500, 190);
      final width = size.width.ceil().clamp(100, 2000);
      final height = size.height.ceil().clamp(100, 2000);

      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      canvas.drawRect(
        Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
        Paint()..color = Colors.white,
      );

      final paint = Paint()
        ..color = const Color(0xFF0F172A)
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 2.8
        ..style = PaintingStyle.stroke;

      for (final traco in _tracos) {
        if (traco.length < 2) continue;
        final path = Path()..moveTo(traco.first.dx, traco.first.dy);
        for (int i = 1; i < traco.length; i++) {
          path.lineTo(traco[i].dx, traco[i].dy);
        }
        canvas.drawPath(path, paint);
      }

      final picture = recorder.endRecording();
      final image = await picture.toImage(width, height);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);

      if (byteData == null) return;
      final base64Png = base64Encode(byteData.buffer.asUint8List());

      await Future<void>.delayed(Duration.zero);
      if (!mounted) return;
      Navigator.of(context).pop(base64Png);
    } finally {
      if (mounted) setState(() => _exportando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560, minWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.draw_outlined),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.titulo,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          widget.subtitulo,
                          style: const TextStyle(
                            fontSize: 13,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _exportando
                        ? null
                        : () async {
                            await Future<void>.delayed(Duration.zero);
                            if (context.mounted) Navigator.pop(context);
                          },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  widget.textoDeclaracao,
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Container(
                key: _canvasKey,
                width: double.infinity,
                height: 190,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF94A3B8),
                    width: 1.5,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(11),
                  child: MouseRegion(
                    cursor: SystemMouseCursors.precise,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (details) {
                        setState(() {
                          _tracoAtual = [details.localPosition];
                          _tracos.add(_tracoAtual);
                        });
                      },
                      onPanUpdate: (details) {
                        final renderBox =
                            _canvasKey.currentContext?.findRenderObject()
                                as RenderBox?;
                        final size = renderBox?.size ?? const Size(500, 190);
                        final pos = details.localPosition;
                        if (pos.dx >= 0 &&
                            pos.dx <= size.width &&
                            pos.dy >= 0 &&
                            pos.dy <= size.height) {
                          setState(() {
                            _tracoAtual.add(pos);
                          });
                        }
                      },
                      onPanEnd: (_) => _tracoAtual = [],
                      child: CustomPaint(
                        size: Size.infinite,
                        painter: _AssinaturaPainter(_tracos),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Assine com o dedo ou mouse dentro do quadro acima',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: _exportando ? null : _limpar,
                    icon: const Icon(
                      Icons.cleaning_services_outlined,
                      size: 18,
                    ),
                    label: const Text('Limpar'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: (_exportando || !_temAssinatura)
                          ? null
                          : _confirmar,
                      icon: const Icon(Icons.check, size: 18),
                      label: const Text('Confirmar Assinatura'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssinaturaPainter extends CustomPainter {
  final List<List<Offset>> tracos;

  _AssinaturaPainter(this.tracos);

  @override
  void paint(Canvas canvas, Size size) {
    final guidePaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(24, size.height - 34),
      Offset(size.width - 24, size.height - 34),
      guidePaint,
    );

    final paint = Paint()
      ..color = const Color(0xFF0F172A)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.8
      ..style = PaintingStyle.stroke;

    for (final traco in tracos) {
      if (traco.length < 2) continue;
      final path = Path()..moveTo(traco.first.dx, traco.first.dy);
      for (int i = 1; i < traco.length; i++) {
        path.lineTo(traco[i].dx, traco[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AssinaturaPainter oldDelegate) => true;
}

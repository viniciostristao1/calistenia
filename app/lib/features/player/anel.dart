import 'dart:math';

import 'package:flutter/material.dart';

/// Anel do cronômetro.
///
/// - [segmentos] > 1 (execução com repetições): um arco por repetição. Os
///   [completos] ficam cheios e o atual ENCHE conforme [fracaoRestante] cai.
/// - senão (preparação, descanso, exercício por tempo): anel único que ESVAZIA.
class AnelPainter extends CustomPainter {
  const AnelPainter({
    required this.cor,
    required this.trilho,
    required this.largura,
    required this.fracaoRestante,
    this.segmentos = 1,
    this.completos = 0,
  });

  final Color cor;
  final Color trilho;
  final double largura;
  final double fracaoRestante;
  final int segmentos;
  final int completos;

  @override
  void paint(Canvas canvas, Size size) {
    final raio = (size.shortestSide - largura) / 2;
    final caixa = Rect.fromCircle(center: size.center(Offset.zero), radius: raio);
    final tinta = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = largura;
    const topo = -pi / 2;

    if (segmentos <= 1) {
      canvas.drawArc(caixa, 0, 2 * pi, false, tinta..color = trilho);
      if (fracaoRestante > 0) {
        canvas.drawArc(
          caixa,
          topo,
          2 * pi * fracaoRestante,
          false,
          tinta
            ..color = cor
            ..strokeCap = StrokeCap.round,
        );
      }
      return;
    }

    final passo = 2 * pi / segmentos;
    // Vão de ~7dp; com muitas repetições encolhe para não engolir o arco.
    final vao = min(7 / raio, passo * 0.3);
    final arco = passo - vao;
    for (var i = 0; i < segmentos; i++) {
      final inicio = topo + i * passo + vao / 2;
      canvas.drawArc(caixa, inicio, arco, false, tinta..color = trilho);
      final cheio = i < completos
          ? 1.0
          : (i == completos ? 1 - fracaoRestante : 0.0);
      if (cheio > 0) {
        canvas.drawArc(caixa, inicio, arco * cheio, false, tinta..color = cor);
      }
    }
  }

  @override
  bool shouldRepaint(AnelPainter old) =>
      old.fracaoRestante != fracaoRestante ||
      old.completos != completos ||
      old.segmentos != segmentos ||
      old.cor != cor ||
      old.trilho != trilho ||
      old.largura != largura;
}

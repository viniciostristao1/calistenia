import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Botão largo de contorno tracejado, para "adicionar" no fim de uma lista: diz
/// onde o item novo vai entrar sem competir com a ação principal da tela.
class BotaoTracejado extends StatelessWidget {
  const BotaoTracejado({super.key, required this.rotulo, required this.onTap});

  final String rotulo;
  final VoidCallback onTap;

  static const _raio = 18.0;

  @override
  Widget build(BuildContext context) {
    final cor = context.accent;
    return CustomPaint(
      painter: _Tracejado(
        cor.withValues(alpha: 0.45),
        AppColors.surface.withValues(alpha: .6),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(_raio),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add, size: 20, color: cor),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    rotulo,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: cor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Tracejado extends CustomPainter {
  const _Tracejado(this.cor, this.fundo);

  final Color cor, fundo;

  @override
  void paint(Canvas canvas, Size size) {
    final contorno = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(0.75),
          const Radius.circular(BotaoTracejado._raio),
        ),
      );
    // Um véu do cartão: a letra continua legível sobre o desenho da tela.
    canvas.drawPath(contorno, Paint()..color = fundo);
    final tinta = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final m in contorno.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 10) {
        canvas.drawPath(m.extractPath(d, d + 6), tinta);
      }
    }
  }

  @override
  bool shouldRepaint(_Tracejado old) => old.cor != cor || old.fundo != fundo;
}
